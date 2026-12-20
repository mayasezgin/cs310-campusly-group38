import 'package:flutter/material.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// "November 12, 2026"
String longDateLabel(DateTime date) =>
    '${_months[date.month - 1]} ${date.day}, ${date.year}';

/// "Thu, Nov 12"
String shortDateLabel(DateTime date) =>
    '${_weekdays[date.weekday - 1]}, '
    '${_months[date.month - 1].substring(0, 3)} ${date.day}';

/// "4:00 PM"
String timeLabel(TimeOfDay time) {
  final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
  final minute = time.minute.toString().padLeft(2, '0');
  final period = time.period == DayPeriod.am ? 'AM' : 'PM';
  return '$hour:$minute $period';
}

/// "Thu, Nov 12 · 4:00 PM–6:00 PM"
String eventTimeRangeLabel(DateTime start, DateTime end) =>
    '${shortDateLabel(start)} · '
    '${timeLabel(TimeOfDay.fromDateTime(start))}–'
    '${timeLabel(TimeOfDay.fromDateTime(end))}';

const _weekdaysLong = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// "16:00", on the 24-hour clock that the student screens use.
String clockLabel(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:'
    '${time.minute.toString().padLeft(2, '0')}';

/// "Thu 12 Nov"
String dayMonthLabel(DateTime date) =>
    '${_weekdays[date.weekday - 1]} ${date.day} '
    '${_months[date.month - 1].substring(0, 3)}';

/// "Thursday, 12 November 2026"
String fullDateLabel(DateTime date) =>
    '${_weekdaysLong[date.weekday - 1]}, ${date.day} '
    '${_months[date.month - 1]} ${date.year}';

/// "16:00–18:00", or "16:00 – Fri 13 Nov, 02:00" when the end is on another
/// day.
String clockRangeLabel(DateTime start, DateTime end) =>
    DateUtils.isSameDay(start, end)
    ? '${clockLabel(start)}–${clockLabel(end)}'
    : '${clockLabel(start)} – ${dayMonthLabel(end)}, ${clockLabel(end)}';

/// When an event happens, relative to [now]: "Happening now", "Today ·
/// 16:00", "Tomorrow · 16:00" or "Thu 12 Nov · 16:00".
String eventWhenLabel(DateTime start, DateTime end, DateTime now) {
  if (!now.isBefore(start) && now.isBefore(end)) return 'Happening now';
  final today = DateUtils.dateOnly(now);
  final day = DateUtils.dateOnly(start);
  final String date;
  if (day == today) {
    date = 'Today';
  } else if (day == today.add(const Duration(days: 1))) {
    date = 'Tomorrow';
  } else {
    date = dayMonthLabel(start);
  }
  return '$date · ${clockLabel(start)}';
}

/// [eventWhenLabel] for screen readers, with the date written out:
/// "Thursday, 12 November at 16:00".
String eventWhenSpokenLabel(DateTime start, DateTime end, DateTime now) {
  final short = eventWhenLabel(start, end, now);
  if (short == 'Happening now') return short;
  final day = DateUtils.dateOnly(start);
  final today = DateUtils.dateOnly(now);
  final date = day == today || day == today.add(const Duration(days: 1))
      ? short.split(' · ').first
      : '${_weekdaysLong[start.weekday - 1]}, ${start.day} '
            '${_months[start.month - 1]}';
  return '$date at ${clockLabel(start)}';
}

/// "Thu"
String weekdayShortLabel(DateTime date) => _weekdays[date.weekday - 1];

/// "Thursday, 12 November", with the year when it is not [currentYear]:
/// "Monday, 4 January 2027".
String dayHeadingLabel(DateTime date, {required int currentYear}) {
  final label =
      '${_weekdaysLong[date.weekday - 1]}, ${date.day} '
      '${_months[date.month - 1]}';
  return date.year == currentYear ? label : '$label ${date.year}';
}
