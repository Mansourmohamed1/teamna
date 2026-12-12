import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:t2mna/core/constants/firebase_constants.dart';
import 'package:t2mna/features/create_team/data/models/project_model.dart';
import 'package:t2mna/features/create_team/data/models/team_role_model.dart';
import 'package:t2mna/features/create_team/domain/entities/team_option_data_entity.dart';

abstract class CreateTeamRemoteDataSource {
  Future<TeamOptionsDataEntity> getTeamOptions();
  Future<ProjectModel> saveProject(
    ProjectModel project, {
    String? localCoverImagePath,
    bool removeCoverImage = false,
    void Function(double progress)? onUploadProgress,
  });
}

@Injectable(as: CreateTeamRemoteDataSource)
class CreateTeamRemoteDataSourceImpl implements CreateTeamRemoteDataSource {
  CreateTeamRemoteDataSourceImpl({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    FirebaseStorage? storage,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _storage = storage ?? FirebaseStorage.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FirebaseStorage _storage;

  static const int maxCoverImageBytes = 5 * 1024 * 1024;
  static const Set<String> allowedCoverExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
  };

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

  static String _extractExtension(String path) {
    final name = path.split(RegExp(r'[/\\]')).last;
    final dotIndex = name.lastIndexOf('.');
    return dotIndex >= 0 ? name.substring(dotIndex + 1).toLowerCase() : '';
  }

  static String? validateCoverImageFile(File file) {
    if (!file.existsSync()) {
      return 'Selected cover image file could not be found.';
    }
    final ext = _extractExtension(file.path);
    if (!allowedCoverExtensions.contains(ext)) {
      return 'Unsupported image format. Please choose a JPG, PNG, or WebP image.';
    }
    final length = file.lengthSync();
    if (length <= 0) {
      return 'Selected cover image is empty.';
    }
    if (length > maxCoverImageBytes) {
      return 'Cover image must be 5 MB or smaller.';
    }
    return null;
  }

  static String _contentTypeForExtension(String ext) {
    switch (ext.toLowerCase()) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }

  Future<void> _bestEffortDeleteStorageRef(Reference? ref) async {
    if (ref == null) return;
    try {
      await ref.delete();
    } catch (e) {
      debugPrint('Cover image ref cleanup skipped: $e');
    }
  }

  Future<void> _bestEffortDeleteStorageUrl(String? url) async {
    final clean = url?.trim() ?? '';
    if (clean.isEmpty) return;
    if (!clean.contains('firebasestorage') && !clean.startsWith('gs://')) {
      return;
    }
    try {
      await _storage.refFromURL(clean).delete();
    } catch (e) {
      debugPrint('Cover image cleanup skipped: $e');
    }
  }

  @override
  Future<ProjectModel> saveProject(
    ProjectModel project, {
    String? localCoverImagePath,
    bool removeCoverImage = false,
    void Function(double progress)? onUploadProgress,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('User must be logged in to create a project.');
    }

    final isExistingProject =
        project.id != null && project.id!.trim().isNotEmpty;
    final docRef = isExistingProject
        ? _firestore.collection('projects').doc(project.id)
        : _firestore.collection('projects').doc();

    final cleanLocalPath = localCoverImagePath?.trim() ?? '';
    String? resolvedCoverUrl = removeCoverImage ? null : project.coverImageUrl;
    String? previousCoverUrl;
    Reference? newlyUploadedRef;

    if (isExistingProject && (cleanLocalPath.isNotEmpty || removeCoverImage)) {
      try {
        final existingSnap = await docRef.get();
        final data = existingSnap.data();
        if (data != null) {
          previousCoverUrl =
              (data['coverImage'] ??
                      data['projectImage'] ??
                      data['imageUrl'] ??
                      data['logoUrl'])
                  ?.toString();
        }
      } catch (_) {}
    }

    if (cleanLocalPath.isNotEmpty) {
      final file = File(cleanLocalPath);
      final validationError = validateCoverImageFile(file);
      if (validationError != null) {
        throw Exception(validationError);
      }

      final ext = _extractExtension(cleanLocalPath);
      final fileName = 'cover_${DateTime.now().millisecondsSinceEpoch}.$ext';
      final storagePath = FirebaseConstants.projectCoverImagePath(
        user.uid,
        docRef.id,
        fileName,
      );
      final ref = _storage.ref().child(storagePath);
      newlyUploadedRef = ref;

      final uploadTask = ref.putFile(
        file,
        SettableMetadata(contentType: _contentTypeForExtension(ext)),
      );
      final progressSub = uploadTask.snapshotEvents.listen((snapshot) {
        final total = snapshot.totalBytes;
        if (total > 0 && onUploadProgress != null) {
          onUploadProgress((snapshot.bytesTransferred / total).clamp(0.0, 1.0));
        }
      });

      try {
        await uploadTask;
        resolvedCoverUrl = await ref.getDownloadURL();
      } catch (e) {
        await _bestEffortDeleteStorageRef(newlyUploadedRef);
        rethrow;
      } finally {
        await progressSub.cancel();
      }
    }

    final slug = project.projectName.trim().toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]+'),
      '-',
    );
    final shortId = docRef.id.length >= 5
        ? docRef.id.substring(0, 5)
        : docRef.id;
    final generatedUrl =
        (project.projectUrl != null && project.projectUrl!.trim().isNotEmpty)
        ? project.projectUrl!.trim()
        : 't2mna.app/p/$slug-$shortId';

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
      coverImageUrl: resolvedCoverUrl,
    );

    final batch = _firestore.batch();
    final firestoreData = modelWithUser.toFirestore(
      docId: docRef.id,
      url: generatedUrl,
      clearLegacyImageFields: removeCoverImage,
    );
    if (isExistingProject) {
      firestoreData.remove('createdAt');
      firestoreData['updatedAt'] = FieldValue.serverTimestamp();
    }
    batch.set(docRef, firestoreData, SetOptions(merge: true));

    // Only write the initial leader membership when creating a new project;
    // updating the primary leader's member doc is disallowed by firestore.rules.
    if (!isExistingProject) {
      final memberRef = docRef.collection('members').doc(user.uid);
      batch.set(memberRef, {
        'userId': user.uid,
        'role': 'leader',
        'leadershipRole': 'leader',
        'permissions': const <String, bool>{},
        'joinedAt': FieldValue.serverTimestamp(),
      });
    }

    final activeRoleIds = <String>{};
    for (final role in project.roles.where((r) => r.count > 0)) {
      final roleId = role.title.toLowerCase().replaceAll(
        RegExp(r'[^a-z0-9]+'),
        '_',
      );
      activeRoleIds.add(roleId);
      final roleRef = docRef.collection('requiredRoles').doc(roleId);
      batch.set(roleRef, {
        'title': role.title,
        'subtitle': role.subtitle,
        'category': role.category,
        'totalSeats': role.count,
        'filledSeats': 0,
      });
    }

    if (isExistingProject) {
      try {
        final existingRoles = await docRef.collection('requiredRoles').get();
        for (final doc in existingRoles.docs) {
          if (!activeRoleIds.contains(doc.id)) {
            batch.delete(doc.reference);
          }
        }
      } catch (e) {
        debugPrint('Existing role cleanup skipped: $e');
      }
    }

    final userRef = _firestore.collection('users').doc(user.uid);
    batch.set(userRef, {
      'createdProjects': FieldValue.arrayUnion([docRef.id]),
    }, SetOptions(merge: true));

    try {
      await batch.commit();
    } catch (_) {
      if (newlyUploadedRef != null) {
        try {
          await newlyUploadedRef.delete();
        } catch (_) {}
      }
      rethrow;
    }

    if (previousCoverUrl != null &&
        previousCoverUrl.trim().isNotEmpty &&
        previousCoverUrl.trim() != (resolvedCoverUrl ?? '').trim()) {
      unawaited(_bestEffortDeleteStorageUrl(previousCoverUrl));
    }

    return modelWithUser;
  }
}
