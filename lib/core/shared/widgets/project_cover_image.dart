import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/shared/project_image_resolver.dart';
import 'package:t2mna/core/shared/widgets/teamna_image_viewer.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';

/// Displays a project's cover artwork using [ProjectImageResolver].
///
/// Resolution priority:
/// 1. [localFilePath] (during creation/editing preview)
/// 2. [imageUrl] (validated HTTP/HTTPS remote cover)
/// 3. Static domain cover asset
/// 4. Generic T2MNA fallback artwork (and clean gradient fallback if asset loading fails)
class ProjectCoverImage extends StatelessWidget {
  const ProjectCoverImage({
    super.key,
    this.imageUrl,
    this.domain,
    this.localFilePath,
    this.projectTitle,
    this.aspectRatio,
    this.width,
    this.height,
    this.borderRadius,
    this.fit = BoxFit.cover,
    this.overlayGradient,
    this.semanticLabel,
    this.enablePreview = true,
  });

  final String? imageUrl;
  final String? domain;
  final String? localFilePath;
  final String? projectTitle;
  final double? aspectRatio;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final BoxFit fit;
  final Gradient? overlayGradient;
  final String? semanticLabel;
  final bool enablePreview;

  @override
  Widget build(BuildContext context) {
    final resolution = ProjectImageResolver.resolve(
      imageUrl: imageUrl,
      domain: domain,
    );
    final visual = ProjectImageResolver.domainVisual(domain);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final cleanLocalPath = localFilePath?.trim() ?? '';

    Widget imageChild;
    if (cleanLocalPath.isNotEmpty) {
      imageChild = Image.file(
        File(cleanLocalPath),
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, _, _) => _DomainAssetImage(
          resolution: resolution,
          visual: visual,
          projectTitle: projectTitle,
          fit: fit,
        ),
      );
    } else if (resolution.hasCustomImage) {
      imageChild = CachedNetworkImage(
        imageUrl: resolution.networkUrl!,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        memCacheWidth: 800,
        fadeInDuration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 220),
        fadeOutDuration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 120),
        placeholder: (_, _) => _DomainAssetImage(
          resolution: resolution,
          visual: visual,
          projectTitle: projectTitle,
          fit: fit,
        ),
        errorWidget: (_, _, _) => _DomainAssetImage(
          resolution: resolution,
          visual: visual,
          projectTitle: projectTitle,
          fit: fit,
        ),
      );
    } else {
      imageChild = _DomainAssetImage(
        resolution: resolution,
        visual: visual,
        projectTitle: projectTitle,
        fit: fit,
      );
    }

    Widget content = Stack(
      fit: StackFit.expand,
      children: [
        imageChild,
        if (overlayGradient != null)
          DecoratedBox(decoration: BoxDecoration(gradient: overlayGradient)),
      ],
    );

    if (enablePreview && cleanLocalPath.isEmpty && resolution.hasCustomImage) {
      final url = resolution.networkUrl!;
      content = GestureDetector(
        onTap: () => TeamnaImageViewer.open(context, [url]),
        child: content,
      );
    }

    if (aspectRatio != null) {
      content = AspectRatio(aspectRatio: aspectRatio!, child: content);
    } else if (width != null || height != null) {
      content = SizedBox(width: width, height: height, child: content);
    }

    if (borderRadius != null) {
      content = ClipRRect(borderRadius: borderRadius!, child: content);
    }

    if (semanticLabel != null && semanticLabel!.trim().isNotEmpty) {
      content = Semantics(image: true, label: semanticLabel, child: content);
    }

    return content;
  }
}

class _DomainAssetImage extends StatelessWidget {
  const _DomainAssetImage({
    required this.resolution,
    required this.visual,
    required this.fit,
    this.projectTitle,
  });

  final ProjectImageResolution resolution;
  final ProjectDomainVisual visual;
  final BoxFit fit;
  final String? projectTitle;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      resolution.effectiveAssetPath,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) {
        if (resolution.effectiveAssetPath != resolution.fallbackAssetPath) {
          return Image.asset(
            resolution.fallbackAssetPath,
            fit: fit,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (_, _, _) => _GradientArtworkFallback(
              visual: visual,
              projectTitle: projectTitle,
            ),
          );
        }
        return _GradientArtworkFallback(
          visual: visual,
          projectTitle: projectTitle,
        );
      },
    );
  }
}

class _GradientArtworkFallback extends StatelessWidget {
  const _GradientArtworkFallback({required this.visual, this.projectTitle});

  final ProjectDomainVisual visual;
  final String? projectTitle;

  @override
  Widget build(BuildContext context) {
    final cleanTitle = (projectTitle ?? '').trim();
    final initial = cleanTitle.isNotEmpty ? cleanTitle[0].toUpperCase() : 'T';

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            visual.accentColor.withValues(alpha: 0.90),
            AppColors.primaryColor,
            const Color(0xFF1F123E),
          ],
        ),
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            top: -18,
            end: -12,
            child: Icon(
              visual.icon,
              size: 92,
              color: AppColors.whiteColor.withValues(alpha: 0.14),
            ),
          ),
          Center(
            child: Text(
              initial,
              style: TextStyles.logoFont.copyWith(
                fontFamily: AppFonts.Montserrat,
                color: AppColors.whiteColor.withValues(alpha: 0.18),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
