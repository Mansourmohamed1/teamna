import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/features/Explore/domain/entities/pplication_entity.dart';

class ApplicationModel extends ApplicationEntity {
  const ApplicationModel({
    super.id,
    required super.projectId,
    required super.projectName,
    super.roleId,
    required super.roleTitle,
    required super.applicantId,
    required super.pitch,
    required super.portfolioLinks,
    required super.weeklyHours,
    required super.availableDays,
    super.status = 'pending',
  });

  factory ApplicationModel.fromEntity(ApplicationEntity entity) {
    return ApplicationModel(
      id: entity.id,
      projectId: entity.projectId,
      projectName: entity.projectName,
      roleId: entity.roleId,
      roleTitle: entity.roleTitle,
      applicantId: entity.applicantId,
      pitch: entity.pitch,
      portfolioLinks: entity.portfolioLinks,
      weeklyHours: entity.weeklyHours,
      availableDays: entity.availableDays,
      status: entity.status,
    );
  }

  Map<String, dynamic> toFirestore(String currentUserId) {
    return {
      'projectId': projectId,
      'projectName': projectName,
      if (roleId?.trim().isNotEmpty == true) 'roleId': roleId!.trim(),
      'roleTitle': roleTitle,
      'applicantId': applicantId.isNotEmpty ? applicantId : currentUserId,
      'pitch': pitch.trim(),
      'portfolioLinks': portfolioLinks,
      'weeklyHours': weeklyHours,
      'availableDays': availableDays,
      'status': status,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
