import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:injectable/injectable.dart';
import 'package:t2mna/features/create_team/data/models/project_model.dart';
import 'package:t2mna/features/create_team/data/models/team_role_model.dart';
import 'package:t2mna/features/create_team/domain/entities/team_option_data_entity.dart';

abstract class CreateTeamRemoteDataSource {
  Future<TeamOptionsDataEntity> getTeamOptions();
  Future<ProjectModel> saveProject(ProjectModel project);
}

@Injectable(as: CreateTeamRemoteDataSource)
class CreateTeamRemoteDataSourceImpl implements CreateTeamRemoteDataSource {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  Future<TeamOptionsDataEntity> getTeamOptions() async {
    return const TeamOptionsDataEntity(
      domains: [
        'EdTech',
        'Health',
        'Transport',
        'E-commerce',
        'Social',
        'FinTech',
      ],
      techCategories: {
        'Mobile': ['Flutter', 'React Native', 'Kotlin'],
        'Front-End': ['React', 'Vue', 'Angular'],
        'Back-End': ['Firebase', 'Node.js', 'Django', 'Laravel'],
        'Tools': ['Git', 'Figma', 'BLoC', 'Docker'],
      },
      availableRoles: [
        TeamRoleModel(
          title: 'Flutter Developer',
          subtitle: 'Flutter · BLoC · Dart',
          category: 'mobile',
        ),
        TeamRoleModel(
          title: 'Back-End Engineer',
          subtitle: 'Firebase · REST APIs',
          category: 'backend',
        ),
        TeamRoleModel(
          title: 'UI/UX Designer',
          subtitle: 'Figma · Prototyping',
          category: 'design',
        ),
        TeamRoleModel(
          title: 'QA Engineer',
          subtitle: 'Testing · CI',
          category: 'qa',
        ),
      ],
    );
  }

  @override
  Future<ProjectModel> saveProject(ProjectModel project) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User must be logged in to create a project.');
    }

    final batch = _firestore.batch();
    final docRef = project.id != null
        ? _firestore.collection('projects').doc(project.id)
        : _firestore.collection('projects').doc();

    final slug = project.projectName.trim().toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]+'),
      '-',
    );
    final generatedUrl = 't2mna.app/p/$slug-${docRef.id.substring(0, 5)}';

    final modelWithUser = ProjectModel(
      id: docRef.id,
      ownerId: user.uid,
      projectName: project.projectName,
      problemStatement: project.problemStatement,
      domain: project.domain,
      techStack: project.techStack,
      roles: project.roles,
      hoursPerWeek: project.hoursPerWeek,
      duration: project.duration,
      terms: project.terms,
      requireExitHandoff: project.requireExitHandoff,
      status: project.status,
      projectUrl: generatedUrl,
    );
    batch.set(
      docRef,
      modelWithUser.toFirestore(docId: docRef.id, url: generatedUrl),
      SetOptions(merge: true),
    );

    final memberRef = docRef.collection('members').doc(user.uid);
    batch.set(memberRef, {
      'userId': user.uid,
      'role': 'leader',
      'leadershipRole': 'leader',
      'permissions': const <String, bool>{},
      'joinedAt': FieldValue.serverTimestamp(),
    });

    for (final role in project.roles.where((r) => r.count > 0)) {
      final roleId = role.title.toLowerCase().replaceAll(
        RegExp(r'[^a-z0-9]+'),
        '_',
      );
      final roleRef = docRef.collection('requiredRoles').doc(roleId);
      batch.set(roleRef, {
        'title': role.title,
        'subtitle': role.subtitle,
        'category': role.category,
        'totalSeats': role.count,
        'filledSeats': 0,
      });
    }

    final userRef = _firestore.collection('users').doc(user.uid);
    batch.set(userRef, {
      'createdProjects': FieldValue.arrayUnion([docRef.id]),
    }, SetOptions(merge: true));

    await batch.commit();
    return modelWithUser;
  }
}
