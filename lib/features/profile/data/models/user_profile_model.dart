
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
  final String initiative;
  final String status;
  final String level;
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
    this.initiative = '',
    this.status = '',
    this.level = '',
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

  // -------------------------
  // FROM JSON
  // -------------------------

  factory UserProfileModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final fullName = _string(json['fullName']).isNotEmpty
        ? _string(json['fullName'])
        : _string(json['name']);

    final skills = _stringList(json['skills']);

    final role = _string(json['role']);
    final city = _string(json['city']);

    final roleAndCity = _string(json['roleAndCity']).isNotEmpty
        ? _string(json['roleAndCity'])
        : [
            role,
            city,
          ].where((e) => e.isNotEmpty).join(' · ');

    final verificationStatus =
        _string(json['verificationStatus']);

    return UserProfileModel(
      initials: _generateInitials(fullName),

      fullName: fullName,

      roleAndCity: roleAndCity,

      batchTag: _string(json['round']),

      trackTag: _string(json['track']),

      initiative: _string(json['initiative']),

      status: _string(json['status']),

      level: _string(json['level']),

      bio: _string(json['bio']),

      isVerified: verificationStatus.toLowerCase() == 'verified',

      verificationTitle: verificationStatus == 'verified'
          ? 'Verified'
          : 'Not Verified',

      // No verification date exists in the current Firebase schema.
      verificationDate: '',

      // These values are obtained from other data sources.
      projectsCount: 0,

      applicationsCount: 0,

      avgMatchPercentage: 0,

      skills: skills,

      primarySkill: skills.isNotEmpty ? skills.first : '',

      // Activities are loaded separately.
      recentActivities: const [],

      photoUrl: _normalizePhotoUrl(
        json['photoUrl'] ?? json['profileImage'],
      ),

      githubUrl: _string(json['githubUrl']),
    );
  }

  // -------------------------
  // TO JSON
  // -------------------------

  Map<String, dynamic> toJson() {
    return {
      'fullName': fullName,
      'roleAndCity': roleAndCity,
      'round': batchTag,
      'track': trackTag,
      'initiative': initiative,
      'status': status,
      'level': level,
      'bio': bio,
      'verificationStatus':
          isVerified ? 'verified' : 'unverified',
      'skills': skills,
      'photoUrl': photoUrl,
      'githubUrl': githubUrl,
    };
  }

  // -------------------------
  // HELPERS
  // -------------------------

  static String _string(dynamic value) {
    if (value == null) return '';
    return value.toString();
  }

  static List<String> _stringList(dynamic value) {
    if (value is! List) return [];

    return value
        .where((item) => item != null)
        .map((item) => item.toString())
        .toList();
  }

  static String _generateInitials(String name) {
    if (name.trim().isEmpty) return '';

    final parts = name.trim().split(RegExp(r'\s+'));

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  static String? _normalizePhotoUrl(dynamic value) {
    if (value == null) return null;

    String url = value.toString().trim();

    if (url.isEmpty) return null;

    // Handle accidentally stored Markdown links.
    final markdownMatch = RegExp(
      r'\]\((https?://[^)]+)\)',
    ).firstMatch(url);

    if (markdownMatch != null) {
      url = markdownMatch.group(1)!;
    }

    return url;
  }
}
