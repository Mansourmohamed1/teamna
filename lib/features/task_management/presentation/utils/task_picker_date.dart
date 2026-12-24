/// Returns a local calendar date inside the range accepted by the picker.
DateTime taskPickerInitialDate(
  DateTime value, {
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);
  final day = dateOnly(value);
  final first = dateOnly(firstDate);
  final last = dateOnly(lastDate);
  if (day.isBefore(first)) return first;
  if (day.isAfter(last)) return last;
  return day;
}
