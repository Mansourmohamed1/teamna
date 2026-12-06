
import 'package:flutter/material.dart';

class ProfileActivityItem {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;

  const ProfileActivityItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
  });
}

class UserProfileModel {
  final String initials;
  final String fullName;
  final String roleAndCity;
  final String batchTag;
  final String trackTag;
  final String bio;
  final bool isVerified;
  final String verificationTitle;
  final String verificationDate;
  final int projectsCount;
  final int applicationsCount;
  final int avgMatchPercentage;
  final List<String> skills;
  final String primarySkill;
  final List<ProfileActivityItem> recentActivities;

  final String? photoUrl;
  final String githubUrl;

  const UserProfileModel({
    required this.initials,
    required this.fullName,
    required this.roleAndCity,
    required this.batchTag,
    required this.trackTag,
    required this.bio,
    required this.isVerified,
    required this.verificationTitle,
    required this.verificationDate,
    required this.projectsCount,
    required this.applicationsCount,
    required this.avgMatchPercentage,
    required this.skills,
    required this.primarySkill,
    required this.recentActivities,
    this.photoUrl,
    this.githubUrl = '',
  });

  UserProfileModel copyWith({
    String? initials,
    String? fullName,
    String? roleAndCity,
    String? bio,
    String? photoUrl,
    String? githubUrl,
  }) {
    return UserProfileModel(
      initials: initials ?? this.initials,
      fullName: fullName ?? this.fullName,
      roleAndCity: roleAndCity ?? this.roleAndCity,
      batchTag: batchTag,
      trackTag: trackTag,
      bio: bio ?? this.bio,
      isVerified: isVerified,
      verificationTitle: verificationTitle,
      verificationDate: verificationDate,
      projectsCount: projectsCount,
      applicationsCount: applicationsCount,
      avgMatchPercentage: avgMatchPercentage,
      skills: skills,
      primarySkill: primarySkill,
      recentActivities: recentActivities,
      photoUrl: photoUrl ?? this.photoUrl,
      githubUrl: githubUrl ?? this.githubUrl,
    );
  }
}
