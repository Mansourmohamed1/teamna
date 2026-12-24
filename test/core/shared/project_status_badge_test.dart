import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/shared/widgets/project_shared_components.dart';

void main() {
  Widget harness(String status, {bool isAccepting = true}) {
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      builder: (_, _) => MaterialApp(
        home: Scaffold(
          body: ProjectStatusBadge.status(status, isAccepting: isAccepting),
        ),
      ),
    );
  }

  testWidgets('active projects show recruiting status when accepting', (
    tester,
  ) async {
    await tester.pumpWidget(harness('active'));

    expect(find.text('Active · Recruiting'), findsOneWidget);
  });

  testWidgets('active projects show closed status when not accepting', (
    tester,
  ) async {
    await tester.pumpWidget(harness('active', isAccepting: false));

    expect(find.text('Closed'), findsOneWidget);
    expect(find.text('Active · Recruiting'), findsNothing);
  });
}
