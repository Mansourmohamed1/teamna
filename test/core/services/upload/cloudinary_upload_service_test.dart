import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:t2mna/core/services/upload/cloudinary_upload_service.dart';
import 'package:t2mna/core/services/upload/media_upload_service.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('cloudinary_upload_test_');
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  File createTempFile(String name, {int sizeBytes = 128}) {
    final file = File('${tempDir.path}/$name');
    file.writeAsBytesSync(List<int>.filled(sizeBytes, 42));
    return file;
  }

  group('CloudinaryUploadService', () {
    test('uploads image to /image/upload and returns secure_url', () async {
      Uri? capturedUri;
      final client = MockClient.streaming((request, bodyStream) async {
        capturedUri = request.url;
        return http.StreamedResponse(
          Stream.value(
            utf8.encode(
              jsonEncode({
                'secure_url':
                    'https://res.cloudinary.com/iqlawknc/image/upload/v1/cover.png',
              }),
            ),
          ),
          200,
        );
      });

      final service = CloudinaryUploadService(client: client);
      final file = createTempFile('cover.png');
      final progressValues = <double>[];

      final url = await service.uploadFile(
        file: file,
        fileType: UploadFileType.image,
        folder: 'project_covers/p1',
        onProgress: progressValues.add,
      );

      expect(
        capturedUri.toString(),
        'https://api.cloudinary.com/v1_1/iqlawknc/image/upload',
      );
      expect(
        url,
        'https://res.cloudinary.com/iqlawknc/image/upload/v1/cover.png',
      );
      expect(progressValues.last, 1.0);
    });

    test('uploads PDF document to /raw/upload without converting to image', () async {
      Uri? capturedUri;
      final client = MockClient.streaming((request, bodyStream) async {
        capturedUri = request.url;
        return http.StreamedResponse(
          Stream.value(
            utf8.encode(
              jsonEncode({
                'secure_url':
                    'https://res.cloudinary.com/iqlawknc/raw/upload/v1/cv.pdf',
              }),
            ),
          ),
          200,
        );
      });

      final service = CloudinaryUploadService(client: client);
      final file = createTempFile('cv.pdf');

      final url = await service.uploadFile(
        file: file,
        fileType: UploadFileType.document,
      );

      expect(
        capturedUri.toString(),
        'https://api.cloudinary.com/v1_1/iqlawknc/raw/upload',
      );
      expect(
        url,
        'https://res.cloudinary.com/iqlawknc/raw/upload/v1/cv.pdf',
      );
    });

    test('rejects unsupported file extension', () async {
      final service = CloudinaryUploadService(
        client: MockClient((_) async => http.Response('{}', 200)),
      );
      final file = createTempFile('script.exe');

      expect(
        () => service.uploadFile(file: file, fileType: UploadFileType.image),
        throwsA(isA<Exception>()),
      );
    });

    test('rejects missing or empty file', () async {
      final service = CloudinaryUploadService(
        client: MockClient((_) async => http.Response('{}', 200)),
      );
      final missing = File('${tempDir.path}/does_not_exist.png');
      final empty = createTempFile('empty.png', sizeBytes: 0);

      expect(
        () => service.uploadFile(file: missing, fileType: UploadFileType.image),
        throwsA(isA<Exception>()),
      );
      expect(
        () => service.uploadFile(file: empty, fileType: UploadFileType.image),
        throwsA(isA<Exception>()),
      );
    });

    test('rejects file exceeding 5 MB limit', () async {
      final service = CloudinaryUploadService(
        client: MockClient((_) async => http.Response('{}', 200)),
      );
      final oversized = createTempFile(
        'huge.jpg',
        sizeBytes: CloudinaryUploadService.maxFileSizeBytes + 1,
      );

      expect(
        () =>
            service.uploadFile(file: oversized, fileType: UploadFileType.image),
        throwsA(isA<Exception>()),
      );
    });

    test('throws on non-200 response or missing secure_url', () async {
      final failClient = MockClient.streaming(
        (_, __) async =>
            http.StreamedResponse(Stream.value(utf8.encode('Bad Request')), 400),
      );
      final missingUrlClient = MockClient.streaming(
        (_, __) async => http.StreamedResponse(
          Stream.value(utf8.encode(jsonEncode({'public_id': '123'}))),
          200,
        ),
      );

      final file = createTempFile('avatar.jpg');

      expect(
        () => CloudinaryUploadService(client: failClient).uploadFile(
          file: file,
          fileType: UploadFileType.image,
        ),
        throwsA(isA<Exception>()),
      );

      expect(
        () => CloudinaryUploadService(client: missingUrlClient).uploadFile(
          file: file,
          fileType: UploadFileType.image,
        ),
        throwsA(isA<Exception>()),
      );
    });

    test('handles network interruption (SocketException) cleanly', () async {
      final client = MockClient.streaming((_, __) async {
        throw const SocketException('Network unreachable');
      });

      final service = CloudinaryUploadService(client: client);
      final file = createTempFile('avatar.jpg');

      expect(
        () => service.uploadFile(file: file, fileType: UploadFileType.image),
        throwsA(
          predicate(
            (e) => e.toString().contains('Network error during upload'),
          ),
        ),
      );
    });

    test('deleteByUrl is a safe no-op for unsigned Cloudinary URLs', () async {
      final service = CloudinaryUploadService(
        client: MockClient((_) async => http.Response('{}', 200)),
      );

      await expectLater(
        service.deleteByUrl(
          'https://res.cloudinary.com/iqlawknc/image/upload/v1/cover.png',
        ),
        completes,
      );
    });
  });
}
