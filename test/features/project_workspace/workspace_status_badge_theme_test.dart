import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_badges.dart';

void main() {
  testWidgets('status badges use a subdued surface in dark mode', (
    tester,
  ) async {
    const badge = WorkspaceStatusBadge(
      label: 'Scheduled',
      color: AppColors.orangeColor,
      backgroundColor: Color(0xFFFFF1E4),
    );
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (context, child) => MaterialApp(
          theme: ThemeData.dark(),
          home: const Scaffold(body: Center(child: badge)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final container = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(WorkspaceStatusBadge),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.color!.a, closeTo(0.16, 0.01));
    expect(find.text('Scheduled'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
