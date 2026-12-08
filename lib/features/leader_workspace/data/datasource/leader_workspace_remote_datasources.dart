
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';

abstract class LeaderWorkspaceRemoteDataSource {
  Stream<List<ProjectApplicationModel>> getApplications({
    required String projectId,
  });
}

class LeaderWorkspaceRemoteDataSourceImpl
    implements LeaderWorkspaceRemoteDataSource {
  final FirebaseFirestore firestore;

  LeaderWorkspaceRemoteDataSourceImpl({
    FirebaseFirestore? firestore,
  }) : firestore = firestore ?? FirebaseFirestore.instance;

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
}
