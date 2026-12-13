import 'package:flutter/material.dart';

class CustomProfileLink {
  final String title;
  final String url;

  const CustomProfileLink({
    required this.title,
    required this.url,
  });

  factory CustomProfileLink.fromDynamic(dynamic raw) {
    if (raw is Map) {
      final title = (raw['title'] ?? '').toString().trim();
      final url = (raw['url'] ?? '').toString().trim();
      return CustomProfileLink(
        title: title.isEmpty ? inferTitle(url) : title,
        url: url,
      );
    }
    final url = raw?.toString().trim() ?? '';
    return CustomProfileLink(title: inferTitle(url), url: url);
  }

  Map<String, dynamic> toJson() => {
        'title': title.trim(),
        'url': url.trim(),
      };

  static String inferTitle(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('github.com')) return 'GitHub';
    if (lower.contains('linkedin.com')) return 'LinkedIn';
    if (lower.contains('behance.net')) return 'Behance';
    if (lower.contains('dribbble.com')) return 'Dribbble';
    if (lower.contains('facebook.com')) return 'Facebook';
    if (lower.contains('instagram.com')) return 'Instagram';
    if (lower.contains('x.com') || lower.contains('twitter.com')) return 'X';
    return 'Website';
  }
}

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
  final String uid;
  final String initials;
  final String fullName;
  final String role;
  final String city;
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
  final int projectsCreatedCount;
  final int applicationsCount;
  final int tasksCompletedCount;
  final int avgMatchPercentage;
  final List<String> skills;
  final String primarySkill;
  final List<ProfileActivityItem> recentActivities;
  final String? photoUrl;
  final String githubUrl;
  final String linkedinUrl;
  final String portfolioUrl;
  final String behanceUrl;
  final String dribbbleUrl;
  final List<CustomProfileLink> customLinks;
  final String availability;
  final int? weeklyHours;
  final String workMode;
  final bool lookingForProjects;
  final bool showLinksPublicly;
  final bool showStatsPublicly;
  final bool showTrainingPublicly;

  const UserProfileModel({
    this.uid = '',
    required this.initials,
    required this.fullName,
    this.role = '',
    this.city = '',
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
    this.projectsCreatedCount = 0,
    required this.applicationsCount,
    this.tasksCompletedCount = 0,
    required this.avgMatchPercentage,
    required this.skills,
    required this.primarySkill,
    required this.recentActivities,
    this.photoUrl,
    this.githubUrl = '',
    this.linkedinUrl = '',
    this.portfolioUrl = '',
    this.behanceUrl = '',
    this.dribbbleUrl = '',
    this.customLinks = const [],
    this.availability = '',
    this.weeklyHours,
    this.workMode = '',
    this.lookingForProjects = true,
    this.showLinksPublicly = true,
    this.showStatsPublicly = true,
    this.showTrainingPublicly = true,
  });

  // -------------------------
  // FROM JSON
  // -------------------------

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    final fullName = _string(json['fullName']).isNotEmpty
        ? _string(json['fullName'])
        : _string(json['name']);

    final skills = _stringList(json['skills']);

    final role = _string(json['role']);
    final city = _string(json['city']);

    final roleAndCity = _string(json['roleAndCity']).isNotEmpty
        ? _string(json['roleAndCity'])
        : [role, city].where((e) => e.isNotEmpty).join(' · ');

    final verificationStatus = _string(json['verificationStatus']);

    final visibility = json['visibility'] is Map<String, dynamic>
        ? json['visibility'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return UserProfileModel(
      uid: _string(json['uid']).isNotEmpty ? _string(json['uid']) : _string(json['id']),
      initials: _generateInitials(fullName),
      fullName: fullName,
      role: role,
      city: city,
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
      verificationDate: '',
      projectsCount: _int(json['projectsCount']),
      projectsCreatedCount: _int(json['projectsCreatedCount']),
      applicationsCount: _int(json['applicationsCount']),
      tasksCompletedCount: _int(json['tasksCompletedCount']),
      avgMatchPercentage: _int(json['avgMatchPercentage']),
      skills: skills,
      primarySkill: skills.isNotEmpty ? skills.first : '',
      recentActivities: const [],
      photoUrl: _normalizePhotoUrl(json['photoUrl'] ?? json['profileImage']),
      githubUrl: _string(json['githubUrl']),
      linkedinUrl: _string(json['linkedinUrl']),
      portfolioUrl: _string(json['portfolioUrl']),
      behanceUrl: _string(json['behanceUrl']),
      dribbbleUrl: _string(json['dribbbleUrl']),
      customLinks: _customLinksList(json['customLinks']),
      availability: _string(json['availability']),
      weeklyHours: _nullableInt(json['weeklyHours']),
      workMode: _string(json['workMode']),
      lookingForProjects: _bool(json['lookingForProjects'], fallback: true),
      showLinksPublicly: _bool(
        visibility['showLinks'] ?? json['showLinksPublicly'],
        fallback: true,
      ),
      showStatsPublicly: _bool(
        visibility['showStats'] ?? json['showStatsPublicly'],
        fallback: true,
      ),
      showTrainingPublicly: _bool(
        visibility['showTraining'] ?? json['showTrainingPublicly'],
        fallback: true,
      ),
    );
  }

  // -------------------------
  // TO JSON
  // -------------------------

  Map<String, dynamic> toJson() {
    return {
      if (uid.isNotEmpty) 'uid': uid,
      'fullName': fullName,
      'role': role,
      'city': city,
      'roleAndCity': roleAndCity,
      'round': batchTag,
      'track': trackTag,
      'initiative': initiative,
      'status': status,
      'level': level,
      'bio': bio,
      'verificationStatus': isVerified ? 'verified' : 'unverified',
      'skills': skills,
      'photoUrl': photoUrl,
      'githubUrl': githubUrl,
      'linkedinUrl': linkedinUrl,
      'portfolioUrl': portfolioUrl,
      'behanceUrl': behanceUrl,
      'dribbbleUrl': dribbbleUrl,
      'customLinks': customLinks.map((e) => e.toJson()).toList(),
      'availability': availability,
      'weeklyHours': weeklyHours,
      'workMode': workMode,
      'lookingForProjects': lookingForProjects,
      'visibility': {
        'showLinks': showLinksPublicly,
        'showStats': showStatsPublicly,
        'showTraining': showTrainingPublicly,
      },
    };
  }

  UserProfileModel copyWith({
    String? uid,
    String? initials,
    String? fullName,
    String? role,
    String? city,
    String? roleAndCity,
    String? batchTag,
    String? trackTag,
    String? initiative,
    String? status,
    String? level,
    String? bio,
    bool? isVerified,
    String? verificationTitle,
    String? verificationDate,
    int? projectsCount,
    int? projectsCreatedCount,
    int? applicationsCount,
    int? tasksCompletedCount,
    int? avgMatchPercentage,
    List<String>? skills,
    String? primarySkill,
    List<ProfileActivityItem>? recentActivities,
    String? photoUrl,
    String? githubUrl,
    String? linkedinUrl,
    String? portfolioUrl,
    String? behanceUrl,
    String? dribbbleUrl,
    List<CustomProfileLink>? customLinks,
    String? availability,
    int? weeklyHours,
    String? workMode,
    bool? lookingForProjects,
    bool? showLinksPublicly,
    bool? showStatsPublicly,
    bool? showTrainingPublicly,
  }) {
    final resolvedName = fullName ?? this.fullName;
    return UserProfileModel(
      uid: uid ?? this.uid,
      initials: initials ?? _generateInitials(resolvedName),
      fullName: resolvedName,
      role: role ?? this.role,
      city: city ?? this.city,
      roleAndCity: roleAndCity ?? this.roleAndCity,
      batchTag: batchTag ?? this.batchTag,
      trackTag: trackTag ?? this.trackTag,
      initiative: initiative ?? this.initiative,
      status: status ?? this.status,
      level: level ?? this.level,
      bio: bio ?? this.bio,
      isVerified: isVerified ?? this.isVerified,
      verificationTitle: verificationTitle ?? this.verificationTitle,
      verificationDate: verificationDate ?? this.verificationDate,
      projectsCount: projectsCount ?? this.projectsCount,
      projectsCreatedCount: projectsCreatedCount ?? this.projectsCreatedCount,
      applicationsCount: applicationsCount ?? this.applicationsCount,
      tasksCompletedCount: tasksCompletedCount ?? this.tasksCompletedCount,
      avgMatchPercentage: avgMatchPercentage ?? this.avgMatchPercentage,
      skills: skills ?? this.skills,
      primarySkill: primarySkill ?? this.primarySkill,
      recentActivities: recentActivities ?? this.recentActivities,
      photoUrl: photoUrl ?? this.photoUrl,
      githubUrl: githubUrl ?? this.githubUrl,
      linkedinUrl: linkedinUrl ?? this.linkedinUrl,
      portfolioUrl: portfolioUrl ?? this.portfolioUrl,
      behanceUrl: behanceUrl ?? this.behanceUrl,
      dribbbleUrl: dribbbleUrl ?? this.dribbbleUrl,
      customLinks: customLinks ?? this.customLinks,
      availability: availability ?? this.availability,
      weeklyHours: weeklyHours ?? this.weeklyHours,
      workMode: workMode ?? this.workMode,
      lookingForProjects: lookingForProjects ?? this.lookingForProjects,
      showLinksPublicly: showLinksPublicly ?? this.showLinksPublicly,
      showStatsPublicly: showStatsPublicly ?? this.showStatsPublicly,
      showTrainingPublicly: showTrainingPublicly ?? this.showTrainingPublicly,
    );
  }

  // -------------------------
  // HELPERS
  // -------------------------

  static String _string(dynamic value) {
    if (value == null) return '';
    return value.toString();
  }

  static int _int(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static int? _nullableInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  static bool _bool(dynamic value, {required bool fallback}) {
    if (value is bool) return value;
    return fallback;
  }

  static List<String> _stringList(dynamic value) {
    if (value is! List) return [];

    return value
        .where((item) => item != null)
        .map((item) => item.toString())
        .toList();
  }

  static List<CustomProfileLink> _customLinksList(dynamic value) {
    if (value is! List) return const [];
    return value
        .where((item) => item != null)
        .map(CustomProfileLink.fromDynamic)
        .where((link) => link.url.isNotEmpty)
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
    final markdownMatch = RegExp(r'\]\((https?://[^)]+)\)').firstMatch(url);

    if (markdownMatch != null) {
      url = markdownMatch.group(1)!;
    }

    return url;
  }
}
