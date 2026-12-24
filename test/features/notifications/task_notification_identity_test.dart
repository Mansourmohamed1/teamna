import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/features/notifications/data/services/notification_outbox_service.dart';
import 'package:t2mna/features/task_management/data/datasources/task_remote_datasource.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';
import 'package:t2mna/features/task_management/data/repositories/task_repository_impl.dart';

class _TaskDataSource implements TaskRemoteDataSource {
  String? operationId;

  @override
  Future<String?> updateStatus({
    required String projectId,
    required String taskId,
    required ProjectTaskStatus status,
    required String actorId,
  }) async => operationId;

  @override
  Future<String?> updateAssignee({
    required String projectId,
    required String taskId,
    required String actorId,
    required String? assigneeId,
  }) async => operationId;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingOutbox extends NotificationOutboxService {
  final events = <String>[];

  @override
  Future<void> enqueueAndFlush({
    required String eventId,
    required String endpoint,
    required Map<String, dynamic> payload,
  }) async {
    events.add(eventId);
  }
}

void main() {
  test(
    'task changes reuse operation identity and separate later changes',
    () async {
      final remote = _TaskDataSource();
      final outbox = _RecordingOutbox();
      getIt.registerSingleton<NotificationOutboxService>(outbox);
      addTearDown(() => getIt.unregister<NotificationOutboxService>());
      final repository = TaskRepositoryImpl(remoteDataSource: remote);

      Future<void> changeStatus() => repository.updateStatus(
        projectId: 'p',
        taskId: 't',
        status: ProjectTaskStatus.inProgress,
        actorId: 'u',
      );

      await changeStatus();
      expect(outbox.events, isEmpty);
      remote.operationId = 'activity-1';
      await changeStatus();
      await changeStatus();
      remote.operationId = 'activity-2';
      await changeStatus();
      await repository.updateAssignee(
        projectId: 'p',
        taskId: 't',
        actorId: 'u',
        assigneeId: 'v',
      );
      expect(outbox.events, [
        'task_status_p_t_activity-1',
        'task_status_p_t_activity-1',
        'task_status_p_t_activity-2',
        'task_assignee_p_t_activity-2',
      ]);
    },
  );
}
