import 'package:flutter/material.dart';

/// Shared date/time helpers used by the Meeting Room create and reschedule
/// sheets so both surfaces behave identically.

/// Truncates to the start of the calendar day in local time.
DateTime dateOnly(DateTime value) => DateUtils.dateOnly(value);

/// Clamps a picked date into the [firstDate]–[lastDate] range, dropping the
/// time component so date pickers never receive a non-midnight initial value.
DateTime clampPickerDate(
  DateTime value,
  DateTime firstDate,
  DateTime lastDate,
) {
  final day = dateOnly(value);
  if (day.isBefore(firstDate)) return firstDate;
  if (day.isAfter(lastDate)) return lastDate;
  return day;
}

/// Combines a picked date and time into a local [DateTime].
DateTime combineDateAndTime(DateTime date, TimeOfDay time) =>
    DateTime(date.year, date.month, date.day, time.hour, time.minute);

/// Returns the same instant in UTC with milliseconds truncated to zero.
DateTime toUtc(DateTime localStart) => DateTime(
  localStart.year,
  localStart.month,
  localStart.day,
  localStart.hour,
  localStart.minute,
  localStart.second,
).toUtc();

/// Returns an error message when [start] is not strictly in the future,
/// otherwise `null`.
String? validateFutureStart(DateTime startUtc, {DateTime? now}) {
  final reference = (now ?? DateTime.now()).toUtc();
  if (!startUtc.isAfter(reference))
    return 'Please choose a future date and time.';
  return null;
}

/// Durations offered by the create/reschedule sheets, in minutes.
const List<int> durationOptions = [15, 30, 45, 60, 90, 120, 180];

/// Duration options for a sheet, including [existingDuration] when it is not
/// already offered, so existing meetings above 120 minutes keep a chip.
List<int> durationOptionsIncluding(int? existingDuration) {
  final options = <int>[...durationOptions];
  if (existingDuration != null && !options.contains(existingDuration)) {
    options.add(existingDuration);
    options.sort();
  }
  return options;
}

/// Chip label for a duration, e.g. `1h` or `1h 30m`.
String formatDurationChip(int minutes) {
  if (minutes % 60 == 0) return '${minutes ~/ 60}h';
  return '${minutes ~/ 60}h ${minutes % 60}m';
}

/// Human-readable duration, e.g. `45 min` or `1 hour`.
String formatDuration(int minutes) {
  if (minutes % 60 == 0) {
    final hours = minutes ~/ 60;
    return hours == 1 ? '1 hour' : '$hours hours';
  }
  return '$minutes min';
}

/// Default creation date: tomorrow at midnight local time.
DateTime defaultCreateDate({DateTime? today}) =>
    dateOnly(today ?? DateTime.now()).add(const Duration(days: 1));

/// Default creation time: 18:00.
const TimeOfDay defaultCreateTime = TimeOfDay(hour: 18, minute: 0);

/// Default creation duration: 60 minutes.
const int defaultCreateDuration = 60;

/// Earliest date the meeting pickers allow: today.
DateTime pickerFirstDate({DateTime? today}) =>
    dateOnly(today ?? DateTime.now());

/// Latest date the meeting pickers allow: one year out.
DateTime pickerLastDate({DateTime? today}) =>
    dateOnly(today ?? DateTime.now()).add(const Duration(days: 365));
