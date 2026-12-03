import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_cubit.dart';
import 'package:t2mna/features/create_team/presentation/views/build_team_problem_view.dart';
import 'package:t2mna/features/home/domain/entities/home_project_entity.dart';
import 'package:t2mna/features/home/presentation/cubit/home_cubit.dart';
import 'package:t2mna/features/home/presentation/cubit/home_state.dart';

class DraftProjectsScreen extends StatelessWidget {
  const DraftProjectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeCubit, HomeState>(
      builder: (context, state) {
        final cubit = context.read<HomeCubit>();
        final drafts = state is HomeLoaded
            ? state.summary.draftProjects
            : (cubit.lastSummary?.draftProjects ?? const <HomeProjectEntity>[]);

        return Scaffold(
          backgroundColor: AppColors.backgroundColor,
          appBar: AppBar(
            backgroundColor: AppColors.backgroundColor,
            elevation: 0,
            iconTheme: const IconThemeData(color: AppColors.primaryColor),
            title: Text(
              'Draft Projects (${drafts.length})',
              style: TextStyles.subtitle.copyWith(
                fontFamily: AppFonts.Poppins,
                color: AppColors.primaryColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          body: drafts.isEmpty
              ? Center(
                  child: Padding(
                    padding: EdgeInsets.all(AppDesign.padding),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.drafts_outlined,
                          size: 48.sp,
                          color: AppColors.blurcl,
                        ),
                        SizedBox(height: 12.h),
                        Text(
                          'No saved drafts yet.',
                          style: TextStyles.body.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: AppColors.lightPrimaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          'Projects you save as draft will appear here.',
                          textAlign: TextAlign.center,
                          style: TextStyles.caption2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: AppColors.blurcl,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: EdgeInsets.all(AppDesign.padding),
                  itemCount: drafts.length,
                  separatorBuilder: (_, __) => SizedBox(height: 12.h),
                  itemBuilder: (context, index) {
                    final draft = drafts[index];
                    return InkWell(
                      borderRadius: BorderRadius.circular(20.r),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BlocProvider.value(
                            value: cubit,
                            child: DraftProjectDetailsScreen(draft: draft),
                          ),
                        ),
                      ),
                      child: Container(
                        padding: EdgeInsets.all(16.w),
                        decoration: BoxDecoration(
                          color: AppColors.whiteColor,
                          borderRadius: BorderRadius.circular(20.r),
                          border: Border.all(color: AppColors.bordercl),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    draft.projectName,
                                    style: TextStyles.body.copyWith(
                                      fontFamily: AppFonts.Poppins,
                                      color: AppColors.blackColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 10.w,
                                    vertical: 4.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.yellowColor,
                                    borderRadius: BorderRadius.circular(20.r),
                                  ),
                                  child: Text(
                                    'Draft',
                                    style: TextStyles.caption2.copyWith(
                                      fontFamily: AppFonts.Poppins,
                                      color: AppColors.orangeColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (draft.problemStatement.trim().isNotEmpty) ...[
                              SizedBox(height: 8.h),
                              Text(
                                draft.problemStatement,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyles.caption2.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: AppColors.lightPrimaryColor,
                                  height: 1.4,
                                ),
                              ),
                            ],
                            if (draft.techStack.isNotEmpty) ...[
                              SizedBox(height: 10.h),
                              Wrap(
                                spacing: 6.w,
                                runSpacing: 6.h,
                                children: draft.techStack
                                    .take(3)
                                    .map(
                                      (tech) => Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 10.w,
                                          vertical: 4.h,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.backgroundColor,
                                          borderRadius: BorderRadius.circular(
                                            12.r,
                                          ),
                                        ),
                                        child: Text(
                                          tech,
                                          style: TextStyles.caption2.copyWith(
                                            fontFamily: AppFonts.Poppins,
                                            color: AppColors.blackColor,
                                            fontSize: 11.sp,
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                            SizedBox(height: 12.h),
                            Row(
                              children: [
                                Text(
                                  draft.domainId.isEmpty
                                      ? 'General'
                                      : draft.domainId,
                                  style: TextStyles.caption2.copyWith(
                                    fontFamily: AppFonts.Poppins,
                                    color: AppColors.blurcl,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  'View & Edit →',
                                  style: TextStyles.caption2.copyWith(
                                    fontFamily: AppFonts.Poppins,
                                    color: AppColors.primaryColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

class DraftProjectDetailsScreen extends StatefulWidget {
  final HomeProjectEntity draft;

  const DraftProjectDetailsScreen({super.key, required this.draft});

  @override
  State<DraftProjectDetailsScreen> createState() =>
      _DraftProjectDetailsScreenState();
}

class _DraftProjectDetailsScreenState extends State<DraftProjectDetailsScreen> {
  bool _isPublishing = false;
  bool _isOpeningEdit = false;

  Future<void> _onPublishNow() async {
    setState(() => _isPublishing = true);
    try {
      await context.read<HomeCubit>().publishDraft(widget.draft.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Project published and live on Home!')),
      );
      Navigator.popUntil(context, (route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPublishing = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to publish: $e')));
    }
  }

  Future<void> _onEditInBuilder() async {
    setState(() => _isOpeningEdit = true);
    try {
      final createCubit = getIt<CreateTeamCubit>();
      createCubit.loadDraft(widget.draft.toCreateProjectEntity());
      await createCubit.loadInitialOptions();
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BlocProvider.value(
            value: createCubit,
            child: const BuildTeamProblemView(),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isOpeningEdit = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final isBusy = _isPublishing || _isOpeningEdit;

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundColor,
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.primaryColor),
        title: Text(
          'Draft Preview',
          style: TextStyles.subtitle.copyWith(
            fontFamily: AppFonts.Poppins,
            color: AppColors.primaryColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSizes.screenHorizontalPadding.w,
          ),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.only(top: 8.h, bottom: 16.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.all(16.w),
                        decoration: BoxDecoration(
                          color: AppColors.whiteColor,
                          borderRadius: BorderRadius.circular(20.r),
                          border: Border.all(color: AppColors.bordercl),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    draft.projectName,
                                    style: TextStyles.title2.copyWith(
                                      fontFamily: AppFonts.Poppins,
                                      color: AppColors.blackColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 10.w,
                                    vertical: 5.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.yellowColor,
                                    borderRadius: BorderRadius.circular(20.r),
                                  ),
                                  child: Text(
                                    'Draft',
                                    style: TextStyles.caption2.copyWith(
                                      fontFamily: AppFonts.Poppins,
                                      color: AppColors.orangeColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 10.h),
                            Wrap(
                              spacing: 8.w,
                              runSpacing: 6.h,
                              children: [
                                _PillChip(
                                  label: draft.domainId.isEmpty
                                      ? 'General'
                                      : draft.domainId,
                                  bgColor: AppColors.purple500.withValues(
                                    alpha: 0.12,
                                  ),
                                  textColor: AppColors.primaryColor,
                                ),
                                _PillChip(
                                  label:
                                      '${draft.hoursPerWeek} · ${draft.duration}',
                                  bgColor: AppColors.backgroundColor,
                                  textColor: AppColors.blackColor,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 14.h),
                      _SectionCard(
                        title: 'Problem Statement',
                        child: Text(
                          draft.problemStatement.trim().isEmpty
                              ? 'No problem statement added yet.'
                              : draft.problemStatement.trim(),
                          style: TextStyles.caption.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: AppColors.lightPrimaryColor,
                            height: 1.5,
                          ),
                        ),
                      ),
                      SizedBox(height: 14.h),
                      _SectionCard(
                        title: 'Tech Stack',
                        child: draft.techStack.isEmpty
                            ? Text(
                                'No technologies selected yet.',
                                style: TextStyles.caption2.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: AppColors.blurcl,
                                ),
                              )
                            : Wrap(
                                spacing: 8.w,
                                runSpacing: 8.h,
                                children: draft.techStack
                                    .map(
                                      (tech) => _PillChip(
                                        label: tech,
                                        bgColor: AppColors.backgroundColor,
                                        textColor: AppColors.blackColor,
                                      ),
                                    )
                                    .toList(),
                              ),
                      ),
                      SizedBox(height: 14.h),
                      _SectionCard(
                        title: 'Team & Rules',
                        child: Column(
                          children: [
                            _InfoRow(
                              label: 'Open Seats',
                              value: '${draft.totalOpenSeats}',
                            ),
                            Divider(color: AppColors.bordercl, height: 18.h),
                            _InfoRow(
                              label: 'Project Terms',
                              value: draft.terms,
                            ),
                            Divider(color: AppColors.bordercl, height: 18.h),
                            _InfoRow(
                              label: 'Exit Handoff',
                              value: draft.requireExitHandoff
                                  ? 'Required'
                                  : 'Not required',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(top: 8.h, bottom: 14.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppButton(
                      text: _isOpeningEdit
                          ? 'Opening...'
                          : 'Edit & Continue Setup',
                      width: double.infinity,
                      onPressed: isBusy ? () {} : _onEditInBuilder,
                    ),
                    SizedBox(height: 10.h),
                    AppButton(
                      text: _isPublishing
                          ? 'Publishing...'
                          : 'Publish project now',
                      width: double.infinity,
                      backgroundColor: AppColors.purple500.withValues(
                        alpha: 0.14,
                      ),
                      foregroundColor: AppColors.purple500,
                      onPressed: isBusy ? () {} : _onPublishNow,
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
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColors.bordercl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyles.caption.copyWith(
              fontFamily: AppFonts.Poppins,
              color: AppColors.primaryColor,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 10.h),
          child,
        ],
      ),
    );
  }
}

class _PillChip extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _PillChip({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Text(
        label,
        style: TextStyles.caption2.copyWith(
          fontFamily: AppFonts.Poppins,
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyles.caption2.copyWith(
            fontFamily: AppFonts.Poppins,
            color: AppColors.lightPrimaryColor,
          ),
        ),
        Text(
          value,
          style: TextStyles.caption.copyWith(
            fontFamily: AppFonts.Poppins,
            color: AppColors.blackColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
