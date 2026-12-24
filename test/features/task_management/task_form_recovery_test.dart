import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/task_management/presentation/widgets/task_form_sheet.dart';

void main() {
  testWidgets('a non-throwing task failure keeps the draft and allows retry', (
    tester,
  ) async {
    var attempts = 0;
    final taskIds = <String>[];
    const failure = 'Task is not allowed in the current project state.';
    final project = ProjectWorkspaceModel.fromMap({
      'id': 'project',
      'projectName': 'Project',
    });
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => TaskFormSheet.showCreate(
                  context,
                  project: project,
                  userId: 'user',
                  members: const [],
                  failureMessage: () => failure,
                  onSubmit: (task) async {
                    attempts++;
                    taskIds.add(task.id);
                    return attempts > 1;
                  },
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Preserve my task');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create Task').last);
    await tester.pumpAndSettle();

    expect(attempts, 1);
    expect(find.text(failure), findsOneWidget);
    expect(find.text('Preserve my task'), findsOneWidget);

    await tester.tap(find.text('Create Task').last);
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(taskIds[1], taskIds.first);
    expect(find.text('Create Task'), findsNothing);
  });

  testWidgets('failed task saves retain the form and allow retry', (
    tester,
  ) async {
    var attempts = 0;
    final taskIds = <String>[];
    final project = ProjectWorkspaceModel.fromMap({
      'id': 'project',
      'projectName': 'Project',
    });
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => TaskFormSheet.showCreate(
                  context,
                  project: project,
                  userId: 'user',
                  members: const [],
                  onSubmit: (task) async {
                    attempts++;
                    taskIds.add(task.id);
                    if (attempts == 1) throw StateError('Save failed');
                    return true;
                  },
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Keep this draft');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create Task').last);
    await tester.pumpAndSettle();
    expect(attempts, 1);
    expect(taskIds.single, isNotEmpty);
    expect(find.text('Keep this draft'), findsOneWidget);
    expect(
      find.text('Could not save the task. Please try again.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Create Task').last);
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(taskIds[1], taskIds.first);
    expect(find.text('Create Task'), findsNothing);
  });
}
