import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_member.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/data/models/task_submission_model.dart';
import 'package:t2mna/features/task_management/domain/repositories/task_repository.dart';
import 'package:t2mna/features/task_management/domain/usecases/task_usecases.dart';
import 'package:t2mna/features/task_management/presentation/screens/task_detail_screen.dart';
import 'package:t2mna/features/task_management/presentation/widgets/task_visual_helpers.dart';

class _TaskRepository implements TaskRepository {
  int commentSubscriptions = 0;
  int createAttempts = 0;
  int commentAttempts = 0;
  final statusUpdates = <({String taskId, ProjectTaskStatus status})>[];
  List<ProjectTaskModel> taskItems = const [];
  bool failFirstComment = false;
  final commentRequestIds = <String?>[];
  final commentSave = Completer<void>();

  @override
  Stream<List<TaskCommentModel>> watchComments(
    String projectId,
    String taskId,
  ) {
    commentSubscriptions++;
    return commentSubscriptions == 1
        ? Stream.error(StateError('Comments unavailable'))
        : Stream.value(const []);
  }

  @override
  Stream<List<TaskActivityModel>> watchActivity(
    String projectId,
    String taskId,
  ) => Stream.value(const []);

  @override
  Stream<List<ProjectTaskModel>> watchTasks(String projectId) =>
      Stream.value(taskItems);

  @override
  Future<void> updateStatus({
    required String projectId,
    required String taskId,
    required ProjectTaskStatus status,
    required String actorId,
  }) async {
    statusUpdates.add((taskId: taskId, status: status));
  }

  @override
  Stream<List<TaskSubmissionModel>> watchSubmissions(
    String projectId,
    String taskId,
  ) => Stream.value(const []);

  @override
  Future<void> addComment({
    required String projectId,
    required String taskId,
    required String authorId,
    required String content,
    String? parentCommentId,
    String? requestId,
  }) {
    commentAttempts++;
    commentRequestIds.add(requestId);
    if (failFirstComment && commentAttempts == 1) {
      return Future.error(StateError('Save failed'));
    }
    return commentSave.future;
  }

  @override
  Future<String> createTask(ProjectTaskModel task) async {
    createAttempts++;
    if (createAttempts == 1) throw StateError('Save failed');
    return 'subtask';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('assignee picker only offers active project members', (
    tester,
  ) async {
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => TaskAssigneePickerSheet.show(
                  context,
                  selectedAssigneeId: null,
                  members: const [
                    ProjectMemberProfile(
                      membership: ProjectMemberModel(
                        userId: 'active',
                        role: 'Developer',
                      ),
                      userId: 'active',
                    ),
                    ProjectMemberProfile(
                      membership: ProjectMemberModel(
                        userId: 'removed',
                        role: 'Developer',
                        status: 'removed',
                      ),
                      userId: 'removed',
                    ),
                    ProjectMemberProfile(
                      membership: ProjectMemberModel(
                        userId: 'inactive',
                        role: 'Developer',
                        isActive: false,
                      ),
                      userId: 'inactive',
                    ),
                  ],
                ),
                child: const Text('Open assignee picker'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open assignee picker'));
    await tester.pumpAndSettle();

    expect(find.text('Project member'), findsOneWidget);
    expect(find.text('Unassigned'), findsOneWidget);
    expect(find.text('removed'), findsNothing);
    expect(find.text('inactive'), findsNothing);
  });

  testWidgets('assignment-only co-leader can reassign an active task', (
    tester,
  ) async {
    final repository = _TaskRepository();
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp(
          home: TaskDetailScreen(
            project: ProjectWorkspaceModel.fromMap({
              'id': 'project',
              'projectName': 'Project',
            }),
            task: const ProjectTaskModel(
              id: 'task',
              projectId: 'project',
              title: 'Build feature',
              description: '',
              type: ProjectTaskType.task,
              priority: ProjectTaskPriority.medium,
              status: ProjectTaskStatus.todo,
              reporterId: 'owner',
              assigneeId: 'member',
              createdAt: null,
              updatedAt: null,
            ),
            canManage: false,
            canAssign: true,
            members: const [
              ProjectMemberProfile(
                membership: ProjectMemberModel(
                  userId: 'member',
                  role: 'Developer',
                ),
                userId: 'member',
              ),
            ],
            currentUserId: 'co-leader',
            useCases: TaskUseCases(repository),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Assignee'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Assignee'));
    await tester.pumpAndSettle();
    expect(find.text('Reassign Task'), findsOneWidget);
  });

  testWidgets('subtask creation retains the title after a failed save', (
    tester,
  ) async {
    final repository = _TaskRepository();
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp(
          home: TaskDetailScreen(
            project: ProjectWorkspaceModel.fromMap({
              'id': 'project',
              'projectName': 'Project',
            }),
            task: const ProjectTaskModel(
              id: 'task',
              projectId: 'project',
              title: 'Build feature',
              description: '',
              type: ProjectTaskType.task,
              priority: ProjectTaskPriority.medium,
              status: ProjectTaskStatus.todo,
              reporterId: 'user',
              createdAt: null,
              updatedAt: null,
            ),
            canManage: true,
            currentUserId: 'user',
            useCases: TaskUseCases(repository),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Subtasks'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Add').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Check layout');
    await tester.tap(find.text('Add Subtask').last);
    await tester.pumpAndSettle();
    expect(repository.createAttempts, 1);
    expect(find.text('Check layout'), findsOneWidget);
    expect(
      find.text('Could not save the subtask. Please try again.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Add Subtask').last);
    await tester.pumpAndSettle();
    expect(repository.createAttempts, 2);
    expect(find.text('Add Subtask'), findsNothing);
  });

  testWidgets('unassigned project member cannot change a subtask status', (
    tester,
  ) async {
    final repository = _TaskRepository()
      ..taskItems = [
        _task('task', assigneeId: 'owner'),
        _task('subtask', parentTaskId: 'task'),
      ];
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp(
          home: TaskDetailScreen(
            project: ProjectWorkspaceModel.fromMap({
              'id': 'project',
              'projectName': 'Project',
            }),
            task: _task('task', assigneeId: 'owner'),
            canManage: false,
            currentUserId: 'other-member',
            useCases: TaskUseCases(repository),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('subtask_status_subtask')),
      400,
      scrollable: find.byType(Scrollable).first,
    );

    final statusControl = find.byKey(const ValueKey('subtask_status_subtask'));
    expect(tester.widget<InkWell>(statusControl).onTap, isNull);
    expect(repository.statusUpdates, isEmpty);
  });

  testWidgets('subtask assignee can mark progress but not complete work', (
    tester,
  ) async {
    final repository = _TaskRepository()
      ..taskItems = [
        _task('task', assigneeId: 'owner'),
        _task('subtask', assigneeId: 'worker', parentTaskId: 'task'),
      ];
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp(
          home: TaskDetailScreen(
            project: ProjectWorkspaceModel.fromMap({
              'id': 'project',
              'projectName': 'Project',
            }),
            task: _task('task', assigneeId: 'owner'),
            canManage: false,
            currentUserId: 'worker',
            useCases: TaskUseCases(repository),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('subtask_status_subtask')),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    final statusControl = find.byKey(const ValueKey('subtask_status_subtask'));
    await tester.ensureVisible(statusControl);
    await tester.pumpAndSettle();
    await tester.tap(statusControl);
    await tester.pumpAndSettle();
    expect(repository.statusUpdates, [
      (taskId: 'subtask', status: ProjectTaskStatus.inProgress),
    ]);
  });

  testWidgets(
    'task detail retries failed streams and preserves edited comment drafts',
    (tester) async {
      final repository = _TaskRepository();
      final task = ProjectTaskModel(
        id: 'task',
        projectId: 'project',
        title: 'Build feature',
        description: '',
        type: ProjectTaskType.task,
        priority: ProjectTaskPriority.medium,
        status: ProjectTaskStatus.todo,
        reporterId: 'user',
        createdAt: null,
        updatedAt: null,
      );
      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(375, 812),
          builder: (_, _) => MaterialApp(
            home: TaskDetailScreen(
              project: ProjectWorkspaceModel.fromMap({
                'id': 'project',
                'projectName': 'Project',
              }),
              task: task,
              canManage: false,
              currentUserId: 'user',
              useCases: TaskUseCases(repository),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Some task information could not be refreshed.'),
        findsOneWidget,
      );
      expect(find.text('Task Evidence & Review'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(repository.commentSubscriptions, 2);
      expect(
        find.text('Some task information could not be refreshed.'),
        findsNothing,
      );

      await tester.enterText(find.byType(TextField), 'First draft');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pump();
      await tester.enterText(find.byType(TextField), 'New draft');
      repository.commentSave.complete();
      await tester.pumpAndSettle();
      expect(find.text('New draft'), findsOneWidget);
    },
  );

  testWidgets('comment retry reuses its request id after a failed save', (
    tester,
  ) async {
    final repository = _TaskRepository()..failFirstComment = true;
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp(
          home: TaskDetailScreen(
            project: ProjectWorkspaceModel.fromMap({
              'id': 'project',
              'projectName': 'Project',
            }),
            task: const ProjectTaskModel(
              id: 'task',
              projectId: 'project',
              title: 'Build feature',
              description: '',
              type: ProjectTaskType.task,
              priority: ProjectTaskPriority.medium,
              status: ProjectTaskStatus.todo,
              reporterId: 'user',
              createdAt: null,
              updatedAt: null,
            ),
            canManage: true,
            currentUserId: 'user',
            useCases: TaskUseCases(repository),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Retry this comment');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(repository.commentAttempts, 1);
    expect(find.text('Retry this comment'), findsOneWidget);

    repository.commentSave.complete();
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(repository.commentAttempts, 2);
    expect(repository.commentRequestIds.first, isNotEmpty);
    expect(repository.commentRequestIds[1], repository.commentRequestIds.first);
    expect(find.text('Retry this comment'), findsNothing);
  });
}

ProjectTaskModel _task(String id, {String? assigneeId, String? parentTaskId}) =>
    ProjectTaskModel(
      id: id,
      projectId: 'project',
      title: id,
      description: '',
      type: parentTaskId == null
          ? ProjectTaskType.task
          : ProjectTaskType.subtask,
      priority: ProjectTaskPriority.medium,
      status: ProjectTaskStatus.todo,
      reporterId: 'owner',
      assigneeId: assigneeId,
      createdAt: null,
      updatedAt: null,
      parentTaskId: parentTaskId,
    );
