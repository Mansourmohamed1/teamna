import 'package:flutter/material.dart';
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
import 'package:t2mna/features/create_team/presentation/widgets/custom_labeled_text_field.dart';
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
  final customRoleController = TextEditingController();

  @override
  void dispose() {
    customRoleController.dispose();
    super.dispose();
  }

  void _addCustomRole(BuildContext context, CreateTeamCubit cubit) {
    final error = cubit.addCustomRole(customRoleController.text);
    if (error != null) {
      AppToast.showToast(
        context: context,
        title: 'Role not added',
        description: error,
        type: ToastificationType.warning,
      );
      return;
    }

    customRoleController.clear();
    FocusScope.of(context).unfocus();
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

        final roles = form.roles.isEmpty
            ? const [
                TeamRoleEntity(
                  title: 'Flutter Developer',
                  subtitle: 'Flutter · BLoC · Dart',
                  category: 'mobile',
                ),
                TeamRoleEntity(
                  title: 'Back-End Engineer',
                  subtitle: 'Firebase · REST APIs',
                  category: 'backend',
                ),
              ]
            : form.roles;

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
                              Text(
                                'Who do you need?',
                                style: TextStyles.headline2.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                ),
                              ),
                              SizedBox(height: AppSizes.sm.h),
                              Text(
                                'Choose the seats you want to fill.',
                                style: TextStyles.caption.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                              SizedBox(height: AppSizes.xxl.h),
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
                                    onRemove: roles[index].category == 'custom'
                                        ? () => cubit.removeCustomRole(index)
                                        : null,
                                  );
                                },
                              ),
                              SizedBox(height: AppSizes.lg.h),
                              Container(
                                padding: EdgeInsets.all(14.w),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.surface,
                                  borderRadius: BorderRadius.circular(
                                    AppSizes.radiusXl,
                                  ),
                                  border: Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .outline,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Add a custom role',
                                      style: TextStyles.caption.copyWith(
                                        fontFamily: AppFonts.Poppins,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    SizedBox(height: AppSizes.sm.h),
                                    CustomLabeledTextField(
                                      label: 'Role name',
                                      hintText: 'e.g. Front-End Developer',
                                      controller: customRoleController,
                                    ),
                                    SizedBox(height: AppSizes.md.h),
                                    AppButton(
                                      text: 'Add Role',
                                      width: double.infinity,
                                      onPressed: isLoading
                                          ? () {}
                                          : () =>
                                                _addCustomRole(context, cubit),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: AppSizes.lg.h),
                              TotalSeatsCard(totalSeats: form.totalSeats()),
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
                                  MaterialPageRoute(
                                    builder: (_) => BlocProvider.value(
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
