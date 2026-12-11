import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';

class HomeApplicationModel {
  const HomeApplicationModel._();

  static HomeApplicationItem fromFirestore(
    String documentId,
    Map<String, dynamic> data, {
    HomeProjectPreview? projectPreview,
  }) {
    final rawStatus = (data['status'] ?? 'pending').toString().trim();
    final parsedStatus = HomeApplicationItem.parseStatus(rawStatus);

    final rawFeedback =
        data['feedback'] ??
        data['leaderFeedback'] ??
        data['reviewNote'] ??
        data['decisionNote'] ??
        data['rejectionReason'];
    final feedbackText = rawFeedback?.toString().trim();

    final item = HomeApplicationItem(
      id: documentId,
      projectId: (data['projectId'] ?? '').toString().trim(),
      projectName:
          (data['projectName'] ?? 'Untitled Project').toString().trim().isEmpty
          ? 'Untitled Project'
          : (data['projectName'] ?? 'Untitled Project').toString().trim(),
      roleTitle: (data['roleTitle'] ?? data['role'] ?? 'Team Member')
          .toString()
          .trim(),
      applicantId: (data['applicantId'] ?? data['userId'] ?? '')
          .toString()
          .trim(),
      pitch: (data['pitch'] ?? '').toString().trim(),
      portfolioLinks: _parseLinks(
        data['portfolioLinks'] ?? data['portfolio'] ?? data['links'],
      ),
      weeklyHours: (data['weeklyHours'] ?? data['availability'] ?? '')
          .toString()
          .trim(),
      availableDays: _parseStringList(data['availableDays']),
      rawStatus: rawStatus.isEmpty ? 'pending' : rawStatus,
      status: parsedStatus,
      createdAt: parseTimestamp(data['createdAt']),
      reviewedAt: parseTimestamp(data['reviewedAt']),
      leaderFeedback: (feedbackText != null && feedbackText.isNotEmpty)
          ? feedbackText
          : null,
    );

    return item.withProjectPreview(projectPreview);
  }

  static HomeProjectPreview projectPreviewFromFirestore(
    String projectId,
    Map<String, dynamic> data,
  ) {
    final rawImage =
        data['projectImage'] ??
        data['imageUrl'] ??
        data['logoUrl'] ??
        data['coverImage'];
    final imageStr = rawImage?.toString().trim();

    return HomeProjectPreview(
      id: projectId,
      projectName: (data['projectName'] ?? data['title'] ?? 'Untitled Project')
          .toString()
          .trim(),
      problemStatement: (data['problemStatement'] ?? data['description'] ?? '')
          .toString()
          .trim(),
      domainId: (data['domainId'] ?? data['domain'] ?? '').toString().trim(),
      status: (data['status'] ?? '').toString().trim(),
      techStack: _parseStringList(data['techStack']),
      imageUrl: (imageStr != null && imageStr.isNotEmpty) ? imageStr : null,
      projectUrl: data['projectUrl']?.toString().trim(),
    );
  }

  static DateTime? parseTimestamp(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String && value.trim().isNotEmpty) {
      return DateTime.tryParse(value.trim());
    }
    return null;
  }

  static List<String> _parseLinks(dynamic raw) {
    if (raw == null) return const [];
    if (raw is String) {
      final clean = raw.trim();
      return clean.isEmpty ? const [] : [clean];
    }
    return _parseStringList(raw);
  }

  static List<String> _parseStringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .where((e) => e != null)
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }
}
