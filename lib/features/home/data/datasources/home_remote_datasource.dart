import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:t2mna/core/network/connectivity_service.dart';
import 'package:t2mna/core/network/network_error_classifier.dart';
import 'package:t2mna/features/home/data/models/home_application_model.dart';
import 'package:t2mna/features/home/data/models/home_project_model.dart';
import 'package:t2mna/features/home/domain/entities/home_project_entity.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/data/models/workspace_handoff.dart';
import 'package:t2mna/features/task_management/data/models/project_task_model.dart';

abstract class HomeRemoteDataSource {
  Stream<HomeSummaryEntity> watchHomeData();
  Stream<HomeApplicationItem?> watchApplication(String applicationId);
  Future<ApplicationWorkspaceResolution> resolveApplicationWorkspace(
    String projectId,
  );
  Future<void> publishDraft(String projectId);
}

@Injectable(as: HomeRemoteDataSource)
class HomeRemoteDataSourceImpl implements HomeRemoteDataSource {
  HomeRemoteDataSourceImpl({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
    this.connectivity,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  final ConnectivityService? connectivity;

  Future<T> _read<T>(Future<T> Function() action) =>
      connectivity?.runRead(action) ?? action();

  static String buildInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'D';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }

  static List<String> parseStringList(dynamic raw) {
    if (raw == null) return const [];
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    if (raw is Map) {
      final result = <String>[];
      raw.forEach((key, value) {
        if (value is List) {
          result.addAll(
            value.map((e) => e.toString().trim()).where((e) => e.isNotEmpty),
          );
        } else if (value == true) {
          result.add(key.toString().trim());
        } else if (value != null && value.toString().trim().isNotEmpty) {
          result.add(value.toString().trim());
        }
      });
      return result;
    }
    return const [];
  }

  Future<Map<String, HomeProjectPreview>> _fetchProjectPreviews({
    required Set<String> projectIds,
    required Map<String, HomeProjectPreview?> cache,
  }) async {
    final missing = projectIds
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
          final snapshot = await _read(
            () => _firestore
                .collection('projects')
                .where(FieldPath.documentId, whereIn: chunk)
                .get(),
          );
          final foundIds = <String>{};
          for (final doc in snapshot.docs) {
            foundIds.add(doc.id);
            cache[doc.id] = HomeApplicationModel.projectPreviewFromFirestore(
              doc.id,
              doc.data(),
            );
          }
          for (final id in chunk) {
            if (!foundIds.contains(id)) {
              cache[id] = null;
            }
          }
        } catch (e) {
          // A transient outage affects the whole batch. Leave entries uncached
          // so a later refresh can resolve them without a burst of individual reads.
          if (NetworkErrorClassifier.classify(e).isRetryable) continue;
          // If one project in the batch is unreadable (e.g. deleted or private draft),
          // fall back to safe individual reads so valid projects still resolve.
          debugPrint('Batch project preview fallback: $e');
          await Future.wait(
            chunk.map((id) async {
              try {
                final doc = await _read(
                  () => _firestore.collection('projects').doc(id).get(),
                );
                if (doc.exists && doc.data() != null) {
                  cache[id] = HomeApplicationModel.projectPreviewFromFirestore(
                    doc.id,
                    doc.data()!,
                  );
                } else {
                  cache[id] = null;
                }
              } catch (error) {
                if (!NetworkErrorClassifier.classify(error).isRetryable) {
                  cache[id] = null;
                }
              }
            }),
          );
        }
      }
    }

    return {
      for (final id in projectIds)
        if (cache[id] != null) id: cache[id]!,
    };
  }

  @override
  Stream<HomeSummaryEntity> watchHomeData() {
    return Stream<HomeSummaryEntity>.multi((controller) {
      var isCancelled = false;
      String? activeUid;
      StreamSubscription<User?>? authSub;
      StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? featuredSub;
      var featuredLimit = 20;
      var featuredPageSize = 0;
      var featuredGeneration = 0;
      var legacyScanStarted = false;
      List<HomeProjectEntity> datedProjects = const [];
      List<HomeProjectEntity> legacyProjects = const [];
      late void Function(String, int) watchFeatured;

      final rootSubs = <StreamSubscription<dynamic>>[];
      final projectSubs = <String, List<StreamSubscription<dynamic>>>{};

      // Per-user live state (reset completely whenever authenticated user changes).
      var userLoaded = false;
      var appsLoaded = false;
      var membershipsLoaded = false;
      var createdProjectsLoaded = false;
      var publishedProjectsLoaded = false;

      String userName = 'Developer';
      String? userPhotoUrl;
      List<String> userStack = const [];

      List<HomeProjectEntity> publishedProjects = const [];
      List<HomePersonRecommendation> peopleRecommendations = const [];
      List<HomeApplicationItem> rawApplications = const [];
      final projectPreviewCache = <String, HomeProjectPreview?>{};
      Map<String, HomeProjectPreview> resolvedPreviews = const {};
      var previewFetchGeneration = 0;

      Set<String> memberProjectIds = <String>{};
      Set<String> createdProjectIds = <String>{};
      Set<String> trackedProjectIds = <String>{};

      final projectRecords = <String, _ProjectRecord>{};
      final tasksByProject = <String, List<ProjectTaskModel>>{};
      final handoffsByProject = <String, List<WorkspaceHandoff>>{};
      final tasksLoadedByProject = <String, bool>{};
      final handoffsLoadedByProject = <String, bool>{};

      String? featuredProjectsError;
      String? applicationsError;
      String? projectsError;
      String? tasksError;
      String? handoffsError;

      Future<void> clearUserSubscriptions() async {
        featuredGeneration++;
        await featuredSub?.cancel();
        featuredSub = null;
        for (final sub in rootSubs) {
          await sub.cancel();
        }
        rootSubs.clear();

        for (final subs in projectSubs.values) {
          for (final sub in subs) {
            await sub.cancel();
          }
        }
        projectSubs.clear();
      }

      void resetUserState() {
        userLoaded = false;
        appsLoaded = false;
        membershipsLoaded = false;
        createdProjectsLoaded = false;
        publishedProjectsLoaded = false;
        userName = 'Developer';
        userPhotoUrl = null;
        userStack = const [];
        publishedProjects = const [];
        datedProjects = const [];
        legacyProjects = const [];
        featuredLimit = 20;
        featuredPageSize = 0;
        legacyScanStarted = false;
        peopleRecommendations = const [];
        rawApplications = const [];
        projectPreviewCache.clear();
        resolvedPreviews = const {};
        previewFetchGeneration++;
        memberProjectIds = <String>{};
        createdProjectIds = <String>{};
        trackedProjectIds = <String>{};
        projectRecords.clear();
        tasksByProject.clear();
        handoffsByProject.clear();
        tasksLoadedByProject.clear();
        handoffsLoadedByProject.clear();
        featuredProjectsError = null;
        applicationsError = null;
        projectsError = null;
        tasksError = null;
        handoffsError = null;
      }

      void emitIfReady() {
        if (isCancelled) return;
        final uid = activeUid;
        if (uid == null || uid.isEmpty) {
          controller.add(
            HomeSummaryEntity.compose(
              isSignedIn: false,
              currentUserId: '',
              userName: 'Guest',
              userInitials: 'G',
              applications: const [],
              memberProjects: const [],
              tasksByProject: const {},
              handoffsByProject: const {},
              draftProjects: const [],
            ),
          );
          return;
        }

        if (!userLoaded ||
            !appsLoaded ||
            !membershipsLoaded ||
            !createdProjectsLoaded ||
            !publishedProjectsLoaded) {
          return;
        }

        for (final projectId in trackedProjectIds) {
          final record = projectRecords[projectId];
          if (record == null || !record.projectLoaded) return;
          if (!record.isMissing && !record.isDraft) {
            if (!record.membersLoaded ||
                tasksLoadedByProject[projectId] != true ||
                handoffsLoadedByProject[projectId] != true) {
              return;
            }
          } else if (!record.isMissing &&
              record.isDraft &&
              !record.requiredRolesLoaded) {
            return;
          }
        }

        // Enrich applications with latest live project previews or active project data.
        final enrichedApps = rawApplications.map((app) {
          final liveRecord = projectRecords[app.projectId];
          if (liveRecord != null &&
              liveRecord.projectData != null &&
              !liveRecord.isMissing) {
            return app.withProjectPreview(
              HomeApplicationModel.projectPreviewFromFirestore(
                app.projectId,
                liveRecord.projectData!,
              ),
            );
          }
          return app.withProjectPreview(resolvedPreviews[app.projectId]);
        }).toList();

        final activeWorkspaces = <ProjectWorkspaceModel>[];
        final drafts = <HomeProjectEntity>[];

        for (final projectId in trackedProjectIds) {
          final record = projectRecords[projectId];
          if (record == null ||
              record.isMissing ||
              record.projectData == null) {
            continue;
          }
          final data = record.projectData!;
          if (record.isDraft) {
            final ownerId = (data['createdByUserId'] ?? data['ownerId'] ?? '')
                .toString()
                .trim();
            if (ownerId == uid) {
              drafts.add(
                HomeProjectModel.fromFirestore(projectId, {
                  ...data,
                  'requiredRoles': record.requiredRoles,
                }),
              );
            }
          } else {
            activeWorkspaces.add(
              ProjectWorkspaceModel.fromMap({
                ...data,
                'id': projectId,
                'members': record.members,
                'requiredRoles': const <String, dynamic>{},
              }),
            );
          }
        }

        // Expand the live window only when exclusions leave fewer than four
        // candidates. A fixed window can hide older eligible projects.
        final eligible = HomeSummaryEntity.selectFeaturedProjects(
          publishedProjects: datedProjects,
          currentUserId: uid,
          memberProjectIds: memberProjectIds,
          appliedProjectIds: rawApplications.map((a) => a.projectId).toSet(),
          userStack: userStack,
        );
        if (eligible.length < 4 && featuredPageSize == featuredLimit) {
          watchFeatured(uid, featuredLimit * 2);
        } else if (eligible.length < 4 &&
            publishedProjectsLoaded &&
            !legacyScanStarted &&
            featuredPageSize < featuredLimit &&
            featuredProjectsError == null) {
          legacyScanStarted = true;
          final generation = featuredGeneration;
          unawaited(() async {
            try {
              // orderBy(createdAt) omits legacy documents without that field.
              // Scan by document ID only when dated results cannot fill the row.
              QueryDocumentSnapshot<Map<String, dynamic>>? cursor;
              final found = <HomeProjectEntity>[];
              while (!isCancelled &&
                  activeUid == uid &&
                  generation == featuredGeneration) {
                var query = _firestore
                    .collection('projects')
                    .where('status', whereIn: ['published', 'active'])
                    .orderBy(FieldPath.documentId)
                    .limit(50);
                if (cursor != null) query = query.startAfterDocument(cursor);
                final page = await query.get();
                if (page.docs.isEmpty) break;
                for (final doc in page.docs) {
                  final data = doc.data();
                  if (data['createdAt'] == null) {
                    found.add(HomeProjectModel.fromFirestore(doc.id, data));
                  }
                }
                cursor = page.docs.last;
                if (page.docs.length < 50) break;
              }
              if (isCancelled ||
                  activeUid != uid ||
                  generation != featuredGeneration) {
                return;
              }
              legacyProjects = found;
              publishedProjects = [...datedProjects, ...legacyProjects];
              emitIfReady();
            } catch (error) {
              if (isCancelled || activeUid != uid) return;
              debugPrint('Home legacy projects fetch error: $error');
              featuredProjectsError =
                  'Some older projects could not be loaded.';
              emitIfReady();
            }
          }());
        }

        controller.add(
          HomeSummaryEntity.compose(
            isSignedIn: true,
            currentUserId: uid,
            userName: userName,
            userInitials: buildInitials(userName),
            userPhotoUrl: userPhotoUrl,
            applications: enrichedApps,
            memberProjects: activeWorkspaces,
            tasksByProject: Map<String, List<ProjectTaskModel>>.unmodifiable(
              tasksByProject,
            ),
            handoffsByProject: Map<String, List<WorkspaceHandoff>>.unmodifiable(
              handoffsByProject,
            ),
            draftProjects: drafts,
            publishedProjects: publishedProjects,
            peopleRecommendations: peopleRecommendations,
            userStack: userStack,
            sectionErrors: HomeSectionErrors(
              featuredProjectsError: featuredProjectsError,
              applicationsError: applicationsError,
              projectsError: projectsError,
              tasksError: tasksError,
              handoffsError: handoffsError,
            ),
          ),
        );
      }

      void attachProjectTaskAndHandoffListeners(
        String projectId,
        String uid,
        List<StreamSubscription<dynamic>> subs,
      ) {
        if (tasksLoadedByProject.containsKey(projectId)) return;
        tasksLoadedByProject[projectId] = false;
        handoffsLoadedByProject[projectId] = false;

        final projectRef = _firestore.collection('projects').doc(projectId);

        // Personal tasks only (`assigneeId == uid`) — avoids subscribing to the full
        // task collection of every project while obeying `isMember(projectId)`.
        subs.add(
          projectRef
              .collection('tasks')
              .where('assigneeId', isEqualTo: uid)
              .snapshots()
              .listen(
                (snapshot) {
                  if (isCancelled || activeUid != uid) return;
                  tasksByProject[projectId] = snapshot.docs
                      .map(
                        (doc) =>
                            ProjectTaskModel.fromFirestore(doc.id, doc.data()),
                      )
                      .toList();
                  tasksLoadedByProject[projectId] = true;
                  tasksError = null;
                  emitIfReady();
                },
                onError: (Object error) {
                  if (isCancelled || activeUid != uid) return;
                  debugPrint('Home tasks stream error ($projectId): $error');
                  tasksLoadedByProject[projectId] = true;
                  tasksError ??= 'Some task updates could not be loaded.';
                  emitIfReady();
                },
              ),
        );

        // Incoming handoffs for current user only.
        subs.add(
          projectRef
              .collection('handoffs')
              .where('receiverId', isEqualTo: uid)
              .snapshots()
              .listen(
                (snapshot) {
                  if (isCancelled || activeUid != uid) return;
                  handoffsByProject[projectId] = snapshot.docs
                      .map(
                        (doc) =>
                            WorkspaceHandoff.fromFirestore(doc.id, doc.data()),
                      )
                      .toList();
                  handoffsLoadedByProject[projectId] = true;
                  handoffsError = null;
                  emitIfReady();
                },
                onError: (Object error) {
                  if (isCancelled || activeUid != uid) return;
                  debugPrint('Home handoffs stream error ($projectId): $error');
                  handoffsLoadedByProject[projectId] = true;
                  handoffsError ??= 'Some handoff updates could not be loaded.';
                  emitIfReady();
                },
              ),
        );
      }

      Future<void> syncTrackedProjects(String uid) async {
        if (isCancelled || activeUid != uid) return;
        if (!membershipsLoaded || !createdProjectsLoaded) return;

        final nextIds = <String>{...memberProjectIds, ...createdProjectIds};
        final removedIds = trackedProjectIds.difference(nextIds);
        final addedIds = nextIds.difference(trackedProjectIds);

        for (final id in removedIds) {
          final subs = projectSubs.remove(id);
          if (subs != null) {
            for (final sub in subs) {
              await sub.cancel();
            }
          }
          projectRecords.remove(id);
          tasksByProject.remove(id);
          handoffsByProject.remove(id);
          tasksLoadedByProject.remove(id);
          handoffsLoadedByProject.remove(id);
        }

        trackedProjectIds = nextIds;

        if (addedIds.isEmpty) {
          emitIfReady();
          return;
        }

        for (final projectId in addedIds) {
          if (isCancelled || activeUid != uid) return;

          final projectRef = _firestore.collection('projects').doc(projectId);
          final record = _ProjectRecord();
          projectRecords[projectId] = record;

          final subs = <StreamSubscription<dynamic>>[];

          subs.add(
            projectRef.snapshots().listen(
              (doc) {
                if (isCancelled || activeUid != uid) return;
                record.projectLoaded = true;
                if (!doc.exists || doc.data() == null) {
                  record.isMissing = true;
                  record.projectData = null;
                } else {
                  record.isMissing = false;
                  record.projectData = doc.data();
                  final status = (doc.data()!['status'] ?? '')
                      .toString()
                      .trim()
                      .toLowerCase();
                  record.isDraft = status == 'draft';
                  if (record.isDraft && !record.requiredRolesListenerAttached) {
                    record.requiredRolesListenerAttached = true;
                    subs.add(
                      projectRef
                          .collection('requiredRoles')
                          .snapshots()
                          .listen(
                            (snapshot) {
                              if (isCancelled || activeUid != uid) return;
                              record.requiredRoles = {
                                for (final roleDoc in snapshot.docs)
                                  roleDoc.id: roleDoc.data(),
                              };
                              record.requiredRolesLoaded = true;
                              emitIfReady();
                            },
                            onError: (Object error) {
                              if (isCancelled || activeUid != uid) return;
                              debugPrint(
                                'Home draft roles stream error ($projectId): $error',
                              );
                              record.requiredRolesLoaded = true;
                              projectsError ??= 'Some draft project roles could not be loaded.';
                              emitIfReady();
                            },
                          ),
                    );
                  } else if (!record.isDraft) {
                    attachProjectTaskAndHandoffListeners(projectId, uid, subs);
                  }
                }
                emitIfReady();
              },
              onError: (Object error) {
                if (isCancelled || activeUid != uid) return;
                debugPrint('Home project doc error ($projectId): $error');
                record.projectLoaded = true;
                record.isMissing = true;
                projectsError ??= 'Some project details could not be loaded.';
                emitIfReady();
              },
            ),
          );

          subs.add(
            projectRef
                .collection('members')
                .snapshots()
                .listen(
                  (snapshot) {
                    if (isCancelled || activeUid != uid) return;
                    record.membersLoaded = true;
                    record.members = {
                      for (final memberDoc in snapshot.docs)
                        memberDoc.id: {
                          ...memberDoc.data(),
                          'userId': memberDoc.data()['userId'] ?? memberDoc.id,
                        },
                    };
                    emitIfReady();
                  },
                  onError: (Object error) {
                    if (isCancelled || activeUid != uid) return;
                    debugPrint(
                      'Home members stream error ($projectId): $error',
                    );
                    record.membersLoaded = true;
                    emitIfReady();
                  },
                ),
          );

          projectSubs[projectId] = subs;
        }
      }

      Future<void> bindForUser(User? user) async {
        final nextUid = user?.uid;
        if (nextUid == activeUid && rootSubs.isNotEmpty) return;

        await clearUserSubscriptions();
        resetUserState();
        activeUid = nextUid;

        if (user == null || nextUid == null || nextUid.isEmpty) {
          emitIfReady();
          return;
        }

        final uid = nextUid;
        userName = user.displayName?.trim().isNotEmpty == true
            ? user.displayName!.trim()
            : (user.email?.split('@').first ?? 'Developer');
        userPhotoUrl =
            (user.photoURL != null && user.photoURL!.trim().isNotEmpty)
            ? user.photoURL!.trim()
            : null;

        // 1. Live user profile listener.
        rootSubs.add(
          _firestore
              .collection('users')
              .doc(uid)
              .snapshots()
              .listen(
                (doc) {
                  if (isCancelled || activeUid != uid) return;
                  if (doc.exists && doc.data() != null) {
                    final uData = doc.data()!;
                    final fullName =
                        (uData['fullName'] ??
                                uData['name'] ??
                                uData['displayName'] ??
                                '')
                            .toString()
                            .trim();
                    if (fullName.isNotEmpty) {
                      userName = fullName;
                    }
                    final rawPhoto =
                        (uData['photoUrl'] ?? uData['profileImage'] ?? '')
                            .toString()
                            .trim();
                    if (rawPhoto.isNotEmpty) {
                      userPhotoUrl = rawPhoto;
                    }
                    userStack = parseStringList(
                      uData['techStack'] ?? uData['skills'],
                    );
                  }
                  userLoaded = true;
                  emitIfReady();
                },
                onError: (Object error) {
                  if (isCancelled || activeUid != uid) return;
                  debugPrint('Home user doc stream error: $error');
                  userLoaded = true;
                  emitIfReady();
                },
              ),
        );

        // 1b. Small bounded one-time public-profile projection for people discovery.
        // Recommendations do not require a permanent real-time Firestore listener.
        unawaited(() async {
          try {
            final snapshot = await _firestore
                .collection('users')
                .limit(24)
                .get()
                .timeout(const Duration(seconds: 8));
            if (isCancelled || activeUid != uid) return;
            final ownSkills = userStack
                .map((skill) => skill.trim().toLowerCase())
                .where((skill) => skill.isNotEmpty)
                .toSet();
            final candidates = <HomePersonRecommendation>[];
            for (final doc in snapshot.docs) {
              if (doc.id == uid) continue;
              final data = doc.data();
              final visibility =
                  (data['profileVisibility'] ?? data['visibility'] ?? 'public')
                      .toString()
                      .trim()
                      .toLowerCase();
              if (visibility == 'private' || data['discoverable'] == false) {
                continue;
              }
              final name =
                  (data['fullName'] ??
                          data['name'] ??
                          data['displayName'] ??
                          '')
                      .toString()
                      .trim();
              if (name.isEmpty) {
                continue;
              }
              final skills = parseStringList(
                data['skills'] ?? data['techStack'],
              );
              final shared = skills
                  .where((skill) => ownSkills.contains(skill.toLowerCase()))
                  .toList();
              final reason = shared.isNotEmpty
                  ? 'Suggested because you share ${shared.take(2).join(' and ')}.'
                  : skills.isNotEmpty && ownSkills.isNotEmpty
                  ? 'Suggested for complementary ${skills.take(2).join(' and ')} skills.'
                  : '';
              candidates.add(
                HomePersonRecommendation(
                  userId: doc.id,
                  displayName: name,
                  initials: buildInitials(name),
                  photoUrl:
                      (data['photoUrl'] ?? data['profileImage'] ?? '')
                          .toString()
                          .trim()
                          .isEmpty
                      ? null
                      : (data['photoUrl'] ?? data['profileImage'])
                            .toString()
                            .trim(),
                  primaryRole: (data['role'] ?? data['discipline'] ?? '')
                      .toString()
                      .trim(),
                  skills: skills.take(4).toList(),
                  bio: (data['bio'] ?? '').toString().trim(),
                  experienceLevel: (data['level'] ?? '').toString().trim(),
                  reason: reason,
                ),
              );
            }
            candidates.sort((a, b) {
              final aShared = a.skills
                  .where((s) => ownSkills.contains(s.toLowerCase()))
                  .length;
              final bShared = b.skills
                  .where((s) => ownSkills.contains(s.toLowerCase()))
                  .length;
              return bShared.compareTo(aShared);
            });
            peopleRecommendations = candidates.take(6).toList();
            emitIfReady();
          } catch (error) {
            debugPrint('Home people fetch error: $error');
          }
        }());

        // 2. Live applications listener scoped strictly to applicantId == uid.
        rootSubs.add(
          _firestore
              .collection('applications')
              .where('applicantId', isEqualTo: uid)
              .snapshots()
              .listen(
                (snapshot) async {
                  if (isCancelled || activeUid != uid) return;
                  final parsed = snapshot.docs
                      .map(
                        (doc) => HomeApplicationModel.fromFirestore(
                          doc.id,
                          doc.data(),
                        ),
                      )
                      .toList();
                  rawApplications = parsed;
                  applicationsError = null;

                  final generation = ++previewFetchGeneration;
                  final neededIds = parsed
                      .map((a) => a.projectId)
                      .where((id) => id.isNotEmpty)
                      .toSet();
                  final fetched = await _fetchProjectPreviews(
                    projectIds: neededIds,
                    cache: projectPreviewCache,
                  );
                  if (isCancelled ||
                      activeUid != uid ||
                      generation != previewFetchGeneration) {
                    return;
                  }
                  resolvedPreviews = fetched;
                  appsLoaded = true;
                  emitIfReady();
                },
                onError: (Object error) {
                  if (isCancelled || activeUid != uid) return;
                  debugPrint('Home applications stream error: $error');
                  applicationsError =
                      'Unable to load your applications right now.';
                  appsLoaded = true;
                  emitIfReady();
                },
              ),
        );

        // 3. Live project memberships listener.
        rootSubs.add(
          _firestore
              .collectionGroup('members')
              .where('userId', isEqualTo: uid)
              .snapshots()
              .listen(
                (snapshot) {
                  if (isCancelled || activeUid != uid) return;
                  memberProjectIds = snapshot.docs
                      .map((d) => d.reference.parent.parent?.id)
                      .whereType<String>()
                      .toSet();
                  membershipsLoaded = true;
                  projectsError = null;
                  unawaited(syncTrackedProjects(uid));
                },
                onError: (Object error) {
                  if (isCancelled || activeUid != uid) return;
                  debugPrint('Home memberships stream error: $error');
                  membershipsLoaded = true;
                  projectsError = 'Unable to load your project memberships.';
                  unawaited(syncTrackedProjects(uid));
                },
              ),
        );

        // 4. Live created projects listener (catches owned drafts & projects).
        rootSubs.add(
          _firestore
              .collection('projects')
              .where('createdByUserId', isEqualTo: uid)
              .snapshots()
              .listen(
                (snapshot) {
                  if (isCancelled || activeUid != uid) return;
                  createdProjectIds = snapshot.docs.map((d) => d.id).toSet();
                  createdProjectsLoaded = true;
                  unawaited(syncTrackedProjects(uid));
                },
                onError: (Object error) {
                  if (isCancelled || activeUid != uid) return;
                  debugPrint('Home created projects stream error: $error');
                  createdProjectsLoaded = true;
                  unawaited(syncTrackedProjects(uid));
                },
              ),
        );

        watchFeatured(uid, 20);
      }

      watchFeatured = (String uid, int limit) {
        final generation = ++featuredGeneration;
        featuredLimit = limit;
        featuredPageSize = 0;
        unawaited(featuredSub?.cancel());
        featuredSub = _firestore
            .collection('projects')
            .where('status', whereIn: ['published', 'active'])
            .orderBy('createdAt', descending: true)
            .limit(limit)
            .snapshots()
            .listen(
              (snapshot) {
                if (isCancelled ||
                    activeUid != uid ||
                    generation != featuredGeneration) {
                  return;
                }
                datedProjects = snapshot.docs
                    .map(
                      (doc) =>
                          HomeProjectModel.fromFirestore(doc.id, doc.data()),
                    )
                    .toList();
                publishedProjects = [...datedProjects, ...legacyProjects];
                featuredPageSize = snapshot.docs.length;
                featuredProjectsError = null;
                publishedProjectsLoaded = true;
                emitIfReady();
              },
              onError: (Object error) {
                if (isCancelled ||
                    activeUid != uid ||
                    generation != featuredGeneration) {
                  return;
                }
                debugPrint('Home published projects stream error: $error');
                featuredProjectsError =
                    'Featured opportunities could not be loaded.';
                publishedProjectsLoaded = true;
                emitIfReady();
              },
            );
      };

      authSub = _auth.authStateChanges().listen((user) {
        unawaited(bindForUser(user));
      }, onError: controller.addError);

      // Trigger immediately with currentUser in case authStateChanges takes a tick.
      unawaited(bindForUser(_auth.currentUser));

      controller.onCancel = () async {
        isCancelled = true;
        await authSub?.cancel();
        await clearUserSubscriptions();
      };
    });
  }

  @override
  Stream<HomeApplicationItem?> watchApplication(String applicationId) {
    final cleanId = applicationId.trim();
    if (cleanId.isEmpty) {
      return Stream.value(null);
    }

    final previewCache = <String, HomeProjectPreview?>{};
    return _firestore
        .collection('applications')
        .doc(cleanId)
        .snapshots()
        .asyncMap((doc) async {
          if (!doc.exists || doc.data() == null) return null;
          final uid = _auth.currentUser?.uid ?? '';
          final item = HomeApplicationModel.fromFirestore(doc.id, doc.data()!);
          if (uid.isNotEmpty &&
              item.applicantId.isNotEmpty &&
              item.applicantId != uid) {
            return null;
          }
          if (item.projectId.isNotEmpty) {
            final previews = await _fetchProjectPreviews(
              projectIds: {item.projectId},
              cache: previewCache,
            );
            return item.withProjectPreview(previews[item.projectId]);
          }
          return item;
        });
  }

  @override
  Future<ApplicationWorkspaceResolution> resolveApplicationWorkspace(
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
        message: 'Project reference is missing for this application.',
      );
    }

    try {
      final projectRef = _firestore.collection('projects').doc(cleanProjectId);
      final memberDoc = await projectRef.collection('members').doc(uid).get();
      if (!memberDoc.exists || memberDoc.data() == null) {
        return const ApplicationWorkspaceResolution(
          status: WorkspaceAccessStatus.membershipMissing,
          message: 'Your membership record for this project is not active yet or has been removed.',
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
    } catch (e) {
      return ApplicationWorkspaceResolution(
        status: WorkspaceAccessStatus.membershipMissing,
        message: 'Unable to verify project membership: $e',
      );
    }
  }

  @override
  Future<void> publishDraft(String projectId) async {
    await _firestore.collection('projects').doc(projectId).update({
      'status': 'published',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

class _ProjectRecord {
  bool projectLoaded = false;
  bool membersLoaded = false;
  bool isMissing = false;
  bool isDraft = false;
  bool requiredRolesLoaded = false;
  bool requiredRolesListenerAttached = false;
  Map<String, dynamic>? projectData;
  Map<String, dynamic> members = <String, dynamic>{};
  Map<String, dynamic> requiredRoles = <String, dynamic>{};
}
