import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

class AttachmentOpenResult {
  const AttachmentOpenResult({
    required this.success,
    this.errorMessage,
  });

  final bool success;
  final String? errorMessage;
}

class AttachmentDownloadService {
  AttachmentDownloadService({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  static const Duration _downloadTimeout = Duration(seconds: 60);

  Future<AttachmentOpenResult> downloadAndOpen({
    required String id,
    required String url,
    required String fileName,
    String? fileExtension,
  }) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null ||
        !uri.hasScheme ||
        (!uri.isScheme('https') && !uri.isScheme('http'))) {
      return AttachmentOpenResult(
        success: false,
        errorMessage: 'Invalid URL for "$fileName".',
      );
    }

    try {
      final tempDir = await getTemporaryDirectory();
      final cacheDir = Directory('${tempDir.path}/t2mna_attachments');
      if (!await cacheDir.exists()) {
        await cacheDir.create(recursive: true);
      }

      final safeName = _sanitizeFileName(fileName, fileExtension);
      final targetFile = File('${cacheDir.path}/${id}_$safeName');

      if (!await targetFile.exists() || await targetFile.length() == 0) {
        final response = await _client.get(uri).timeout(_downloadTimeout);
        if (response.statusCode == 401 || response.statusCode == 403) {
          return AttachmentOpenResult(
            success: false,
            errorMessage:
                'Access denied (HTTP ${response.statusCode}) for "$fileName". Check Cloudinary PDF/raw delivery settings.',
          );
        }
        if (response.statusCode == 404) {
          return AttachmentOpenResult(
            success: false,
            errorMessage: 'File "$fileName" was not found (HTTP 404).',
          );
        }
        if (response.statusCode < 200 || response.statusCode >= 300) {
          return AttachmentOpenResult(
            success: false,
            errorMessage:
                'Failed to download "$fileName" (HTTP ${response.statusCode}).',
          );
        }
        if (response.bodyBytes.isEmpty) {
          return AttachmentOpenResult(
            success: false,
            errorMessage: 'Downloaded file "$fileName" is empty.',
          );
        }

        final partFile = File('${targetFile.path}.part');
        await partFile.writeAsBytes(response.bodyBytes, flush: true);
        if (await targetFile.exists()) {
          await targetFile.delete();
        }
        await partFile.rename(targetFile.path);
      }

      final ext = _resolveExtension(safeName, fileExtension);
      final mimeType = mimeTypeForExtension(ext);
      final openResult = await OpenFilex.open(
        targetFile.path,
        type: mimeType,
      );

      if (openResult.type == ResultType.done) {
        return const AttachmentOpenResult(success: true);
      }
      if (openResult.type == ResultType.noAppToOpen) {
        return AttachmentOpenResult(
          success: false,
          errorMessage: 'No compatible app installed to open "$fileName".',
        );
      }
      return AttachmentOpenResult(
        success: false,
        errorMessage: openResult.message.isNotEmpty
            ? openResult.message
            : 'Could not open "$fileName".',
      );
    } catch (e) {
      return AttachmentOpenResult(
        success: false,
        errorMessage: 'Could not download "$fileName". Check your connection.',
      );
    }
  }

  static String _sanitizeFileName(String fileName, String? ext) {
    final trimmed = fileName.trim();
    final safe = (trimmed.isEmpty ? 'attachment' : trimmed)
        .replaceAll(RegExp(r'[\\/:*?"<>|]+'), '_');
    if (ext != null &&
        ext.trim().isNotEmpty &&
        !safe.toLowerCase().endsWith('.${ext.trim().toLowerCase()}')) {
      return '$safe.${ext.trim().toLowerCase()}';
    }
    return safe;
  }

  static String _resolveExtension(String fileName, String? fallbackExt) {
    final dot = fileName.lastIndexOf('.');
    if (dot >= 0 && dot < fileName.length - 1) {
      return fileName.substring(dot + 1).toLowerCase();
    }
    return (fallbackExt ?? '').trim().toLowerCase();
  }

  static String? mimeTypeForExtension(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'xls':
        return 'application/vnd.ms-excel';
      case 'xlsx':
        return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      case 'ppt':
        return 'application/vnd.ms-powerpoint';
      case 'pptx':
        return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'txt':
        return 'text/plain';
      default:
        return null;
    }
  }
}
