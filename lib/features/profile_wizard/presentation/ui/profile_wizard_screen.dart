import 'package:t2mna/core/shared/widgets/app_loading_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/features/profile_wizard/data/services/cv_import_service.dart';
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
  final _cvImport = CvImportService();
  CvImportStage _cvStage = CvImportStage.parsing;
  double? _cvProgress;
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
    if (!mounted) return;
    setState(() {});
    _cubit.saveDraft(_data);
  }

  Future<void> _onAutofillFromCv() async {
    if (_isParsingCv) return;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    setState(() => _isParsingCv = true);
    void progress(CvImportStage stage, double? value) {
      if (mounted)
        setState(() {
          _cvStage = stage;
          _cvProgress = value;
        });
    }

    try {
      final selected = await _cvImport.pick();
      if (selected == null || !mounted) return;
      final result = await _cvImport.import(
        selected,
        _data,
        onProgress: progress,
      );
      if (!mounted) return;
      var saved = result.saved;
      while (!saved && mounted) {
        if (!context.mounted) return;
        final retry = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(
              ar ? 'تعذر حفظ السيرة الذاتية' : 'CV could not be saved',
            ),
            content: Text(
              ar
                  ? 'يمكنك إكمال ملفك الشخصي. أعد رفع الملف نفسه أو تابع دون حفظه.'
                  : 'Your profile can still be completed. Retry uploading the same PDF or continue without saving it.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(
                  ar ? 'المتابعة دون حفظ' : 'Continue without saving',
                ),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(ar ? 'إعادة الرفع' : 'Retry upload'),
              ),
            ],
          ),
        );
        if (retry != true || !mounted) break;
        try {
          await _cvImport.upload(selected, onProgress: progress);
          saved = true;
        } catch (_) {
          // Keep the selected file available for another retry.
        }
      }
      if (!mounted) return;
      AppToast.showToast(
        context: context,
        title: saved
            ? (ar ? 'تم حفظ السيرة الذاتية' : 'CV saved')
            : (ar ? 'لم تُحفظ السيرة الذاتية' : 'CV not saved'),
        description: result.parsing.success
            ? result.parsing.message
            : saved
            ? 'Your PDF was saved. Please enter your profile details manually.'
            : 'Please enter your profile details manually.',
        type: saved ? ToastificationType.success : ToastificationType.warning,
      );
      try {
        await _cubit.saveDraft(_data);
      } catch (_) {
        if (mounted) {
          AppToast.showToast(
            context: context,
            title: ar
                ? 'تعذر حفظ المسودة المحلية'
                : 'Local draft could not be saved',
            description: ar
                ? 'يمكنك متابعة إعداد الملف الشخصي.'
                : 'You can continue setting up your profile.',
            type: ToastificationType.warning,
          );
        }
      }
      if (mounted) setState(() => _started = true);
    } catch (_) {
      if (mounted) {
        AppToast.showToast(
          context: context,
          title: 'Could not select CV',
          description: 'Choose a readable PDF up to 10 MB and try again.',
          type: ToastificationType.error,
        );
      }
    } finally {
      if (mounted)
        setState(() {
          _isParsingCv = false;
          _cvProgress = null;
          _cvStage = CvImportStage.parsing;
        });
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

          return PopScope(
            canPop: !_isParsingCv,
            child: Scaffold(
              backgroundColor: AppColors.backgroundColor,
              body: SafeArea(
                child: !_started
                    ? WizardStartChoice(
                        isParsingCv: _isParsingCv,
                        cvStageLabel: _cvStage == CvImportStage.uploading
                            ? _cvProgress == null
                                  ? 'Saving your CV...'
                                  : 'Uploading CV ${(_cvProgress! * 100).round()}%'
                            : 'Reading your CV...',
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
                                InitiativeStep(
                                  data: _data,
                                  onChanged: _refresh,
                                ),
                                TrackRoundStep(
                                  data: _data,
                                  onChanged: _refresh,
                                ),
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
            ),
          );
        },
      ),
    );
  }
}
