import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/domain/entities/home_project_entity.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

class HomeFeaturedCard extends StatelessWidget {
  const HomeFeaturedCard({
    super.key,
    required this.project,
    required this.onViewProject,
  });

  final HomeProjectEntity project;
  final VoidCallback onViewProject;

  @override
  Widget build(BuildContext context) {
    final domainLabel = project.domainId.trim().isEmpty
        ? 'Featured'
        : WorkspaceTokens.formatLabel(project.domainId);

    final highlightChips = _uniqueHighlights(project);
    final hasImage =
        project.imageUrl != null && project.imageUrl!.trim().isNotEmpty;
    final artworkTheme = _CategoryArtworkTheme.forProject(project);

    return GestureDetector(
      onTap: onViewProject,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26.r),
          boxShadow: [
            BoxShadow(
              color: artworkTheme.primary.withValues(alpha: 0.22),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26.r),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (hasImage)
                CachedNetworkImage(
                  imageUrl: project.imageUrl!.trim(),
                  fit: BoxFit.cover,
                  placeholder: (_, _) => _CategoryArtworkFallback(
                    projectName: project.projectName,
                    theme: artworkTheme,
                  ),
                  errorWidget: (_, _, _) => _CategoryArtworkFallback(
                    projectName: project.projectName,
                    theme: artworkTheme,
                  ),
                )
              else
                _CategoryArtworkFallback(
                  projectName: project.projectName,
                  theme: artworkTheme,
                ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.10),
                      const Color(0xFF170D30).withValues(alpha: 0.56),
                      const Color(0xFF120A26).withValues(alpha: 0.92),
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(18.r),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 11.r,
                            vertical: 5.r,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.whiteColor.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(
                              AppSizes.radiusRound,
                            ),
                            border: Border.all(
                              color: AppColors.whiteColor.withValues(
                                alpha: 0.30,
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                artworkTheme.icon,
                                size: 12,
                                color: AppColors.whiteColor,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                domainLabel,
                                style: TextStyles.caption2.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: AppColors.whiteColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        if (project.totalOpenSeats > 0)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 11.r,
                              vertical: 5.r,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.orangeColor,
                              borderRadius: BorderRadius.circular(
                                AppSizes.radiusRound,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.orangeColor.withValues(
                                    alpha: 0.35,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Text(
                              project.totalOpenSeats == 1
                                  ? '1 seat open'
                                  : '${project.totalOpenSeats} seats open',
                              style: TextStyles.caption2.copyWith(
                                fontFamily: AppFonts.Poppins,
                                color: AppColors.whiteColor,
                                fontWeight: FontWeight.w700,
                                fontSize: 10.5,
                              ),
                            ),
                          ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          project.projectName.trim().isEmpty
                              ? 'Untitled Project'
                              : project.projectName.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles.headline2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: AppColors.whiteColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 20,
                            height: 1.2,
                          ),
                        ),
                        if (project.problemStatement.trim().isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            project.problemStatement.trim(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles.caption2.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: AppColors.whiteColor.withValues(
                                alpha: 0.88,
                              ),
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: highlightChips
                                    .take(2)
                                    .map(
                                      (chip) => Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.whiteColor
                                              .withValues(alpha: 0.16),
                                          borderRadius: BorderRadius.circular(
                                            AppSizes.radiusRound,
                                          ),
                                          border: Border.all(
                                            color: AppColors.whiteColor
                                                .withValues(alpha: 0.16),
                                          ),
                                        ),
                                        child: Text(
                                          chip,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyles.caption2.copyWith(
                                            fontFamily: AppFonts.Poppins,
                                            color: AppColors.whiteColor,
                                            fontWeight: FontWeight.w500,
                                            fontSize: 10.5,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: onViewProject,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.whiteColor,
                                foregroundColor: AppColors.primaryColor,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 9,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppSizes.radiusRound,
                                  ),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'View Project',
                                    style: TextStyles.caption2.copyWith(
                                      fontFamily: AppFonts.Poppins,
                                      color: AppColors.primaryColor,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 14,
                                    color: AppColors.primaryColor,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static List<String> _uniqueHighlights(HomeProjectEntity project) {
    final seen = <String>{};
    final result = <String>[];

    void addCandidate(String raw) {
      final clean = raw.trim();
      if (clean.isEmpty) return;
      final key = clean.toLowerCase();
      if (seen.add(key)) {
        result.add(clean);
      }
    }

    for (final role in project.roles) {
      addCandidate(role.title);
    }
    for (final tech in project.techStack) {
      addCandidate(tech);
    }
    return result;
  }
}

class _CategoryArtworkTheme {
  const _CategoryArtworkTheme({
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.icon,
    required this.alignmentA,
    required this.alignmentB,
  });

  final Color primary;
  final Color secondary;
  final Color accent;
  final IconData icon;
  final Alignment alignmentA;
  final Alignment alignmentB;

  static _CategoryArtworkTheme forProject(HomeProjectEntity project) {
    final domain = project.domainId.trim().toLowerCase();
    if (domain.contains('commerce') || domain.contains('shop')) {
      return const _CategoryArtworkTheme(
        primary: Color(0xFF4B2E94),
        secondary: Color(0xFF7B4397),
        accent: AppColors.orangeColor,
        icon: Icons.shopping_bag_outlined,
        alignmentA: Alignment.topRight,
        alignmentB: Alignment.bottomLeft,
      );
    }
    if (domain.contains('fin')) {
      return const _CategoryArtworkTheme(
        primary: Color(0xFF28245E),
        secondary: Color(0xFF5B3AA8),
        accent: Color(0xFF2BA58B),
        icon: Icons.account_balance_wallet_outlined,
        alignmentA: Alignment.topLeft,
        alignmentB: Alignment.bottomRight,
      );
    }
    if (domain.contains('health') || domain.contains('med')) {
      return const _CategoryArtworkTheme(
        primary: Color(0xFF2B3A67),
        secondary: Color(0xFF6644B8),
        accent: Color(0xFF38BDF8),
        icon: Icons.favorite_border_rounded,
        alignmentA: Alignment.topRight,
        alignmentB: Alignment.centerLeft,
      );
    }
    if (domain.contains('ed') || domain.contains('learn')) {
      return const _CategoryArtworkTheme(
        primary: AppColors.primaryColor,
        secondary: Color(0xFF3A2078),
        accent: Color(0xFFF59E0B),
        icon: Icons.auto_stories_outlined,
        alignmentA: Alignment.topRight,
        alignmentB: Alignment.bottomLeft,
      );
    }
    if (domain.contains('transport') || domain.contains('travel')) {
      return const _CategoryArtworkTheme(
        primary: Color(0xFF33266B),
        secondary: Color(0xFF574AE2),
        accent: AppColors.orangeColor,
        icon: Icons.route_outlined,
        alignmentA: Alignment.centerRight,
        alignmentB: Alignment.topLeft,
      );
    }
    if (domain.contains('social') || domain.contains('comm')) {
      return const _CategoryArtworkTheme(
        primary: Color(0xFF53288C),
        secondary: Color(0xFF8B3A7D),
        accent: AppColors.orangeColor,
        icon: Icons.forum_outlined,
        alignmentA: Alignment.topLeft,
        alignmentB: Alignment.bottomRight,
      );
    }
    return const _CategoryArtworkTheme(
      primary: AppColors.primaryColor,
      secondary: Color(0xFF2D1B55),
      accent: AppColors.purple500,
      icon: Icons.layers_outlined,
      alignmentA: Alignment.topRight,
      alignmentB: Alignment.bottomLeft,
    );
  }
}

class _CategoryArtworkFallback extends StatelessWidget {
  const _CategoryArtworkFallback({
    required this.projectName,
    required this.theme,
  });

  final String projectName;
  final _CategoryArtworkTheme theme;

  @override
  Widget build(BuildContext context) {
    final initials = WorkspaceTokens.initialsFor(projectName, fallback: 'T');
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [theme.primary, theme.secondary, const Color(0xFF1F123E)],
        ),
      ),
      child: Stack(
        children: [
          Align(
            alignment: theme.alignmentA,
            child: Transform.translate(
              offset: const Offset(30, -30),
              child: Container(
                width: 155,
                height: 155,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.accent.withValues(alpha: 0.28),
                ),
              ),
            ),
          ),
          Align(
            alignment: theme.alignmentB,
            child: Transform.translate(
              offset: const Offset(-28, 12),
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.whiteColor.withValues(alpha: 0.14),
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          PositionedDirectional(
            top: 28,
            end: 26,
            child: Icon(
              theme.icon,
              size: 76,
              color: AppColors.whiteColor.withValues(alpha: 0.08),
            ),
          ),
          PositionedDirectional(
            bottom: 34,
            end: 24,
            child: Text(
              initials,
              style: TextStyles.logoFont.copyWith(
                fontFamily: AppFonts.Montserrat,
                fontSize: 66,
                color: AppColors.whiteColor.withValues(alpha: 0.07),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
