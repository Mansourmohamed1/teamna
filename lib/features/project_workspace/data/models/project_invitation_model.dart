import 'package:cloud_firestore/cloud_firestore.dart';

enum ProjectInvitationType { general, roleSpecific }

enum EffectiveInvitationStatus {
  active,
  accepted,
  exhausted,
  expired,
  revoked,
  invalid,
}

class ProjectInvitationModel {
  const ProjectInvitationModel({
    required this.id,
    required this.projectId,
    required this.invitationType,
    this.roleId,
    this.roleTitle = 'Member',
    required this.createdBy,
    this.createdAt,
    this.expiresAt,
    this.status = 'pending',
    this.maxUses = 1,
    this.usedCount = 0,
    this.revokedAt,
    this.revokedBy,
  });

  final String id;
  final String projectId;
  final ProjectInvitationType invitationType;
  final String? roleId;
  final String roleTitle;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final String status;
  final int maxUses;
  final int usedCount;
  final DateTime? revokedAt;
  final String? revokedBy;

  int get remainingUses => maxUses > usedCount ? maxUses - usedCount : 0;

  EffectiveInvitationStatus effectiveStatusAt(DateTime nowUtc) {
    final s = status.trim().toLowerCase();
    if (s == 'revoked') return EffectiveInvitationStatus.revoked;
    if (s == 'accepted' || (maxUses == 1 && usedCount >= 1)) {
      return EffectiveInvitationStatus.accepted;
    }
    if (s == 'exhausted' || usedCount >= maxUses) {
      return EffectiveInvitationStatus.exhausted;
    }
    if (expiresAt != null && !nowUtc.toUtc().isBefore(expiresAt!.toUtc())) {
      return EffectiveInvitationStatus.expired;
    }
    if (s != 'pending') return EffectiveInvitationStatus.invalid;
    return EffectiveInvitationStatus.active;
  }

  factory ProjectInvitationModel.fromMap(String id, Map<String, dynamic> map) {
    DateTime? parseDate(dynamic v) {
      if (v is Timestamp) return v.toDate().toUtc();
      if (v is DateTime) return v.toUtc();
      if (v is String) return DateTime.tryParse(v)?.toUtc();
      return null;
    }

    final rawType = (map['invitationType'] ?? '').toString().trim();
    final hasRoleId = (map['roleId'] ?? '').toString().trim().isNotEmpty;
    final type = rawType == ProjectInvitationType.roleSpecific.name ||
            (rawType.isEmpty && hasRoleId)
        ? ProjectInvitationType.roleSpecific
        : ProjectInvitationType.general;

    return ProjectInvitationModel(
      id: id,
      projectId: (map['projectId'] ?? '').toString(),
      invitationType: type,
      roleId: map['roleId']?.toString(),
      roleTitle: (map['roleTitle'] ?? 'Member').toString(),
      createdBy: (map['createdBy'] ?? '').toString(),
      createdAt: parseDate(map['createdAt']),
      expiresAt: parseDate(map['expiresAt']),
      status: (map['status'] ?? 'pending').toString(),
      maxUses: (map['maxUses'] as num?)?.toInt() ?? 1,
      usedCount: (map['usedCount'] as num?)?.toInt() ?? 0,
      revokedAt: parseDate(map['revokedAt']),
      revokedBy: map['revokedBy']?.toString(),
    );
  }
}
