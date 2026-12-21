import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/core/validators/validation.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_cubit.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_state.dart';
import 'package:t2mna/features/create_team/presentation/views/build_team_stack_view.dart';
import 'package:t2mna/features/create_team/presentation/widgets/build_team_app_bar.dart';
import 'package:t2mna/features/create_team/presentation/widgets/create_team_route_transition.dart';
import 'package:t2mna/features/create_team/presentation/widgets/create_team_step_header.dart';
import 'package:t2mna/features/create_team/presentation/widgets/custom_labeled_text_field.dart';
import 'package:t2mna/features/create_team/presentation/widgets/project_cover_upload_card.dart';
import 'package:t2mna/features/create_team/presentation/widgets/selectable_chip_group.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class BuildTeamProblemView extends StatefulWidget {
  const BuildTeamProblemView({super.key});

  @override
  State<BuildTeamProblemView> createState() => _BuildTeamProblemViewState();
}

class _BuildTeamProblemViewState extends State<BuildTeamProblemView> {
  final formKey = GlobalKey<FormState>();
  final projectNameController = TextEditingController();
  final problemStatementController = TextEditingController();
  bool hasSyncedInitialDraft = false;

  @override
  void initState() {
    super.initState();
    syncControllersFromCubit();
  }

  void syncControllersFromCubit() {
    if (hasSyncedInitialDraft) return;
    final form = context.read<CreateTeamCubit>().formData;
    if (form.projectName.isNotEmpty || form.problemStatement.isNotEmpty) {
      projectNameController.text = form.projectName;
      problemStatementController.text = form.problemStatement;
      hasSyncedInitialDraft = true;
    }
  }

  @override
  void dispose() {
    projectNameController.dispose();
    problemStatementController.dispose();
    super.dispose();
  }

  void onContinue(BuildContext context) {
    if (formKey.currentState?.validate() ?? false) {
      final cubit = context.read<CreateTeamCubit>();
      cubit.updateProblemInfo(
        projectName: projectNameController.text.trim(),
        problemStatement: problemStatementController.text.trim(),
      );
      Navigator.push(
        context,
        createTeamSlideFadeRoute(
          BlocProvider.value(value: cubit, child: const BuildTeamStackView()),
        ),
      );
    }
  }

  void onSaveDraft(BuildContext context) {
    final cubit = context.read<CreateTeamCubit>();
    cubit.updateProblemInfo(
      projectName: projectNameController.text.trim(),
      problemStatement: problemStatementController.text.trim(),
    );
    cubit.submitProject(isDraft: true);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CreateTeamCubit, CreateTeamState>(
      listener: (context, state) {
        if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
        if (state is CreateTeamLoaded) {
          syncControllersFromCubit();
        } else if (state is CreateTeamSuccess && state.isDraft) {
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

        final domains = form.availableDomains.isEmpty
            ? ['EdTech', 'Health', 'Transport', 'FinTech']
            : form.availableDomains;

        final matchedDomain = domains.firstWhere(
          (d) => d.toLowerCase() == form.selectedDomain.toLowerCase(),
          orElse: () => form.selectedDomain,
        );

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
                      currentStep: 1,
                      totalSteps: 5,
                      leadingIcon: Icons.close,
                      onLeadingTap: () => Navigator.pop(context),
                      onDraftTap: () => onSaveDraft(context),
                    ),
                    Expanded(
                      child: Skeletonizer(
                        enabled: isLoading && form.availableDomains.isEmpty,
                        effect: AppTheme.shimmerEffect(context),
                        containersColor: context.appColors.card,
                        child: SingleChildScrollView(
                          padding: EdgeInsets.only(
                            top: AppSizes.xxl.h,
                            bottom: AppSizes.lg.h,
                          ),
                          child: Form(
                            key: formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const CreateTeamStepHeader(
                                  step: 1,
                                  totalSteps: 5,
                                  title: 'What problem are you solving?',
                                  subtitle: 'A clear problem helps the right people say yes.',
                                  icon: Icons.lightbulb_outline_rounded,
                                ),
                                SizedBox(height: AppSizes.xl.h),
                                CreateTeamSectionCard(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      CustomLabeledTextField(
                                        label: 'Project name',
                                        hintText: 'Campus Carpool',
                                        controller: projectNameController,
                                        prefixIcon: Icons.edit_outlined,
                                        validator: (val) =>
                                            AppValidators.required(
                                              val,
                                              message:
                                                  'Project name is required',
                                            ),
                                      ),
                                      SizedBox(height: AppSizes.lg.h),
                                      CustomLabeledTextField(
                                        label: 'Problem statement',
                                        hintText: 'Students lose hours every week to unreliable transport...',
                                        controller: problemStatementController,
                                        maxLines: 5,
                                        validator: (val) =>
                                            AppValidators.required(
                                              val,
                                              message: 'Problem statement is required',
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(height: AppSizes.lg.h),
                                CreateTeamSectionCard(
                                  child: SelectableChipGroup(
                                    title: 'Domain',
                                    titleStyle: TextStyles.body.copyWith(
                                      fontFamily: AppFonts.Poppins,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    items: domains,
                                    selectedItems: matchedDomain.trim().isEmpty
                                        ? const {}
                                        : {matchedDomain},
                                    singleSelect: true,
                                    otherHintText: 'Enter custom domain (e.g. AgriTech)...',
                                    onItemToggle: cubit.selectDomain,
                                  ),
                                ),
                                SizedBox(height: AppSizes.lg.h),
                                ProjectCoverUploadCard(
                                  domain: form.selectedDomain,
                                  projectName:
                                      projectNameController.text
                                          .trim()
                                          .isNotEmpty
                                      ? projectNameController.text.trim()
                                      : form.projectName,
                                  remoteImageUrl: form.coverImageUrl,
                                  localImagePath: form.localCoverImagePath,
                                  removeCoverImage: form.removeCoverImage,
                                  uploadProgress: state is CreateTeamLoading
                                      ? state.uploadProgress
                                      : null,
                                  isBusy: isLoading,
                                  onImageSelected: cubit.setLocalCoverImage,
                                  onRemoveImage:
                                      cubit.removeCoverImageSelection,
                                ),
                              ],
                            ),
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
                            : () => onContinue(context),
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
