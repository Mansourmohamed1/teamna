import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/validators/validation.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_cubit.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_state.dart';
import 'package:t2mna/features/create_team/presentation/views/build_team_stack_view.dart';
import 'package:t2mna/features/create_team/presentation/widgets/build_team_app_bar.dart';
import 'package:t2mna/features/create_team/presentation/widgets/custom_labeled_text_field.dart';
import 'package:t2mna/features/create_team/presentation/widgets/selectable_chip_group.dart';

class BuildTeamProblemView extends StatefulWidget {
  const BuildTeamProblemView({super.key});

  @override
  State<BuildTeamProblemView> createState() => _BuildTeamProblemViewState();
}

class _BuildTeamProblemViewState extends State<BuildTeamProblemView> {
  final _formKey = GlobalKey<FormState>();
  final _projectNameController = TextEditingController();
  final _problemStatementController = TextEditingController();
  bool _hasSyncedInitialDraft = false;

  @override
  void initState() {
    super.initState();
    _syncControllersFromCubit();
  }

  void _syncControllersFromCubit() {
    if (_hasSyncedInitialDraft) return;
    final form = context.read<CreateTeamCubit>().formData;
    if (form.projectName.isNotEmpty || form.problemStatement.isNotEmpty) {
      _projectNameController.text = form.projectName;
      _problemStatementController.text = form.problemStatement;
      _hasSyncedInitialDraft = true;
    }
  }

  @override
  void dispose() {
    _projectNameController.dispose();
    _problemStatementController.dispose();
    super.dispose();
  }

  void _onContinue(BuildContext context) {
    if (_formKey.currentState?.validate() ?? false) {
      final cubit = context.read<CreateTeamCubit>();
      cubit.updateProblemInfo(
        projectName: _projectNameController.text.trim(),
        problemStatement: _problemStatementController.text.trim(),
      );
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BlocProvider.value(
            value: cubit,
            child: const BuildTeamStackView(),
          ),
        ),
      );
    }
  }

  void _onSaveDraft(BuildContext context) {
    final cubit = context.read<CreateTeamCubit>();
    cubit.updateProblemInfo(
      projectName: _projectNameController.text.trim(),
      problemStatement: _problemStatementController.text.trim(),
    );
    cubit.submitProject(isDraft: true);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CreateTeamCubit, CreateTeamState>(
      listener: (context, state) {
        if (state is CreateTeamLoaded) {
          _syncControllersFromCubit();
        } else if (state is CreateTeamSuccess && state.isDraft) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Draft saved successfully!')),
          );
        } else if (state is CreateTeamError) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.message)));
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
          backgroundColor: AppColors.backgroundColor,
          body: SafeArea(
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
                    onDraftTap: () => _onSaveDraft(context),
                  ),
                  Expanded(
                    child: Skeletonizer(
                      enabled: isLoading,
                      child: SingleChildScrollView(
                        padding: EdgeInsets.only(
                          top: AppSizes.xxl.h,
                          bottom: AppSizes.lg.h,
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'What problem are you solving?',
                                style: TextStyles.headline2.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: AppColors.blackColor,
                                  height: 1.25,
                                ),
                              ),
                              SizedBox(height: AppSizes.sm.h),
                              Text(
                                'A clear problem helps the right people say yes.',
                                style: TextStyles.caption.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: AppColors.lightPrimaryColor,
                                ),
                              ),
                              SizedBox(height: AppSizes.xxl.h),
                              CustomLabeledTextField(
                                label: 'Project name',
                                hintText: 'Campus Carpool',
                                controller: _projectNameController,
                                prefixIcon: Icons.edit_outlined,
                                validator: (val) => AppValidators.required(
                                  val,
                                  message: 'Project name is required',
                                ),
                              ),
                              SizedBox(height: AppSizes.xl.h),
                              CustomLabeledTextField(
                                label: 'Problem statement',
                                hintText: 'Students lose hours every week to unreliable transport...',
                                controller: _problemStatementController,
                                maxLines: 5,
                                validator: (val) => AppValidators.required(
                                  val,
                                  message: 'Problem statement is required',
                                ),
                              ),
                              SizedBox(height: AppSizes.xxl.h),
                              SelectableChipGroup(
                                title: 'Domain',
                                titleStyle: TextStyles.body.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: AppColors.blackColor,
                                  fontWeight: FontWeight.w700,
                                ),
                                items: domains,
                                selectedItems: {matchedDomain},
                                onItemToggle: cubit.selectDomain,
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
                      onPressed: isLoading ? () {} : () => _onContinue(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
