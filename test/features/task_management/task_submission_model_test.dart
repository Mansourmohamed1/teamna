import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/task_management/data/models/task_submission_model.dart';

void main() {
  group('TaskSubmissionModel', () {
    test('parses submission and attachments from Firestore map', () {
      final submission = TaskSubmissionModel.fromFirestore(
        'sub_1',
        'proj_1',
        'task_1',
        {
          'submittedBy': 'dev_1',
          'notes': 'Implemented profile screen',
          'status': 'pending',
          'attachments': [
            {
              'name': 'screenshot.png',
              'url': 'https://res.cloudinary.com/demo/image/upload/v1/s.png',
              'type': 'image',
              'size': 12345,
            },
          ],
        },
      );

      expect(submission.id, 'sub_1');
      expect(submission.submittedBy, 'dev_1');
      expect(submission.status, TaskSubmissionStatus.pending);
      expect(submission.attachments.length, 1);
      expect(submission.attachments.first.isImage, isTrue);
    });
  });
}
