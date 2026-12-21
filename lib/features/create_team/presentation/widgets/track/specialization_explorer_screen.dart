import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_cubit.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_state.dart';
import 'package:t2mna/features/create_team/presentation/widgets/track/studio_shared_widgets.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';

class SpecializationExplorerScreen extends StatefulWidget {
  const SpecializationExplorerScreen({super.key, required this.initialTrackId});

  final String initialTrackId;

  @override
  State<SpecializationExplorerScreen> createState() =>
      _SpecializationExplorerScreenState();
}

class _SpecializationExplorerScreenState
    extends State<SpecializationExplorerScreen> {
  late String _activeTrackId;

  @override
  void initState() {
    super.initState();
    _activeTrackId = widget.initialTrackId;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CreateTeamCubit, CreateTeamState>(
      builder: (context, state) {
        final cubit = context.read<CreateTeamCubit>();
        final form = cubit.formData;
        final tracks = form.effectiveCatalog.tracks;
        final activeTrack =
            form.effectiveCatalog.findTrack(_activeTrackId) ??
            (tracks.isNotEmpty ? tracks.first : null);
        final colorScheme = Theme.of(context).colorScheme;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: TeamnaHomeBackground(
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSizes.screenHorizontalPadding.w,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: AppSizes.sm.h),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.arrow_back_rounded),
                          onPressed: () => Navigator.pop(context, false),
                        ),
                        SizedBox(width: 4.w),
                        Expanded(
                          child: Text(
                            activeTrack?.name ?? 'Explore Track',
                            style: TextStyles.title2.copyWith(
                              fontFamily: AppFonts.Poppins,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (form.selectedSpecializationIds.isNotEmpty)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.w,
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryColor,
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                            child: Text(
                              '${form.selectedSpecializationIds.length} selected',
                              style: TextStyles.caption2.copyWith(
                                fontFamily: AppFonts.Poppins,
                                color: AppColors.whiteColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: tracks.map((t) {
                          final isCurrent = t.id == activeTrack?.id;
                          return Padding(
                            padding: EdgeInsetsDirectional.only(end: 8.w),
                            child: ChoiceChip(
                              avatar: Icon(
                                studioTrackIcon(t.id),
                                size: 16.r,
                                color: isCurrent
                                    ? AppColors.primaryColor
                                    : colorScheme.onSurfaceVariant,
                              ),
                              label: Text(t.name),
                              selected: isCurrent,
                              selectedColor: AppColors.lightPurpleColor,
                              onSelected: (_) =>
                                  setState(() => _activeTrackId = t.id),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    SizedBox(height: 14.h),
                    if (activeTrack != null)
                      Expanded(
                        child: SpecializationExplorerGrid(
                          track: activeTrack,
                          cubit: cubit,
                          form: form,
                        ),
                      ),
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      child: AppButton(
                        text: 'Done Exploring',
                        width: double.infinity,
                        onPressed: () => Navigator.pop(context, true),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class SpecializationExplorerGrid extends StatelessWidget {
  const SpecializationExplorerGrid({
    super.key,
    required this.track,
    required this.cubit,
    required this.form,
  });

  final TrackCatalogItem track;
  final CreateTeamCubit cubit;
  final CreateTeamLoaded form;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final accent = studioTrackAccent(track.id);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (track.description.isNotEmpty) ...[
            Text(
              track.description,
              style: TextStyles.caption.copyWith(
                fontFamily: AppFonts.Poppins,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            SizedBox(height: 14.h),
          ],
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 680 ? 3 : 2;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: track.specializations.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisSpacing: 10.h,
                  crossAxisSpacing: 10.w,
                  childAspectRatio: 1.35,
                ),
                itemBuilder: (context, index) {
                  final spec = track.specializations[index];
                  final isSelected = form.selectedSpecializationIds.contains(
                    spec.id,
                  );
                  return InkWell(
                    borderRadius: BorderRadius.circular(16.r),
                    onTap: () => cubit.toggleSpecialization(spec),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.lightPurpleColor.withValues(
                                alpha:
                                    Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? 0.25
                                    : 0.75,
                              )
                            : colorScheme.surface,
                        borderRadius: BorderRadius.circular(16.r),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primaryColor
                              : colorScheme.outline.withValues(alpha: 0.65),
                          width: isSelected ? 1.6 : 1.0,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  spec.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyles.body.copyWith(
                                    fontFamily: AppFonts.Poppins,
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 160),
                                child: isSelected
                                    ? Icon(
                                        Icons.check_circle_rounded,
                                        key: const ValueKey('checked'),
                                        size: 18.r,
                                        color: AppColors.primaryColor,
                                      )
                                    : Icon(
                                        Icons.add_circle_outline_rounded,
                                        key: const ValueKey('unchecked'),
                                        size: 18.r,
                                        color: accent.withValues(alpha: 0.75),
                                      ),
                              ),
                            ],
                          ),
                          if (spec.suggestedTechIds.isNotEmpty)
                            Text(
                              '${spec.suggestedTechIds.length} suggested tools',
                              style: TextStyles.caption2.copyWith(
                                fontFamily: AppFonts.Poppins,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
          SizedBox(height: 16.h),
          OptionalTechnologiesSection(cubit: cubit, form: form),
        ],
      ),
    );
  }
}
