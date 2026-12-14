import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/utils/app_toast.dart';

void main() {
  for (final type in [
    ToastificationType.success,
    ToastificationType.error,
    ToastificationType.warning,
    ToastificationType.info,
  ]) {
    testWidgets('AppToast renders the ${type.name} notification', (
      tester,
    ) async {
      late BuildContext toastContext;
      const title = 'Toast title';
      const description = 'Toast description';

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              toastContext = context;
              return const Scaffold(body: SizedBox.shrink());
            },
          ),
        ),
      );

      AppToast.showToast(
        context: toastContext,
        title: title,
        description: description,
        type: type,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text(title, skipOffstage: false), findsOneWidget);
      expect(find.text(description, skipOffstage: false), findsOneWidget);

      toastification.dismissAll(delayForAnimation: false);
      await tester.pump(const Duration(milliseconds: 500));
    });
  }
}
