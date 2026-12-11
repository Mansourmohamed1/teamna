import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:injectable/injectable.dart';
import 'package:t2mna/features/Explore/data/models/application_model.dart';
import 'package:t2mna/features/Explore/data/models/explore_project_model.dart';
import 'package:t2mna/features/Explore/data/models/project_model.dart';
import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';

abstract class ExploreRemoteDataSource {
  Stream<List<ExploreProjectModel>> watchPublishedProjects();
  Future<void> submitApplication(ApplicationModel application);
}

@LazySingleton(as: ExploreRemoteDataSource)
class ExploreRemoteDataSourceImpl implements ExploreRemoteDataSource {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  @override
  Stream<List<ExploreProjectModel>> watchPublishedProjects() {
    return firestore
        .collection('projects')
        .where('status', isEqualTo: 'published')
        .snapshots()
        .asyncMap((snap) async {
          final firestoreItems = <ExploreProjectModel>[];

          for (final doc in snap.docs) {
            final data = doc.data();
            List<ExploreRoleEntity> subRoles = const [];
            try {
              final rolesSnap = await doc.reference
                  .collection('requiredRoles')
                  .get();
              if (rolesSnap.docs.isNotEmpty) {
                subRoles = rolesSnap.docs
                    .map((rDoc) {
                      final rData = rDoc.data();
                      return ExploreRoleEntity(
                        title:
                            (rData['roleName'] ??
                                    rData['role'] ??
                                    rData['title'] ??
                                    rData['name'] ??
                                    '')
                                .toString()
                                .trim(),
                        commitment: (rData['commitment'] ?? '5–10h/w')
                            .toString(),
                        filled: (rData['filled'] as bool?) ?? false,
                      );
                    })
                    .where((r) => r.title.isNotEmpty)
                    .toList();
              }
            } catch (_) {}

            firestoreItems.add(
              ExploreProjectModel.fromFirestore(
                doc.id,
                data,
                extraRoles: subRoles,
              ),
            );
          }

          final demoItems = demoProjects.map((p) {
            return ExploreProjectModel(
              id: 'demo_${p.title.hashCode}',
              title: p.title,
              description: p.description,
              category: p.category,
              age: p.age,
              match: p.match,
              roles: p.roles,
              stack: p.stack,
              openRoles: p.openRoles
                  .map(
                    (r) => ExploreRoleEntity(
                      title: r.title,
                      commitment: r.commitment,
                      filled: r.filled,
                    ),
                  )
                  .toList(),
              leader: p.leader,
              verified: p.verified,
              members: p.members,
              totalMembers: p.totalMembers,
              commitment: p.commitment,
              stage: 'Building',
              isRemote: true,
            );
          }).toList();

          final existingTitles = firestoreItems
              .map((e) => e.title.trim().toLowerCase())
              .toSet();

          return <ExploreProjectModel>[
            ...firestoreItems,
            ...demoItems.where(
              (d) => !existingTitles.contains(d.title.trim().toLowerCase()),
            ),
          ];
        });
  }

  @override
  Future<void> submitApplication(ApplicationModel application) async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      throw Exception('You must be logged in to submit an application.');
    }

    final uid = currentUser.uid;
    final memberSnap = await firestore
        .collection('projects')
        .doc(application.projectId)
        .collection('members')
        .doc(uid)
        .get();
    if (memberSnap.exists) {
      throw Exception('You are already a member of this project.');
    }

    final existingPending = await firestore
        .collection('applications')
        .where('projectId', isEqualTo: application.projectId)
        .where('applicantId', isEqualTo: uid)
        .where('status', isEqualTo: 'pending')
        .get();
    if (existingPending.docs.isNotEmpty) {
      throw Exception(
        'You already have a pending application for this project.',
      );
    }

    await firestore
        .collection('applications')
        .add(application.toFirestore(uid));
  }
}
