import 'package:flutter/material.dart';
import 'package:t2mna/core/constants/app_assets.dart';
import 'package:t2mna/core/theme/app_colors.dart';

/// Immutable resolution result for a project's cover artwork.
///
/// Priority order:
/// 1. [networkUrl] — validated user-uploaded project cover image.
/// 2. [domainAssetPath] — static domain artwork matching the project's domain.
/// 3. [fallbackAssetPath] — generic T2MNA fallback artwork.
@immutable
class ProjectImageResolution {
  const ProjectImageResolution({
    this.networkUrl,
    required this.domainAssetPath,
    this.fallbackAssetPath = AppAssets.projectDomainDefault,
  });

  final String? networkUrl;
  final String domainAssetPath;
  final String fallbackAssetPath;

  bool get hasCustomImage => networkUrl != null && networkUrl!.isNotEmpty;

  String get effectiveAssetPath =>
      domainAssetPath.isNotEmpty ? domainAssetPath : fallbackAssetPath;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectImageResolution &&
          runtimeType == other.runtimeType &&
          networkUrl == other.networkUrl &&
          domainAssetPath == other.domainAssetPath &&
          fallbackAssetPath == other.fallbackAssetPath;

  @override
  int get hashCode =>
      Object.hash(networkUrl, domainAssetPath, fallbackAssetPath);
}

/// Visual styling metadata associated with a project domain.
@immutable
class ProjectDomainVisual {
  const ProjectDomainVisual({
    required this.key,
    required this.label,
    required this.accentColor,
    required this.tintColor,
    required this.icon,
    required this.assetPath,
  });

  final String key;
  final String label;
  final Color accentColor;
  final Color tintColor;
  final IconData icon;
  final String assetPath;
}

/// Central resolver for project cover images and domain visual metadata.
abstract final class ProjectImageResolver {
  static const String defaultAsset = AppAssets.projectDomainDefault;

  /// Resolves the image source priority for a project:
  /// 1. User-uploaded cover image URL (when valid HTTP/HTTPS).
  /// 2. Static default image for the project's domain.
  /// 3. Generic T2MNA fallback artwork.
  static ProjectImageResolution resolve({String? imageUrl, String? domain}) {
    final validUrl = sanitizeNetworkUrl(imageUrl);
    final domainAsset = resolveDomainAsset(domain);
    return ProjectImageResolution(
      networkUrl: validUrl,
      domainAssetPath: domainAsset,
      fallbackAssetPath: defaultAsset,
    );
  }

  /// Selects the first usable cover from current and legacy project fields.
  static String? fromProjectFields(Map<String, dynamic> data) {
    for (final key in const [
      'coverImage',
      'projectImage',
      'imageUrl',
      'logoUrl',
    ]) {
      final value = data[key];
      if (value is! String) continue;
      final url = sanitizeNetworkUrl(value);
      if (url != null) return url;
    }
    return null;
  }

  /// Validates and normalizes an external image URL.
  /// Returns `null` for empty, malformed, or non-HTTP(S) URLs so UI never
  /// attempts to render a broken network image.
  static String? sanitizeNetworkUrl(String? rawUrl) {
    if (rawUrl == null) return null;
    var trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;

    final markdownMatch = RegExp(r'\]\((https?://[^)]+)\)').firstMatch(trimmed);
    if (markdownMatch != null) {
      trimmed = markdownMatch.group(1)!.trim();
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
      return null;
    }
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') {
      return null;
    }
    if (uri.host.trim().isEmpty) {
      return null;
    }
    return trimmed;
  }

  /// Normalizes raw backend/UI domain strings to a canonical domain key.
  static String normalizeDomainKey(String? domain) {
    final raw = (domain ?? '').trim().toLowerCase();
    if (raw.isEmpty) return 'other';
    final compact = raw.replaceAll(RegExp(r'[\s_-]+'), '');

    if (compact.contains('edtech') ||
        compact == 'ed' ||
        compact.contains('education') ||
        compact.contains('learn')) {
      return 'edtech';
    }
    if (compact.contains('health') || compact.contains('med')) {
      return 'health';
    }
    if (compact.contains('fintech') ||
        compact.contains('finance') ||
        compact.contains('bank')) {
      return 'fintech';
    }
    if (compact.contains('transport') ||
        compact.contains('mobility') ||
        compact.contains('logistic') ||
        compact.contains('travel')) {
      return 'transport';
    }
    if (compact.contains('commerce') ||
        compact.contains('shop') ||
        compact.contains('retail')) {
      return 'ecommerce';
    }
    if (compact.contains('social') || compact.contains('community')) {
      return 'social';
    }
    return compact;
  }

  /// Returns a clean user-facing label for a domain while preserving custom
  /// domain names.
  static String displayDomainLabel(String? domain) {
    final clean = (domain ?? '').trim();
    if (clean.isEmpty) return 'General';
    final key = normalizeDomainKey(clean);
    switch (key) {
      case 'edtech':
        return 'EdTech';
      case 'health':
        return 'Health';
      case 'fintech':
        return 'FinTech';
      case 'transport':
        return 'Transport';
      case 'ecommerce':
        return 'E-commerce';
      case 'social':
        return 'Social';
      case 'other':
        return 'General';
      default:
        return clean
            .split(RegExp(r'[\s_-]+'))
            .where((p) => p.isNotEmpty)
            .map((p) => '${p[0].toUpperCase()}${p.substring(1)}')
            .join(' ');
    }
  }

  /// Resolves the static domain artwork path, falling back to [defaultAsset]
  /// for unknown or empty domains.
  static String resolveDomainAsset(String? domain) {
    final key = normalizeDomainKey(domain);
    switch (key) {
      case 'edtech':
        return AppAssets.projectDomainEdtech;
      case 'health':
        return AppAssets.projectDomainHealth;
      case 'fintech':
        return AppAssets.projectDomainFintech;
      case 'transport':
        return AppAssets.projectDomainTransport;
      case 'ecommerce':
        return AppAssets.projectDomainEcommerce;
      case 'social':
        return AppAssets.projectDomainSocial;
      default:
        return defaultAsset;
    }
  }

  /// Resolves domain visual styling (color, tint, icon, asset) consistently
  /// across Explore, Home, Create Project, and Project Details.
  static ProjectDomainVisual domainVisual(String? domain) {
    final key = normalizeDomainKey(domain);
    final label = displayDomainLabel(domain);
    switch (key) {
      case 'edtech':
        return ProjectDomainVisual(
          key: key,
          label: label,
          accentColor: AppColors.primaryColor,
          tintColor: AppColors.lightPurpleColor,
          icon: Icons.auto_stories_outlined,
          assetPath: AppAssets.projectDomainEdtech,
        );
      case 'health':
        return ProjectDomainVisual(
          key: key,
          label: label,
          accentColor: AppColors.greenColor,
          tintColor: AppColors.lightGreenColor,
          icon: Icons.favorite_border_rounded,
          assetPath: AppAssets.projectDomainHealth,
        );
      case 'fintech':
        return ProjectDomainVisual(
          key: key,
          label: label,
          accentColor: const Color(0xFF2F3A8F),
          tintColor: const Color(0xFFE9ECFB),
          icon: Icons.account_balance_wallet_outlined,
          assetPath: AppAssets.projectDomainFintech,
        );
      case 'transport':
        return ProjectDomainVisual(
          key: key,
          label: label,
          accentColor: AppColors.orangeColor,
          tintColor: const Color(0xFFFFEFE2),
          icon: Icons.route_outlined,
          assetPath: AppAssets.projectDomainTransport,
        );
      case 'ecommerce':
        return ProjectDomainVisual(
          key: key,
          label: label,
          accentColor: const Color(0xFF7B4397),
          tintColor: const Color(0xFFF4E9FA),
          icon: Icons.shopping_bag_outlined,
          assetPath: AppAssets.projectDomainEcommerce,
        );
      case 'social':
        return ProjectDomainVisual(
          key: key,
          label: label,
          accentColor: const Color(0xFF6B3FA0),
          tintColor: AppColors.lightPurpleColor,
          icon: Icons.forum_outlined,
          assetPath: AppAssets.projectDomainSocial,
        );
      default:
        return ProjectDomainVisual(
          key: key,
          label: label,
          accentColor: AppColors.primaryColor,
          tintColor: AppColors.lightPurpleColor,
          icon: Icons.layers_outlined,
          assetPath: AppAssets.projectDomainDefault,
        );
    }
  }
}
