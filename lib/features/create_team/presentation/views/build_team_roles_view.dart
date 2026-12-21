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
import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';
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
  Future<void> _showRoleEditorSheet(
    BuildContext context,
    CreateTeamCubit cubit,
    int index,
    TeamRoleEntity role,
  ) async {
    final titleCtrl = TextEditingController(text: role.title);
    final skillCtrl = TextEditingController();
    final skills = List<ProjectSkillRequirement>.from(role.skills);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16.w,
            16.h,
            16.w,
            MediaQuery.of(ctx).viewInsets.bottom + 16.h,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Edit Role & Skills',
                  style: TextStyles.title2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 12.h),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Role title',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                SizedBox(height: 14.h),
                Text(
                  'Skills (${skills.length})',
                  style: TextStyles.caption.copyWith(
                    fontFamily: AppFonts.Poppins,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 8.h),
                ...skills.asMap().entries.map((entry) {
                  final i = entry.key;
                  final skill = entry.value;
                  final isMust = skill.priority == SkillPriority.mustHave;
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(skill.name),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ChoiceChip(
                          label: Text(isMust ? 'Must Have' : 'Nice to Have'),
                          selected: isMust,
                          onSelected: (_) => setSheetState(() {
                            skills[i] = skill.copyWith(
                              priority: isMust
                                  ? SkillPriority.niceToHave
                                  : SkillPriority.mustHave,
                            );
                          }),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () =>
                              setSheetState(() => skills.removeAt(i)),
                        ),
                      ],
                    ),
                  );
                }),
                SizedBox(height: 8.h),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: skillCtrl,
                        decoration: const InputDecoration(
                          hintText: 'Add custom skill...',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    ElevatedButton(
                      onPressed: () {
                        final clean = skillCtrl.text.trim();
                        if (clean.isEmpty) return;
                        final dup = skills.any(
                          (s) => s.name.toLowerCase() == clean.toLowerCase(),
                        );
                        if (!dup) {
                          setSheetState(() {
                            skills.add(
                              ProjectSkillRequirement(
                                name: clean,
                                isCustom: true,
                              ),
                            );
                            skillCtrl.clear();
                          });
                        }
                      },
                      child: const Text('Add'),
                    ),
                  ],
                ),
                SizedBox(height: 16.h),
                AppButton(
                  text: 'Save Role',
                  width: double.infinity,
                  onPressed: () {
                    cubit.updateRoleDetails(
                      index: index,
                      title: titleCtrl.text,
                      skills: skills,
                    );
                    Navigator.pop(sheetCtx);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    titleCtrl.dispose();
    skillCtrl.dispose();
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
                                      onEdit: () => _showRoleEditorSheet(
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
