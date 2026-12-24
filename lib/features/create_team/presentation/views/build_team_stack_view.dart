import 'package:flutter/material.dart';
import 'package:t2mna/core/shared/widgets/form_controllers.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/core/utils/app_toast.dart';
import 'package:t2mna/features/create_team/domain/entities/master_track_catalog.dart';
import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_cubit.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_state.dart';
import 'package:t2mna/features/create_team/presentation/views/build_team_roles_view.dart';
import 'package:t2mna/features/create_team/presentation/widgets/build_team_app_bar.dart';
import 'package:t2mna/features/create_team/presentation/widgets/create_team_route_transition.dart';
import 'package:t2mna/features/create_team/presentation/widgets/create_team_step_header.dart';
import 'package:t2mna/features/create_team/presentation/widgets/team_builder_studio_widgets.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';

class BuildTeamStackView extends StatefulWidget {
  const BuildTeamStackView({super.key});

  @override
  State<BuildTeamStackView> createState() => _BuildTeamStackViewState();
}

class _BuildTeamStackViewState extends State<BuildTeamStackView> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _activeDesktopTrackId;
  bool _browseAllTracks = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openCategoryTracks(
    BuildContext context,
    CreateTeamCubit cubit,
    TrackCategoryGroup category,
  ) {
    Navigator.push(
      context,
      createTeamSlideFadeRoute(
        BlocProvider.value(
          value: cubit,
          child: CategoryTracksScreen(category: category),
        ),
      ),
    );
  }

  void _openSpecializationExplorer(
    BuildContext context,
    CreateTeamCubit cubit,
    TrackCatalogItem track,
  ) {
    Navigator.push(
      context,
      createTeamSlideFadeRoute(
        BlocProvider.value(
          value: cubit,
          child: SpecializationExplorerScreen(initialTrackId: track.id),
        ),
      ),
    );
  }

  void _onContinue(BuildContext context, CreateTeamCubit cubit) {
    if (cubit.formData.selectedSpecializationIds.isEmpty) {
      AppToast.showToast(
        context: context,
        title: 'Action needed',
        description: 'Please select at least one specialization.',
        type: ToastificationType.warning,
      );
      return;
    }
    Navigator.push(
      context,
      createTeamSlideFadeRoute(
        BlocProvider.value(value: cubit, child: const BuildTeamRolesView()),
      ),
    );
  }

  Future<void> _showAddCustomTrackDialog(
    BuildContext context,
    CreateTeamCubit cubit,
  ) async {
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => FormControllers(
        initialValues: const ['', '', ''],
        builder: (context, controllers) => StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            title: const Text('Add Custom Track'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: controllers[0],
                    decoration: const InputDecoration(
                      labelText: 'Track name',
                      hintText: 'e.g. Robotics & Drones',
                    ),
                  ),
                  SizedBox(height: 10.h),
                  TextField(
                    controller: controllers[1],
                    decoration: const InputDecoration(
                      labelText: 'Short description (optional)',
                    ),
                  ),
                  SizedBox(height: 10.h),
                  TextField(
                    controller: controllers[2],
                    decoration: const InputDecoration(
                      labelText: 'Specializations (comma-separated)',
                      hintText: 'e.g. Flight Control, Computer Vision',
                    ),
                  ),
                  if (errorMsg != null) ...[
                    SizedBox(height: 8.h),
                    Text(
                      errorMsg!,
                      style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final specs = controllers[2].text
                      .split(',')
                      .map((s) => s.trim())
                      .where((s) => s.isNotEmpty)
                      .toList();
                  final err = cubit.addCustomTrack(
                    name: controllers[0].text,
                    description: controllers[1].text,
                    specializations: specs.isEmpty
                        ? [controllers[0].text.trim()]
                        : specs,
                  );
                  if (err != null) {
                    setDialogState(() => errorMsg = err);
                    return;
                  }
                  Navigator.pop(dialogCtx);
                },
                child: const Text('Add Track'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CreateTeamCubit, CreateTeamState>(
      listener: (context, state) {
        if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
        if (state is CreateTeamSuccess && state.isDraft) {
          AppToast.showToast(
            context: context,
            title: 'Completed successfully',
            description: 'Draft saved successfully!',
            type: ToastificationType.success,
          );
        } else if (state is CreateTeamError) {
          AppToast.showToast(
            context: context,
            title: 'Something went wrong',
            description: state.message,
            type: ToastificationType.error,
          );
        }
      },
      builder: (context, state) {
        final cubit = context.read<CreateTeamCubit>();
        final form = cubit.formData;
        final isLoading = state is CreateTeamLoading;
        final colorScheme = Theme.of(context).colorScheme;
        final q = _searchQuery.trim().toLowerCase();

        final allTracks = form.effectiveCatalog.tracks;
        final filteredTracks = allTracks.where((track) {
          if (q.isEmpty) return true;
          if (track.name.toLowerCase().contains(q) ||
              track.description.toLowerCase().contains(q)) {
            return true;
          }
          return track.specializations.any(
            (s) => s.name.toLowerCase().contains(q),
          );
        }).toList();

        final activeDesktopTrack =
            form.effectiveCatalog.findTrack(_activeDesktopTrackId ?? '') ??
            (filteredTracks.isNotEmpty ? filteredTracks.first : null);

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: TeamnaHomeBackground(
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSizes.screenHorizontalPadding.w,
                ),
                child: Column(
                  children: [
                    SizedBox(height: AppSizes.sm.h),
                    BuildTeamAppBar(
                      currentStep: 2,
                      totalSteps: 5,
                      leadingIcon: Icons.arrow_back,
                      onLeadingTap: () => Navigator.pop(context),
                      onDraftTap: () => cubit.submitProject(isDraft: true),
                    ),
                    Expanded(
                      child: Skeletonizer(
                        enabled: isLoading && form.techCatalog.tracks.isEmpty,
                        effect: AppTheme.shimmerEffect(context),
                        containersColor: context.appColors.card,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final isWide = constraints.maxWidth >= 760;

                            if (isWide) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: 310.w,
                                    child: SingleChildScrollView(
                                      padding: EdgeInsets.only(
                                        top: AppSizes.lg.h,
                                        bottom: AppSizes.lg.h,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const CreateTeamStepHeader(
                                            step: 2,
                                            totalSteps: 5,
                                            title: 'Build Your Dream Team',
                                            subtitle: 'Choose the skills and specializations your project needs.',
                                            icon: Icons.auto_awesome_outlined,
                                          ),
                                          SizedBox(height: 14.h),
                                          SkillBlueprintSection(
                                            form: form,
                                            onRemoveSpec:
                                                cubit.toggleSpecialization,
                                            onRemoveTrack: cubit.removeTrack,
                                            onClearAll:
                                                cubit.clearSpecializations,
                                            onRemoveTech: cubit.toggleStack,
                                          ),
                                          ...filteredTracks.map((track) {
                                            final count = track.specializations
                                                .where(
                                                  (s) => form
                                                      .selectedSpecializationIds
                                                      .contains(s.id),
                                                )
                                                .length;
                                            return Padding(
                                              padding: EdgeInsets.only(
                                                bottom: 10.h,
                                              ),
                                              child: TrackBentoCard(
                                                track: track,
                                                selectedCount: count,
                                                isActiveInSplit:
                                                    activeDesktopTrack?.id ==
                                                    track.id,
                                                onTap: () => setState(
                                                  () => _activeDesktopTrackId =
                                                      track.id,
                                                ),
                                              ),
                                            );
                                          }),
                                        ],
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 20.w),
                                  Expanded(
                                    child: activeDesktopTrack == null
                                        ? const SizedBox.shrink()
                                        : Padding(
                                            padding: EdgeInsets.only(
                                              top: AppSizes.lg.h,
                                            ),
                                            child: SpecializationExplorerGrid(
                                              track: activeDesktopTrack,
                                              cubit: cubit,
                                              form: form,
                                            ),
                                          ),
                                  ),
                                ],
                              );
                            }

                            return SingleChildScrollView(
                              padding: EdgeInsets.only(
                                top: AppSizes.lg.h,
                                bottom: AppSizes.lg.h,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const CreateTeamStepHeader(
                                    step: 2,
                                    totalSteps: 5,
                                    title: 'Build Your Dream Team',
                                    subtitle: 'Choose the skills and specializations your project needs.',
                                    icon: Icons.auto_awesome_outlined,
                                  ),
                                  SizedBox(height: 14.h),
                                  if (state is CreateTeamError &&
                                      form.techCatalog.tracks.isEmpty) ...[
                                    CreateTeamSectionCard(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Could not load tracks catalog.',
                                            style: TextStyles.caption.copyWith(
                                              fontFamily: AppFonts.Poppins,
                                              fontWeight: FontWeight.w600,
                                              color: colorScheme.error,
                                            ),
                                          ),
                                          SizedBox(height: 8.h),
                                          OutlinedButton.icon(
                                            onPressed: cubit.loadInitialOptions,
                                            icon: const Icon(
                                              Icons.refresh_rounded,
                                              size: 16,
                                            ),
                                            label: const Text('Retry'),
                                          ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(height: 14.h),
                                  ],
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: _searchController,
                                          onChanged: (val) => setState(
                                            () => _searchQuery = val,
                                          ),
                                          decoration: InputDecoration(
                                            hintText: 'Search tracks or specializations...',
                                            prefixIcon: const Icon(
                                              Icons.search_rounded,
                                            ),
                                            suffixIcon: _searchQuery.isNotEmpty
                                                ? IconButton(
                                                    icon: const Icon(
                                                      Icons.clear_rounded,
                                                    ),
                                                    onPressed: () {
                                                      _searchController.clear();
                                                      setState(
                                                        () => _searchQuery = '',
                                                      );
                                                    },
                                                  )
                                                : null,
                                            filled: true,
                                            fillColor: colorScheme.surface,
                                            border: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14.r),
                                              borderSide: BorderSide(
                                                color: colorScheme.outline,
                                              ),
                                            ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14.r),
                                              borderSide: BorderSide(
                                                color: colorScheme.outline,
                                              ),
                                            ),
                                            isDense: true,
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 8.w),
                                      OutlinedButton.icon(
                                        onPressed: () =>
                                            _showAddCustomTrackDialog(
                                              context,
                                              cubit,
                                            ),
                                        icon: const Icon(
                                          Icons.add_rounded,
                                          size: 18,
                                        ),
                                        label: const Text('Custom'),
                                        style: OutlinedButton.styleFrom(
                                          minimumSize: Size(0, 44.h),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              14.r,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 12.h),
                                  Wrap(
                                    spacing: 8.w,
                                    runSpacing: 6.h,
                                    children: [
                                      ChoiceChip(
                                        label: const Text('Categories (8)'),
                                        selected: !_browseAllTracks,
                                        onSelected: (_) => setState(
                                          () => _browseAllTracks = false,
                                        ),
                                      ),
                                      ChoiceChip(
                                        label: Text(
                                          'All Tracks (${allTracks.length})',
                                        ),
                                        selected: _browseAllTracks,
                                        onSelected: (_) => setState(
                                          () => _browseAllTracks = true,
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 14.h),
                                  SkillBlueprintSection(
                                    form: form,
                                    onRemoveSpec: cubit.toggleSpecialization,
                                    onRemoveTrack: cubit.removeTrack,
                                    onClearAll: cubit.clearSpecializations,
                                    onRemoveTech: cubit.toggleStack,
                                  ),
                                  if (q.isEmpty && !_browseAllTracks)
                                    GridView.builder(
                                      shrinkWrap: true,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      itemCount:
                                          MasterTrackCatalog.categories.length,
                                      gridDelegate:
                                          SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount:
                                                constraints.maxWidth >= 600
                                                ? 3
                                                : 2,
                                            mainAxisSpacing: 12.h,
                                            crossAxisSpacing: 12.w,
                                            mainAxisExtent: 204.h,
                                          ),
                                      itemBuilder: (context, index) {
                                        final category = MasterTrackCatalog
                                            .categories[index];
                                        final catTracks = allTracks
                                            .where(
                                              (t) =>
                                                  category.trackIds.contains(
                                                    t.id,
                                                  ) ||
                                                  (category.id ==
                                                          'cat_specialized' &&
                                                      t.isCustom),
                                            )
                                            .toList();
                                        final selectedSpecsCount = catTracks
                                            .expand((t) => t.specializations)
                                            .where(
                                              (s) => form
                                                  .selectedSpecializationIds
                                                  .contains(s.id),
                                            )
                                            .length;
                                        return MainCategoryCard(
                                          category: category,
                                          trackCount: catTracks.length,
                                          selectedSpecCount: selectedSpecsCount,
                                          onTap: () => _openCategoryTracks(
                                            context,
                                            cubit,
                                            category,
                                          ),
                                        );
                                      },
                                    )
                                  else if (filteredTracks.isEmpty)
                                    CreateTeamSectionCard(
                                      child: Center(
                                        child: Padding(
                                          padding: EdgeInsets.symmetric(
                                            vertical: 16.h,
                                          ),
                                          child: Text(
                                            'No tracks match "$_searchQuery".',
                                            style: TextStyles.caption.copyWith(
                                              fontFamily: AppFonts.Poppins,
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      ),
                                    )
                                  else
                                    GridView.builder(
                                      shrinkWrap: true,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      itemCount: filteredTracks.length,
                                      gridDelegate:
                                          SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount: 2,
                                            mainAxisSpacing: 12.h,
                                            crossAxisSpacing: 12.w,
                                            mainAxisExtent: 174.h,
                                          ),
                                      itemBuilder: (context, index) {
                                        final track = filteredTracks[index];
                                        final selectedCount = track
                                            .specializations
                                            .where(
                                              (s) => form
                                                  .selectedSpecializationIds
                                                  .contains(s.id),
                                            )
                                            .length;
                                        return TrackBentoCard(
                                          track: track,
                                          selectedCount: selectedCount,
                                          onTap: () =>
                                              _openSpecializationExplorer(
                                                context,
                                                cubit,
                                                track,
                                              ),
                                        );
                                      },
                                    ),
                                  SizedBox(height: 14.h),
                                  OptionalTechnologiesSection(
                                    cubit: cubit,
                                    form: form,
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    StudioBottomActionBar(
                      selectedSpecsCount: form.selectedSpecializationIds.length,
                      selectedTracksCount: form.selectedTrackIds.length,
                      isLoading: isLoading,
                      onBack: () => Navigator.pop(context),
                      onContinue: () => _onContinue(context, cubit),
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
