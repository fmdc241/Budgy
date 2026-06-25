import 'package:intl/intl.dart';

String shortDate(DateTime date) => DateFormat('MMM d, yyyy').format(date);
String monthKey(DateTime date) => DateFormat('yyyy-MM').format(date);
String monthTitle(DateTime date) => DateFormat('MMMM yyyy').format(date);
