import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class HolidayService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final CollectionReference<Map<String, dynamic>> _holidayCollection =
      FirebaseFirestore.instance.collection('holidays');

  // Add a new holiday
  Future<void> addHoliday({
    required DateTime date,
    required String holidayName,
    String details = '',
  }) async {
    final String documentId = DateFormat('dd-MMM-yyyy', 'en_US').format(date);

    final docRef = _holidayCollection.doc(documentId);

    try {
      await _firestore.runTransaction((transaction) async {
        final existingDoc = await transaction.get(docRef);

        if (existingDoc.exists) {
          throw Exception('Holiday already exists for this date');
        }

        transaction.set(docRef, {
          'date': documentId,
          'day': DateFormat('EEE', 'en_US').format(date),
          'holiday': holidayName,
          'timestamp': Timestamp.fromDate(date),
          'details': details,
        });
      });
    } catch (e) {
      rethrow;
    }
  }

  // Get all holidays
  Stream<QuerySnapshot<Map<String, dynamic>>> getHolidays() {
    return _holidayCollection.snapshots();
  }

  // Get one holiday
  Future<DocumentSnapshot<Map<String, dynamic>>> getHoliday(String documentId) {
    return _holidayCollection.doc(documentId).get();
  }

  // Update holiday details
  Future<void> updateHolidayDetails({
    required String documentId,
    required String details,
  }) async {
    await _holidayCollection.doc(documentId).update({'details': details});
  }

  // Delete holiday
  Future<void> deleteHoliday(String documentId) async {
    await _holidayCollection.doc(documentId).delete();
  }
}
