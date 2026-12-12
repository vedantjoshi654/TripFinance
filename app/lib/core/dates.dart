import 'package:intl/intl.dart';

String isoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

DateTime parseIsoDate(String value) {
  final parts = value.split('-');
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

String todayIso() => isoDate(DateTime.now());

String nowTimeIso() {
  final now = DateTime.now();
  return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
}

String formatDateLong(String iso) =>
    DateFormat('d MMM yyyy').format(parseIsoDate(iso));

String formatDateDayFull(String iso) =>
    DateFormat('d MMMM yyyy').format(parseIsoDate(iso));

String formatDateMedium(String iso) =>
    DateFormat('EEE, d MMM').format(parseIsoDate(iso));

String formatDateShort(String iso) =>
    DateFormat('d MMM').format(parseIsoDate(iso));

String formatMonthYear(String iso) =>
    DateFormat('MMMM yyyy').format(parseIsoDate(iso));

String formatWeekday(String iso) =>
    DateFormat('EEEE').format(parseIsoDate(iso));

String formatTime(String? hhmm) {
  if (hhmm == null || hhmm.isEmpty) return '';
  final parts = hhmm.split(':');
  if (parts.length != 2) return hhmm;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return hhmm;
  final suffix = hour >= 12 ? 'PM' : 'AM';
  final displayHour = hour % 12 == 0 ? 12 : hour % 12;
  return '$displayHour:${minute.toString().padLeft(2, '0')} $suffix';
}

String formatDateTime(DateTime value) =>
    DateFormat('d MMM yyyy, h:mm a').format(value.toLocal());

String dayLabel(String iso) {
  final today = DateTime.now();
  final date = parseIsoDate(iso);
  final difference = DateTime(today.year, today.month, today.day)
      .difference(DateTime(date.year, date.month, date.day))
      .inDays;
  if (difference == 0) return 'Today';
  if (difference == 1) return 'Yesterday';
  if (difference > 1 && difference < 7) return formatWeekday(iso);
  return formatDateMedium(iso);
}

int inclusiveDays(String startIso, String endIso) {
  final start = parseIsoDate(startIso);
  final end = parseIsoDate(endIso);
  return end.difference(start).inDays + 1;
}

bool isWithin(String iso, String startIso, String endIso) =>
    iso.compareTo(startIso) >= 0 && iso.compareTo(endIso) <= 0;

DateTime addDays(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

List<String> datesBetween(String startIso, String endIso) {
  final result = <String>[];
  var cursor = parseIsoDate(startIso);
  final end = parseIsoDate(endIso);
  while (!cursor.isAfter(end)) {
    result.add(isoDate(cursor));
    cursor = addDays(cursor, 1);
  }
  return result;
}
