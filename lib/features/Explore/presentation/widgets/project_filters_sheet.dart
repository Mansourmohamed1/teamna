import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';

import '../cubit/explore_state.dart';

class ProjectFiltersSheet extends StatefulWidget {
  final ExploreFilterState initialFilters;
  final int totalMatchingCount;
  final List<String> availableDomains;

  const ProjectFiltersSheet({
    super.key,
    required this.initialFilters,
    required this.totalMatchingCount,
    this.availableDomains = const [
      'EdTech',
      'Health',
      'Transport',
      'E-commerce',
      'Social',
      'FinTech',
    ],
  });

  @override
  State<ProjectFiltersSheet> createState() => _ProjectFiltersSheetState();
}

class _ProjectFiltersSheetState extends State<ProjectFiltersSheet> {
  late Set<String> selectedRoles;
  late Set<String> selectedDomains;
  late Set<String> selectedSkills;
  late String commitment;
  late String stage;
  late String availability;

  static const _roleOptions = [
    'Flutter',
    'Front-End',
    'Back-End',
    'UI/UX',
    'QA',
  ];

  static const _skillOptions = [
    'Flutter',
    'Firebase',
    'BLoC',
    'Node.js',
    'React',
    'Figma',
    'Django',
    'Docker',
  ];

  @override
  void initState() {
    super.initState();
    selectedRoles = Set<String>.from(widget.initialFilters.roles);
    selectedDomains = Set<String>.from(widget.initialFilters.domains);
    selectedSkills = Set<String>.from(widget.initialFilters.skills);
    commitment = widget.initialFilters.commitment;
    stage = widget.initialFilters.stage;
    availability = widget.initialFilters.availability;
  }

  void _reset() {
    setState(() {
      selectedRoles.clear();
      selectedDomains.clear();
      selectedSkills.clear();
      commitment = 'Any';
      stage = 'Any';
      availability = 'All';
    });
  }

  @override
  Widget build(BuildContext context) {
    final domainChoices = widget.availableDomains
        .where((d) => d.trim().toLowerCase() != 'all')
        .toList();

    final currentFilterCount = ExploreFilterState(
      roles: selectedRoles,
      domains: selectedDomains,
      skills: selectedSkills,
      commitment: commitment,
      stage: stage,
      availability: availability,
    ).activeFilterCount;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: AppColors.blurcl.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Filter Projects',
                          style: TextStyles.title2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: context.appColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          currentFilterCount == 0
                              ? '${widget.totalMatchingCount} projects currently shown'
                              : '$currentFilterCount filter group(s) selected',
                          style: TextStyles.caption2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: context.appColors.textSecondary,
                            fontSize: 11.5.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _reset,
                    child: Text(
                      'Reset Filters',
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: AppColors.orangeColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6.h),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _heading(context, 'Domain'),
                      _multi(
                        context,
                        domainChoices.isEmpty
                            ? const [
                                'EdTech',
                                'Health',
                                'Transport',
                                'E-commerce',
                                'Social',
                                'FinTech',
                              ]
                            : domainChoices,
                        selectedDomains,
                      ),
                      _heading(context, 'Open positions'),
                      _multi(context, _roleOptions, selectedRoles),
                      _heading(context, 'Skills & technologies'),
                      _multi(context, _skillOptions, selectedSkills),
                      _heading(context, 'Weekly commitment'),
                      _single(
                        context,
                        const ['Any', 'Under 5h', '5–10h', '10h+'],
                        commitment,
                        (v) => setState(() => commitment = v),
                      ),
                      _heading(context, 'Availability'),
                      _single(
                        context,
                        const [
                          'All',
                          'Open for applications',
                          'Has open seats',
                        ],
                        availability,
                        (v) => setState(() => availability = v),
                      ),
                      _heading(context, 'Project stage'),
                      _single(
                        context,
                        const ['Any', 'Idea', 'MVP', 'Building'],
                        stage,
                        (v) => setState(() => stage = v),
                      ),
                      SizedBox(height: 10.h),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 12.h),
              SizedBox(
                width: double.infinity,
                height: 50.h,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(
                    context,
                    ExploreFilterState(
                      roles: selectedRoles,
                      domains: selectedDomains,
                      skills: selectedSkills,
                      commitment: commitment,
                      stage: stage,
                      availability: availability,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                    foregroundColor: AppColors.whiteColor,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                  ),
                  child: Text(
                    currentFilterCount > 0
                        ? 'Apply Filters ($currentFilterCount)'
                        : 'Apply Filters',
                    style: TextStyles.body.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: AppColors.whiteColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5.sp,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heading(BuildContext context, String title) => Padding(
    padding: EdgeInsets.only(top: 14.h, bottom: 8.h),
    child: Text(
      title,
      style: TextStyles.body.copyWith(
        fontFamily: AppFonts.Poppins,
        color: Theme.of(context).colorScheme.onSurface,
        fontWeight: FontWeight.w700,
        fontSize: 13.5.sp,
      ),
    ),
  );

  Widget _multi(
    BuildContext context,
    List<String> options,
    Set<String> values,
  ) => Wrap(
    spacing: 7.w,
    runSpacing: 8.h,
    children: options
        .map(
          (s) => FilterChip(
            label: Text(s),
            selected: values.contains(s),
            onSelected: (v) =>
                setState(() => v ? values.add(s) : values.remove(s)),
            selectedColor: AppColors.primaryColor,
            backgroundColor: Theme.of(context).colorScheme.surface,
            labelStyle: TextStyles.caption2.copyWith(
              fontFamily: AppFonts.Poppins,
              color: values.contains(s)
                  ? Theme.of(context).colorScheme.onPrimary
                  : context.appColors.textPrimary,
              fontWeight: FontWeight.w500,
              fontSize: 11.5.sp,
            ),
            side: BorderSide(color: context.appColors.border),
            showCheckmark: false,
            shape: const StadiumBorder(),
          ),
        )
        .toList(),
  );

  Widget _single(
    BuildContext context,
    List<String> options,
    String value,
    ValueChanged<String> change,
  ) {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
      child: Row(
        children: options.map((option) {
          final selected = value == option;
          return Expanded(
            child: GestureDetector(
              onTap: () => change(option),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: EdgeInsets.symmetric(vertical: 9.h, horizontal: 4.w),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primaryColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Center(
                  child: Text(
                    option,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: selected
                          ? AppColors.whiteColor
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      fontSize: 11.sp,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
