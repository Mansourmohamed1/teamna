import 'package:flutter/material.dart';

/// Selects a local wall-clock time and returns the corresponding UTC instant.
Future<DateTime?> pickLocalDateTime(
  BuildContext context, {
  DateTime? initial,
}) async {
  final local = (initial ?? DateTime.now()).toLocal();
  final first = DateTime(1900);
  final last = DateTime(2100);
  // Legacy records may contain dates outside the picker range. Flutter's
  // date picker asserts if its initial date is outside that range.
  final initialDate = DateUtils.dateOnly(local).isBefore(first)
      ? first
      : DateUtils.dateOnly(local).isAfter(last)
      ? last
      : local;
  final date = await showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: first,
    lastDate: last,
  );
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(local),
  );
  if (time == null || !context.mounted) return null;
  return DateTime(
    date.year,
    date.month,
    date.day,
    time.hour,
    time.minute,
  ).toUtc();
}
