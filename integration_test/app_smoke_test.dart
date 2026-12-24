import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:t2mna/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('launches into the splash or login flow', (tester) async {
    await app.main();
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));

    expect(
      find.byType(MaterialApp),
      findsWidgets,
      reason: 'The app should render its splash/login flow.',
    );
  });
}
