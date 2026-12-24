import 'package:flutter/material.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

class ProjectApplicationModel {
  final String id;
  final String applicantId;
  final List<String> availableDays;
  final DateTime? createdAt;
  final String pitch;
  final List<String> portfolioLinks;
  final String projectId;
  final String projectName;
  final String? roleId;
  final String roleTitle;
  final String status;
  final String weeklyHours;

  const ProjectApplicationModel({
    required this.id,
    required this.applicantId,
    required this.availableDays,
    this.createdAt,
    required this.pitch,
    required this.portfolioLinks,
    required this.projectId,
    required this.projectName,
    this.roleId,
    required this.roleTitle,
    required this.status,
    required this.weeklyHours,
  });

  factory ProjectApplicationModel.fromJson(
    Map<String, dynamic> json, {
    required String documentId,
  }) {
    return ProjectApplicationModel(
      id: documentId,
      applicantId: json['applicantId'] ?? '',
      availableDays: List<String>.from(json['availableDays'] ?? []),
      createdAt: (json['createdAt'] as Timestamp?)?.toDate(),
      pitch: json['pitch'] ?? '',
      portfolioLinks: List<String>.from(json['portfolioLinks'] ?? []),
      projectId: json['projectId'] ?? '',
      projectName: json['projectName'] ?? '',
      roleId: json['roleId']?.toString(),
      roleTitle: json['roleTitle'] ?? '',
      status: json['status'] ?? 'pending',
      weeklyHours: json['weeklyHours'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'applicantId': applicantId,
      'availableDays': availableDays,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'pitch': pitch,
      'portfolioLinks': portfolioLinks,
      'projectId': projectId,
      'projectName': projectName,
      if (roleId?.trim().isNotEmpty == true) 'roleId': roleId!.trim(),
      'roleTitle': roleTitle,
      'status': status,
      'weeklyHours': weeklyHours,
    };
  }
}

class ApplicantModel {
  final String id;
  final String initials;
  final Color avatarColor;
  final Color avatarBgColor;
  final String name;
  final String roleTitle;
  final String roleCategory;
  final String batchTag;
  final int matchPercentage;
  final String pitch;
  final String githubUrl;
  final String availability;

  const ApplicantModel({
    required this.id,
    required this.initials,
    required this.avatarColor,
    required this.avatarBgColor,
    required this.name,
    required this.roleTitle,
    required this.roleCategory,
    required this.batchTag,
    required this.matchPercentage,
    required this.pitch,
    required this.githubUrl,
    required this.availability,
  });
}
