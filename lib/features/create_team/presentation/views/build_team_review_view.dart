import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_cubit.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_state.dart';
import 'package:t2mna/features/create_team/presentation/views/build_team_published_view.dart';
import 'package:t2mna/features/create_team/presentation/widgets/build_team_app_bar.dart';
import 'package:t2mna/features/create_team/presentation/widgets/create_team_step_header.dart';
import 'package:t2mna/features/create_team/presentation/widgets/project_attachments_picker_card.dart';
import 'package:t2mna/features/create_team/presentation/widgets/application_schedule_card.dart';
import 'package:t2mna/features/create_team/presentation/widgets/project_review_summary_card.dart';
import 'package:t2mna/features/create_team/presentation/widgets/tip_info_card.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class BuildTeamReviewView extends StatelessWidget {
  const BuildTeamReviewView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CreateTeamCubit, CreateTeamState>(
      listener: (context, state) {
        if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;

        final navigator = Navigator.of(context);

        if (state is CreateTeamSuccess) {
          if (state.isDraft) {
            AppToast.showToast(
              context: context,
              title: 'Draft saved',
              description: 'Your project draft was saved successfully.',
              type: ToastificationType.success,
            );
            navigator.popUntil((route) => route.isFirst);
          } else {
            navigator.pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (_) => BuildTeamPublishedView(
                  projectName: state.project.projectName,
                  projectUrl: state.project.projectUrl ?? '',
                ),
              ),
              (route) => route.isFirst,
            );
          }
        } else if (state is CreateTeamError) {
          AppToast.showToast(
            context: context,
            title: 'Could not save project',
            description: state.message,
            type: ToastificationType.error,
          );
        }
      },
      builder: (context, state) {
        final cubit = context.read<CreateTeamCubit>();
        final form = cubit.formData;
        final isLoading = state is CreateTeamLoading;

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
                      currentStep: 5,
                      totalSteps: 5,
                      leadingIcon: Icons.arrow_back,
                      onLeadingTap: isLoading
                          ? () {}
                          : () => Navigator.pop(context),
                      onDraftTap: isLoading
                          ? () {}
                          : () => cubit.submitProject(isDraft: true),
                    ),
                    Expanded(
                      child: Skeletonizer(
                        enabled: isLoading && state.uploadProgress == null,
                        effect: AppTheme.shimmerEffect(context),
                        containersColor: context.appColors.card,
                        child: SingleChildScrollView(
                          padding: EdgeInsets.only(
                            top: AppSizes.xxl.h,
                            bottom: AppSizes.lg.h,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const CreateTeamStepHeader(
                                step: 5,
                                totalSteps: 5,
                                title: 'Review and publish',
                                subtitle: 'Everything looks good? Your project goes live right away.',
                                icon: Icons.rocket_launch_outlined,
                              ),
                              SizedBox(height: AppSizes.xl.h),
                              ProjectReviewSummaryCard(
                                projectName: form.projectName,
                                domain: form.selectedDomain,
                                mainTrack: form.selectedMainTrackName,
                                stack: form.formattedStack(),
                                openSeats: form.formattedOpenSeats(),
                                commitment: form.formattedCommitment(),
                                terms: form.selectedTerm,
                                exitHandoff: form.requireExitHandoff
                                    ? 'Required'
                                    : 'Not required',
                                coverImageUrl: form.effectiveCoverImageUrl,
                                localCoverImagePath: form.localCoverImagePath,
                              ),
                              SizedBox(height: AppSizes.lg.h),
                              ApplicationScheduleCard(
                                opensAt: form.recruitmentOpensAt,
                                closesAt: form.recruitmentDeadline,
                                enabled: !isLoading,
                                onOpeningChanged: (value) => cubit
                                    .updateRecruitmentSchedule(opensAt: value),
                                onClosingChanged: (value) => cubit
                                    .updateRecruitmentSchedule(deadline: value),
                              ),
                              SizedBox(height: AppSizes.lg.h),
                              StatefulBuilder(
                                builder: (context, setLocalState) =>
                                    ProjectAttachmentsPickerCard(
                                      selectedFiles: cubit.pendingAttachments,
                                      onFilesAdded: (files) => setLocalState(
                                        () =>
                                            cubit.addPendingAttachments(files),
                                      ),
                                      onFileRemoved: (index) => setLocalState(
                                        () => cubit.removePendingAttachmentAt(
                                          index,
                                        ),
                                      ),
                                      isDisabled: isLoading,
                                    ),
                              ),
                              SizedBox(height: AppSizes.lg.h),
                              TipInfoCard(
                                title: 'Auto-archive rules',
                                description: 'Applications close when seats fill. The project pauses after 14 days of inactivity.',
                                icon: Icons.access_time_rounded,
                                iconColor: AppColors.orangeColor,
                                backgroundColor: AppColors.yellowColor,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.only(
                        top: AppSizes.sm.h,
                        bottom: AppSizes.lg.h,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppButton(
                            text: isLoading
                                ? (state.uploadProgress != null
                                      ? 'Uploading cover (${(state.uploadProgress! * 100).round()}%)...'
                                      : 'Publishing...')
                                : 'Publish project',
                            width: double.infinity,
                            onPressed: isLoading
                                ? () {}
                                : () => cubit.submitProject(isDraft: false),
                          ),
                          SizedBox(height: AppSizes.md.h),
                          AppButton(
                            text: isLoading ? 'Saving...' : 'Save as draft',
                            width: double.infinity,
                            backgroundColor: AppColors.purple500.withValues(
                              alpha: 0.14,
                            ),
                            foregroundColor: AppColors.purple500,
                            onPressed: isLoading
                                ? () {}
                                : () => cubit.submitProject(isDraft: true),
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
      },
    );
  }
}
