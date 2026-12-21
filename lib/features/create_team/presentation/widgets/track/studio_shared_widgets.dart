import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/utils/app_toast.dart';
import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_cubit.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_state.dart';

IconData studioTrackIcon(String trackId) {
  switch (trackId) {
    case 'software_dev':
    case 'mobile':
    case 'flutter':
    case 'ios':
    case 'android':
      return Icons.phone_android_rounded;
    case 'ai_ml':
    case 'research_science':
      return Icons.psychology_rounded;
    case 'data_analytics':
      return Icons.analytics_outlined;
    case 'ui_ux':
    case 'content_media':
      return Icons.palette_outlined;
    case 'cybersecurity':
      return Icons.shield_outlined;
    case 'cloud_devops':
    case 'networking':
      return Icons.cloud_done_outlined;
    case 'qa_testing':
    case 'qa':
      return Icons.bug_report_outlined;
    case 'game_dev':
      return Icons.sports_esports_outlined;
    case 'embedded_iot':
    case 'hardware_electronics':
      return Icons.memory_rounded;
    case 'business_product':
    case 'marketing_growth':
    case 'finance_ops':
      return Icons.trending_up_rounded;
    case 'education_elearning':
      return Icons.school_outlined;
    case 'healthcare_digital':
      return Icons.health_and_safety_outlined;
    default:
      return Icons.layers_outlined;
  }
}

Color studioTrackAccent(String trackId) {
  switch (trackId) {
    case 'mobile':
      return AppColors.primaryColor;
    case 'frontend':
      return AppColors.purple500;
    case 'backend':
      return AppColors.orangeColor;
    case 'ai_ml':
      return AppColors.greenColor;
    case 'ui_ux':
      return AppColors.redColor;
    case 'qa':
      return AppColors.greenColor;
    case 'devops':
      return AppColors.primaryColor;
    default:
      return AppColors.primaryColor;
  }
}

class TrackBentoCard extends StatelessWidget {
  const TrackBentoCard({
    super.key,
    required this.track,
    required this.selectedCount,
    required this.onTap,
    this.isActiveInSplit = false,
  });

  final TrackCatalogItem track;
  final int selectedCount;
  final VoidCallback onTap;
  final bool isActiveInSplit;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final accent = studioTrackAccent(track.id);
    final isSelected = selectedCount > 0 || isActiveInSplit;

    return InkWell(
      borderRadius: BorderRadius.circular(18.r),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: isSelected
              ? accent.withValues(alpha: 0.08)
              : colorScheme.surface,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryColor
                : colorScheme.outline.withValues(alpha: 0.65),
            width: isSelected ? 1.6 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: colorScheme.shadow.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38.w,
                  height: 38.w,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11.r),
                  ),
                  child: Icon(
                    studioTrackIcon(track.id),
                    size: 20.r,
                    color: accent,
                  ),
                ),
                const Spacer(),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: selectedCount > 0
                      ? Container(
                          key: ValueKey('count_$selectedCount'),
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 3.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryColor,
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Text(
                            '$selectedCount',
                            style: TextStyles.caption2.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: AppColors.whiteColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      : Icon(
                          Icons.arrow_forward_ios_rounded,
                          key: const ValueKey('arrow'),
                          size: 14.r,
                          color: colorScheme.onSurfaceVariant,
                        ),
                ),
              ],
            ),
            SizedBox(height: 12.h),
            Text(
              track.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.body.copyWith(
                fontFamily: AppFonts.Poppins,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
                height: 1.25,
              ),
            ),
            if (track.description.isNotEmpty) ...[
              SizedBox(height: 4.h),
              Text(
                track.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyles.caption2.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: colorScheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class SkillBlueprintSection extends StatelessWidget {
  const SkillBlueprintSection({
    super.key,
    required this.form,
    required this.onRemoveSpec,
    required this.onRemoveTrack,
    required this.onClearAll,
    this.onRemoveTech,
  });

  final CreateTeamLoaded form;
  final ValueChanged<SpecializationCatalogItem> onRemoveSpec;
  final ValueChanged<String> onRemoveTrack;
  final VoidCallback onClearAll;
  final ValueChanged<String>? onRemoveTech;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final selectedTracks = form.effectiveCatalog.tracks.where((track) {
      return track.specializations.any(
        (s) => form.selectedSpecializationIds.contains(s.id),
      );
    }).toList();
    final selectedTechs = form.selectedStacks.toList()..sort();

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      child: selectedTracks.isEmpty && selectedTechs.isEmpty
          ? const SizedBox.shrink()
          : Container(
              width: double.infinity,
              margin: EdgeInsets.only(bottom: 16.h),
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: AppColors.lightPurpleColor.withValues(
                  alpha: Theme.of(context).brightness == Brightness.dark
                      ? 0.14
                      : 0.55,
                ),
                borderRadius: BorderRadius.circular(18.r),
                border: Border.all(
                  color: AppColors.primaryColor.withValues(alpha: 0.28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.architecture_rounded,
                        size: 18.r,
                        color: AppColors.primaryColor,
                      ),
                      SizedBox(width: 6.w),
                      Expanded(
                        child: Text(
                          'Your Skill Blueprint',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyles.body.copyWith(
                            fontFamily: AppFonts.Poppins,
                            fontWeight: FontWeight.w700,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: onClearAll,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        child: const Text('Clear all'),
                      ),
                    ],
                  ),
                  SizedBox(height: 8.h),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: 190.h),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ...selectedTracks.map((track) {
                            final specs = track.specializations
                                .where(
                                  (s) => form.selectedSpecializationIds
                                      .contains(s.id),
                                )
                                .toList();
                            return Padding(
                              padding: EdgeInsets.only(bottom: 8.h),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${track.name} (${specs.length})',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyles.caption2.copyWith(
                                            fontFamily: AppFonts.Poppins,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.primaryColor,
                                          ),
                                        ),
                                      ),
                                      InkWell(
                                        borderRadius: BorderRadius.circular(
                                          8.r,
                                        ),
                                        onTap: () => onRemoveTrack(track.id),
                                        child: Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 6.w,
                                            vertical: 2.h,
                                          ),
                                          child: Text(
                                            'Remove',
                                            style: TextStyles.caption2.copyWith(
                                              fontFamily: AppFonts.Poppins,
                                              color: colorScheme.error,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 4.h),
                                  Wrap(
                                    spacing: 6.w,
                                    runSpacing: 6.h,
                                    children: specs
                                        .map(
                                          (spec) => InputChip(
                                            label: Text(spec.name),
                                            visualDensity:
                                                VisualDensity.compact,
                                            onDeleted: () => onRemoveSpec(spec),
                                          ),
                                        )
                                        .toList(),
                                  ),
                                ],
                              ),
                            );
                          }),
                          if (selectedTechs.isNotEmpty) ...[
                            Text(
                              'Technologies (${selectedTechs.length})',
                              style: TextStyles.caption2.copyWith(
                                fontFamily: AppFonts.Poppins,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryColor,
                              ),
                            ),
                            SizedBox(height: 4.h),
                            Wrap(
                              spacing: 6.w,
                              runSpacing: 6.h,
                              children: selectedTechs
                                  .map(
                                    (tech) => InputChip(
                                      avatar: TechLogoBadge(
                                        techName: tech,
                                        size: 18,
                                      ),
                                      label: Text(tech),
                                      visualDensity: VisualDensity.compact,
                                      onDeleted: onRemoveTech != null
                                          ? () => onRemoveTech!(tech)
                                          : null,
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class TechLogoBadge extends StatelessWidget {
  const TechLogoBadge({
    super.key,
    required this.techName,
    this.size = 20,
  });

  final String techName;
  final double size;

  @override
  Widget build(BuildContext context) {
    final lower = techName.trim().toLowerCase();
    final spec = _resolveLogo(lower);
    return Container(
      width: size.r,
      height: size.r,
      decoration: BoxDecoration(
        color: spec.bgColor,
        borderRadius: BorderRadius.circular((size * 0.28).r),
      ),
      alignment: Alignment.center,
      child: spec.icon != null
          ? Icon(spec.icon, size: (size * 0.62).r, color: spec.fgColor)
          : Text(
              spec.label,
              style: TextStyle(
                fontSize: (size * 0.42).sp,
                fontWeight: FontWeight.w800,
                color: spec.fgColor,
                height: 1,
              ),
            ),
    );
  }

  _TechLogoSpec _resolveLogo(String lower) {
    if (lower.contains('flutter')) {
      return const _TechLogoSpec(
        'Fl',
        Color(0xFF02569B),
        Colors.white,
        Icons.flutter_dash,
      );
    }
    if (lower.contains('react native')) {
      return const _TechLogoSpec('RN', Color(0xFF20232A), Color(0xFF61DAFB));
    }
    if (lower == 'react') {
      return const _TechLogoSpec('Re', Color(0xFF20232A), Color(0xFF61DAFB));
    }
    if (lower.contains('angular')) {
      return const _TechLogoSpec('Ng', Color(0xFFDD0031), Colors.white);
    }
    if (lower.contains('vue')) {
      return const _TechLogoSpec('Vu', Color(0xFF42B883), Colors.white);
    }
    if (lower.contains('next')) {
      return const _TechLogoSpec('Nx', Color(0xFF111111), Colors.white);
    }
    if (lower.contains('svelte')) {
      return const _TechLogoSpec('Sv', Color(0xFFFF3E00), Colors.white);
    }
    if (lower.contains('node')) {
      return const _TechLogoSpec('JS', Color(0xFF339933), Colors.white);
    }
    if (lower.contains('.net')) {
      return const _TechLogoSpec('.N', Color(0xFF512BD4), Colors.white);
    }
    if (lower.contains('django') || lower.contains('python')) {
      return const _TechLogoSpec('Py', Color(0xFF3776AB), Color(0xFFFFD43B));
    }
    if (lower.contains('laravel') || lower.contains('php')) {
      return const _TechLogoSpec('Lv', Color(0xFFFF2D20), Colors.white);
    }
    if (lower.contains('spring') || lower.contains('java')) {
      return const _TechLogoSpec('Sp', Color(0xFF6DB33F), Colors.white);
    }
    if (lower == 'go') {
      return const _TechLogoSpec('Go', Color(0xFF00ADD8), Colors.white);
    }
    if (lower.contains('kotlin')) {
      return const _TechLogoSpec('Kt', Color(0xFF7F52FF), Colors.white);
    }
    if (lower.contains('swift')) {
      return const _TechLogoSpec('Sw', Color(0xFFFA7343), Colors.white);
    }
    if (lower.contains('firebase')) {
      return const _TechLogoSpec('Fb', Color(0xFFFFCA28), Color(0xFF212121));
    }
    if (lower.contains('docker')) {
      return const _TechLogoSpec('Dk', Color(0xFF2496ED), Colors.white);
    }
    if (lower.contains('figma')) {
      return const _TechLogoSpec('Fg', Color(0xFFA259FF), Colors.white);
    }
    final trimmed = techName.trim();
    final fallback = trimmed.isEmpty
        ? 'T'
        : trimmed.substring(0, trimmed.length >= 2 ? 2 : 1).toUpperCase();
    return _TechLogoSpec(fallback, AppColors.primaryColor, Colors.white);
  }
}

class _TechLogoSpec {
  const _TechLogoSpec(this.label, this.bgColor, this.fgColor, [this.icon]);
  final String label;
  final Color bgColor;
  final Color fgColor;
  final IconData? icon;
}

class OptionalTechnologiesSection extends StatefulWidget {
  const OptionalTechnologiesSection({
    super.key,
    required this.cubit,
    required this.form,
  });

  final CreateTeamCubit cubit;
  final CreateTeamLoaded form;

  @override
  State<OptionalTechnologiesSection> createState() =>
      _OptionalTechnologiesSectionState();
}

class _OptionalTechnologiesSectionState
    extends State<OptionalTechnologiesSection> {
  final TextEditingController _customTechController = TextEditingController();
  bool _expanded = false;

  @override
  void dispose() {
    _customTechController.dispose();
    super.dispose();
  }

  void _addCustomTechnology() {
    final clean = _customTechController.text.trim();
    if (clean.isEmpty) {
      AppToast.showToast(
        context: context,
        title: 'Invalid name',
        description: 'Please enter a technology name.',
        type: ToastificationType.warning,
      );
      return;
    }
    final exists = widget.form.selectedStacks.any(
      (s) => s.trim().toLowerCase() == clean.toLowerCase(),
    );
    if (exists) {
      AppToast.showToast(
        context: context,
        title: 'Already selected',
        description: '$clean is already in your technologies.',
        type: ToastificationType.info,
      );
      return;
    }
    widget.cubit.toggleStack(clean);
    _customTechController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final suggestedTechs = widget.form.techCatalog
        .suggestedTechnologiesForSpecializations(
          widget.form.selectedSpecializationIds,
        );
    final selectedLower = widget.form.selectedStacks
        .map((e) => e.trim().toLowerCase())
        .toSet();

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: colorScheme.outline.withValues(alpha: 0.65)),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16.r),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
              child: Row(
                children: [
                  Icon(
                    Icons.tune_rounded,
                    size: 18.r,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Optional Technologies & Tools',
                          style: TextStyles.caption.copyWith(
                            fontFamily: AppFonts.Poppins,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          widget.form.selectedStacks.isEmpty
                              ? 'Add specific frameworks or custom tools (optional)'
                              : '${widget.form.selectedStacks.length} selected',
                          style: TextStyles.caption2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: !_expanded
                ? const SizedBox.shrink()
                : Padding(
                    padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 14.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (suggestedTechs.isNotEmpty) ...[
                          Wrap(
                            spacing: 8.w,
                            runSpacing: 8.h,
                            children: suggestedTechs.map((tech) {
                              final selected = selectedLower.contains(
                                tech.normalizedName,
                              );
                              return FilterChip(
                                avatar: TechLogoBadge(
                                  techName: tech.name,
                                  size: 18,
                                ),
                                label: Text(tech.name),
                                selected: selected,
                                selectedColor: AppColors.lightPurpleColor,
                                checkmarkColor: AppColors.primaryColor,
                                onSelected: (_) =>
                                    widget.cubit.toggleStack(tech.name),
                              );
                            }).toList(),
                          ),
                          SizedBox(height: 10.h),
                        ],
                        if (widget.form.selectedStacks.isNotEmpty) ...[
                          Wrap(
                            spacing: 8.w,
                            runSpacing: 6.h,
                            children: widget.form.selectedStacks
                                .map(
                                  (tech) => InputChip(
                                    avatar: TechLogoBadge(
                                      techName: tech,
                                      size: 18,
                                    ),
                                    label: Text(tech),
                                    onDeleted: () =>
                                        widget.cubit.toggleStack(tech),
                                  ),
                                )
                                .toList(),
                          ),
                          SizedBox(height: 10.h),
                        ],
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _customTechController,
                                decoration: InputDecoration(
                                  hintText: 'Add custom technology...',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12.r),
                                  ),
                                  isDense: true,
                                ),
                                onSubmitted: (_) => _addCustomTechnology(),
                              ),
                            ),
                            SizedBox(width: 8.w),
                            ElevatedButton(
                              onPressed: _addCustomTechnology,
                              child: const Text('Add'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class StudioBottomActionBar extends StatelessWidget {
  const StudioBottomActionBar({
    super.key,
    required this.selectedSpecsCount,
    required this.selectedTracksCount,
    required this.isLoading,
    required this.onBack,
    required this.onContinue,
  });

  final int selectedSpecsCount;
  final int selectedTracksCount;
  final bool isLoading;
  final VoidCallback onBack;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasSelections = selectedSpecsCount > 0;

    return Container(
      padding: EdgeInsets.only(top: 10.h, bottom: AppSizes.md.h),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colorScheme.outline.withValues(alpha: 0.35)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    key: ValueKey('${selectedSpecsCount}_$selectedTracksCount'),
                    child: Text(
                      hasSelections
                          ? '$selectedSpecsCount skills · $selectedTracksCount tracks'
                          : 'Select at least 1 skill to continue',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        fontWeight: FontWeight.w600,
                        color: hasSelections
                            ? AppColors.primaryColor
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: OutlinedButton(
                  onPressed: isLoading ? null : onBack,
                  style: OutlinedButton.styleFrom(
                    minimumSize: Size(0, 48.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                  ),
                  child: const Text('Back'),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                flex: 4,
                child: Opacity(
                  opacity: hasSelections && !isLoading ? 1.0 : 0.55,
                  child: AppButton(
                    text: 'Continue',
                    width: double.infinity,
                    onPressed: isLoading ? () {} : onContinue,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
