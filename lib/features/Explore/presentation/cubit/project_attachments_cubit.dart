import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/shared/models/project_attachment_model.dart';
import 'package:t2mna/features/Explore/domain/repositories/project_attachments_repository.dart';

sealed class ProjectAttachmentsState extends Equatable {
  const ProjectAttachmentsState();

  @override
  List<Object?> get props => [];
}

final class ProjectAttachmentsInitial extends ProjectAttachmentsState {
  const ProjectAttachmentsInitial();
}

final class ProjectAttachmentsLoading extends ProjectAttachmentsState {
  const ProjectAttachmentsLoading();
}

final class ProjectAttachmentsLoaded extends ProjectAttachmentsState {
  const ProjectAttachmentsLoaded({
    required this.attachments,
    this.isUploading = false,
    this.uploadProgress = 0.0,
    this.actionError,
  });

  final List<ProjectAttachmentModel> attachments;
  final bool isUploading;
  final double uploadProgress;
  final String? actionError;

  ProjectAttachmentsLoaded copyWith({
    List<ProjectAttachmentModel>? attachments,
    bool? isUploading,
    double? uploadProgress,
    String? actionError,
  }) {
    return ProjectAttachmentsLoaded(
      attachments: attachments ?? this.attachments,
      isUploading: isUploading ?? this.isUploading,
      uploadProgress: uploadProgress ?? this.uploadProgress,
      actionError: actionError,
    );
  }

  @override
  List<Object?> get props => [
    attachments,
    isUploading,
    uploadProgress,
    actionError,
  ];
}

final class ProjectAttachmentsError extends ProjectAttachmentsState {
  const ProjectAttachmentsError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class ProjectAttachmentsCubit extends Cubit<ProjectAttachmentsState> {
  ProjectAttachmentsCubit(this._repository)
    : super(const ProjectAttachmentsInitial());

  final ProjectAttachmentsRepository _repository;
  StreamSubscription<List<ProjectAttachmentModel>>? _subscription;

  Future<void> watchAttachments(String projectId) async {
    await _subscription?.cancel();
    if (isClosed) return;
    emit(const ProjectAttachmentsLoading());

    _subscription = _repository
        .watchAttachments(projectId)
        .listen(
          (items) {
            if (isClosed) return;
            final current = state;
            if (current is ProjectAttachmentsLoaded) {
              emit(current.copyWith(attachments: items, actionError: null));
            } else {
              emit(ProjectAttachmentsLoaded(attachments: items));
            }
          },
          onError: (e) {
            if (isClosed) return;
            emit(ProjectAttachmentsError(e.toString()));
          },
        );
  }

  Future<void> uploadFiles({
    required String projectId,
    required List<PendingAttachmentFile> files,
  }) async {
    if (files.isEmpty) return;
    final current = state;
    if (current is ProjectAttachmentsLoaded) {
      emit(
        current.copyWith(
          isUploading: true,
          uploadProgress: 0.0,
          actionError: null,
        ),
      );
    }

    try {
      final result = await _repository.uploadAttachments(
        projectId: projectId,
        files: files,
        onProgress: (p) {
          if (isClosed) return;
          final s = state;
          if (s is ProjectAttachmentsLoaded) {
            emit(s.copyWith(uploadProgress: p, isUploading: true));
          }
        },
      );

      if (isClosed) return;
      final s = state;
      if (s is ProjectAttachmentsLoaded) {
        emit(
          s.copyWith(
            isUploading: false,
            uploadProgress: 1.0,
            actionError: result.hasFailures
                ? 'Failed to upload: ${result.failedFileNames.join(', ')}'
                : null,
          ),
        );
      }
    } catch (e) {
      if (isClosed) return;
      final s = state;
      if (s is ProjectAttachmentsLoaded) {
        emit(s.copyWith(isUploading: false, actionError: 'Upload failed: $e'));
      }
    }
  }

  Future<void> deleteAttachment({
    required String projectId,
    required ProjectAttachmentModel attachment,
  }) async {
    try {
      await _repository.deleteAttachment(
        projectId: projectId,
        attachment: attachment,
      );
    } catch (e) {
      if (isClosed) return;
      final s = state;
      if (s is ProjectAttachmentsLoaded) {
        emit(s.copyWith(actionError: 'Failed to delete resource: $e'));
      }
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await super.close();
  }
}
