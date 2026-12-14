import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/utils/app_toast.dart';

/// Result of attempting to normalize, validate, and launch an external URL.
class ExternalLinkResult {
  const ExternalLinkResult._({
    required this.success,
    this.normalizedUri,
    this.errorMessage,
  });

  final bool success;
  final Uri? normalizedUri;
  final String? errorMessage;

  factory ExternalLinkResult.ok(Uri uri) =>
      ExternalLinkResult._(success: true, normalizedUri: uri);

  factory ExternalLinkResult.failure(String message) =>
      ExternalLinkResult._(success: false, errorMessage: message);
}

/// Centralized service for validating, normalizing, and launching external URLs.
class ExternalLinkService {
  const ExternalLinkService._();

  static const Set<String> _allowedSchemes = {'http', 'https'};

  /// Normalizes and validates a raw URL string.
  /// Returns `null` if the URL is empty, invalid, or uses an unsupported scheme.
  static Uri? normalizeAndValidate(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;

    // Reject dangerous or non-web schemes explicitly.
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('javascript:') ||
        lower.startsWith('data:') ||
        lower.startsWith('vbscript:') ||
        lower.startsWith('file:')) {
      return null;
    }

    final hasScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+\-.]*:').hasMatch(trimmed);
    final candidate = hasScheme ? trimmed : 'https://$trimmed';

    final uri = Uri.tryParse(candidate);
    if (uri == null) return null;

    if (!_allowedSchemes.contains(uri.scheme.toLowerCase())) {
      return null;
    }

    if (uri.host.isEmpty || !uri.host.contains('.')) {
      return null;
    }

    return uri;
  }

  /// Launches [rawUrl] in an external browser/application.
  static Future<ExternalLinkResult> launchExternalUrl(String rawUrl) async {
    final uri = normalizeAndValidate(rawUrl);
    if (uri == null) {
      return ExternalLinkResult.failure('Invalid or unsupported URL.');
    }

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        return ExternalLinkResult.failure(
          'Could not open link: ${uri.toString()}',
        );
      }
      return ExternalLinkResult.ok(uri);
    } catch (_) {
      return ExternalLinkResult.failure(
        'Could not open link: ${uri.toString()}',
      );
    }
  }

  /// Convenience helper for UI widgets: launches [rawUrl] and shows a toast
  /// on failure.
  static Future<void> openWithFeedback(
    BuildContext context,
    String rawUrl,
  ) async {
    final result = await launchExternalUrl(rawUrl);
    if (!result.success && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.errorMessage ?? 'Could not open link.')),
      AppToast.showToast(
        context: context,
        title: 'Link could not be opened',
        description: result.errorMessage ?? 'Could not open link.',
        type: ToastificationType.error,
      );
    }
  }
}
