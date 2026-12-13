import 'dart:io';
import 'dart:isolate';

import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:t2mna/features/profile_wizard/data/model/profile_wizard_data.dart';

class CvParseResult {
  final bool success;
  final String message;

  const CvParseResult({required this.success, required this.message});
}

class CvParserService {
  static Future<CvParseResult?> pickAndFillProfile(
    ProfileWizardData data,
  ) async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result == null || result.single.path == null || result.isEmpty) {
      return null;
    }

    try {
      final filePath = result.single.path!;
      final rawText = await Isolate.run(() {
        final bytes = File(filePath).readAsBytesSync();
        final document = PdfDocument(inputBytes: bytes);
        try {
          return PdfTextExtractor(document).extractText();
        } finally {
          document.dispose();
        }
      });

      if (rawText.trim().isEmpty) {
        return const CvParseResult(
          success: false,
          message: 'Could not read text from this PDF (it may be an image).',
        );
      }

      final filledCount = _fillDataFromText(rawText, data);

      if (filledCount == 0) {
        return const CvParseResult(
          success: false,
          message: 'No matching profile info found in this CV.',
        );
      }

      return CvParseResult(
        success: true,
        message:
            'Autofilled $filledCount field(s) from your CV! Please review.',
      );
    } catch (_) {
      return const CvParseResult(
        success: false,
        message: 'Failed to read the PDF file.',
      );
    }
  }

  static int _fillDataFromText(String rawText, ProfileWizardData data) {
    final text = rawText.toLowerCase();
    int filled = 0;

    if (text.contains('depi') || text.contains('digital egypt pioneers')) {
      data.initiativeIndex = 0;
      filled++;
    } else if (RegExp(r'\bnti\b').hasMatch(text) ||
        text.contains('national telecommunications institute')) {
      data.initiativeIndex = 1;
      filled++;
    } else if (RegExp(r'\biti\b').hasMatch(text) ||
        text.contains('information technology institute')) {
      data.initiativeIndex = 2;
      filled++;
    } else if (text.contains('university') ||
        text.contains('faculty of') ||
        text.contains('computer science') ||
        text.contains('engineering')) {
      data.initiativeIndex = 3;
      filled++;
    }

    final trackAliases = <String, List<String>>{
      'Flutter': ['flutter', 'dart'],
      'Front-End': ['front-end', 'frontend', 'react', 'angular', 'vue'],
      'Back-End': [
        'back-end',
        'backend',
        'node.js',
        'django',
        'spring',
        '.net',
      ],
      'UI/UX Design': ['ui/ux', 'ui ux', 'figma', 'product design'],
      'QA': ['qa', 'quality assurance', 'software testing', 'selenium'],
      'Data': ['data science', 'data analysis', 'machine learning', 'pandas'],
      'DevOps': ['devops', 'docker', 'kubernetes', 'ci/cd'],
    };

    for (final entry in trackAliases.entries) {
      if (entry.value.any((keyword) => text.contains(keyword))) {
        data.track = entry.key;
        filled++;
        break;
      }
    }

    if (data.isDepi) {
      final roundMatch = RegExp(r'round\s*(\d+)').firstMatch(text);
      if (roundMatch != null) {
        final roundNum = roundMatch.group(1);
        final candidate = 'Round $roundNum';
        if (ProfileOptions.rounds.contains(candidate)) {
          data.round = candidate;
        } else {
          data.round = ProfileOptions.other;
          data.otherRoundController.text = candidate;
        }
        filled++;
      }
    }

    if (text.contains('alumni')) {
      data.status = 'Alumni';
      filled++;
    } else if (text.contains('graduated') || text.contains('bachelor')) {
      data.status = 'Graduated';
      filled++;
    } else if (text.contains('in training') || text.contains('trainee')) {
      data.status = 'In training';
      filled++;
    }

    final skillAliases = <String, List<String>>{
      'Flutter': ['flutter'],
      'Dart': ['dart'],
      'Firebase': ['firebase', 'firestore'],
      'BLoC': ['bloc', 'cubit'],
      'REST APIs': ['rest api', 'restful', 'dio', 'http'],
      'Git': ['git', 'github'],
      'Figma': ['figma'],
      'Node.js': ['node.js', 'nodejs'],
      'SQL': ['sql', 'mysql', 'postgresql', 'sqlite'],
      'Testing': ['unit test', 'widget test', 'testing', 'qa'],
    };

    int matchedSkills = 0;
    for (final entry in skillAliases.entries) {
      if (entry.value.any(
        (k) => RegExp('\\b${RegExp.escape(k)}\\b').hasMatch(text),
      )) {
        data.skills.add(entry.key);
        matchedSkills++;
      }
    }
    if (matchedSkills > 0) filled++;

    final githubMatch = RegExp(
      r'(https?:\/\/)?(www\.)?github\.com\/[A-Za-z0-9_-]+',
      caseSensitive: false,
    ).firstMatch(rawText);

    if (githubMatch != null) {
      data.githubController.text = githubMatch.group(0)!;
      filled++;
    }

    return filled;
  }
}
