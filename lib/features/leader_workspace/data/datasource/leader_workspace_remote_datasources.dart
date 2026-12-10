import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';

abstract class LeaderWorkspaceRemoteDataSource {
  Stream<List<ProjectApplicationModel>> getApplications({
    required String projectId,
  });
  Stream<UserProfileModel> getUserProfile({required String userId});
  Future<void> decideApplication({
    required String applicationId,
    required bool accepted,
  });
}

class LeaderWorkspaceRemoteDataSourceImpl
    implements LeaderWorkspaceRemoteDataSource {
  final FirebaseFirestore firestore;

  LeaderWorkspaceRemoteDataSourceImpl({FirebaseFirestore? firestore})
    : firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Stream<List<ProjectApplicationModel>> getApplications({
    required String projectId,
  }) {
    return firestore
        .collection('applications')
        .where('projectId', isEqualTo: projectId)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return ProjectApplicationModel.fromJson(
              doc.data(),
              documentId: doc.id,
            );
          }).toList();
        });
  }

  @override
  Stream<UserProfileModel> getUserProfile({required String userId}) {
    return firestore.collection('users').doc(userId).snapshots().map((
      document,
    ) {
      if (!document.exists) {
        throw Exception('User profile not found');
      }

      final data = document.data();

      if (data == null) {
        throw Exception('User profile data is empty');
      }

      return UserProfileModel.fromJson(data);
    });
  }

  @override
  Future<void> decideApplication({
    required String applicationId,
    required bool accepted,
  }) async {
    final applicationRef = firestore
        .collection('applications')
        .doc(applicationId);

    await firestore.runTransaction((transaction) async {
      final applicationSnapshot = await transaction.get(applicationRef);

      if (!applicationSnapshot.exists) {
        throw Exception('Application not found.');
      }

      final data = applicationSnapshot.data();

      if (data == null) {
        throw Exception('Application data is empty.');
      }

      final currentStatus = (data['status'] ?? 'pending')
          .toString()
          .toLowerCase();

      if (currentStatus != 'pending') {
        throw Exception('This application has already been reviewed.');
      }

      final projectId = (data['projectId'] ?? '').toString();
      final applicantId = (data['applicantId'] ?? '').toString();
      final roleTitle = (data['roleTitle'] ?? '').toString();

      if (projectId.isEmpty || applicantId.isEmpty) {
        throw Exception('Project ID or applicant ID is missing.');
      }

      final memberRef = firestore
          .collection('projects')
          .doc(projectId)
          .collection('members')
          .doc(applicantId);

      // لازم نقرأ العضوية قبل تنفيذ أي كتابة في الـ transaction.
      final memberSnapshot = await transaction.get(memberRef);

      transaction.update(applicationRef, {
        'status': accepted ? 'accepted' : 'rejected',
        'reviewedAt': FieldValue.serverTimestamp(),
      });

      if (accepted && !memberSnapshot.exists) {
        transaction.set(memberRef, {
          'userId': applicantId,
          'role': roleTitle,
          'leadershipRole': 'member',
          'permissions': <String, bool>{},
          'joinedAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }
}
