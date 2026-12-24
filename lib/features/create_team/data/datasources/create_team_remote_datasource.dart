import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:t2mna/core/constants/app_links.dart';
import 'package:t2mna/core/services/upload/cloudinary_upload_service.dart';
import 'package:t2mna/core/services/upload/media_upload_service.dart';
import 'package:t2mna/features/create_team/data/models/project_model.dart';
import 'package:t2mna/features/create_team/data/models/team_role_model.dart';
import 'package:t2mna/features/create_team/domain/entities/master_track_catalog.dart';
import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/team_option_data_entity.dart';
import 'package:t2mna/features/project_workspace/data/datasources/project_role_functions_client.dart';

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
    MediaUploadService? uploadService,
    ProjectRoleFunctionsClient? roleClient,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance,
       _storage = storage ?? FirebaseStorage.instance,
       _uploadService = uploadService ?? CloudinaryUploadService(),
       _roleClient =
           roleClient ??
           ProjectRoleFunctionsClient(auth: auth ?? FirebaseAuth.instance);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final FirebaseStorage _storage;
  final MediaUploadService _uploadService;
  final ProjectRoleFunctionsClient _roleClient;

  static const int maxCoverImageBytes = 5 * 1024 * 1024;
  static const Set<String> allowedCoverExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
  };

  TechCatalogData? _cachedCatalog;
  DateTime? _catalogFetchedAt;
  static const Duration _catalogCacheTtl = Duration(minutes: 10);

  static const TechCatalogData _fallbackCatalog = MasterTrackCatalog.catalog;

  Future<TechCatalogData> _fetchCatalogWithCache() async {
    final now = DateTime.now();
    if (_cachedCatalog != null &&
        _catalogFetchedAt != null &&
        now.difference(_catalogFetchedAt!) < _catalogCacheTtl) {
      return _cachedCatalog!;
    }
    try {
      final results = await Future.wait([
        _firestore
            .collection('tracks')
            .where('isActive', isEqualTo: true)
            .get(),
        _firestore
            .collection('technologies')
            .where('isActive', isEqualTo: true)
            .get(),
      ]);
      final tracksSnap = results[0];
      final techSnap = results[1];

      if (tracksSnap.docs.isEmpty || techSnap.docs.isEmpty) {
        return _fallbackCatalog;
      }

      final seenTechNames = <String>{};
      final fallbackById = {for (final t in _fallbackCatalog.tracks) t.id: t};
      final tracks =
          tracksSnap.docs
              .map((doc) {
                final d = doc.data();
                final name = (d['name'] ?? '').toString().trim();
                if (name.isEmpty) return null;
                final rawSpecs = d['specializations'];
                List<SpecializationCatalogItem> specs = const [];
                if (rawSpecs is List && rawSpecs.isNotEmpty) {
                  specs = rawSpecs
                      .whereType<Map>()
                      .map((m) {
                        final map = Map<String, dynamic>.from(m);
                        final sName = (map['name'] ?? '').toString().trim();
                        final sId = (map['id'] ?? sName.toLowerCase())
                            .toString()
                            .trim();
                        if (sName.isEmpty) return null;
                        final rawRoles = map['suggestedRoles'];
                        final roles = rawRoles is List
                            ? rawRoles
                                  .whereType<Map>()
                                  .map((r) {
                                    final rm = Map<String, dynamic>.from(r);
                                    final rTitle = (rm['title'] ?? '')
                                        .toString()
                                        .trim();
                                    if (rTitle.isEmpty) return null;
                                    return SuggestedRoleTemplate(
                                      title: rTitle,
                                      subtitle: (rm['subtitle'] ?? sName)
                                          .toString()
                                          .trim(),
                                      category: (rm['category'] ?? doc.id)
                                          .toString()
                                          .trim(),
                                      defaultCount:
                                          (rm['defaultCount'] as num?)
                                              ?.toInt() ??
                                          1,
                                    );
                                  })
                                  .whereType<SuggestedRoleTemplate>()
                                  .toList()
                            : <SuggestedRoleTemplate>[
                                SuggestedRoleTemplate(
                                  title: '$sName Specialist',
                                  subtitle: '$name · $sName',
                                  category: doc.id,
                                ),
                              ];
                        return SpecializationCatalogItem(
                          id: sId,
                          trackId: doc.id,
                          name: sName,
                          description: (map['description'] ?? '')
                              .toString()
                              .trim(),
                          suggestedTechIds:
                              (map['suggestedTechIds'] as List?)
                                  ?.map((e) => e.toString().trim())
                                  .where((e) => e.isNotEmpty)
                                  .toList() ??
                              const [],
                          suggestedRoles: roles,
                          sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 0,
                          isActive: map['isActive'] != false,
                        );
                      })
                      .whereType<SpecializationCatalogItem>()
                      .where((s) => s.isActive)
                      .toList();
                } else if (fallbackById.containsKey(doc.id)) {
                  specs = fallbackById[doc.id]!.specializations;
                }
                return TrackCatalogItem(
                  id: doc.id,
                  name: name,
                  description: (d['description'] ?? '').toString().trim(),
                  isActive: d['isActive'] != false,
                  sortOrder: (d['sortOrder'] as num?)?.toInt() ?? 0,
                  recommendedTechIds:
                      (d['recommendedTechIds'] as List?)
                          ?.map((e) => e.toString().trim())
                          .where((e) => e.isNotEmpty)
                          .toList() ??
                      const [],
                  specializations: specs,
                );
              })
              .whereType<TrackCatalogItem>()
              .toList()
            ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

      final technologies =
          techSnap.docs
              .map((doc) {
                final d = doc.data();
                final name = (d['name'] ?? '').toString().trim();
                if (name.isEmpty) return null;
                final normalized = (d['normalizedName'] ?? name)
                    .toString()
                    .trim()
                    .toLowerCase();
                if (!seenTechNames.add(normalized)) return null;
                return TechCatalogItem(
                  id: doc.id,
                  name: name,
                  normalizedName: normalized,
                  category: (d['category'] ?? 'General').toString().trim(),
                  isActive: d['isActive'] != false,
                  sortOrder: (d['sortOrder'] as num?)?.toInt() ?? 0,
                );
              })
              .whereType<TechCatalogItem>()
              .toList()
            ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

      final catalog = TechCatalogData(
        tracks: tracks,
        technologies: technologies,
        skills: _fallbackCatalog.skills,
      );
      _cachedCatalog = catalog;
      _catalogFetchedAt = now;
      return catalog;
    } catch (e) {
      debugPrint('Tech catalog fetch failed, using fallback: $e');
      return _cachedCatalog ?? _fallbackCatalog;
    }
  }

  @override
  Future<TeamOptionsDataEntity> getTeamOptions() async {
    final catalog = await _fetchCatalogWithCache();
    final grouped = <String, List<String>>{};
    for (final tech in catalog.technologies) {
      grouped.putIfAbsent(tech.category, () => <String>[]).add(tech.name);
    }
    return TeamOptionsDataEntity(
      domains: const [
        'EdTech',
        'Health',
        'Transport',
        'E-commerce',
        'Social',
        'FinTech',
      ],
      techCategories: grouped,
      availableRoles: const [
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
      techCatalog: catalog,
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
    String? newlyUploadedUrl;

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

      resolvedCoverUrl = await _uploadService.uploadFile(
        file: file,
        fileType: UploadFileType.image,
        folder: 'project_covers/${docRef.id}',
        onProgress: onUploadProgress,
      );
      newlyUploadedUrl = resolvedCoverUrl;
    }

    // The share link is derived from the document id so it never goes stale
    // when the project is renamed, and it always matches the landing page.
    final generatedUrl = AppLinks.projectUri(docRef.id).toString();

    final modelWithUser = ProjectModel(
      id: docRef.id,
      ownerId: user.uid,
      projectName: project.projectName,
      problemStatement: project.problemStatement,
      domain: project.domain,
      mainTrackId: project.mainTrackId,
      mainTrackName: project.mainTrackName,
      selectedTrackIds: project.selectedTrackIds,
      selectedSpecializationIds: project.selectedSpecializationIds,
      customTracks: project.customTracks,
      dismissedRoleKeys: project.dismissedRoleKeys,
      techStack: project.techStack,
      structuredTechnologies: project.structuredTechnologies,
      roles: project.roles,
      hoursPerWeek: project.hoursPerWeek,
      duration: project.duration,
      terms: project.terms,
      requireExitHandoff: project.requireExitHandoff,
      status: project.status,
      projectUrl: generatedUrl,
      coverImageUrl: resolvedCoverUrl,
      recruitmentOpensAt: project.recruitmentOpensAt,
      recruitmentDeadline: project.recruitmentDeadline,
    );

    final batch = _firestore.batch();
    final firestoreData = modelWithUser.toFirestore(
      docId: docRef.id,
      url: generatedUrl,
      clearLegacyImageFields: removeCoverImage,
    );
    if (isExistingProject) {
      firestoreData.remove('createdAt');
      firestoreData.remove('activeMembers');
      // Required-role documents and their embedded mirrors are updated through
      // the trusted role functions below. Avoid a stale project payload from
      // overwriting the transactionally maintained role state.
      firestoreData.remove('roles');
      firestoreData.remove('requiredRoles');
      firestoreData.remove('totalOpenSeats');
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

    Map<String, int> existingFilledSeats = {};
    List<QueryDocumentSnapshot<Map<String, dynamic>>> existingRoleDocs =
        const [];
    final existingIdByTitle = <String, String>{};
    if (isExistingProject) {
      // Never swallow read errors here: failing to read existing roles must abort
      // the save rather than silently resetting filledSeats to 0.
      final existingRoles = await docRef.collection('requiredRoles').get();
      existingRoleDocs = existingRoles.docs;
      for (final doc in existingRoleDocs) {
        final filled = (doc.data()['filledSeats'] as num?)?.toInt() ?? 0;
        existingFilledSeats[doc.id] = filled;
        final existingTitle = (doc.data()['title'] ?? '')
            .toString()
            .trim()
            .toLowerCase();
        if (existingTitle.isNotEmpty) {
          existingIdByTitle.putIfAbsent(existingTitle, () => doc.id);
        }
      }
    }

    final activeRoleIds = <String>{};
    var roleIndex = 0;
    for (final role in project.roles.where(
      (r) => r.count > 0 || r.category == 'custom',
    )) {
      roleIndex++;
      // Prefer persisted templateId, then existing doc ID by title, then new stable ID.
      final stableTemplateId = role.templateId?.trim() ?? '';
      final matchedExistingId =
          existingIdByTitle[role.title.trim().toLowerCase()] ?? '';
      final baseRoleId = stableTemplateId.isNotEmpty
          ? stableTemplateId
          : (matchedExistingId.isNotEmpty
                ? matchedExistingId
                : 'role_${DateTime.now().millisecondsSinceEpoch}_$roleIndex');
      var roleId = baseRoleId;
      var suffix = 2;
      while (activeRoleIds.contains(roleId)) {
        roleId = '${baseRoleId}_$suffix';
        suffix++;
      }
      activeRoleIds.add(roleId);
      final roleRef = docRef.collection('requiredRoles').doc(roleId);
      final roleMap = TeamRoleModel.fromEntity(role).toMap();
      if (existingFilledSeats.containsKey(roleId)) {
        roleMap.remove('filledSeats');
      }
      if (isExistingProject) {
        final roleSkills = (roleMap['skills'] as List? ?? const [])
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList(growable: false);
        await _roleClient.upsertRole(
          projectId: docRef.id,
          roleId: roleId,
          title: role.title,
          subtitle: role.subtitle,
          category: role.category,
          totalSeats: role.count,
          templateId: role.templateId,
          sourceSpecializationIds: role.sourceSpecializationIds,
          isManuallyModified: role.isManuallyModified,
          skills: roleSkills,
        );
      } else {
        batch.set(roleRef, roleMap, SetOptions(merge: true));
      }
    }

    if (isExistingProject) {
      for (final doc in existingRoleDocs) {
        if (!activeRoleIds.contains(doc.id)) {
          final filled = (doc.data()['filledSeats'] as num?)?.toInt() ?? 0;
          if (filled > 0) {
            throw Exception(
              'Cannot remove occupied role "${doc.data()['title'] ?? doc.id}" with $filled assigned member(s).',
            );
          }
          if (isExistingProject) {
            await _roleClient.deleteRole(projectId: docRef.id, roleId: doc.id);
          } else {
            batch.delete(doc.reference);
          }
        }
      }
    }

    final userRef = _firestore.collection('users').doc(user.uid);
    batch.set(userRef, {
      'createdProjects': FieldValue.arrayUnion([docRef.id]),
    }, SetOptions(merge: true));

    // Create independent pending suggestion records for custom tracks.
    for (final customTrack in project.customTracks) {
      final suggestionRef = _firestore.collection('trackSuggestions').doc();
      batch.set(suggestionRef, {
        'id': suggestionRef.id,
        'proposedName': customTrack.name,
        'normalizedName': customTrack.name.toLowerCase(),
        'description': customTrack.description,
        'proposedSpecializations': customTrack.specializationNames,
        'proposedSkills': customTrack.skillNames,
        'userId': user.uid,
        'projectId': docRef.id,
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'pending',
      });
    }

    try {
      await batch.commit();
    } catch (_) {
      if (newlyUploadedUrl != null) {
        unawaited(_uploadService.deleteByUrl(newlyUploadedUrl));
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
