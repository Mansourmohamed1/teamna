import 'package:flutter/material.dart';
import 'package:t2mna/features/profile_wizard/data/model/initiative.dart';

abstract final class ProfileOptions {
  static const other = 'Other';

  static const tracks = [
    'Flutter',
    'Front-End',
    'Back-End',
    'UI/UX Design',
    'QA',
    'Data',
    'DevOps',
    other,
  ];

  static const rounds = ['Round 5', 'Round 6', 'Round 7', 'Round 8', other];
  static const statuses = ['In training', 'Graduated', 'Alumni', other];
  static const skills = [
    'Flutter',
    'Dart',
    'Firebase',
    'BLoC',
    'REST APIs',
    'Git',
    'Figma',
    'Node.js',
    'SQL',
    'Testing',
    other,
  ];
  static const levels = ['Beginner', 'Intermediate', 'Advanced'];
}

class ProfileWizardData {
  int initiativeIndex = 0;
  String track = 'Flutter';
  String round = 'Round 7';
  String status = 'In training';
  final Set<String> skills = {};
  String level = 'Intermediate';
  String? fileName;
  String? filePath;

  final githubController = TextEditingController();
  final otherTrackController = TextEditingController();
  final otherRoundController = TextEditingController();
  final otherStatusController = TextEditingController();
  final otherSkillController = TextEditingController();

  String get initiativeName => initiatives[initiativeIndex].name;
  bool get isDepi => initiativeName.toUpperCase() == 'DEPI';

  String get resolvedTrack => track == ProfileOptions.other
      ? otherTrackController.text.trim()
      : track;

  String? get resolvedRound {
    if (!isDepi) return null;
    return round == ProfileOptions.other
        ? otherRoundController.text.trim()
        : round;
  }

  String get resolvedStatus => status == ProfileOptions.other
      ? otherStatusController.text.trim()
      : status;

  List<String> get resolvedSkills {
    final result = skills.where((s) => s != ProfileOptions.other).toList();
    if (skills.contains(ProfileOptions.other)) {
      final custom = otherSkillController.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty);
      result.addAll(custom);
    }
    return result;
  }

  String get profileSummary {
    final parts = [
      initiativeName,
      resolvedTrack,
      if (resolvedRound != null && resolvedRound!.isNotEmpty) resolvedRound!,
    ];
    return parts.join(' · ');
  }

  String? validateStep(int step) {
    if (step == 1) {
      if (track == ProfileOptions.other &&
          otherTrackController.text.trim().isEmpty) {
        return 'Please enter your track.';
      }
      if (isDepi &&
          round == ProfileOptions.other &&
          otherRoundController.text.trim().isEmpty) {
        return 'Please enter your round.';
      }
      if (status == ProfileOptions.other &&
          otherStatusController.text.trim().isEmpty) {
        return 'Please enter your status.';
      }
    } else if (step == 2) {
      if (skills.contains(ProfileOptions.other) &&
          otherSkillController.text.trim().isEmpty) {
        return 'Please enter your other skill(s).';
      }
      final github = githubController.text.trim();
      if (github.isEmpty) {
        return 'GitHub link is required.';
      }
      final githubRegex = RegExp(
        r'^(https?:\/\/)?(www\.)?github\.com\/[A-Za-z0-9_-]+\/?$',
      );
      if (!githubRegex.hasMatch(github)) {
        return 'Enter a valid GitHub profile link (e.g. github.com/username).';
      }
    }
    return null;
  }

  Map<String, dynamic> toDraftMap() => {
        'initiativeIndex': initiativeIndex,
        'track': track,
        'otherTrack': otherTrackController.text.trim(),
        'round': round,
        'otherRound': otherRoundController.text.trim(),
        'status': status,
        'otherStatus': otherStatusController.text.trim(),
        'skills': skills.toList(),
        'otherSkill': otherSkillController.text.trim(),
        'level': level,
        'githubUrl': githubController.text.trim(),
      };

  void loadFromDraft(Map<String, dynamic> draft) {
    initiativeIndex = draft['initiativeIndex'] as int? ?? 0;
    track = draft['track'] as String? ?? 'Flutter';
    otherTrackController.text = draft['otherTrack'] as String? ?? '';
    round = draft['round'] as String? ?? 'Round 7';
    otherRoundController.text = draft['otherRound'] as String? ?? '';
    status = draft['status'] as String? ?? 'In training';
    otherStatusController.text = draft['otherStatus'] as String? ?? '';
    skills
      ..clear()
      ..addAll(List<String>.from(draft['skills'] ?? const []));
    otherSkillController.text = draft['otherSkill'] as String? ?? '';
    level = draft['level'] as String? ?? 'Intermediate';
    githubController.text = draft['githubUrl'] as String? ?? '';
  }

  Map<String, dynamic> toFirestoreMap({String? verificationDocUrl}) => {
        'initiative': initiativeName,
        'track': resolvedTrack,
        'round': resolvedRound,
        'status': resolvedStatus,
        'skills': resolvedSkills,
        'level': level,
        'githubUrl': githubController.text.trim(),
        'verificationDocUrl': verificationDocUrl,
        'verificationStatus':
            verificationDocUrl != null ? 'pending' : 'unverified',
        'profileCompleted': true,
      };

  void dispose() {
    githubController.dispose();
    otherTrackController.dispose();
    otherRoundController.dispose();
    otherStatusController.dispose();
    otherSkillController.dispose();
  }
}
