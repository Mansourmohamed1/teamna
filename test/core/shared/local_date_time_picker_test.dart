import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/shared/widgets/local_date_time_picker.dart';

void main() {
  testWidgets('legacy dates outside the picker range can be cancelled', (
    tester,
  ) async {
    DateTime? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await pickLocalDateTime(
                  context,
                  initial: DateTime(1800),
                );
              },
              child: const Text('Pick'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Pick'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(tester.takeException(), isNull);
  });
}
