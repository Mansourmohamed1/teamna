import 'package:t2mna/core/shared/widgets/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/features/profile_wizard/data/services/cv_parser_service.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/widgets/wizard_start_choice.dart';
import 'package:t2mna/core/constants/app_duration.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/profile_wizard/data/model/profile_wizard_data.dart';
import 'package:t2mna/features/profile_wizard/presentation/cubit/profile_wizard_cubit.dart';
import 'package:t2mna/features/profile_wizard/presentation/cubit/profile_wizard_state.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/profile_success_screen.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/widgets/initiative_step.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/widgets/skills_step.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/widgets/track_round_step.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/widgets/verify_step.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/widgets/wizard_header.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/widgets/wizard_progress.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class ProfileWizardScreen extends StatefulWidget {
  const ProfileWizardScreen({super.key});

  @override
  State<ProfileWizardScreen> createState() => _ProfileWizardScreenState();
}

class _ProfileWizardScreenState extends State<ProfileWizardScreen> {
  static const _totalSteps = 4;
  bool _started = false;
  bool _isParsingCv = false;
  final _pageController = PageController();
  final _data = ProfileWizardData();

  late final ProfileWizardCubit _cubit;

  int _step = 0;

  bool get _isLast => _step == _totalSteps - 1;

  @override
  void initState() {
    super.initState();

    _cubit = sl<ProfileWizardCubit>();
    _cubit.loadDraftInto(_data);
  }

  void _refresh() {
    setState(() {});
    _cubit.saveDraft(_data);
  }

  Future<void> _onAutofillFromCv() async {
    setState(() => _isParsingCv = true);
    final result = await CvParserService.pickAndFillProfile(_data);
    if (!mounted) return;
    setState(() => _isParsingCv = false);

    if (result == null) return;

    AppToast.showToast(
      context: context,
      title: result.success ? 'CV parsed' : 'Could not parse CV',
      description: result.message,
      type: result.success
          ? ToastificationType.success
          : ToastificationType.error,
    );

    if (result.success) {
      _cubit.saveDraft(_data);
      setState(() => _started = true);
    }
  }

  void _goTo(int page) {
    _pageController.animateToPage(
      page,
      duration: AppDurations.normal,
      curve: Curves.easeInOut,
    );
  }

  void _onBack() {
    if (_step == 0) {
      setState(() => _started = false);
    } else {
      _goTo(_step - 1);
    }
  }

  void _onContinue() {
    final error = _data.validateStep(_step);
    if (error != null) {
      AppToast.showToast(
        context: context,
        title: 'Something went wrong',
        description: error,
        type: ToastificationType.error,
      );
      return;
    }

    if (_isLast) {
      _cubit.submitProfile(data: _data, withVerification: true);
    } else {
      _cubit.saveDraft(_data);
      _goTo(_step + 1);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _data.dispose();
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: BlocConsumer<ProfileWizardCubit, ProfileWizardState>(
        listener: (context, state) {
          if (state is ProfileWizardError) {
            AppToast.showToast(
              context: context,
              title: 'Something went wrong',
              description: state.message,
              type: ToastificationType.error,
            );
          } else if (state is ProfileWizardSubmitted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => ProfileSuccessScreen(
                  initiativeName: _data.initiativeName,
                  profileSummary: _data.profileSummary,
                ),
              ),
            );
          } else if (state is ProfileWizardSkipped) {
            Navigator.pushReplacementNamed(context, RouteNames.mainApp);
          }
        },
        builder: (context, state) {
          final isLoading = state is ProfileWizardLoading;

          return Scaffold(
            backgroundColor: AppColors.backgroundColor,
            body: SafeArea(
              child: !_started
                  ? WizardStartChoice(
                      isParsingCv: _isParsingCv,
                      onAutofillCv: _onAutofillFromCv,
                      onFillManually: () => setState(() => _started = true),
                      onSkip: isLoading ? () {} : _cubit.skipProfile,
                    )
                  : Column(
                      children: [
                        WizardHeader(
                          currentStep: _step + 1,
                          totalSteps: _totalSteps,
                          onBack: _onBack,
                          onSkip: isLoading ? () {} : _cubit.skipProfile,
                        ),
                        WizardProgressBar(
                          currentStep: _step + 1,
                          totalSteps: _totalSteps,
                        ),
                        Expanded(
                          child: PageView(
                            controller: _pageController,
                            physics: const NeverScrollableScrollPhysics(),
                            onPageChanged: (i) {
                              setState(() => _step = i);
                            },
                            children: [
                              InitiativeStep(data: _data, onChanged: _refresh),
                              TrackRoundStep(data: _data, onChanged: _refresh),
                              SkillsStep(data: _data, onChanged: _refresh),
                              VerifyStep(data: _data, onChanged: _refresh),
                            ],
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.only(bottom: AppSizes.xl.h),
                          child: Column(
                            children: [
                              if (isLoading)
                                const AppLoadingIndicator()
                              else
                                AppButton(
                                  text: _isLast
                                      ? 'Submit for verification'
                                      : 'Continue',
                                  onPressed: _onContinue,
                                ),
                              if (_isLast && !isLoading) ...[
                                SizedBox(height: AppSizes.md.h),
                                GestureDetector(
                                  onTap: () {
                                    _cubit.submitProfile(
                                      data: _data,
                                      withVerification: false,
                                    );
                                  },
                                  child: Text(
                                    'I will do this later',
                                    style: TextStyles.caption2.copyWith(
                                      fontFamily: AppFonts.Poppins,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.orangeColor,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }
}
