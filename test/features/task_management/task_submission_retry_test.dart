import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/data/models/task_submission_model.dart';
import 'package:t2mna/features/task_management/domain/repositories/task_repository.dart';
import 'package:t2mna/features/task_management/domain/usecases/task_usecases.dart';
import 'package:t2mna/features/task_management/presentation/widgets/task_submission_section.dart';

class _RetrySubmissionRepository implements TaskRepository {
  final submissionIds = <String>[];
  var attempts = 0;

  @override
  Stream<List<TaskSubmissionModel>> watchSubmissions(
    String projectId,
    String taskId,
  ) => Stream.value(const []);

  @override
  Future<void> submitTaskForReview({
    required String projectId,
    required String taskId,
    required String userId,
    required String submissionId,
    required String notes,
    required List<TaskAttachmentModel> attachments,
  }) async {
    attempts++;
    submissionIds.add(submissionId);
    if (attempts == 1) throw StateError('Response was lost after commit.');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('evidence retry reuses the same submission identity and draft', (
    tester,
  ) async {
    final repository = _RetrySubmissionRepository();
    final task = ProjectTaskModel(
      id: 'task_1',
      projectId: 'project_1',
      title: 'Implement feature',
      description: '',
      type: ProjectTaskType.task,
      priority: ProjectTaskPriority.medium,
      status: ProjectTaskStatus.todo,
      reporterId: 'leader',
      assigneeId: 'member',
      createdAt: null,
      updatedAt: null,
    );

    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp(
          home: Scaffold(
            body: TaskSubmissionSection(
              projectId: 'project_1',
              task: task,
              submissions: const [],
              currentUserId: 'member',
              canManage: false,
              useCases: TaskUseCases(repository),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Submit for Review'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'Finished the requested work.',
    );
    await tester.tap(find.text('Submit for Review').last);
    await tester.pumpAndSettle();

    expect(repository.attempts, 1);
    expect(find.text('Finished the requested work.'), findsOneWidget);
    expect(
      find.textContaining('Response was lost after commit.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Submit for Review').last);
    await tester.pumpAndSettle();

    expect(repository.attempts, 2);
    expect(repository.submissionIds, hasLength(2));
    expect(repository.submissionIds.last, repository.submissionIds.first);
    expect(find.text('Submit Task for Review'), findsNothing);
  });
}
