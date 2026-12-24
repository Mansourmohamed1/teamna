import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:share_plus/share_plus.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/shared/widgets/project_cover_image.dart';
import 'package:t2mna/core/shared/widgets/project_share_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

/// Sliver delegate that renders the immersive, full-bleed collapsing project
/// hero with symmetric curved bottom-edge cutouts revealing the shared
/// [TeamnaHomeBackground] beneath.
class WorkspaceCollapsingHeroDelegate extends SliverPersistentHeaderDelegate {
  WorkspaceCollapsingHeroDelegate({
    required this.project,
    required this.roleLabel,
    required this.isLeaderRole,
    required this.onSettingsTap,
    required this.topPadding,
    this.showShare = false,
    this.onBackTap,
    this.expandedContentHeight = 256,
  });

  final ProjectWorkspaceModel project;
  final String roleLabel;
  final bool isLeaderRole;
  final VoidCallback onSettingsTap;
  final double topPadding;
  final bool showShare;
  final VoidCallback? onBackTap;
  final double expandedContentHeight;

  @override
  double get minExtent => topPadding + kToolbarHeight + 4;

  @override
  double get maxExtent => topPadding + expandedContentHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final range = (maxExtent - minExtent).clamp(1.0, double.infinity);
    final progress = (shrinkOffset / range).clamp(0.0, 1.0);
    return _WorkspaceHeroSurface(
      project: project,
      roleLabel: roleLabel,
      isLeaderRole: isLeaderRole,
      onSettingsTap: onSettingsTap,
      showShare: showShare,
      onBackTap: onBackTap,
      collapseProgress: progress,
      topPadding: topPadding,
    );
  }

  @override
  bool shouldRebuild(covariant WorkspaceCollapsingHeroDelegate oldDelegate) {
    return oldDelegate.project != project ||
        oldDelegate.roleLabel != roleLabel ||
        oldDelegate.isLeaderRole != isLeaderRole ||
        oldDelegate.showShare != showShare ||
        oldDelegate.topPadding != topPadding ||
        oldDelegate.expandedContentHeight != expandedContentHeight;
  }
}

/// Standalone non-sliver wrapper matching [WorkspaceCollapsingHeroDelegate]'s
/// immersive full-bleed hero with curved edge cutouts.
class WorkspaceShellHeader extends StatelessWidget {
  const WorkspaceShellHeader({
    super.key,
    required this.project,
    required this.roleLabel,
    required this.isLeaderRole,
    required this.onSettingsTap,
    this.showShare = false,
    this.onBackTap,
  });

  final ProjectWorkspaceModel project;
  final String roleLabel;
  final bool isLeaderRole;
  final VoidCallback onSettingsTap;
  final bool showShare;
  final VoidCallback? onBackTap;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;
    return SizedBox(
      width: double.infinity,
      height: topPadding + 240,
      child: _WorkspaceHeroSurface(
        project: project,
        roleLabel: roleLabel,
        isLeaderRole: isLeaderRole,
        onSettingsTap: onSettingsTap,
        showShare: showShare,
        onBackTap: onBackTap,
        collapseProgress: 0,
        topPadding: topPadding,
      ),
    );
  }
}

class _WorkspaceHeroSurface extends StatelessWidget {
  const _WorkspaceHeroSurface({
    required this.project,
    required this.roleLabel,
    required this.isLeaderRole,
    required this.onSettingsTap,
    required this.showShare,
    required this.onBackTap,
    required this.collapseProgress,
    required this.topPadding,
  });

  final ProjectWorkspaceModel project;
  final String roleLabel;
  final bool isLeaderRole;
  final VoidCallback onSettingsTap;
  final bool showShare;
  final VoidCallback? onBackTap;
  final double collapseProgress;
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final name = project.projectName.trim().isEmpty
        ? (ar ? 'مساحة المشروع' : 'Project Workspace')
        : project.projectName.trim();
    final domain = WorkspaceTokens.formatLabel(project.domainId);
    final rawStatus = project.status.trim().toLowerCase();
    final statusLabel = _localizedStatus(rawStatus, project.status, ar);
    final statusDotColor = _statusDotColor(rawStatus);
    final term = WorkspaceTokens.formatLabel(project.commitment.term);
    final membersCount = project.members.length;
    final weeks = project.commitment.durationWeeks;
    final hours = project.commitment.weeklyHours;
    final openSeats = project.totalOpenSeats;

    final cutoutRadius = lerpDouble(26.0, 0.0, collapseProgress)!;
    final expandedOpacity = (1.0 - (collapseProgress / 0.56)).clamp(0.0, 1.0);
    final collapsedTitleOpacity = ((collapseProgress - 0.52) / 0.38).clamp(
      0.0,
      1.0,
    );
    final compact = MediaQuery.sizeOf(context).width < 360;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Full-bleed cover image clipped with symmetric circular concave edge
        // cutouts so the shared TeamnaHomeBackground flows seamlessly beneath.
        ClipPath(
          clipper: _WorkspaceHeroCutoutClipper(cutoutRadius: cutoutRadius),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ProjectCoverImage(
                imageUrl: project.coverImageUrl,
                domain: project.domainId,
                projectTitle: name,
                fit: BoxFit.cover,
                enablePreview: collapseProgress < 0.25,
                semanticLabel: '$name project cover',
                overlayGradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.28, 0.62, 1.0],
                  colors: [
                    Colors.black.withValues(alpha: 0.48),
                    const Color(0xFF170D30).withValues(alpha: 0.20),
                    const Color(0xFF170D30).withValues(alpha: 0.72),
                    const Color(0xFF120A26).withValues(alpha: 0.95),
                  ],
                ),
              ),
              // Subtle dark-purple frosted tint when collapsed for crisp title legibility.
              if (collapseProgress > 0.2)
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1038).withValues(
                        alpha: (collapseProgress * 0.55).clamp(0.0, 0.55),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),

        // Expanded project identity & indicators layered directly OVER the cover image.
        if (expandedOpacity > 0.01)
          PositionedDirectional(
            start: 20.w,
            end: 20.w,
            bottom: cutoutRadius + 14.h,
            child: IgnorePointer(
              ignoring: expandedOpacity < 0.2,
              child: Opacity(
                opacity: expandedOpacity,
                child: Transform.translate(
                  offset: Offset(0, -14 * collapseProgress),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        spacing: 6.w,
                        runSpacing: 5.h,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _HeroRolePill(
                            label: roleLabel,
                            isLeaderRole: isLeaderRole,
                          ),
                          if (statusLabel.isNotEmpty)
                            _HeroGlassPill(
                              label: statusLabel,
                              dotColor: statusDotColor,
                            ),
                          if (domain.isNotEmpty)
                            _HeroGlassPill(
                              label: domain,
                              icon: Icons.category_outlined,
                            ),
                          if (term.isNotEmpty)
                            _HeroGlassPill(
                              label: term,
                              icon: Icons.school_outlined,
                            ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyles.headline1.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: compact ? 20.sp : 23.sp,
                          height: 1.18,
                          shadows: const [
                            Shadow(
                              color: Color(0x66000000),
                              blurRadius: 10,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                      if (membersCount > 0 ||
                          weeks > 0 ||
                          hours > 0 ||
                          openSeats > 0) ...[
                        SizedBox(height: 7.h),
                        Wrap(
                          spacing: 12.w,
                          runSpacing: 4.h,
                          children: [
                            if (membersCount > 0)
                              _HeroMetaItem(
                                icon: Icons.groups_outlined,
                                label: ar
                                    ? '$membersCount أعضاء'
                                    : '$membersCount ${membersCount == 1 ? 'member' : 'members'}',
                              ),
                            if (weeks > 0 || hours > 0)
                              _HeroMetaItem(
                                icon: Icons.schedule_rounded,
                                label: [
                                  if (weeks > 0)
                                    ar ? '$weeks أسبوع' : '${weeks}w',
                                  if (hours > 0)
                                    ar ? '$hours س/أسبوع' : '${hours}h/w',
                                ].join(' · '),
                              ),
                            if (openSeats > 0)
                              _HeroMetaItem(
                                icon: Icons.person_add_alt_1_outlined,
                                label: ar
                                    ? '$openSeats مقاعد متاحة'
                                    : '$openSeats open',
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),

        // Always-pinned top navigation bar with fading compact title.
        Positioned(
          top: topPadding + 6,
          left: 12,
          right: 12,
          height: kToolbarHeight - 6,
          child: Row(
            children: [
              _HeaderIconButton(
                icon: Icons.arrow_back_rounded,
                tooltip: ar ? 'رجوع' : 'Back',
                onTap: onBackTap ?? () => Navigator.maybePop(context),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: collapsedTitleOpacity > 0.01
                    ? IgnorePointer(
                        ignoring: collapsedTitleOpacity < 0.2,
                        child: Opacity(
                          opacity: collapsedTitleOpacity,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyles.subtitle.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15.5.sp,
                                ),
                              ),
                              Text(
                                [
                                  roleLabel,
                                  if (statusLabel.isNotEmpty) statusLabel,
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyles.caption2.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: Colors.white.withValues(alpha: 0.80),
                                  fontSize: 10.5.sp,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              if (showShare) ...[
                Builder(
                  builder: (buttonContext) => _HeaderIconButton(
                    icon: Icons.share_outlined,
                    tooltip: ar ? 'مشاركة المشروع' : 'Share project',
                    onTap: () => _shareProject(buttonContext, project),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              _HeaderIconButton(
                icon: Icons.settings_outlined,
                tooltip: ar ? 'إعدادات المشروع' : 'Project settings',
                onTap: onSettingsTap,
              ),
            ],
          ),
        ),
      ],
    );
  }

  static String _localizedStatus(String normalized, String raw, bool ar) {
    if (normalized.isEmpty) return '';
    if (!ar) return WorkspaceTokens.formatLabel(raw);
    return switch (normalized) {
      'published' => 'منشور',
      'active' => 'نشط',
      'draft' => 'مسودة',
      'completed' => 'مكتمل',
      'archived' => 'مؤرشف',
      'paused' => 'متوقف',
      _ => WorkspaceTokens.formatLabel(raw),
    };
  }

  static Color _statusDotColor(String normalized) {
    return switch (normalized) {
      'published' || 'active' => AppColors.greenColor,
      'completed' => const Color(0xFF93C5FD),
      'draft' || 'paused' => AppColors.orangeColor,
      'archived' => AppColors.blurcl,
      _ => AppColors.orangeColor,
    };
  }
}

/// Clips the hero's bottom left and right corners with symmetric circular
/// concave cutouts so the underlying shared background shows cleanly through.
class _WorkspaceHeroCutoutClipper extends CustomClipper<Path> {
  const _WorkspaceHeroCutoutClipper({required this.cutoutRadius});

  final double cutoutRadius;

  @override
  Path getClip(Size size) {
    final r = cutoutRadius.clamp(0.0, size.height * 0.45);
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height);
    if (r > 0.5) {
      path
        ..arcToPoint(
          Offset(size.width - r, size.height - r),
          radius: Radius.circular(r),
          clockwise: false,
        )
        ..lineTo(r, size.height - r)
        ..arcToPoint(
          Offset(0, size.height),
          radius: Radius.circular(r),
          clockwise: false,
        );
    } else {
      path.lineTo(0, size.height);
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _WorkspaceHeroCutoutClipper oldClipper) {
    return oldClipper.cutoutRadius != cutoutRadius;
  }
}

class _HeroRolePill extends StatelessWidget {
  const _HeroRolePill({required this.label, required this.isLeaderRole});

  final String label;
  final bool isLeaderRole;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: isLeaderRole ? AppColors.orangeColor : AppColors.primaryColor,
        borderRadius: BorderRadius.circular(WorkspaceTokens.pillRadius),
        boxShadow: [
          BoxShadow(
            color: (isLeaderRole
                    ? AppColors.orangeColor
                    : AppColors.primaryColor)
                .withValues(alpha: 0.35),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isLeaderRole ? Icons.workspace_premium_rounded : Icons.code_rounded,
            size: 12.5.sp,
            color: Colors.white,
          ),
          SizedBox(width: 4.w),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyles.caption2.copyWith(
              fontFamily: AppFonts.Poppins,
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 10.5.sp,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroGlassPill extends StatelessWidget {
  const _HeroGlassPill({required this.label, this.icon, this.dotColor});

  final String label;
  final IconData? icon;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(WorkspaceTokens.pillRadius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor != null) ...[
            Container(
              width: 6.5.w,
              height: 6.5.w,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(width: 5.w),
          ] else if (icon != null) ...[
            Icon(icon, size: 12.sp, color: Colors.white),
            SizedBox(width: 4.w),
          ],
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyles.caption2.copyWith(
              fontFamily: AppFonts.Poppins,
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 10.5.sp,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMetaItem extends StatelessWidget {
  const _HeroMetaItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 13.5.sp,
          color: Colors.white.withValues(alpha: 0.86),
        ),
        SizedBox(width: 4.w),
        Text(
          label,
          style: TextStyles.caption2.copyWith(
            fontFamily: AppFonts.Poppins,
            color: Colors.white.withValues(alpha: 0.90),
            fontWeight: FontWeight.w500,
            fontSize: 11.sp,
          ),
        ),
      ],
    );
  }
}

Future<void> _shareProject(
  BuildContext context,
  ProjectWorkspaceModel project,
) async {
  final box = context.findRenderObject() as RenderBox?;
  final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  final roles = project.requiredRoles.entries
      .where((entry) => entry.value.openSeats > 0)
      .toList();
  final selection = await showDialog<String>(
    context: context,
    builder: (dialogContext) => SimpleDialog(
      title: const Text('Share project'),
      children: [
        SimpleDialogOption(
          onPressed: () => Navigator.pop(dialogContext, ''),
          child: const Text('General project link'),
        ),
        for (final role in roles)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialogContext, role.key),
            child: Text('${role.value.title} · ${role.value.openSeats} open'),
          ),
      ],
    ),
  );
  if (selection == null || !context.mounted) return;
  try {
    await SharePlus.instance.share(
      ShareParams(
        text: ProjectShareMessage.build(
          id: project.id,
          name: project.projectName,
          description: project.problemStatement,
          roleId: selection.isEmpty ? null : selection,
        ),
        sharePositionOrigin: origin,
      ),
    );
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Could not share project.')));
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.36),
        shape: const CircleBorder(
          side: BorderSide(color: Color(0x47FFFFFF)),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, size: 20, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
