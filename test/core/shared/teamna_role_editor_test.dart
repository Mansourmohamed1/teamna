import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/shared/widgets/teamna_role_editor.dart';

void main() {
  testWidgets('role editor retains input after failure and permits retry', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => TeamnaRoleEditor(
                  existingTitles: const ['Designer'],
                  minimumSeats: 2,
                  seats: 2,
                  onSave: (title, description, seats, skills) async {
                    expect(title, 'Flutter developer');
                    expect(seats, 2);
                    return ++calls == 1 ? 'Save failed' : null;
                  },
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Designer');
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('A role with this title already exists.'), findsOneWidget);
    expect(calls, 0);
    await tester.enterText(find.byType(TextField).first, 'Flutter developer');
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Save failed'), findsOneWidget);
    expect(find.text('Flutter developer'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.byType(TeamnaRoleEditor), findsNothing);
  });
}
