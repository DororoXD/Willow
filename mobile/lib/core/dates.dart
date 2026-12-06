import 'package:intl/intl.dart';

/// The API stores days as YYYY-MM-DD in the user's *local* time.
String ymd(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

String todayYmd() => ymd(DateTime.now());

DateTime parseYmd(String s) => DateFormat('yyyy-MM-dd').parse(s);

String prettyDate(String s) => DateFormat('EEE, d MMM').format(parseYmd(s));

String greeting() {
  final h = DateTime.now().hour;
  if (h < 12) return 'Good morning';
  if (h < 18) return 'Good afternoon';
  return 'Good evening';
}
