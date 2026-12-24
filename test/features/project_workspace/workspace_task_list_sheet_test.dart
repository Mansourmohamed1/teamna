import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_task_model.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/overview/workspace_task_detail_sheet.dart';

void main() {
  testWidgets('task selection is returned after the list sheet closes', (
    tester,
  ) async {
    final task = WorkspaceTaskModel(
      id: 'task-1',
      projectId: 'project-1',
      title: 'Review design brief',
      status: WorkspaceTaskStatus.inProgress,
      assigneeId: 'member-1',
    );
    Future<WorkspaceTaskListAction?>? selection;

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (context, _) => MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    selection = WorkspaceTaskListSheet.show(
                      context,
                      title: 'Due Soon',
                      subtitle: 'Scheduled soon',
                      tasks: [task],
                      accentColor: Colors.orange,
                      memberNames: const {'member-1': 'Nour'},
                    );
                  },
                  child: const Text('Open task list'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open task list'));
    await tester.pumpAndSettle();
    expect(find.text('Review design brief'), findsOneWidget);

    await tester.tap(find.text('Review design brief'));
    await tester.pumpAndSettle();

    expect(selection, isNotNull);
    expect((await selection)?.task, task);
    expect(find.text('Due Soon'), findsNothing);
  });
}
