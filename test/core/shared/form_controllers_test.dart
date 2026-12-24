import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/shared/widgets/form_controllers.dart';

void main() {
  testWidgets('controllers survive dialog dismissal and are then disposed', (
    tester,
  ) async {
    late TextEditingController controller;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => FormControllers(
                    initialValues: const ['Initial'],
                    builder: (context, controllers) {
                      controller = controllers.single;
                      return AlertDialog(
                        content: TextField(controller: controller),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Cancel'),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                child: const Text('Open'),
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Draft');
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    expect(controller.text, 'Draft');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(() => controller.addListener(() {}), throwsFlutterError);
  });
}
