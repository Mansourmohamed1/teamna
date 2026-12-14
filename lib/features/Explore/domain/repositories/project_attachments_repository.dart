import 'package:t2mna/core/shared/models/project_attachment_model.dart';
import 'package:t2mna/features/Explore/data/datasources/project_attachments_datasource.dart';

abstract class ProjectAttachmentsRepository {
  Stream<List<ProjectAttachmentModel>> watchAttachments(String projectId);

  Future<AttachmentUploadResult> uploadAttachments({
    required String projectId,
    required List<PendingAttachmentFile> files,
    void Function(double progress)? onProgress,
  });

  Future<void> deleteAttachment({
    required String projectId,
    required ProjectAttachmentModel attachment,
  });
}

class ProjectAttachmentsRepositoryImpl implements ProjectAttachmentsRepository {
  ProjectAttachmentsRepositoryImpl(this._dataSource);

  final ProjectAttachmentsDataSource _dataSource;

  @override
  Stream<List<ProjectAttachmentModel>> watchAttachments(String projectId) =>
      _dataSource.watchAttachments(projectId);

  @override
  Future<AttachmentUploadResult> uploadAttachments({
    required String projectId,
    required List<PendingAttachmentFile> files,
    void Function(double progress)? onProgress,
  }) =>
      _dataSource.uploadAttachments(
        projectId: projectId,
        files: files,
        onProgress: onProgress,
      );

  @override
  Future<void> deleteAttachment({
    required String projectId,
    required ProjectAttachmentModel attachment,
  }) =>
      _dataSource.deleteAttachment(
        projectId: projectId,
        attachment: attachment,
      );
}
