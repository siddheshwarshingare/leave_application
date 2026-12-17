import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

import '../firebase_options.dart';

// --------------------------------------------------
// FCM BACKGROUND HANDLER
// --------------------------------------------------
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  debugPrint('BACKGROUND MESSAGE: ${message.messageId}');
}
// --------------------------------------------------
// NOTIFICATION SERVICE
// --------------------------------------------------

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'leave_app_notifications';

  static final AndroidNotificationChannel _channel = AndroidNotificationChannel(
    _channelId,
    'Leave Application Notifications',
    description: 'Notifications for leave, WFH and C-OFF updates',
    importance: Importance.high,
    playSound: true,
    enableVibration: true,
    vibrationPattern: Int64List.fromList(const [0, 500, 250, 500]),
  );

  static bool _initialized = false;

  // FCM registration
  static String? _registeredUid;
  static String? _currentToken;

  static StreamSubscription<String>? _tokenSubscription;
  static StreamSubscription<RemoteMessage>? _foregroundSubscription;
  static StreamSubscription<RemoteMessage>? _openedSubscription;

  // Firestore listener
  static String? _listeningKey;

  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _notificationSubscription;

  static final Set<String> _shownDocumentIds = <String>{};

  // --------------------------------------------------
  // INITIALIZE NOTIFICATIONS
  // --------------------------------------------------
  static Future<void> init() async {
    if (_initialized) return;

    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );

    await _plugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await androidPlugin?.createNotificationChannel(_channel);

    //  await androidPlugin?.requestNotificationsPermission();

    _foregroundSubscription ??= FirebaseMessaging.onMessage.listen(
      _handleForegroundMessage,
    );

    _openedSubscription ??= FirebaseMessaging.onMessageOpenedApp.listen(
      _handleNotificationOpened,
    );

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();

    if (initialMessage != null) {
      _handleNotificationOpened(initialMessage);
    }

    _initialized = true;

    debugPrint('NOTIFICATION SERVICE INITIALIZED');
  }
  // --------------------------------------------------
  // REGISTER FCM TOKEN
  // Call for both admin and employee.
  // --------------------------------------------------

  // --------------------------------------------------
  // SEND PUSH THROUGH CLOUDFLARE WORKER
  // --------------------------------------------------

  static Future<bool> sendPushForNotification(String notificationId) async {
    try {
      final User? user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        debugPrint('PUSH ERROR: User not authenticated');
        return false;
      }

      final String? idToken = await user.getIdToken();

      if (idToken == null || idToken.isEmpty) {
        debugPrint('PUSH ERROR: Firebase ID token unavailable');
        return false;
      }

      final response = await http
          .post(
            Uri.parse(
              'https://leave-notification-worker.enquad2026.workers.dev',
            ),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $idToken',
            },
            body: jsonEncode({'notificationId': notificationId}),
          )
          .timeout(const Duration(seconds: 25));

      debugPrint('CLOUDFLARE PUSH STATUS: ${response.statusCode}');
      debugPrint('CLOUDFLARE PUSH RESPONSE: ${response.body}');

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);

        return result['success'] == true;
      }

      return false;
    } catch (error) {
      debugPrint('CLOUDFLARE PUSH ERROR: $error');
      return false;
    }
  }

  static Future<void> startForUser(String uid) async {
    await init();

    final String userId = uid.trim();

    if (userId.isEmpty) {
      debugPrint('FCM: EMPTY USER UID');
      return;
    }

    final User? currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null || currentUser.uid != userId) {
      debugPrint('FCM: USER AUTHENTICATION MISMATCH');
      return;
    }

    if (_registeredUid == userId && _tokenSubscription != null) {
      return;
    }

    // Clean up a previous account registration if necessary.
    if (_registeredUid != null && _registeredUid != userId) {
      await stopForCurrentUser();
    }

    _registeredUid = userId;

    try {
      final NotificationSettings settings = await FirebaseMessaging.instance
          .requestPermission(alert: true, badge: true, sound: true);

      debugPrint('FCM PERMISSION: ${settings.authorizationStatus}');

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        debugPrint('FCM PERMISSION DENIED');
        return;
      }

      final String? token = await FirebaseMessaging.instance.getToken();

      if (token == null || token.isEmpty) {
        debugPrint('FCM TOKEN NOT AVAILABLE');
        return;
      }

      _currentToken = token;

      await _saveToken(userId, token);

      debugPrint('FCM TOKEN SAVED FOR: $userId');

      _tokenSubscription = FirebaseMessaging.instance.onTokenRefresh.listen(
        (String newToken) async {
          try {
            _currentToken = newToken;

            await _saveToken(userId, newToken);

            debugPrint('FCM TOKEN REFRESHED FOR: $userId');
          } catch (error) {
            debugPrint('FCM TOKEN REFRESH ERROR: $error');
          }
        },
        onError: (Object error) {
          debugPrint('FCM TOKEN STREAM ERROR: $error');
        },
      );
    } catch (error) {
      debugPrint('FCM REGISTRATION ERROR: $error');
    }
  }

  // --------------------------------------------------
  // SAVE FCM TOKEN
  // --------------------------------------------------

  static Future<void> _saveToken(String uid, String token) async {
    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'fcmToken': token,
      'fcmTokens': FieldValue.arrayUnion([token]),
      'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // --------------------------------------------------
  // EMPLOYEE FIRESTORE LISTENER
  // --------------------------------------------------

  static Future<void> startListeningForUser(String uid) async {
    final String userId = uid.trim();

    if (userId.isEmpty) return;

    await init();

    final String key = 'employee_$userId';

    if (_listeningKey == key && _notificationSubscription != null) {
      return;
    }

    await stopListening();

    _listeningKey = key;

    debugPrint('EMPLOYEE LISTENER STARTED: $userId');

    await _startListener(
      FirebaseFirestore.instance
          .collection('notifications')
          .where('uid', isEqualTo: userId),
    );
  }

  // --------------------------------------------------
  // ADMIN FIRESTORE LISTENER
  // --------------------------------------------------

  static Future<void> startListeningForAdmin() async {
    await init();

    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      await startForUser(user.uid);
    }

    const String key = 'admin';

    if (_listeningKey == key && _notificationSubscription != null) {
      return;
    }

    await stopListening();

    _listeningKey = key;

    debugPrint('ADMIN LISTENER STARTED');

    await _startListener(
      FirebaseFirestore.instance
          .collection('notifications')
          .where('role', isEqualTo: 'admin'),
    );
  }

  // --------------------------------------------------
  // COMMON FIRESTORE LISTENER
  // --------------------------------------------------

  static Future<void> _startListener(Query<Map<String, dynamic>> query) async {
    bool isFirstSnapshot = true;

    _notificationSubscription = query.snapshots().listen(
      (QuerySnapshot<Map<String, dynamic>> snapshot) async {
        debugPrint('FIRESTORE NOTIFICATION SNAPSHOT: ${snapshot.docs.length}');

        // Ignore old documents when the listener first starts.
        if (isFirstSnapshot) {
          isFirstSnapshot = false;
          debugPrint('INITIAL SNAPSHOT IGNORED');
          return;
        }

        for (final DocumentChange<Map<String, dynamic>> change
            in snapshot.docChanges) {
          if (change.type != DocumentChangeType.added) {
            continue;
          }

          final DocumentSnapshot<Map<String, dynamic>> doc = change.doc;

          final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};

          debugPrint('NEW NOTIFICATION: ${doc.id}');
          debugPrint('NOTIFICATION DATA: $data');
          if (data['isRead'] == true) continue;

          // New notifications are delivered through Cloudflare FCM.
          if (data['createdByUid'] != null) continue;

          if (!_shownDocumentIds.add(doc.id)) continue;
          final String? title = data['title']?.toString().trim();
          final String? body = data['body']?.toString().trim();

          await showLocalNotification(
            title: (title == null || title.isEmpty)
                ? 'Leave Application'
                : title,
            body: (body == null || body.isEmpty)
                ? 'You have a new notification.'
                : body,
            notificationId: _createStableNotificationId(doc.id),
            payload: doc.id,
          );
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('FIRESTORE NOTIFICATION ERROR: $error');
      },
    );
  }

  // --------------------------------------------------
  // STOP FIRESTORE LISTENER
  // --------------------------------------------------

  static Future<void> stopListening() async {
    await _notificationSubscription?.cancel();

    _notificationSubscription = null;
    _listeningKey = null;

    _shownDocumentIds.clear();

    debugPrint('FIRESTORE LISTENER STOPPED');
  }

  // --------------------------------------------------
  // FOREGROUND FCM MESSAGE
  // --------------------------------------------------

  static Future<void> _handleForegroundMessage(RemoteMessage message) async {
    debugPrint('========== FOREGROUND FCM RECEIVED ==========');
    debugPrint('MESSAGE ID: ${message.messageId}');
    debugPrint('NOTIFICATION: ${message.notification}');
    debugPrint('DATA: ${message.data}');

    final String title =
        message.notification?.title ??
        message.data['title']?.toString() ??
        'Leave Application';

    final String body =
        message.notification?.body ??
        message.data['body']?.toString() ??
        'You have a new notification.';

    try {
      await showLocalNotification(
        title: title,
        body: body,
        notificationId: _createStableNotificationId(
          message.data['notificationId']?.toString() ??
              message.messageId ??
              DateTime.now().microsecondsSinceEpoch.toString(),
        ),
        payload: message.data['notificationId']?.toString(),
      );

      debugPrint('FOREGROUND LOCAL NOTIFICATION SUCCESS');
    } catch (e, stackTrace) {
      debugPrint('FOREGROUND LOCAL NOTIFICATION ERROR: $e');
      debugPrint('$stackTrace');
    }
  }

  // --------------------------------------------------
  // FCM NOTIFICATION OPENED
  // --------------------------------------------------

  static void _handleNotificationOpened(RemoteMessage message) {
    debugPrint('FCM NOTIFICATION OPENED: ${message.data}');

    // Add app-specific navigation here if required.
  }

  // --------------------------------------------------
  // SHOW LOCAL NOTIFICATION
  // --------------------------------------------------

  static Future<void> showLocalNotification({
    required String title,
    required String body,
    int? notificationId,
    String? payload,
  }) async {
    await init();

    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
          _channelId,
          'Leave Application Notifications',
          channelDescription: 'Notifications for leave, WFH and C-OFF updates',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          vibrationPattern: Int64List.fromList(const [0, 500, 250, 500]),
          ticker: 'Leave Application',
        );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final int id =
        notificationId ??
        DateTime.now().millisecondsSinceEpoch.remainder(2147483647);

    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );

    debugPrint('LOCAL NOTIFICATION DISPLAYED: $title');
  }

  // --------------------------------------------------
  // STABLE NOTIFICATION ID
  // --------------------------------------------------

  static int _createStableNotificationId(String value) {
    const int fnvPrime = 0x01000193;
    const int fnvOffsetBasis = 0x811c9dc5;

    int hash = fnvOffsetBasis;

    for (final int codeUnit in value.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * fnvPrime) & 0xffffffff;
    }

    return hash & 0x7fffffff;
  }

  // --------------------------------------------------
  // LOCAL NOTIFICATION TAPPED
  // --------------------------------------------------

  static void _onNotificationTapped(NotificationResponse response) {
    debugPrint('LOCAL NOTIFICATION TAPPED: ${response.payload}');
  }

  // --------------------------------------------------
  // LOGOUT AND TOKEN CLEANUP
  // --------------------------------------------------

  static Future<void> stopForCurrentUser() async {
    await stopListening();

    final String? uid = _registeredUid;
    final String? token = _currentToken;

    await _tokenSubscription?.cancel();
    _tokenSubscription = null;

    if (uid != null && token != null) {
      try {
        final DocumentReference<Map<String, dynamic>> userRef =
            FirebaseFirestore.instance.collection('users').doc(uid);

        final DocumentSnapshot<Map<String, dynamic>> userDoc = await userRef
            .get();

        final Map<String, dynamic> userData =
            userDoc.data() ?? <String, dynamic>{};

        final Map<String, dynamic> updates = <String, dynamic>{
          'fcmTokens': FieldValue.arrayRemove([token]),
          'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
        };

        if (userData['fcmToken'] == token) {
          updates['fcmToken'] = FieldValue.delete();
        }

        if (userDoc.exists) {
          await userRef.update(updates);
        }

        debugPrint('FCM TOKEN REMOVED FOR: $uid');
      } catch (error) {
        debugPrint('FCM TOKEN CLEANUP ERROR: $error');
      }
    }

    _registeredUid = null;
    _currentToken = null;
  }

  // --------------------------------------------------
  // DISPOSE
  // --------------------------------------------------

  static Future<void> dispose() async {
    await stopForCurrentUser();

    await _foregroundSubscription?.cancel();
    await _openedSubscription?.cancel();

    _foregroundSubscription = null;
    _openedSubscription = null;

    _initialized = false;
  }
}
