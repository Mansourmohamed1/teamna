import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';
import 'package:t2mna/core/services/upload/media_upload_service.dart';

/// Shared Cloudinary upload implementation using the project's unsigned preset.
@LazySingleton(as: MediaUploadService)
class CloudinaryUploadService implements MediaUploadService {
  CloudinaryUploadService({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  static const String cloudName = 'iqlawknc';
  static const String uploadPreset = 't2mna_profile_images';
  static const int maxFileSizeBytes = 5 * 1024 * 1024; // 5 MB
  static const Duration uploadTimeout = Duration(seconds: 60);

  static const Set<String> allowedImageExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
  };

  static const Set<String> allowedDocumentExtensions = {
    'pdf',
    'jpg',
    'jpeg',
    'png',
  };

  static String extractExtension(String path) {
    final name = path.split(RegExp(r'[/\\]')).last;
    final dotIndex = name.lastIndexOf('.');
    return dotIndex >= 0 ? name.substring(dotIndex + 1).toLowerCase() : '';
  }

  static String? validateFile(File file, UploadFileType fileType) {
    if (!file.existsSync()) {
      return 'Selected file could not be found.';
    }
    final ext = extractExtension(file.path);
    final allowed = fileType == UploadFileType.image
        ? allowedImageExtensions
        : allowedDocumentExtensions;
    if (!allowed.contains(ext)) {
      final allowedLabel = allowed.map((e) => e.toUpperCase()).join(', ');
      return 'Unsupported file format. Please choose $allowedLabel.';
    }
    final length = file.lengthSync();
    if (length <= 0) {
      return 'Selected file is empty.';
    }
    if (length > maxFileSizeBytes) {
      return 'File size must be 5 MB or smaller.';
    }
    return null;
  }

  Uri _buildUploadUri(UploadFileType fileType) {
    final resourceType = fileType == UploadFileType.image ? 'image' : 'raw';
    return Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/$resourceType/upload',
    );
  }

  @override
  Future<String> uploadFile({
    required File file,
    required UploadFileType fileType,
    String? folder,
    void Function(double progress)? onProgress,
  }) async {
    final validationError = validateFile(file, fileType);
    if (validationError != null) {
      throw Exception(validationError);
    }

    onProgress?.call(0.1);

    final uri = _buildUploadUri(fileType);
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset;

    if (folder != null && folder.trim().isNotEmpty) {
      request.fields['folder'] = folder.trim();
    }

    request.files.add(await http.MultipartFile.fromPath('file', file.path));

    onProgress?.call(0.4);

    final http.StreamedResponse streamedResponse;
    try {
      streamedResponse = await _client.send(request).timeout(uploadTimeout);
    } on TimeoutException {
      throw Exception('Upload timed out. Please check your connection.');
    } on SocketException {
      throw Exception('Network error during upload. Please try again.');
    }

    final response = await http.Response.fromStream(streamedResponse);
    onProgress?.call(0.9);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Upload failed (${response.statusCode}): ${response.body}',
      );
    }

    final dynamic decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Unexpected response from upload server.');
    }

    final secureUrl = decoded['secure_url'] as String?;
    if (secureUrl == null || secureUrl.trim().isEmpty) {
      throw Exception('Upload server did not return a valid URL.');
    }

    onProgress?.call(1.0);
    return secureUrl.trim();
  }

  @override
  Future<void> deleteByUrl(String url) async {
    // Unsigned Cloudinary uploads cannot be deleted from the client without
    // exposing an API secret. Intentionally a safe no-op.
    debugPrint('Remote cleanup skipped for URL: $url');
  }
}
