import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:t2mna/features/profile/data/datasources/profile_cv_service.dart';
import 'package:t2mna/features/profile_wizard/data/model/profile_wizard_data.dart';
import 'package:t2mna/features/profile_wizard/data/services/cv_import_service.dart';
import 'package:t2mna/features/profile_wizard/data/services/cv_parser_service.dart';

void main() {
  late Directory directory;
  late File pdf;
  late ProfileWizardData data;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('teamna_cv_test_');
    pdf = File('${directory.path}/resume.pdf');
    await pdf.writeAsString('%PDF-1.7\nexample');
    data = ProfileWizardData();
  });

  tearDown(() async {
    data.dispose();
    await directory.delete(recursive: true);
  });

  test(
    'one selection supplies the original file to parsing and upload',
    () async {
      var picks = 0;
      File? parsedFile;
      File? uploadedFile;
      final progress = <(CvImportStage, double?)>[];
      final service = CvImportService(
        pick: () async {
          picks++;
          return SelectedCv(pdf, 'resume.pdf');
        },
        parse: (file, profile) async {
          parsedFile = file;
          profile.skills.add('Flutter');
          return const CvParseResult(success: true, message: 'Parsed');
        },
        upload: (selected, report) async {
          uploadedFile = selected.file;
          report(0.5);
          report(1);
        },
      );
      final selected = await service.pick();
      final result = await service.import(
        selected!,
        data,
        onProgress: (stage, value) {
          progress.add((stage, value));
        },
      );
      expect(picks, 1);
      expect(identical(parsedFile, uploadedFile), isTrue);
      expect(uploadedFile?.path, pdf.path);
      expect(data.skills, contains('Flutter'));
      expect(result.saved, isTrue);
      expect(
        progress,
        containsAllInOrder([
          (CvImportStage.parsing, null),
          (CvImportStage.uploading, null),
          (CvImportStage.uploading, 0.5),
          (CvImportStage.uploading, 1.0),
        ]),
      );
    },
  );

  test('cancel and invalid PDF never start import', () async {
    final cancelled = CvImportService(pick: () async => null);
    expect(await cancelled.pick(), isNull);
    await pdf.writeAsString('not a PDF');
    final invalid = CvImportService(
      pick: () async => SelectedCv(pdf, 'resume.pdf'),
    );
    await expectLater(invalid.pick(), throwsFormatException);
    await expectLater(
      ProfileCvService.validatePdf(pdf, 'resume.txt'),
      throwsFormatException,
    );
  });

  test('oversized PDFs are rejected before upload', () async {
    final handle = await pdf.open(mode: FileMode.append);
    await handle.truncate(ProfileCvService.maxBytes + 1);
    await handle.close();
    await expectLater(
      ProfileCvService.validatePdf(pdf, 'resume.pdf'),
      throwsFormatException,
    );
  });

  test('parse failure still saves the original PDF', () async {
    var uploads = 0;
    final service = CvImportService(
      parse: (_, _) async => throw const FormatException(),
      upload: (_, _) async {
        uploads++;
      },
    );
    final result = await service.import(
      SelectedCv(pdf, 'resume.pdf'),
      data,
      onProgress: (_, _) {},
    );
    expect(result.parsing.success, isFalse);
    expect(result.saved, isTrue);
    expect(uploads, 1);
  });

  test('failed upload can retry with the same selection', () async {
    final attempts = <SelectedCv>[];
    final service = CvImportService(
      parse: (_, _) async =>
          const CvParseResult(success: true, message: 'Parsed'),
      upload: (selected, _) async {
        attempts.add(selected);
        if (attempts.length == 1) throw StateError('offline');
      },
    );
    final selected = SelectedCv(pdf, 'resume.pdf');
    final result = await service.import(selected, data, onProgress: (_, _) {});
    expect(result.saved, isFalse);
    await service.upload(selected, onProgress: (_, _) {});
    expect(attempts, [same(selected), same(selected)]);
  });

  test('real PDF text is parsed into wizard fields', () async {
    final document = PdfDocument();
    document.pages.add().graphics.drawString(
      'DEPI Flutter Dart Firebase',
      PdfStandardFont(PdfFontFamily.helvetica, 12),
    );
    final bytes = await document.save();
    document.dispose();
    await pdf.writeAsBytes(bytes);
    final result = await CvParserService.fillProfile(pdf, data);
    expect(result.success, isTrue);
    expect(data.track, 'Flutter');
    expect(data.skills, contains('Firebase'));
  });
}
