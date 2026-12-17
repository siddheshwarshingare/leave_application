import 'package:cloud_firestore/cloud_firestore.dart';

class WeeklyOffService {
  static List<String> getWeeklyOffForDate({
    required DateTime date,
    required List<String> defaultWeeklyOff,
    required List<dynamic> overrides,
  }) {
    final checkDate = DateTime(date.year, date.month, date.day);

    for (final item in overrides) {
      if (item is! Map) continue;

      final from = item['fromDate'];
      final to = item['toDate'];

      if (from is! Timestamp || to is! Timestamp) continue;

      final start = from.toDate();
      final end = to.toDate();

      final fromDate = DateTime(start.year, start.month, start.day);
      final toDate = DateTime(end.year, end.month, end.day);

      if (!checkDate.isBefore(fromDate) && !checkDate.isAfter(toDate)) {
        final days = item['days'];

        if (days is List) {
          return days.map((e) => e.toString()).toList();
        }
      }
    }

    return defaultWeeklyOff;
  }

  static bool isWeeklyOff({
    required DateTime date,
    required List<String> defaultWeeklyOff,
    required List<dynamic> overrides,
  }) {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    final effectiveDays = getWeeklyOffForDate(
      date: date,
      defaultWeeklyOff: defaultWeeklyOff,
      overrides: overrides,
    );

    return effectiveDays.contains(weekdays[date.weekday - 1]);
  }
}
