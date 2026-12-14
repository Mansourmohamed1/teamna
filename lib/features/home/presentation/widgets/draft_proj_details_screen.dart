import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/core/shared/widgets/main_app_bar.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_cubit.dart';
import 'package:t2mna/features/create_team/presentation/views/build_team_problem_view.dart';
import 'package:t2mna/features/home/domain/entities/home_project_entity.dart';
import 'package:t2mna/features/home/presentation/cubit/home_cubit.dart';
import 'package:t2mna/features/home/presentation/widgets/draft_details_widgets.dart';
import 'package:t2mna/features/home/presentation/widgets/draft_info_row.dart';
import 'package:t2mna/features/home/presentation/widgets/draft_pill_chiphs.dart';
import 'package:t2mna/features/home/presentation/widgets/draft_role_card.dart';
import 'package:t2mna/features/home/presentation/widgets/draft_section_card.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class DraftProjectDetailsScreen extends StatefulWidget {
  final HomeProjectEntity draft;

  const DraftProjectDetailsScreen({super.key, required this.draft});

  @override
  State<DraftProjectDetailsScreen> createState() =>
      _DraftProjectDetailsScreenState();
}

class _DraftProjectDetailsScreenState extends State<DraftProjectDetailsScreen> {
  bool isPublishing = false;
  bool isOpeningEdit = false;

  Future<void> _onPublishNow() async {
    setState(() => isPublishing = true);
    try {
      await context.read<HomeCubit>().publishDraft(widget.draft.id);
      if (!mounted) return;
      AppToast.showToast(
        context: context,
        title: 'Completed successfully',
        description: 'Project published and live on Home!',
        type: ToastificationType.success,
      );
      Navigator.popUntil(context, (route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      setState(() => isPublishing = false);
      AppToast.showToast(
        context: context,
        title: 'Something went wrong',
        description: 'Failed to publish: $e',
        type: ToastificationType.error,
      );
    }
  }

  Future<void> onEditInBuilder() async {
    setState(() => isOpeningEdit = true);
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
        setState(() => isOpeningEdit = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final isBusy = isPublishing || isOpeningEdit;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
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
      body: TeamnaHomeBackground(
        child: MainAppBarContent(
          toolbarHeight: kToolbarHeight,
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
                      children: [
                        DraftHeaderCard(draft: draft),
                        SizedBox(height: 14.h),
                        DraftSectionCard(
                          title: 'Problem Statement',
                          child: Text(
                            draft.problemStatement.trim().isEmpty
                                ? 'No problem statement added yet.'
                                : draft.problemStatement.trim(),
                            style: TextStyles.caption.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              height: 1.5,
                            ),
                          ),
                        ),
                        SizedBox(height: 14.h),
                        DraftSectionCard(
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
                                        (tech) => DraftPillChip(
                                          label: tech,
                                          bgColor:
                                              context.appColors.elevatedSurface,
                                          textColor: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                        ),
                                      )
                                      .toList(),
                                ),
                        ),
                        SizedBox(height: 14.h),
                        DraftRolesCard(draft: draft),
                        SizedBox(height: 14.h),
                        DraftSectionCard(
                          title: 'Commitment & Rules',
                          child: Column(
                            children: [
                              DraftInfoRow(
                                label: 'Hours per week',
                                value: draft.hoursPerWeek,
                              ),
                              Divider(color: AppColors.bordercl, height: 18.h),
                              DraftInfoRow(
                                label: 'Duration',
                                value: draft.duration,
                              ),
                              Divider(color: AppColors.bordercl, height: 18.h),
                              DraftInfoRow(
                                label: 'Open Seats',
                                value: '${draft.totalOpenSeats}',
                              ),
                              Divider(color: AppColors.bordercl, height: 18.h),
                              DraftInfoRow(
                                label: 'Project Terms',
                                value: draft.terms,
                              ),
                              Divider(color: AppColors.bordercl, height: 18.h),
                              DraftInfoRow(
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
                        text: isOpeningEdit
                            ? 'Opening...'
                            : 'Edit & Continue Setup',
                        width: double.infinity,
                        onPressed: isBusy ? () {} : onEditInBuilder,
                      ),
                      SizedBox(height: 10.h),
                      AppButton(
                        text: isPublishing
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
      ),
    );
  }
}
