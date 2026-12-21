import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_cubit.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_state.dart';
import 'package:t2mna/features/create_team/presentation/views/build_team_review_view.dart';
import 'package:t2mna/features/create_team/presentation/widgets/build_team_app_bar.dart';
import 'package:t2mna/features/create_team/presentation/widgets/create_team_route_transition.dart';
import 'package:t2mna/features/create_team/presentation/widgets/create_team_step_header.dart';
import 'package:t2mna/features/create_team/presentation/widgets/segmented_selector_row.dart';
import 'package:t2mna/features/create_team/presentation/widgets/switch_setting_card.dart';
import 'package:t2mna/features/create_team/presentation/widgets/term_selection_card.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class BuildTeamCommitmentView extends StatelessWidget {
  const BuildTeamCommitmentView({super.key});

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
                      currentStep: 4,
                      totalSteps: 5,
                      leadingIcon: Icons.arrow_back,
                      onLeadingTap: () => Navigator.pop(context),
                      onDraftTap: () => cubit.submitProject(isDraft: true),
                    ),
                    Expanded(
                      child: Skeletonizer(
                        enabled: isLoading,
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
                                step: 4,
                                totalSteps: 5,
                                title: 'Set the commitment',
                                subtitle: 'Be clear about schedule and terms so nobody drops out later.',
                                icon: Icons.schedule_rounded,
                              ),
                              SizedBox(height: AppSizes.xl.h),
                              CreateTeamSectionCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SegmentedSelectorRow(
                                      title: 'Hours per week',
                                      options: const [
                                        'Under 5h',
                                        '5–10h',
                                        '10h+',
                                      ],
                                      selectedOption: form.selectedHours,
                                      onOptionSelected: cubit.selectHours,
                                    ),
                                    SizedBox(height: AppSizes.lg.h),
                                    SegmentedSelectorRow(
                                      title: 'Duration',
                                      options: const [
                                        '4 weeks',
                                        '8 weeks',
                                        '12 weeks',
                                      ],
                                      selectedOption: form.selectedDuration,
                                      onOptionSelected: cubit.selectDuration,
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: AppSizes.lg.h),
                              Text(
                                'Terms',
                                style: TextStyles.body.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 10.h),
                              TermSelectionCard(
                                title: 'Learning project',
                                subtitle: 'Portfolio building, no payment',
                                icon: Icons.layers_outlined,
                                iconColor: AppColors.primaryColor,
                                iconBgColor: AppColors.purple500.withValues(
                                  alpha: 0.14,
                                ),
                                isSelected:
                                    form.selectedTerm == 'Learning project',
                                onTap: () =>
                                    cubit.selectTerm('Learning project'),
                              ),
                              SizedBox(height: AppSizes.md.h),
                              TermSelectionCard(
                                title: 'Open source',
                                subtitle: 'Anyone can contribute later',
                                icon: Icons.people_outline,
                                iconColor: AppColors.orangeColor,
                                iconBgColor: AppColors.yellowColor,
                                isSelected: form.selectedTerm == 'Open source',
                                onTap: () => cubit.selectTerm('Open source'),
                              ),
                              SizedBox(height: AppSizes.md.h),
                              SwitchSettingCard(
                                title: 'Require exit handoff',
                                subtitle:
                                    'Leaving members must file a handoff form',
                                value: form.requireExitHandoff,
                                onChanged: cubit.toggleExitHandoff,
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
                      child: AppButton(
                        text: 'Continue',
                        width: double.infinity,
                        onPressed: isLoading
                            ? () {}
                            : () {
                                Navigator.push(
                                  context,
                                  createTeamSlideFadeRoute(
                                    BlocProvider.value(
                                      value: cubit,
                                      child: const BuildTeamReviewView(),
                                    ),
                                  ),
                                );
                              },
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
