import 'dart:io';

enum UploadFileType {
  image,
  document,
}

/// Shared abstraction for uploading media and documents to remote storage.
abstract class MediaUploadService {
  Future<String> uploadFile({
    required File file,
    required UploadFileType fileType,
    String? folder,
    void Function(double progress)? onProgress,
  });

  /// Best-effort deletion of a previously uploaded file by its URL.
  /// Implementations should not throw if deletion is unsupported or the
  /// remote object no longer exists.
  Future<void> deleteByUrl(String url);
}
