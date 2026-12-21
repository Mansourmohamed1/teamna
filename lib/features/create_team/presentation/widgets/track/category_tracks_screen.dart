import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/create_team/domain/entities/master_track_catalog.dart';
import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_cubit.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_state.dart';
import 'package:t2mna/features/create_team/presentation/widgets/create_team_route_transition.dart';
import 'package:t2mna/features/create_team/presentation/widgets/track/specialization_explorer_screen.dart';
import 'package:t2mna/features/create_team/presentation/widgets/track/studio_shared_widgets.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';

class MainCategoryCard extends StatelessWidget {
  const MainCategoryCard({
    super.key,
    required this.category,
    required this.trackCount,
    required this.selectedSpecCount,
    required this.onTap,
  });

  final TrackCategoryGroup category;
  final int trackCount;
  final int selectedSpecCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasSelections = selectedSpecCount > 0;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      borderRadius: BorderRadius.circular(16.r),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: hasSelections
              ? AppColors.lightPurpleColor.withValues(alpha: isDark ? 0.16 : 0.32)
              : colorScheme.surface,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: hasSelections
                ? AppColors.primaryColor
                : colorScheme.outline.withValues(alpha: 0.45),
            width: hasSelections ? 1.5 : 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: colorScheme.outline.withValues(alpha: 0.18),
                    ),
                  ),
                ),
                child: Image.asset(
                  category.imageAsset,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: AppColors.lightPurpleColor.withValues(
                      alpha: isDark ? 0.2 : 0.7,
                    ),
                    child: Icon(
                      Icons.category_outlined,
                      color: AppColors.primaryColor,
                      size: 30.r,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(11.w, 10.h, 11.w, 10.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyles.caption.copyWith(
                        fontFamily: AppFonts.Poppins,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                        height: 1.2,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Expanded(
                      child: Text(
                        category.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyles.caption2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          fontSize: 10.5.sp,
                          color: colorScheme.onSurfaceVariant,
                          height: 1.25,
                        ),
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            hasSelections
                                ? '$selectedSpecCount selected'
                                : '$trackCount ${trackCount == 1 ? 'track' : 'tracks'}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles.caption2.copyWith(
                              fontFamily: AppFonts.Poppins,
                              fontSize: 10.5.sp,
                              fontWeight: FontWeight.w600,
                              color: hasSelections
                                  ? AppColors.primaryColor
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 12.r,
                          color: hasSelections
                              ? AppColors.primaryColor
                              : colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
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

class CategoryTracksScreen extends StatelessWidget {
  const CategoryTracksScreen({super.key, required this.category});

  final TrackCategoryGroup category;

  Future<void> _pushDetailAndMaybeReturn(
    BuildContext context,
    Widget page,
  ) async {
    final doneToStep2 = await Navigator.push<bool>(
      context,
      createTeamSlideFadeRoute<bool>(page),
    );
    if (doneToStep2 == true && context.mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CreateTeamCubit, CreateTeamState>(
      builder: (context, state) {
        final cubit = context.read<CreateTeamCubit>();
        final form = cubit.formData;
        final colorScheme = Theme.of(context).colorScheme;
        final tracks = form.effectiveCatalog.tracks
            .where(
              (t) =>
                  category.trackIds.contains(t.id) ||
                  (category.id == 'cat_specialized' && t.isCustom),
            )
            .toList();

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
                          onPressed: () => Navigator.pop(context),
                        ),
                        SizedBox(width: 4.w),
                        Expanded(
                          child: Text(
                            category.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles.title2.copyWith(
                              fontFamily: AppFonts.Poppins,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4.w),
                      child: Text(
                        category.subtitle,
                        style: TextStyles.caption.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    SizedBox(height: 14.h),
                    if (category.id == 'cat_software')
                      Expanded(
                        child: _SoftwareEngineeringTracksGrid(
                          cubit: cubit,
                          form: form,
                          gameTrack: tracks
                              .where((t) => t.id == 'game_dev')
                              .firstOrNull,
                          onPushDetail: (page) =>
                              _pushDetailAndMaybeReturn(context, page),
                        ),
                      )
                    else
                      Expanded(
                        child: GridView.builder(
                          itemCount: tracks.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount:
                                    MediaQuery.sizeOf(context).width >= 600
                                    ? 3
                                    : 2,
                                mainAxisSpacing: 12.h,
                                crossAxisSpacing: 12.w,
                                mainAxisExtent: 174.h,
                              ),
                          itemBuilder: (context, index) {
                            final track = tracks[index];
                            final selectedCount = track.specializations
                                .where(
                                  (s) => form.selectedSpecializationIds
                                      .contains(s.id),
                                )
                                .length;
                            return TrackBentoCard(
                              track: track,
                              selectedCount: selectedCount,
                              onTap: () => _pushDetailAndMaybeReturn(
                                context,
                                BlocProvider.value(
                                  value: cubit,
                                  child: SpecializationExplorerScreen(
                                    initialTrackId: track.id,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      child: AppButton(
                        text: 'Done',
                        width: double.infinity,
                        onPressed: () => Navigator.pop(context),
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

enum SoftwareAreaKind { mobile, frontend, backend, fullstack }

class _SoftwareEngineeringTracksGrid extends StatelessWidget {
  const _SoftwareEngineeringTracksGrid({
    required this.cubit,
    required this.form,
    required this.onPushDetail,
    this.gameTrack,
  });

  final CreateTeamCubit cubit;
  final CreateTeamLoaded form;
  final ValueChanged<Widget> onPushDetail;
  final TrackCatalogItem? gameTrack;

  @override
  Widget build(BuildContext context) {
    final mobileSelected = [
      'flutter',
      'react_native',
      'android_native',
      'ios_native',
    ].where((id) => form.selectedSpecializationIds.contains(id)).length;
    final frontendSelected =
        form.selectedSpecializationIds.contains('frontend_web') ? 1 : 0;
    final backendSelected =
        form.selectedSpecializationIds.contains('backend_dev') ? 1 : 0;
    final fullstackSelected =
        form.selectedSpecializationIds.contains('fullstack_web') ? 1 : 0;
    final gameSelected = gameTrack == null
        ? 0
        : gameTrack!.specializations
              .where((s) => form.selectedSpecializationIds.contains(s.id))
              .length;

    final cards = <Widget>[
      TrackBentoCard(
        track: const TrackCatalogItem(
          id: 'mobile',
          name: 'Mobile Development',
          description: 'Flutter, React Native, Android & iOS',
        ),
        selectedCount: mobileSelected,
        onTap: () => onPushDetail(
          BlocProvider.value(
            value: cubit,
            child: const SoftwareTrackDetailScreen(
              area: SoftwareAreaKind.mobile,
            ),
          ),
        ),
      ),
      TrackBentoCard(
        track: const TrackCatalogItem(
          id: 'frontend',
          name: 'Frontend Development',
          description: 'React, Angular, Vue.js, Next.js & Svelte',
        ),
        selectedCount: frontendSelected,
        onTap: () => onPushDetail(
          BlocProvider.value(
            value: cubit,
            child: const SoftwareTrackDetailScreen(
              area: SoftwareAreaKind.frontend,
            ),
          ),
        ),
      ),
      TrackBentoCard(
        track: const TrackCatalogItem(
          id: 'backend',
          name: 'Backend Development',
          description: 'Node.js, .NET, Django, Laravel, Spring & Go',
        ),
        selectedCount: backendSelected,
        onTap: () => onPushDetail(
          BlocProvider.value(
            value: cubit,
            child: const SoftwareTrackDetailScreen(
              area: SoftwareAreaKind.backend,
            ),
          ),
        ),
      ),
      TrackBentoCard(
        track: const TrackCatalogItem(
          id: 'software_dev',
          name: 'Full Stack Development',
          description: 'Explicit end-to-end frontend + backend path',
        ),
        selectedCount: fullstackSelected,
        onTap: () => onPushDetail(
          BlocProvider.value(
            value: cubit,
            child: const SoftwareTrackDetailScreen(
              area: SoftwareAreaKind.fullstack,
            ),
          ),
        ),
      ),
      if (gameTrack != null)
        TrackBentoCard(
          track: gameTrack!,
          selectedCount: gameSelected,
          onTap: () => onPushDetail(
            BlocProvider.value(
              value: cubit,
              child: SpecializationExplorerScreen(
                initialTrackId: gameTrack!.id,
              ),
            ),
          ),
        ),
    ];

    return GridView.builder(
      itemCount: cards.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: MediaQuery.sizeOf(context).width >= 600 ? 3 : 2,
        mainAxisSpacing: 12.h,
        crossAxisSpacing: 12.w,
        mainAxisExtent: 174.h,
      ),
      itemBuilder: (_, index) => cards[index],
    );
  }
}

class SoftwareTrackDetailScreen extends StatelessWidget {
  const SoftwareTrackDetailScreen({
    super.key,
    required this.area,
  });

  final SoftwareAreaKind area;

  String get _title {
    switch (area) {
      case SoftwareAreaKind.mobile:
        return 'Mobile Development';
      case SoftwareAreaKind.frontend:
        return 'Frontend Development';
      case SoftwareAreaKind.backend:
        return 'Backend Development';
      case SoftwareAreaKind.fullstack:
        return 'Full Stack Development';
    }
  }

  String get _subtitle {
    switch (area) {
      case SoftwareAreaKind.mobile:
        return 'Select one or more mobile platforms or cross-platform frameworks.';
      case SoftwareAreaKind.frontend:
        return 'Choose your frontend frameworks and supporting web tools.';
      case SoftwareAreaKind.backend:
        return 'Choose your backend runtime/framework and supporting APIs/DBs.';
      case SoftwareAreaKind.fullstack:
        return 'Explicitly enable an end-to-end Full Stack Developer path.';
    }
  }

  SpecializationCatalogItem? _resolveSpec(
    CreateTeamLoaded form,
    String specId,
  ) {
    return form.effectiveCatalog.findSpecialization(specId) ??
        MasterTrackCatalog.catalog.findSpecialization(specId);
  }

  void _togglePrimaryFramework({
    required CreateTeamCubit cubit,
    required CreateTeamLoaded form,
    required SpecializationCatalogItem? spec,
    required String tech,
    required List<(String, String)> frameworks,
  }) {
    final wasSelected = form.selectedStacks.any(
      (s) => s.trim().toLowerCase() == tech.toLowerCase(),
    );
    cubit.toggleStack(tech);
    if (spec == null) return;

    final isSpecActive = form.selectedSpecializationIds.contains(spec.id);
    if (!wasSelected) {
      if (!isSpecActive) {
        cubit.toggleSpecialization(spec);
      }
      return;
    }

    // When deselecting the last primary framework, also clear the track spec
    // so no unintended generic Frontend/Backend role stays active.
    final frameworkNamesLower =
        frameworks.map((f) => f.$1.toLowerCase()).toSet();
    final anyFrameworkLeft = cubit.formData.selectedStacks.any(
      (s) => frameworkNamesLower.contains(s.trim().toLowerCase()),
    );
    if (!anyFrameworkLeft &&
        cubit.formData.selectedSpecializationIds.contains(spec.id)) {
      cubit.toggleSpecialization(spec);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CreateTeamCubit, CreateTeamState>(
      builder: (context, state) {
        final cubit = context.read<CreateTeamCubit>();
        final form = cubit.formData;
        final colorScheme = Theme.of(context).colorScheme;
        final selectedTechLower = form.selectedStacks
            .map((e) => e.trim().toLowerCase())
            .toSet();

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
                            _title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyles.title2.copyWith(
                              fontFamily: AppFonts.Poppins,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4.w),
                      child: Text(
                        _subtitle,
                        style: TextStyles.caption.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    SizedBox(height: 14.h),
                    Expanded(
                      child: SingleChildScrollView(
                        child: _buildAreaBody(
                          context,
                          cubit,
                          form,
                          selectedTechLower,
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      child: AppButton(
                        text: 'Done',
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

  Widget _buildAreaBody(
    BuildContext context,
    CreateTeamCubit cubit,
    CreateTeamLoaded form,
    Set<String> selectedTechLower,
  ) {
    switch (area) {
      case SoftwareAreaKind.mobile:
        final mobileSpecs = [
          ('flutter', 'Flutter', 'Cross-platform mobile with Dart'),
          ('react_native', 'React Native', 'Cross-platform mobile with React'),
          ('android_native', 'Android Native', 'Native Android with Kotlin'),
          ('ios_native', 'iOS Native', 'Native Apple apps with Swift'),
        ];
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: mobileSpecs.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: MediaQuery.sizeOf(context).width >= 600 ? 3 : 2,
            mainAxisSpacing: 12.h,
            crossAxisSpacing: 12.w,
            mainAxisExtent: 152.h,
          ),
          itemBuilder: (_, index) {
            final item = mobileSpecs[index];
            final spec = _resolveSpec(form, item.$1);
            final isSelected = form.selectedSpecializationIds.contains(item.$1);
            return _TechOptionCard(
              name: item.$2,
              description: item.$3,
              isSelected: isSelected,
              onTap: () {
                if (spec != null) {
                  cubit.toggleSpecialization(spec);
                }
              },
            );
          },
        );
      case SoftwareAreaKind.frontend:
        final spec = _resolveSpec(form, 'frontend_web');
        const frameworks = [
          ('React', 'Component-based UI library'),
          ('Angular', 'Enterprise TypeScript framework'),
          ('Vue.js', 'Progressive web framework'),
          ('Next.js', 'Full-featured React framework'),
          ('Svelte', 'Compiled reactive web framework'),
        ];
        const supporting = ['TypeScript', 'Tailwind CSS'];
        return _FrameworkTrackSection(
          isTrackActive: form.selectedSpecializationIds.contains('frontend_web'),
          primaryTitle: 'Main Frameworks',
          frameworks: frameworks,
          supportingTitle: 'Supporting Technologies',
          supporting: supporting,
          selectedTechLower: selectedTechLower,
          onToggleFramework: (tech) => _togglePrimaryFramework(
            cubit: cubit,
            form: form,
            spec: spec,
            tech: tech,
            frameworks: frameworks,
          ),
          onToggleSupporting: cubit.toggleStack,
          onTogglePath: () {
            if (spec != null) cubit.toggleSpecialization(spec);
          },
        );
      case SoftwareAreaKind.backend:
        final spec = _resolveSpec(form, 'backend_dev');
        const frameworks = [
          ('Node.js', 'JavaScript / TypeScript runtime'),
          ('.NET', 'C# & ASP.NET Core services'),
          ('Django / Python', 'Python web & API framework'),
          ('Laravel / PHP', 'Modern PHP web backend'),
          ('Spring Boot / Java', 'Enterprise Java microservices'),
          ('Go', 'High-concurrency cloud services'),
        ];
        const supporting = ['PostgreSQL', 'REST API'];
        return _FrameworkTrackSection(
          isTrackActive: form.selectedSpecializationIds.contains('backend_dev'),
          primaryTitle: 'Frameworks & Languages',
          frameworks: frameworks,
          supportingTitle: 'Supporting Technologies',
          supporting: supporting,
          selectedTechLower: selectedTechLower,
          onToggleFramework: (tech) => _togglePrimaryFramework(
            cubit: cubit,
            form: form,
            spec: spec,
            tech: tech,
            frameworks: frameworks,
          ),
          onToggleSupporting: cubit.toggleStack,
          onTogglePath: () {
            if (spec != null) cubit.toggleSpecialization(spec);
          },
        );
      case SoftwareAreaKind.fullstack:
        final spec = _resolveSpec(form, 'fullstack_web');
        final isSelected =
            form.selectedSpecializationIds.contains('fullstack_web');
        return _TechOptionCard(
          name: 'Full Stack Development',
          description:
              'End-to-end frontend & backend delivery. Generates a Full Stack Developer role without duplicating Frontend/Backend roles.',
          isSelected: isSelected,
          onTap: () {
            if (spec != null) cubit.toggleSpecialization(spec);
          },
        );
    }
  }
}

class _FrameworkTrackSection extends StatelessWidget {
  const _FrameworkTrackSection({
    required this.isTrackActive,
    required this.primaryTitle,
    required this.frameworks,
    required this.supportingTitle,
    required this.supporting,
    required this.selectedTechLower,
    required this.onToggleFramework,
    required this.onToggleSupporting,
    required this.onTogglePath,
  });

  final bool isTrackActive;
  final String primaryTitle;
  final List<(String, String)> frameworks;
  final String supportingTitle;
  final List<String> supporting;
  final Set<String> selectedTechLower;
  final ValueChanged<String> onToggleFramework;
  final ValueChanged<String> onToggleSupporting;
  final VoidCallback onTogglePath;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(
            'Include this development path',
            style: TextStyles.body.copyWith(
              fontFamily: AppFonts.Poppins,
              fontWeight: FontWeight.w600,
            ),
          ),
          value: isTrackActive,
          onChanged: (_) => onTogglePath(),
        ),
        SizedBox(height: 8.h),
        Text(
          primaryTitle,
          style: TextStyles.caption.copyWith(
            fontFamily: AppFonts.Poppins,
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurface,
          ),
        ),
        SizedBox(height: 8.h),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: frameworks.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: MediaQuery.sizeOf(context).width >= 600 ? 3 : 2,
            mainAxisSpacing: 10.h,
            crossAxisSpacing: 10.w,
            mainAxisExtent: 144.h,
          ),
          itemBuilder: (_, index) {
            final fw = frameworks[index];
            final selected = selectedTechLower.contains(fw.$1.toLowerCase());
            return _TechOptionCard(
              name: fw.$1,
              description: fw.$2,
              isSelected: selected,
              onTap: () => onToggleFramework(fw.$1),
            );
          },
        ),
        SizedBox(height: 16.h),
        Text(
          supportingTitle,
          style: TextStyles.caption.copyWith(
            fontFamily: AppFonts.Poppins,
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurface,
          ),
        ),
        SizedBox(height: 8.h),
        Wrap(
          spacing: 8.w,
          runSpacing: 8.h,
          children: supporting.map((tech) {
            final selected = selectedTechLower.contains(tech.toLowerCase());
            return FilterChip(
              avatar: TechLogoBadge(techName: tech, size: 18),
              label: Text(tech),
              selected: selected,
              selectedColor: AppColors.lightPurpleColor,
              onSelected: (_) => onToggleSupporting(tech),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _TechOptionCard extends StatelessWidget {
  const _TechOptionCard({
    required this.name,
    required this.description,
    required this.isSelected,
    required this.onTap,
  });

  final String name;
  final String description;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(16.r),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.lightPurpleColor.withValues(
                  alpha: Theme.of(context).brightness == Brightness.dark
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
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                TechLogoBadge(techName: name, size: 28),
                const Spacer(),
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.add_circle_outline_rounded,
                  size: 18.r,
                  color: isSelected
                      ? AppColors.primaryColor
                      : colorScheme.onSurfaceVariant,
                ),
              ],
            ),
            SizedBox(height: 6.h),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyles.body.copyWith(
                fontFamily: AppFonts.Poppins,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            Flexible(
              child: Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyles.caption2.copyWith(
                  fontFamily: AppFonts.Poppins,
                  fontSize: 10.sp,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
