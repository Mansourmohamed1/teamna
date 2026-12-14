import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/services/upload/cloudinary_upload_service.dart';
import 'package:t2mna/core/shared/models/project_attachment_model.dart';

void main() {
  group('ProjectAttachmentModel', () {
    test('serializes and deserializes Cloudinary attachment metadata', () {
      final model = ProjectAttachmentModel(
        id: 'att_1',
        fileName: 'architecture.pdf',
        storagePath: '',
        downloadUrl:
            'https://res.cloudinary.com/iqlawknc/raw/upload/v1/projects/p1/attachments/architecture.pdf',
        fileExtension: 'pdf',
        mimeType: 'application/pdf',
        fileSizeBytes: 2048,
        uploadedByUserId: 'user_1',
      );

      final map = model.toFirestore();
      expect(map['id'], 'att_1');
      expect(map['fileName'], 'architecture.pdf');
      expect(map['downloadUrl'], startsWith('https://res.cloudinary.com/'));
      expect(map['fileExtension'], 'pdf');
      expect(map['fileSizeBytes'], 2048);

      final restored = ProjectAttachmentModel.fromFirestore('att_1', map);
      expect(restored.id, 'att_1');
      expect(restored.fileName, 'architecture.pdf');
      expect(restored.downloadUrl, model.downloadUrl);
      expect(restored.formattedSize, '2.0 KB');
    });

    test('preserves backward compatibility with legacy Firebase Storage URLs', () {
      final restored = ProjectAttachmentModel.fromFirestore('att_legacy', {
        'fileName': 'spec.pdf',
        'storagePath': 'projects/p1/attachments/att_legacy_spec.pdf',
        'downloadUrl':
            'https://firebasestorage.googleapis.com/v0/b/t2mna/o/spec.pdf',
        'fileExtension': 'pdf',
        'mimeType': 'application/pdf',
        'fileSizeBytes': 1024,
        'uploadedByUserId': 'user_1',
      });

      expect(restored.storagePath, 'projects/p1/attachments/att_legacy_spec.pdf');
      expect(restored.downloadUrl, contains('firebasestorage.googleapis.com'));
    });

    test('CloudinaryUploadService recognizes image vs document extensions', () {
      expect(CloudinaryUploadService.allowedImageExtensions.contains('png'), isTrue);
      expect(CloudinaryUploadService.allowedImageExtensions.contains('pdf'), isFalse);
      expect(CloudinaryUploadService.allowedDocumentExtensions.contains('pdf'), isTrue);
    });
  });
}
