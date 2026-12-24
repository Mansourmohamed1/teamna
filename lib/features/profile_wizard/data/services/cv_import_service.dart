import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:t2mna/features/profile/data/datasources/profile_cv_service.dart';
import 'package:t2mna/features/profile_wizard/data/model/profile_wizard_data.dart';
import 'package:t2mna/features/profile_wizard/data/services/cv_parser_service.dart';

class SelectedCv {
  const SelectedCv(this.file, this.name);
  final File file;
  final String name;
}

enum CvImportStage { parsing, uploading }

class CvImportResult {
  const CvImportResult(this.parsing, {required this.saved});
  final CvParseResult parsing;
  final bool saved;
}

/// Keeps the picked file alive through parsing, upload and any upload retry.
/// Verification documents use a separate flow and are never passed here.
class CvImportService {
  CvImportService({
    Future<SelectedCv?> Function()? pick,
    Future<CvParseResult> Function(File, ProfileWizardData)? parse,
    Future<void> Function(SelectedCv, void Function(double))? upload,
  }) : _pick = pick ?? _pickPdf,
       _parse = parse ?? CvParserService.fillProfile,
       _upload = upload ?? _uploadPdf;

  final Future<SelectedCv?> Function() _pick;
  final Future<CvParseResult> Function(File, ProfileWizardData) _parse;
  final Future<void> Function(SelectedCv, void Function(double)) _upload;

  static Future<SelectedCv?> _pickPdf() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (files.isEmpty) return null;
    final picked = files.single;
    if (picked.path == null) throw const FormatException('File unavailable');
    return SelectedCv(File(picked.path!), picked.name);
  }

  static Future<void> _uploadPdf(
    SelectedCv selected,
    void Function(double) progress,
  ) => ProfileCvService().upload(selected.file, selected.name, progress);

  Future<SelectedCv?> pick() async {
    final selected = await _pick();
    if (selected == null) return null;
    await ProfileCvService.validatePdf(selected.file, selected.name);
    return selected;
  }

  Future<CvImportResult> import(
    SelectedCv selected,
    ProfileWizardData data, {
    required void Function(CvImportStage, double?) onProgress,
  }) async {
    onProgress(CvImportStage.parsing, null);
    CvParseResult parsed;
    try {
      parsed = await _parse(selected.file, data);
    } catch (_) {
      parsed = const CvParseResult(
        success: false,
        message: 'Failed to read the PDF file.',
      );
    }
    try {
      await upload(selected, onProgress: onProgress);
      return CvImportResult(parsed, saved: true);
    } catch (_) {
      return CvImportResult(parsed, saved: false);
    }
  }

  Future<void> upload(
    SelectedCv selected, {
    required void Function(CvImportStage, double?) onProgress,
  }) async {
    onProgress(CvImportStage.uploading, null);
    await _upload(
      selected,
      (value) => onProgress(CvImportStage.uploading, value),
    );
  }
}
