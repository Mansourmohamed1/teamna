import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../domain/entities/home_project_entity.dart';
import '../../domain/entities/home_summary_entity.dart';
import '../models/home_project_model.dart';

abstract class HomeRemoteDataSource {
  Stream<HomeSummaryEntity> watchHomeData();
  Future<void> publishDraft(String projectId);
}

@Injectable(as: HomeRemoteDataSource)
class HomeRemoteDataSourceImpl implements HomeRemoteDataSource {
  final FirebaseFirestore firestore = FirebaseFirestore.instance;
  final FirebaseAuth auth = FirebaseAuth.instance;

  String buildInitials(String name) {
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

  List<String> parseStringList(dynamic raw) {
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

  @override
  Stream<HomeSummaryEntity> watchHomeData() {
    return firestore.collection('projects').snapshots().asyncMap((
        projectsSnapshot,
        ) async {
      final user = auth.currentUser;
      final uid = user?.uid ?? '';
      String userName = user?.displayName?.trim().isNotEmpty == true
          ? user!.displayName!.trim()
          : (user?.email?.split('@').first ?? 'Developer');
      String? userPhotoUrl =
      (user?.photoURL != null && user!.photoURL!.trim().isNotEmpty)
          ? user.photoURL!.trim()
          : null;
      List<String> userStack = const [];
      List<String> createdProjectsIds = const [];

      if (uid.isNotEmpty) {
        try {
          final userDoc = await firestore.collection('users').doc(uid).get();
          if (userDoc.exists && userDoc.data() != null) {
            final uData = userDoc.data()!;
            final fullName =
            (uData['name'] ??
                uData['fullName'] ??
                uData['displayName'] ??
                '')
                .toString()
                .trim();
            if (fullName.isNotEmpty) {
              userName = fullName;
            }
            final rawPhoto = (uData['photoUrl'] ?? uData['profileImage'] ?? '')
                .toString()
                .trim();
            if (rawPhoto.isNotEmpty) {
              userPhotoUrl = rawPhoto;
            }
            userStack = parseStringList(uData['techStack'] ?? uData['skills']);
            createdProjectsIds = parseStringList(uData['createdProjects']);
          }
        } catch (e) {
          debugPrint('Home user doc read skipped: $e');
        }
      }

      final publishedDocs = projectsSnapshot.docs.where((doc) {
        final status = (doc.data()['status'] ?? 'published')
            .toString()
            .toLowerCase();
        return status == 'published';
      }).toList();

      final draftDocs = projectsSnapshot.docs.where((doc) {
        final data = doc.data();
        final status = (data['status'] ?? '').toString().toLowerCase();
        final ownerId = (data['createdByUserId'] ?? data['ownerId'] ?? '')
            .toString();
        final isMine =
            (uid.isNotEmpty && ownerId == uid) ||
                createdProjectsIds.contains(doc.id);
        return status == 'draft' && isMine;
      }).toList();

      final allPublished = publishedDocs
          .map((doc) => HomeProjectModel.fromFirestore(doc.id, doc.data()))
          .toList();

      final draftProjects = draftDocs
          .map((doc) => HomeProjectModel.fromFirestore(doc.id, doc.data()))
          .cast<HomeProjectEntity>()
          .toList();

      final activeProjectsCount = publishedDocs.where((doc) {
        final data = doc.data();
        final ownerId = (data['createdByUserId'] ?? data['ownerId'] ?? '')
            .toString();
        return (uid.isNotEmpty && ownerId == uid) ||
            createdProjectsIds.contains(doc.id);
      }).length;

      final normalizedStack = userStack.map((s) => s.toLowerCase()).toSet();
      final matchingProjects = normalizedStack.isEmpty
          ? allPublished
          : allPublished.where((p) {
        return p.techStack.any(
              (tech) => normalizedStack.contains(tech.toLowerCase()),
        );
      }).toList();

      final recommendedProjects =
      (matchingProjects.isNotEmpty ? matchingProjects : allPublished)
          .cast<HomeProjectEntity>()
          .take(5)
          .toList();

      int pendingInvitesCount = 0;
      if (uid.isNotEmpty) {
        try {
          final appsSnap = await firestore
              .collection('applications')
              .where('status', isEqualTo: 'pending')
              .get();
          pendingInvitesCount = appsSnap.docs.where((d) {
            final data = d.data();
            return data['applicantId'] == uid ||
                data['userId'] == uid ||
                data['ownerId'] == uid;
          }).length;
        } catch (e) {
          debugPrint('Home applications read skipped: $e');
        }
      }

      int openTasksCount = 0;
      if (uid.isNotEmpty) {
        try {
          final tasksSnap = await firestore.collection('tasks').get();
          openTasksCount = tasksSnap.docs.where((d) {
            final data = d.data();
            final status = (data['status'] ?? '').toString().toLowerCase();
            final isOpen =
                status == 'open' || status == 'todo' || status == 'pending';
            final assigned =
                data['assigneeId'] == uid ||
                    data['assignedTo'] == uid ||
                    data['createdBy'] == uid;
            return isOpen &&
                (assigned || createdProjectsIds.contains(data['projectId']));
          }).length;
        } catch (e) {
          debugPrint('Home tasks read skipped: $e');
        }
      }

      return HomeSummaryEntity(
        userName: userName,
        userInitials: buildInitials(userName),
        userPhotoUrl: userPhotoUrl,
        activeProjectsCount: activeProjectsCount,
        pendingInvitesCount: pendingInvitesCount,
        openTasksCount: openTasksCount,
        draftProjectsCount: draftProjects.length,
        matchingProjectsCount: matchingProjects.length,
        userStack: userStack,
        recommendedProjects: recommendedProjects,
        draftProjects: draftProjects,
      );
    });
  }

  @override
  Future<void> publishDraft(String projectId) async {
    await firestore.collection('projects').doc(projectId).update({
      'status': 'published',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}