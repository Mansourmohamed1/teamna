import 'package:cloud_firestore/cloud_firestore.dart';

class ProjectWorkspaceRemoteDatasourcesCopy {

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  getMyProjects(String userId) async {

    final memberShip=await _firestore.collectionGroup('member').where('userId',isEqualTo: userId).get();
    final projectIds = memberShip.docs
      .map((e) => e.reference.parent.parent!.id)
      .toSet();
    final createProjects=await _firestore.collection('projects').where('createdByUserId',isEqualTo: userId).get();
    projectIds.addAll(createProjects.docs.map((e) => e.id));

    if(projectIds.isEmpty){
      return [];
    } 
    final projectsSnapshot = await _firestore.collection('projects').where(FieldPath.documentId,whereIn: projectIds.toList()).get();
    
  }
}