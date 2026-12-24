import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/shared/widgets/teamna_image_viewer.dart';

void main() {
  testWidgets('invalid image URLs do not open a viewer', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  TeamnaImageViewer.open(context, ['file:///private', '']),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(TeamnaImageViewer), findsNothing);
  });

  testWidgets('gallery changes page and can be dismissed', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: TeamnaImageViewer(
          urls: ['https://example.com/one.png', 'https://example.com/two.png'],
        ),
      ),
    );
    await tester.pump();
    expect(find.text('1 / 2'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-500, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
  });
}
