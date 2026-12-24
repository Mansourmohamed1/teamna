import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/core/services/external_link_service.dart';
import 'package:t2mna/core/shared/widgets/profile_photo_preview.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/profile/presentation/widgets/unified/profile_links_section.dart';

/// Compact, balanced, purple-accented profile hero card shared by owner and
/// public developer profile screens.
class ProfileHeroSection extends StatelessWidget {
  const ProfileHeroSection({
    super.key,
    required this.profile,
    this.subtitleOverride,
    this.trailingAction,
    this.onOpenUrl,
  });

  final UserProfileModel profile;
  final String? subtitleOverride;
  final Widget? trailingAction;
  final ValueChanged<String>? onOpenUrl;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final name = profile.fullName.trim().isEmpty
        ? (ar ? 'مطور' : 'Developer')
        : profile.fullName.trim();
    final subtitle = (subtitleOverride ?? profile.roleAndCity).trim();
    final photo = profile.photoUrl?.trim() ?? '';
    final links =
        <(String, String)>[
              ('GitHub', profile.githubUrl),
              ('LinkedIn', profile.linkedinUrl),
              ('Portfolio', profile.portfolioUrl),
              ('Behance', profile.behanceUrl),
              ('Dribbble', profile.dribbbleUrl),
              for (final link in profile.customLinks) (link.title, link.url),
            ]
            .where(
              (link) =>
                  ExternalLinkService.normalizeAndValidate(link.$2) != null,
            )
            .toList();

    final avatar = ProfilePhotoPreview(
      photoUrl: photo,
      child: Container(
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colors.primary,
              AppColors.purple500.withValues(alpha: 0.60),
            ],
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: semantic.card,
          ),
          child: CircleAvatar(
            radius: 30,
            backgroundColor: semantic.selectedSurface,
            child: ClipOval(
              child: photo.isEmpty
                  ? _initials(colors)
                  : CachedNetworkImage(
                      imageUrl: photo,
                      width: 60,
                      height: 60,
                      fit: BoxFit.cover,
                      placeholder: (_, _) => _initials(colors),
                      errorWidget: (_, _, _) => _initials(colors),
                    ),
            ),
          ),
        ),
      ),
    );

    final hasBio = profile.bio.trim().isNotEmpty;
    final hasLinks = onOpenUrl != null && links.isNotEmpty;
    final hasMetaChips =
        profile.lookingForProjects ||
        (profile.initiative.trim().isNotEmpty &&
            profile.initiative.trim() != 'Not added yet') ||
        (profile.level.trim().isNotEmpty &&
            profile.level.trim() != 'Not added yet');

    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? semantic.card
            : AppColors.whiteColor.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark
              ? semantic.border
              : AppColors.primaryColor.withValues(alpha: 0.12),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: AppColors.primaryColor.withValues(alpha: 0.065),
                  blurRadius: 18,
                  offset: const Offset(0, 7),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Compact purple-tinted header band housing avatar, identity & edit action.
          Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: isDark
                    ? [
                        colors.primaryContainer.withValues(alpha: 0.58),
                        semantic.card,
                      ]
                    : [
                        AppColors.lightPurpleColor.withValues(alpha: 0.95),
                        AppColors.lightPurpleColor.withValues(alpha: 0.22),
                      ],
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                avatar,
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 5,
                              runSpacing: 2,
                              children: [
                                Text(
                                  name,
                                  style: text.titleMedium?.copyWith(
                                    color: semantic.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 17,
                                    height: 1.2,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                                if (profile.isVerified)
                                  Icon(
                                    Icons.verified_rounded,
                                    color: colors.primary,
                                    size: 18,
                                  ),
                              ],
                            ),
                          ),
                          if (trailingAction != null) ...[
                            const SizedBox(width: 4),
                            Material(
                              color: isDark
                                  ? semantic.surface.withValues(alpha: 0.85)
                                  : AppColors.whiteColor.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(20),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                child: trailingAction!,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      if (hasMetaChips) ...[
                        const SizedBox(height: 7),
                        Wrap(
                          spacing: 6,
                          runSpacing: 5,
                          children: [
                            if (profile.lookingForProjects)
                              _HeroStatusPill(
                                label: ar
                                    ? 'متاح للمشاريع'
                                    : 'Open to projects',
                                color: semantic.success,
                                dot: true,
                              ),
                            if (profile.initiative.trim().isNotEmpty &&
                                profile.initiative.trim() != 'Not added yet')
                              _HeroStatusPill(
                                label: profile.initiative.trim(),
                                color: colors.primary,
                                icon: Icons.school_outlined,
                              ),
                            if (profile.level.trim().isNotEmpty &&
                                profile.level.trim() != 'Not added yet')
                              _HeroStatusPill(
                                label: profile.level.trim(),
                                color: semantic.textSecondary,
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Compact bio + social actions strip.
          if (hasBio || hasLinks)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasBio)
                    Text(
                      profile.bio.trim(),
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: semantic.textSecondary,
                        fontSize: 12.5,
                        height: 1.42,
                      ),
                    ),
                  if (hasBio && hasLinks) const SizedBox(height: 9),
                  if (hasLinks)
                    Wrap(
                      spacing: 7,
                      runSpacing: 6,
                      children: [
                        for (final link in links)
                          Tooltip(
                            message: link.$1,
                            child: Material(
                              color: semantic.selectedSurface,
                              shape: CircleBorder(
                                side: BorderSide(
                                  color: colors.primary.withValues(alpha: 0.14),
                                ),
                              ),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => onOpenUrl!(link.$2),
                                child: SizedBox(
                                  width: 34,
                                  height: 34,
                                  child: Icon(
                                    ProfileLinksSection.iconForLink(
                                      link.$1,
                                      link.$2,
                                    ),
                                    size: 16,
                                    color: colors.primary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _initials(ColorScheme colors) => SizedBox(
    width: 60,
    height: 60,
    child: Center(
      child: Text(
        profile.initials.isEmpty ? 'U' : profile.initials,
        style: TextStyle(
          color: colors.onPrimaryContainer,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
  );
}

class _HeroStatusPill extends StatelessWidget {
  const _HeroStatusPill({
    required this.label,
    required this.color,
    this.icon,
    this.dot = false,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: semantic.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
          ] else if (icon != null) ...[
            Icon(icon, size: 11.5, color: color),
            const SizedBox(width: 3.5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 10.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
