import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:t2mna/core/services/upload/cloudinary_upload_service.dart';
import 'package:t2mna/core/services/upload/media_upload_service.dart';
import 'package:t2mna/core/shared/models/project_attachment_model.dart';

class AttachmentUploadResult {
  const AttachmentUploadResult({
    required this.uploaded,
    required this.failedFileNames,
  });

  final List<ProjectAttachmentModel> uploaded;
  final List<String> failedFileNames;

  bool get hasFailures => failedFileNames.isNotEmpty;
}

class ProjectAttachmentsDataSource {
  ProjectAttachmentsDataSource({
    required MediaUploadService uploadService,
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _uploadService = uploadService,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  final MediaUploadService _uploadService;
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> _attachmentsRef(String projectId) =>
      _firestore
          .collection('projects')
          .doc(projectId)
          .collection('attachments');

  Stream<List<ProjectAttachmentModel>> watchAttachments(String projectId) {
    return _attachmentsRef(projectId)
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map(
                (doc) =>
                    ProjectAttachmentModel.fromFirestore(doc.id, doc.data()),
              )
              .toList(),
        );
  }

  Future<AttachmentUploadResult> uploadAttachments({
    required String projectId,
    required List<PendingAttachmentFile> files,
    void Function(double progress)? onProgress,
  }) async {
    if (files.isEmpty) {
      return const AttachmentUploadResult(uploaded: [], failedFileNames: []);
    }

    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw Exception('User must be signed in to upload attachments.');
    }

    final uploadedModels = <ProjectAttachmentModel>[];
    final failedNames = <String>[];

    for (var i = 0; i < files.length; i++) {
      final pending = files[i];
      final docRef = _attachmentsRef(projectId).doc();
      final ext = pending.fileExtension.trim().toLowerCase();
      final fileType =
          CloudinaryUploadService.allowedImageExtensions.contains(ext)
          ? UploadFileType.image
          : UploadFileType.document;

      try {
        final downloadUrl = await _uploadService.uploadFile(
          file: pending.file,
          fileType: fileType,
          folder: 'projects/$projectId/attachments',
          onProgress: (fileProgress) {
            if (onProgress != null) {
              final overall = (i + fileProgress) / files.length;
              onProgress(overall.clamp(0.0, 1.0));
            }
          },
        );

        uploadedModels.add(
          ProjectAttachmentModel(
            id: docRef.id,
            fileName: pending.fileName,
            storagePath: '',
            downloadUrl: downloadUrl,
            fileExtension: ext,
            mimeType: _inferMimeType(ext),
            fileSizeBytes: pending.fileSizeBytes,
            uploadedByUserId: uid,
          ),
        );
      } catch (e) {
        debugPrint('Attachment upload failed for ${pending.fileName}: $e');
        failedNames.add(pending.fileName);
      }
    }

    if (uploadedModels.isNotEmpty) {
      final batch = _firestore.batch();
      for (final model in uploadedModels) {
        batch.set(
          _attachmentsRef(projectId).doc(model.id),
          model.toFirestore(),
        );
      }
      batch.update(_firestore.collection('projects').doc(projectId), {
        'attachmentCount': FieldValue.increment(uploadedModels.length),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    }

    return AttachmentUploadResult(
      uploaded: uploadedModels,
      failedFileNames: failedNames,
    );
  }

  Future<void> deleteAttachment({
    required String projectId,
    required ProjectAttachmentModel attachment,
  }) async {
    if (attachment.downloadUrl.isNotEmpty) {
      await _uploadService.deleteByUrl(attachment.downloadUrl);
    }

    final batch = _firestore.batch();
    batch.delete(_attachmentsRef(projectId).doc(attachment.id));
    batch.update(_firestore.collection('projects').doc(projectId), {
      'attachmentCount': FieldValue.increment(-1),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  static String _inferMimeType(String extension) {
    switch (extension.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'png':
        return 'image/png';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'webp':
        return 'image/webp';
      default:
        return 'application/octet-stream';
    }
  }
}
