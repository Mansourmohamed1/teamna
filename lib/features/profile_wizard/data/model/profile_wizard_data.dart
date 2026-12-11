import 'package:flutter/material.dart';
import 'package:t2mna/features/profile_wizard/data/model/initiative.dart';

abstract final class ProfileOptions {
  static const tracks = [
    'Flutter',
    'Front-End',
    'Back-End',
    'UI/UX Design',
    'QA',
    'Data',
    'DevOps',
  ];
  static const rounds = ['Round 5', 'Round 6', 'Round 7', 'Round 8'];
  static const statuses = ['In training', 'Graduated', 'Alumni'];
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

  String get initiativeName => initiatives[initiativeIndex].name;

  Map<String, dynamic> toDraftMap() => {
    'initiativeIndex': initiativeIndex,
    'track': track,
    'round': round,
    'status': status,
    'skills': skills.toList(),
    'level': level,
    'githubUrl': githubController.text.trim(),
  };

  void loadFromDraft(Map<String, dynamic> draft) {
    initiativeIndex = draft['initiativeIndex'] as int? ?? 0;
    track = draft['track'] as String? ?? 'Flutter';
    round = draft['round'] as String? ?? 'Round 7';
    status = draft['status'] as String? ?? 'In training';
    skills
      ..clear()
      ..addAll(List<String>.from(draft['skills'] ?? const []));
    level = draft['level'] as String? ?? 'Intermediate';
    githubController.text = draft['githubUrl'] as String? ?? '';
  }

  Map<String, dynamic> toFirestoreMap({String? verificationDocUrl}) => {
    'initiative': initiativeName,
    'track': track,
    'round': round,
    'status': status,
    'skills': skills.toList(),
    'level': level,
    'githubUrl': githubController.text.trim(),
    'verificationDocUrl': verificationDocUrl,
    'verificationStatus': verificationDocUrl != null ? 'pending' : 'unverified',
    'profileCompleted': true,
  };

  void dispose() => githubController.dispose();
}
