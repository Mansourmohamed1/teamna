import 'package:flutter/material.dart';
import 'package:t2mna/core/shared/widgets/teamna_role_editor.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/create_team/domain/entities/team_role_entity.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_cubit.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_state.dart';
import 'package:t2mna/features/create_team/presentation/views/build_team_commitment_view.dart';
import 'package:t2mna/features/create_team/presentation/widgets/build_team_app_bar.dart';
import 'package:t2mna/features/create_team/presentation/widgets/create_team_route_transition.dart';
import 'package:t2mna/features/create_team/presentation/widgets/create_team_step_header.dart';
import 'package:t2mna/features/create_team/presentation/widgets/role_counter_card.dart';
import 'package:t2mna/features/create_team/presentation/widgets/total_seats_card.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class BuildTeamRolesView extends StatefulWidget {
  const BuildTeamRolesView({super.key});

  @override
  State<BuildTeamRolesView> createState() => _BuildTeamRolesViewState();
}

class _BuildTeamRolesViewState extends State<BuildTeamRolesView> {
  Future<void> _showRoleEditor(
    BuildContext context,
    CreateTeamCubit cubit,
    int index,
    TeamRoleEntity? role,
  ) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => TeamnaRoleEditor(
        title: role?.title ?? '',
        description: role?.subtitle ?? '',
        seats: role?.count ?? 1,
        minimumSeats: 0,
        skills: role?.skills ?? const [],
        editing: role != null,
        existingTitles: [
          for (var i = 0; i < cubit.formData.roles.length; i++)
            if (i != index) cubit.formData.roles[i].title,
        ],
        onSave: (title, description, seats, skills) async {
          if (cubit.isClosed) return 'The team editor was closed.';
          if (role == null) {
            final error = cubit.addCustomRole(title);
            if (error != null) return error;
            index = cubit.formData.roles.length - 1;
          }
          cubit.updateRoleDetails(
            index: index,
            title: title,
            subtitle: description,
            count: seats,
            skills: skills,
          );
          return null;
        },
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

        final roles = form.roles;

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
                      currentStep: 3,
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
                                step: 3,
                                totalSteps: 5,
                                title: 'Who do you need?',
                                subtitle: 'Choose the seats and roles you want to fill.',
                                icon: Icons.group_add_outlined,
                              ),
                              SizedBox(height: AppSizes.xl.h),
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: TextButton.icon(
                                  onPressed: isLoading
                                      ? null
                                      : () => _showRoleEditor(
                                          context,
                                          cubit,
                                          -1,
                                          null,
                                        ),
                                  icon: const Icon(Icons.add_rounded),
                                  label: const Text('Add custom role'),
                                ),
                              ),
                              if (roles.isEmpty)
                                CreateTeamSectionCard(
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.group_off_outlined,
                                        size: 40.r,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                      SizedBox(height: 10.h),
                                      Text(
                                        'No roles generated yet',
                                        style: TextStyles.body.copyWith(
                                          fontFamily: AppFonts.Poppins,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      SizedBox(height: 6.h),
                                      Text(
                                        'Go back to Step 2 and select skills/specializations, or add a custom role below.',
                                        textAlign: TextAlign.center,
                                        style: TextStyles.caption.copyWith(
                                          fontFamily: AppFonts.Poppins,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                      ),
                                      SizedBox(height: 12.h),
                                      OutlinedButton.icon(
                                        onPressed: () => Navigator.pop(context),
                                        icon: const Icon(
                                          Icons.arrow_back_rounded,
                                          size: 16,
                                        ),
                                        label: const Text('Back to Skills'),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: roles.length,
                                  separatorBuilder: (_, _) =>
                                      SizedBox(height: 14.h),
                                  itemBuilder: (context, index) {
                                    return RoleCounterCard(
                                      role: roles[index],
                                      onIncrement: () =>
                                          cubit.incrementRole(index),
                                      onDecrement: () =>
                                          cubit.decrementRole(index),
                                      onEdit: () => _showRoleEditor(
                                        context,
                                        cubit,
                                        index,
                                        roles[index],
                                      ),
                                      onRemove: () {
                                        final removed = roles[index];
                                        cubit.removeRole(index);
                                        if (removed.isGenerated) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Removed ${removed.title}',
                                              ),
                                              action: SnackBarAction(
                                                label: 'Undo',
                                                onPressed: () =>
                                                    cubit.restoreSuggestedRole(
                                                      removed,
                                                    ),
                                              ),
                                            ),
                                          );
                                        }
                                      },
                                    );
                                  },
                                ),
                              if (form.availableSuggestions.isNotEmpty) ...[
                                SizedBox(height: AppSizes.lg.h),
                                CreateTeamSectionCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Available Suggestions',
                                        style: TextStyles.caption.copyWith(
                                          fontFamily: AppFonts.Poppins,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      SizedBox(height: 8.h),
                                      Wrap(
                                        spacing: 8.w,
                                        runSpacing: 8.h,
                                        children: form.availableSuggestions
                                            .map(
                                              (s) => ActionChip(
                                                avatar: const Icon(
                                                  Icons.add_rounded,
                                                  size: 16,
                                                ),
                                                label: Text(s.title),
                                                onPressed: () => cubit
                                                    .restoreSuggestedRole(s),
                                              ),
                                            )
                                            .toList(),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              SizedBox(height: AppSizes.lg.h),
                              TotalSeatsCard(totalSeats: form.totalSeats()),
                              SizedBox(height: 6.h),
                              Text(
                                '${roles.length} active roles · ${form.totalMustHaveSkills()} Must Have · ${form.totalNiceToHaveSkills()} Nice to Have',
                                style: TextStyles.caption2.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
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
                                if (form.totalSeats() == 0) {
                                  AppToast.showToast(
                                    context: context,
                                    title: 'Action needed',
                                    description:
                                        'Please select at least one seat',
                                    type: ToastificationType.warning,
                                  );
                                  return;
                                }
                                Navigator.push(
                                  context,
                                  createTeamSlideFadeRoute(
                                    BlocProvider.value(
                                      value: cubit,
                                      child: const BuildTeamCommitmentView(),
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
