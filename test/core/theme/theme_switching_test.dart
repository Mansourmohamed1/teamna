import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/theme/app_theme.dart';

void main() {
  test('cached themes distinguish brightness and language', () {
    final light = AppTheme.forBrightness(Brightness.light, 'en');
    final dark = AppTheme.forBrightness(Brightness.dark, 'en');
    final arabic = AppTheme.forBrightness(Brightness.light, 'ar');
    expect(
      identical(light, AppTheme.forBrightness(Brightness.light, 'en')),
      isTrue,
    );
    expect(dark.brightness, Brightness.dark);
    expect(light.brightness, Brightness.light);
    expect(arabic.textTheme.bodyMedium?.fontFamily, 'Cairo');
    expect(light.textTheme.bodyMedium?.fontFamily, 'Poppins');
    expect(identical(light, arabic), isFalse);
  });

  testWidgets('theme changes propagate to mounted content', (tester) async {
    final brightness = ValueNotifier(Brightness.light);
    await tester.pumpWidget(
      ValueListenableBuilder<Brightness>(
        valueListenable: brightness,
        builder: (_, value, _) => MaterialApp(
          theme: AppTheme.forBrightness(value, 'en'),
          home: Builder(
            builder: (context) => Text(Theme.of(context).brightness.name),
          ),
        ),
      ),
    );
    expect(find.text('light'), findsOneWidget);
    brightness.value = Brightness.dark;
    await tester.pumpAndSettle();
    expect(find.text('dark'), findsOneWidget);
    brightness.value = Brightness.light;
    await tester.pumpAndSettle();
    expect(find.text('light'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    brightness.dispose();
  });
}
