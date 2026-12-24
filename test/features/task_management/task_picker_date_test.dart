import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/task_management/presentation/utils/task_picker_date.dart';

void main() {
  final first = DateTime(2025, 1, 1);
  final last = DateTime(2030, 1, 1);

  DateTime pick(DateTime value) =>
      taskPickerInitialDate(value, firstDate: first, lastDate: last);

  test('clamps legacy dates outside the selectable range', () {
    expect(pick(DateTime(2019, 12, 31)), first);
    expect(pick(DateTime(2031, 1, 1)), last);
  });

  test('keeps the local calendar day for dates inside the range', () {
    expect(pick(DateTime(2027, 5, 8, 16, 30)), DateTime(2027, 5, 8));
    expect(pick(first), first);
    expect(pick(last), last);
  });
}
