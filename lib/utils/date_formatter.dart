import 'package:intl/intl.dart';

String shortDate(DateTime date) => DateFormat('MMM d, yyyy').format(date);
String monthKey(DateTime date) => DateFormat('yyyy-MM').format(date);
String monthTitle(DateTime date) => DateFormat('MMMM yyyy').format(date);

String weekRangeTitle(DateTime date) {
  final start = startOfWeek(date);
  final end = endOfWeek(date);
  if (start.month == end.month) {
    return '${DateFormat('MMM d').format(start)}\u2013${DateFormat('d').format(end)}';
  }
  return '${DateFormat('MMM d').format(start)}\u2013${DateFormat('MMM d').format(end)}';
}

DateTime startOfWeek(DateTime date) {
  final monthStart = DateTime(date.year, date.month, 1);
  final firstSunday = 1 + (DateTime.sunday - monthStart.weekday) % 7;
  if (date.day <= firstSunday) return monthStart;
  return DateTime(
    date.year,
    date.month,
    date.day - (date.weekday - DateTime.monday),
  );
}

DateTime endOfWeek(DateTime date) {
  final start = startOfWeek(date);
  final monthEnd = DateTime(start.year, start.month + 1, 0);
  final regularEnd = start.day == 1
      ? start.add(Duration(days: (DateTime.sunday - start.weekday) % 7))
      : start.add(const Duration(days: 6));
  return regularEnd.isAfter(monthEnd) ? monthEnd : regularEnd;
}

int budgetPeriodDays(DateTime date) =>
    endOfWeek(date).difference(startOfWeek(date)).inDays + 1;

String weekKey(DateTime date) =>
    DateFormat('yyyy-MM-dd').format(startOfWeek(date));

String budgetPeriodKey(String periodType, DateTime date) =>
    periodType == 'weekly' ? weekKey(date) : monthKey(date);

DateTime previousBudgetPeriodDate(String periodType, DateTime date) {
  if (periodType == 'weekly') {
    return startOfWeek(date).subtract(const Duration(days: 1));
  }
  return DateTime(date.year, date.month - 1);
}

DateTime addBudgetPeriods(DateTime date, String periodType, int count) {
  if (periodType == 'weekly') {
    if (count < 0) {
      var cursor = date;
      for (var index = 0; index > count; index--) {
        cursor = startOfWeek(cursor).subtract(const Duration(days: 1));
      }
      return startOfWeek(cursor);
    }
    var cursor = date;
    for (var index = 0; index < count; index++) {
      cursor = endOfWeek(cursor).add(const Duration(days: 1));
    }
    return cursor;
  }
  final targetMonth = DateTime(date.year, date.month + count);
  final lastDay = DateTime(targetMonth.year, targetMonth.month + 1, 0).day;
  return DateTime(
    targetMonth.year,
    targetMonth.month,
    date.day > lastDay ? lastDay : date.day,
  );
}

DateTime budgetPeriodDateFromKey(String periodType, String key) {
  if (periodType == 'weekly') return DateTime.parse(key);
  final parts = key.split('-');
  return DateTime(int.parse(parts[0]), int.parse(parts[1]));
}
