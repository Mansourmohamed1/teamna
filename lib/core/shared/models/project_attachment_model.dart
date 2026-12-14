import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class PendingAttachmentFile extends Equatable {
  const PendingAttachmentFile({
    required this.file,
    required this.fileName,
    required this.fileExtension,
    required this.fileSizeBytes,
  });

  final File file;
  final String fileName;
  final String fileExtension;
  final int fileSizeBytes;

  String get formattedSize => ProjectAttachmentModel.formatBytes(fileSizeBytes);

  @override
  List<Object?> get props => [file.path, fileName, fileExtension, fileSizeBytes];
}

class ProjectAttachmentModel extends Equatable {
  const ProjectAttachmentModel({
    required this.id,
    required this.fileName,
    required this.storagePath,
    required this.downloadUrl,
    required this.fileExtension,
    required this.mimeType,
    required this.fileSizeBytes,
    required this.uploadedByUserId,
    this.uploadedAt,
  });

  final String id;
  final String fileName;
  final String storagePath;
  final String downloadUrl;
  final String fileExtension;
  final String mimeType;
  final int fileSizeBytes;
  final String uploadedByUserId;
  final DateTime? uploadedAt;

  String get formattedSize => formatBytes(fileSizeBytes);

  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const units = ['B', 'KB', 'MB', 'GB'];
    var size = bytes.toDouble();
    var unitIndex = 0;
    while (size >= 1024 && unitIndex < units.length - 1) {
      size /= 1024;
      unitIndex++;
    }
    final formatted =
        unitIndex == 0 ? size.toStringAsFixed(0) : size.toStringAsFixed(1);
    return '$formatted ${units[unitIndex]}';
  }

  factory ProjectAttachmentModel.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    DateTime? uploadedAt;
    final rawTs = data['uploadedAt'];
    if (rawTs is Timestamp) {
      uploadedAt = rawTs.toDate();
    } else if (rawTs is DateTime) {
      uploadedAt = rawTs;
    }

    return ProjectAttachmentModel(
      id: id,
      fileName: (data['fileName'] ?? 'Untitled').toString(),
      storagePath: (data['storagePath'] ?? '').toString(),
      downloadUrl: (data['downloadUrl'] ?? '').toString(),
      fileExtension: (data['fileExtension'] ?? '').toString(),
      mimeType: (data['mimeType'] ?? 'application/octet-stream').toString(),
      fileSizeBytes: (data['fileSizeBytes'] as num?)?.toInt() ?? 0,
      uploadedByUserId: (data['uploadedByUserId'] ?? '').toString(),
      uploadedAt: uploadedAt,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'fileName': fileName,
      'storagePath': storagePath,
      'downloadUrl': downloadUrl,
      'fileExtension': fileExtension,
      'mimeType': mimeType,
      'fileSizeBytes': fileSizeBytes,
      'uploadedByUserId': uploadedByUserId,
      'uploadedAt': FieldValue.serverTimestamp(),
    };
  }

  @override
  List<Object?> get props => [
        id,
        fileName,
        storagePath,
        downloadUrl,
        fileExtension,
        mimeType,
        fileSizeBytes,
        uploadedByUserId,
        uploadedAt,
      ];
}
