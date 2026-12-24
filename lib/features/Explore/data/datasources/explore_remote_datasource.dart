import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/features/notifications/data/services/notification_outbox_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:t2mna/core/shared/project_image_resolver.dart';
import 'package:t2mna/features/Explore/data/models/application_model.dart';
import 'package:t2mna/features/Explore/data/models/explore_project_model.dart';
import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

abstract class ExploreRemoteDataSource {
  Stream<List<ExploreProjectModel>> watchPublishedProjects();
  Future<List<ExploreProjectModel>> fetchMorePublishedProjects({
    required String lastProjectId,
    int limit = 20,
  });
  Stream<ExploreProjectModel?> watchProjectDetails(String projectId);
  Future<void> submitApplication(ApplicationModel application);
  Future<ApplicationWorkspaceResolution> resolveProjectWorkspace(
    String projectId,
  );
}

class _PublicUserSummary {
  const _PublicUserSummary({
    required this.displayName,
    this.photoUrl,
    this.role = '',
    this.isVerified = false,
  });

  final String displayName;
  final String? photoUrl;
  final String role;
  final bool isVerified;
}

class _UserApplicationSnapshot {
  const _UserApplicationSnapshot({
    required this.id,
    required this.projectId,
    required this.status,
    required this.roleTitle,
    this.timestamp,
  });

  final String id;
  final String projectId;
  final String status;
  final String roleTitle;
  final DateTime? timestamp;
}

@LazySingleton(as: ExploreRemoteDataSource)
class ExploreRemoteDataSourceImpl implements ExploreRemoteDataSource {
  ExploreRemoteDataSourceImpl({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  static List<String> _parseStringList(dynamic raw) {
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return const [];
  }

  static String _buildInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'P';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  static int _applicationPriority(String status) {
    switch (status.trim().toLowerCase()) {
      case 'accepted':
        return 3;
      case 'pending':
        return 2;
      default:
        return 1;
    }
  }

  Future<Map<String, _PublicUserSummary>> _fetchPublicProfiles({
    required Set<String> userIds,
    required Map<String, _PublicUserSummary?> cache,
  }) async {
    final missing = userIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty && !cache.containsKey(id))
        .toList();

    if (missing.isNotEmpty) {
      const chunkSize = 10;
      for (var i = 0; i < missing.length; i += chunkSize) {
        final end = (i + chunkSize < missing.length)
            ? i + chunkSize
            : missing.length;
        final chunk = missing.sublist(i, end);
        try {
          final snap = await _firestore
              .collection('users')
              .where(FieldPath.documentId, whereIn: chunk)
              .get();
          final found = <String>{};
          for (final doc in snap.docs) {
            found.add(doc.id);
            final data = doc.data();
            final name =
                (data['fullName'] ?? data['name'] ?? data['displayName'] ?? '')
                    .toString()
                    .trim();
            final rawPhoto = (data['photoUrl'] ?? data['profileImage'] ?? '')
                .toString()
                .trim();
            final rawRole =
                (data['role'] ?? data['discipline'] ?? data['track'] ?? '')
                    .toString()
                    .trim();
            final verificationStatus = (data['verificationStatus'] ?? '')
                .toString()
                .trim()
                .toLowerCase();
            cache[doc.id] = _PublicUserSummary(
              displayName: name.isEmpty ? 'Project Leader' : name,
              photoUrl: ProjectImageResolver.sanitizeNetworkUrl(rawPhoto),
              role: rawRole,
              isVerified: verificationStatus == 'verified',
            );
          }
          for (final id in chunk) {
            if (!found.contains(id)) {
              cache[id] = null;
            }
          }
        } catch (e) {
          debugPrint('Explore user profile batch fetch error: $e');
        }
      }
    }

    return {
      for (final id in userIds)
        if (cache[id] != null) id: cache[id]!,
    };
  }

  List<ExploreRoleEntity> _parseRequiredRolesSnapshot(
    QuerySnapshot<Map<String, dynamic>> rolesSnap,
  ) {
    return rolesSnap.docs
        .map((rDoc) {
          final rData = rDoc.data();
          final title =
              (rData['roleName'] ??
                      rData['role'] ??
                      rData['title'] ??
                      rData['name'] ??
                      '')
                  .toString()
                  .trim();
          final totalSeats = (rData['totalSeats'] as num?)?.toInt() ?? 1;
          final filledSeats = (rData['filledSeats'] as num?)?.toInt() ?? 0;
          final explicitFilled = rData['filled'] as bool?;
          final filled =
              explicitFilled ?? (totalSeats > 0 && filledSeats >= totalSeats);
          return ExploreRoleEntity(
            id: rDoc.id,
            hasPersistedDocument: true,
            title: title,
            commitment: (rData['commitment'] ?? '5–10h/w').toString(),
            filled: filled,
            subtitle: (rData['subtitle'] ?? rData['description'] ?? '')
                .toString()
                .trim(),
            totalSeats: totalSeats,
            filledSeats: filledSeats,
            skills: ExploreRoleEntity.parseSkills(rData['skills']),
          );
        })
        .where((r) => r.title.isNotEmpty)
        .toList();
  }

  @override
  Stream<List<ExploreProjectModel>> watchPublishedProjects() {
    return Stream<List<ExploreProjectModel>>.multi((controller) {
      var isCancelled = false;
      String? activeUid;
      StreamSubscription<User?>? authSub;
      final subs = <StreamSubscription<dynamic>>[];

      List<QueryDocumentSnapshot<Map<String, dynamic>>> rawProjectDocs =
          const [];
      Map<String, List<ExploreRoleEntity>> rolesByProject = const {};
      final userCache = <String, _PublicUserSummary?>{};
      Map<String, _PublicUserSummary> resolvedLeaders = const {};
      List<String> userStack = const [];
      Set<String> memberProjectIds = const {};
      Map<String, _UserApplicationSnapshot> userAppsByProject = const {};
      var projectsLoaded = false;
      var fetchGeneration = 0;

      Future<void> clearSubscriptions() async {
        for (final sub in subs) {
          await sub.cancel();
        }
        subs.clear();
      }

      void emitIfReady() {
        if (isCancelled || !projectsLoaded) return;
        final items = rawProjectDocs.map((doc) {
          final data = doc.data();
          final ownerId = (data['createdByUserId'] ?? data['ownerId'] ?? '')
              .toString()
              .trim();
          final leader = resolvedLeaders[ownerId];
          final app = userAppsByProject[doc.id];
          return ExploreProjectModel.fromFirestore(
            doc.id,
            data,
            extraRoles: rolesByProject[doc.id] ?? const [],
            resolvedLeaderName: leader?.displayName,
            resolvedLeaderPhotoUrl: leader?.photoUrl,
            resolvedLeaderRole: leader?.role,
            resolvedLeaderVerified: leader?.isVerified,
            currentUserStack: userStack,
            isCurrentUserMember:
                memberProjectIds.contains(doc.id) ||
                (activeUid != null &&
                    activeUid!.isNotEmpty &&
                    ownerId == activeUid),
            userApplicationId: app?.id,
            userApplicationStatus: app?.status,
            userApplicationRole: app?.roleTitle,
          );
        }).toList();
        controller.add(items);
      }

      Future<void> bindForUser(User? user) async {
        final nextUid = user?.uid;
        if (nextUid == activeUid && subs.isNotEmpty) return;

        await clearSubscriptions();
        activeUid = nextUid;
        rawProjectDocs = const [];
        rolesByProject = const {};
        resolvedLeaders = const {};
        userStack = const [];
        memberProjectIds = const {};
        userAppsByProject = const {};
        projectsLoaded = false;
        fetchGeneration++;

        if (user == null || nextUid == null || nextUid.isEmpty) {
          controller.add(const []);
          return;
        }

        final uid = nextUid;

        subs.add(
          _firestore
              .collection('users')
              .doc(uid)
              .snapshots()
              .listen(
                (doc) {
                  if (isCancelled || activeUid != uid) return;
                  final data = doc.data();
                  userStack = data == null
                      ? const []
                      : _parseStringList(data['skills'] ?? data['techStack']);
                  emitIfReady();
                },
                onError: (Object e) {
                  debugPrint('Explore user stack listener error: $e');
                },
              ),
        );

        subs.add(
          _firestore
              .collection('applications')
              .where('applicantId', isEqualTo: uid)
              .snapshots()
              .listen(
                (snap) {
                  if (isCancelled || activeUid != uid) return;
                  final map = <String, _UserApplicationSnapshot>{};
                  for (final doc in snap.docs) {
                    final data = doc.data();
                    final projectId = (data['projectId'] ?? '')
                        .toString()
                        .trim();
                    if (projectId.isEmpty) continue;
                    final status = (data['status'] ?? 'pending')
                        .toString()
                        .trim();
                    final ts = ExploreProjectModel.parseDate(
                      data['reviewedAt'] ?? data['createdAt'],
                    );
                    final candidate = _UserApplicationSnapshot(
                      id: doc.id,
                      projectId: projectId,
                      status: status,
                      roleTitle: (data['roleTitle'] ?? '').toString().trim(),
                      timestamp: ts,
                    );
                    final existing = map[projectId];
                    if (existing == null ||
                        _applicationPriority(candidate.status) >
                            _applicationPriority(existing.status)) {
                      map[projectId] = candidate;
                    }
                  }
                  userAppsByProject = map;
                  emitIfReady();
                },
                onError: (Object e) {
                  debugPrint('Explore applications listener error: $e');
                },
              ),
        );

        subs.add(
          _firestore
              .collectionGroup('members')
              .where('userId', isEqualTo: uid)
              .snapshots()
              .listen(
                (snap) {
                  if (isCancelled || activeUid != uid) return;
                  memberProjectIds = snap.docs
                      .map((d) => d.reference.parent.parent?.id)
                      .whereType<String>()
                      .toSet();
                  emitIfReady();
                },
                onError: (Object e) {
                  debugPrint('Explore memberships listener error: $e');
                },
              ),
        );

        final rolesCache = <String, List<ExploreRoleEntity>>{};

        subs.add(
          _firestore
              .collection('projects')
              .where('status', whereIn: ['published', 'active'])
              .limit(20)
              .snapshots()
              .listen(
                (snap) async {
                  if (isCancelled || activeUid != uid) return;
                  final generation = ++fetchGeneration;
                  rawProjectDocs = snap.docs;

                  final missingRoleDocs = snap.docs
                      .where((doc) => !rolesCache.containsKey(doc.id))
                      .toList();

                  final rolesFutures = missingRoleDocs.map((doc) async {
                    try {
                      final rolesSnap = await doc.reference
                          .collection('requiredRoles')
                          .get();
                      final parsed = _parseRequiredRolesSnapshot(rolesSnap);
                      rolesCache[doc.id] = parsed;
                      return MapEntry(doc.id, parsed);
                    } catch (_) {
                      return MapEntry(doc.id, const <ExploreRoleEntity>[]);
                    }
                  });

                  final ownerIds = snap.docs
                      .map(
                        (d) =>
                            (d.data()['createdByUserId'] ??
                                    d.data()['ownerId'] ??
                                    '')
                                .toString()
                                .trim(),
                      )
                      .where((id) => id.isNotEmpty)
                      .toSet();

                  final results = await Future.wait([
                    Future.wait(rolesFutures),
                    _fetchPublicProfiles(userIds: ownerIds, cache: userCache),
                  ]);

                  if (isCancelled ||
                      activeUid != uid ||
                      generation != fetchGeneration) {
                    return;
                  }

                  final roleEntries =
                      results[0]
                          as List<MapEntry<String, List<ExploreRoleEntity>>>;
                  rolesByProject = {
                    for (final entry in roleEntries) entry.key: entry.value,
                  };
                  resolvedLeaders =
                      results[1] as Map<String, _PublicUserSummary>;
                  projectsLoaded = true;
                  emitIfReady();
                },
                onError: (Object error, StackTrace stack) {
                  if (!isCancelled) {
                    controller.addError(error, stack);
                  }
                },
              ),
        );
      }

      authSub = _auth.authStateChanges().listen((user) {
        unawaited(bindForUser(user));
      }, onError: controller.addError);

      unawaited(bindForUser(_auth.currentUser));

      controller.onCancel = () async {
        isCancelled = true;
        await authSub?.cancel();
        await clearSubscriptions();
      };
    });
  }

  @override
  Future<List<ExploreProjectModel>> fetchMorePublishedProjects({
    required String lastProjectId,
    int limit = 20,
  }) async {
    final cleanLastId = lastProjectId.trim();
    if (cleanLastId.isEmpty) return const [];

    final lastDoc = await _firestore
        .collection('projects')
        .doc(cleanLastId)
        .get();
    if (!lastDoc.exists) return const [];

    final snap = await _firestore
        .collection('projects')
        .where('status', whereIn: ['published', 'active'])
        .startAfterDocument(lastDoc)
        .limit(limit)
        .get();

    if (snap.docs.isEmpty) return const [];

    final results = <ExploreProjectModel>[];
    for (final doc in snap.docs) {
      final rolesSnap = await doc.reference.collection('requiredRoles').get();
      final roles = _parseRequiredRolesSnapshot(rolesSnap);
      results.add(
        ExploreProjectModel.fromFirestore(
          doc.id,
          doc.data(),
          extraRoles: roles,
        ),
      );
    }
    return results;
  }

  @override
  Stream<ExploreProjectModel?> watchProjectDetails(String projectId) {
    final cleanId = projectId.trim();
    if (cleanId.isEmpty) {
      return Stream.value(null);
    }

    return Stream<ExploreProjectModel?>.multi((controller) {
      var isCancelled = false;
      final subs = <StreamSubscription<dynamic>>[];
      StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? membersSub;
      final userCache = <String, _PublicUserSummary?>{};

      DocumentSnapshot<Map<String, dynamic>>? projectDoc;
      List<ExploreRoleEntity> roles = const [];
      _PublicUserSummary? leaderProfile;
      _UserApplicationSnapshot? userApp;
      List<String> userStack = const [];
      bool isMember = false;
      List<ExploreTeamMemberEntity> teamMembers = const [];
      bool projectLoaded = false;
      bool rolesLoaded = false;
      bool membershipChecked = false;
      String? lastLeaderId;
      var membersWatchAttached = false;
      var detailGeneration = 0;

      Future<void> emitDetail() async {
        if (isCancelled ||
            !projectLoaded ||
            !rolesLoaded ||
            !membershipChecked) {
          return;
        }
        final doc = projectDoc;
        if (doc == null || !doc.exists || doc.data() == null) {
          controller.add(null);
          return;
        }

        final data = doc.data()!;
        final ownerId = (data['createdByUserId'] ?? data['ownerId'] ?? '')
            .toString()
            .trim();
        final uid = _auth.currentUser?.uid ?? '';
        final effectiveIsMember =
            isMember || (uid.isNotEmpty && ownerId == uid);

        controller.add(
          ExploreProjectModel.fromFirestore(
            doc.id,
            data,
            extraRoles: roles,
            resolvedLeaderName: leaderProfile?.displayName,
            resolvedLeaderPhotoUrl: leaderProfile?.photoUrl,
            resolvedLeaderRole: leaderProfile?.role,
            resolvedLeaderVerified: leaderProfile?.isVerified,
            currentUserStack: userStack,
            isCurrentUserMember: effectiveIsMember,
            userApplicationId: userApp?.id,
            userApplicationStatus: userApp?.status,
            userApplicationRole: userApp?.roleTitle,
            teamMembers: teamMembers,
          ),
        );
      }

      void attachMembersListenerIfAllowed(String ownerId) {
        final uid = _auth.currentUser?.uid ?? '';
        final allowed = isMember || (uid.isNotEmpty && ownerId == uid);
        if (!allowed || membersWatchAttached) return;
        membersWatchAttached = true;

        membersSub = _firestore
            .collection('projects')
            .doc(cleanId)
            .collection('members')
            .snapshots()
            .listen(
              (snap) async {
                if (isCancelled) return;
                final gen = ++detailGeneration;
                final memberIds = snap.docs.map((d) => d.id).toSet();
                final profiles = await _fetchPublicProfiles(
                  userIds: memberIds,
                  cache: userCache,
                );
                if (isCancelled || gen != detailGeneration) return;
                teamMembers =
                    snap.docs.map((doc) {
                      final mData = doc.data();
                      final profile = profiles[doc.id];
                      final name = profile?.displayName ?? 'Project Member';
                      return ExploreTeamMemberEntity(
                        userId: doc.id,
                        displayName: name,
                        initials: _buildInitials(name),
                        role: (mData['role'] ?? 'Member').toString().trim(),
                        leadershipRole: (mData['leadershipRole'] ?? 'member')
                            .toString()
                            .trim(),
                        photoUrl: profile?.photoUrl,
                        isVerified: profile?.isVerified ?? false,
                      );
                    }).toList()..sort((a, b) {
                      final aRank = a.isLeader ? 0 : (a.isCoLeader ? 1 : 2);
                      final bRank = b.isLeader ? 0 : (b.isCoLeader ? 1 : 2);
                      if (aRank != bRank) return aRank.compareTo(bRank);
                      return a.displayName.toLowerCase().compareTo(
                        b.displayName.toLowerCase(),
                      );
                    });
                await emitDetail();
              },
              onError: (Object e) {
                debugPrint('Explore detail members listener error: $e');
              },
            );
      }

      Future<void> checkMembership(String ownerId) async {
        final uid = _auth.currentUser?.uid ?? '';
        if (uid.isEmpty) {
          isMember = false;
          membershipChecked = true;
          return;
        }
        if (ownerId == uid) {
          isMember = true;
          membershipChecked = true;
          attachMembersListenerIfAllowed(ownerId);
          return;
        }
        try {
          final memberDoc = await _firestore
              .collection('projects')
              .doc(cleanId)
              .collection('members')
              .doc(uid)
              .get();
          isMember = memberDoc.exists;
        } on FirebaseException catch (e) {
          // firestore.rules denies reading members/{uid} when not a member.
          if (e.code == 'permission-denied') {
            isMember = false;
          } else {
            rethrow;
          }
        }
        membershipChecked = true;
        attachMembersListenerIfAllowed(ownerId);
      }

      final uid = _auth.currentUser?.uid ?? '';
      if (uid.isNotEmpty) {
        subs.add(
          _firestore.collection('users').doc(uid).snapshots().listen((doc) {
            if (isCancelled) return;
            final data = doc.data();
            userStack = data == null
                ? const []
                : _parseStringList(data['skills'] ?? data['techStack']);
            unawaited(emitDetail());
          }, onError: (_) {}),
        );

        subs.add(
          _firestore
              .collection('applications')
              .where('applicantId', isEqualTo: uid)
              .snapshots()
              .listen((snap) {
                if (isCancelled) return;
                _UserApplicationSnapshot? matched;
                for (final doc in snap.docs) {
                  final data = doc.data();
                  if ((data['projectId'] ?? '').toString().trim() != cleanId) {
                    continue;
                  }
                  final candidate = _UserApplicationSnapshot(
                    id: doc.id,
                    projectId: cleanId,
                    status: (data['status'] ?? 'pending').toString().trim(),
                    roleTitle: (data['roleTitle'] ?? '').toString().trim(),
                    timestamp: ExploreProjectModel.parseDate(
                      data['reviewedAt'] ?? data['createdAt'],
                    ),
                  );
                  if (matched == null ||
                      _applicationPriority(candidate.status) >
                          _applicationPriority(matched.status)) {
                    matched = candidate;
                  }
                }
                userApp = matched;
                unawaited(emitDetail());
              }, onError: (_) {}),
        );
      }

      final projectRef = _firestore.collection('projects').doc(cleanId);
      subs.add(
        projectRef.snapshots().listen(
          (doc) async {
            if (isCancelled) return;
            projectDoc = doc;
            projectLoaded = true;
            if (!doc.exists || doc.data() == null) {
              membershipChecked = true;
              await emitDetail();
              return;
            }
            final data = doc.data()!;
            final ownerId = (data['createdByUserId'] ?? data['ownerId'] ?? '')
                .toString()
                .trim();

            if (ownerId.isNotEmpty && ownerId != lastLeaderId) {
              lastLeaderId = ownerId;
              final profiles = await _fetchPublicProfiles(
                userIds: {ownerId},
                cache: userCache,
              );
              leaderProfile = profiles[ownerId];
            }

            if (!membershipChecked) {
              try {
                await checkMembership(ownerId);
              } catch (_) {
                membershipChecked = true;
              }
            } else {
              attachMembersListenerIfAllowed(ownerId);
            }
            await emitDetail();
          },
          onError: (Object error, StackTrace stack) {
            if (isCancelled) return;
            if (error is FirebaseException &&
                error.code == 'permission-denied') {
              controller.addError(
                Exception('This project is private or no longer available.'),
                stack,
              );
            } else {
              controller.addError(error, stack);
            }
          },
        ),
      );

      subs.add(
        projectRef
            .collection('requiredRoles')
            .snapshots()
            .listen(
              (snap) {
                if (isCancelled) return;
                roles = _parseRequiredRolesSnapshot(snap);
                rolesLoaded = true;
                unawaited(emitDetail());
              },
              onError: (_) {
                if (isCancelled) return;
                roles = const [];
                rolesLoaded = true;
                unawaited(emitDetail());
              },
            ),
      );

      controller.onCancel = () async {
        isCancelled = true;
        await membersSub?.cancel();
        for (final sub in subs) {
          await sub.cancel();
        }
      };
    });
  }

  @override
  Future<void> submitApplication(ApplicationModel application) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      throw Exception('You must be logged in to submit an application.');
    }

    final projectId = application.projectId.trim();
    if (projectId.isEmpty || projectId.startsWith('demo_')) {
      throw Exception('This project is unavailable for applications.');
    }

    final uid = currentUser.uid;
    final projectRef = _firestore.collection('projects').doc(projectId);
    final projectSnap = await projectRef.get();
    if (!projectSnap.exists || projectSnap.data() == null) {
      throw Exception('This project could not be found.');
    }

    final projectData = projectSnap.data()!;
    final ownerId =
        (projectData['createdByUserId'] ?? projectData['ownerId'] ?? '')
            .toString()
            .trim();
    if (ownerId == uid) {
      throw Exception('You cannot apply to your own project.');
    }

    final status = (projectData['status'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final recruitmentStatus = (projectData['recruitmentStatus'] ?? 'open')
        .toString()
        .trim()
        .toLowerCase();
    final accepting = projectData['acceptingApplications'] != false;
    if (!{'published', 'active'}.contains(status) ||
        !accepting ||
        recruitmentStatus == 'closed' ||
        recruitmentStatus == 'paused') {
      throw Exception('Applications for this project are closed.');
    }

    final opensAt = ExploreProjectModel.parseDate(
      projectData['recruitmentOpensAt'],
    );
    final now = DateTime.now().toUtc();
    if (opensAt != null && now.isBefore(opensAt.toUtc())) {
      throw Exception('Applications for this project have not opened yet.');
    }
    final deadline = ExploreProjectModel.parseDate(
      projectData['recruitmentDeadline'] ?? projectData['applicationDeadline'],
    );
    if (deadline != null && !now.isBefore(deadline.toUtc())) {
      throw Exception('The application deadline for this project has passed.');
    }

    if (projectData['totalOpenSeats'] is num &&
        (projectData['totalOpenSeats'] as num).toInt() <= 0) {
      throw Exception('This project has no remaining open seats.');
    }

    try {
      final memberSnap = await projectRef.collection('members').doc(uid).get();
      if (memberSnap.exists) {
        throw Exception('You are already a member of this project.');
      }
    } on FirebaseException catch (e) {
      // firestore.rules denies reading members/{uid} when user is not a member.
      if (e.code != 'permission-denied') {
        rethrow;
      }
    }

    final existingApps = await _firestore
        .collection('applications')
        .where('applicantId', isEqualTo: uid)
        .get();
    final hasDuplicate = existingApps.docs.any((doc) {
      final data = doc.data();
      if ((data['projectId'] ?? '').toString().trim() != projectId) {
        return false;
      }
      final appStatus = (data['status'] ?? 'pending')
          .toString()
          .trim()
          .toLowerCase();
      return appStatus == 'pending' || appStatus == 'accepted';
    });
    if (hasDuplicate) {
      throw Exception(
        'You already have an active application for this project.',
      );
    }

    final deterministicId = '${projectId}_$uid';
    final appRef = _firestore.collection('applications').doc(deterministicId);
    await _firestore.runTransaction((transaction) async {
      final existingDoc = await transaction.get(appRef);
      if (existingDoc.exists) {
        final existingStatus = (existingDoc.data()?['status'] ?? 'pending')
            .toString()
            .trim()
            .toLowerCase();
        if (existingStatus == 'pending' || existingStatus == 'accepted') {
          throw Exception(
            'You already have an active application for this project.',
          );
        }
      }
      transaction.set(appRef, application.toFirestore(uid));
    });
    if (getIt.isRegistered<NotificationOutboxService>()) {
      unawaited(
        getIt<NotificationOutboxService>().enqueueAndFlush(
          eventId: 'app_created_${appRef.id}',
          endpoint: '/events/application-created',
          payload: {
            'applicationId': appRef.id,
            'eventType': 'application_created',
          },
        ),
      );
    }
  }

  @override
  Future<ApplicationWorkspaceResolution> resolveProjectWorkspace(
    String projectId,
  ) async {
    final uid = _auth.currentUser?.uid ?? '';
    if (uid.isEmpty) {
      return const ApplicationWorkspaceResolution(
        status: WorkspaceAccessStatus.unauthenticated,
        message: 'Sign in to open the project workspace.',
      );
    }

    final cleanProjectId = projectId.trim();
    if (cleanProjectId.isEmpty) {
      return const ApplicationWorkspaceResolution(
        status: WorkspaceAccessStatus.projectUnavailable,
        message: 'Project reference is missing.',
      );
    }

    try {
      final projectRef = _firestore.collection('projects').doc(cleanProjectId);
      final memberDoc = await projectRef.collection('members').doc(uid).get();
      if (!memberDoc.exists || memberDoc.data() == null) {
        return const ApplicationWorkspaceResolution(
          status: WorkspaceAccessStatus.membershipMissing,
          message: 'Your membership record for this project is not active yet.',
        );
      }

      final projectDoc = await projectRef.get();
      if (!projectDoc.exists || projectDoc.data() == null) {
        return const ApplicationWorkspaceResolution(
          status: WorkspaceAccessStatus.projectUnavailable,
          message: 'This project could not be found.',
        );
      }

      Map<String, dynamic> membersMap = {
        uid: {
          ...memberDoc.data()!,
          'userId': memberDoc.data()!['userId'] ?? uid,
        },
      };
      try {
        final membersSnap = await projectRef.collection('members').get();
        membersMap = {
          for (final doc in membersSnap.docs)
            doc.id: {...doc.data(), 'userId': doc.data()['userId'] ?? doc.id},
        };
      } catch (_) {}

      Map<String, dynamic> rolesMap = const {};
      try {
        final rolesSnap = await projectRef.collection('requiredRoles').get();
        rolesMap = {for (final doc in rolesSnap.docs) doc.id: doc.data()};
      } catch (_) {}

      final workspace = ProjectWorkspaceModel.fromMap({
        ...projectDoc.data()!,
        'id': projectDoc.id,
        'members': membersMap,
        'requiredRoles': rolesMap,
      });

      final membership = workspace.members[uid];
      final isLeader =
          workspace.createdByUserId == uid ||
          membership?.role == 'leader' ||
          membership?.leadershipRole == 'leader' ||
          membership?.leadershipRole == 'coLeader';

      return ApplicationWorkspaceResolution(
        status: WorkspaceAccessStatus.granted,
        project: workspace,
        isLeader: isLeader,
      );
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        return const ApplicationWorkspaceResolution(
          status: WorkspaceAccessStatus.membershipMissing,
          message:
              'You do not have active workspace membership for this project.',
        );
      }
      return ApplicationWorkspaceResolution(
        status: WorkspaceAccessStatus.membershipMissing,
        message: 'Unable to verify project membership: ${e.message ?? e.code}',
      );
    } catch (e) {
      return ApplicationWorkspaceResolution(
        status: WorkspaceAccessStatus.membershipMissing,
        message: 'Unable to verify project membership: $e',
      );
    }
  }
}
