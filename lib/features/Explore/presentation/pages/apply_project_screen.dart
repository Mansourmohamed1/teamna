import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/shared/widgets/main_app_bar.dart';
import 'package:t2mna/core/shared/widgets/project_shared_components.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';

import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';
import 'package:t2mna/features/Explore/presentation/cubit/explore_cubit.dart';
import 'package:t2mna/features/Explore/presentation/cubit/explore_state.dart';
import 'package:t2mna/features/Explore/presentation/widgets/apply_availability_section.dart';
import 'package:t2mna/features/Explore/presentation/widgets/apply_leader_notification_card.dart';
import 'package:t2mna/features/Explore/presentation/widgets/apply_portfolio_links_section.dart';
import 'package:t2mna/features/Explore/presentation/widgets/apply_project_header_card.dart';
import 'package:t2mna/features/Explore/presentation/widgets/apply_section_header.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class ApplyProjectScreen extends StatefulWidget {
  final ExploreProjectEntity project;
  final ExploreRoleEntity role;

  const ApplyProjectScreen({
    super.key,
    required this.project,
    required this.role,
  });

  @override
  State<ApplyProjectScreen> createState() => _ApplyProjectScreenState();
}

class _ApplyProjectScreenState extends State<ApplyProjectScreen> {
  final pitchController = TextEditingController();
  final linkController = TextEditingController();

  final List<String> links = [];
  String hours = '10h';
  final Set<String> days = {'Sat', 'Sun', 'Tue'};
  final List<String> weekDays = const [
    'Sat',
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
  ];

  @override
  void dispose() {
    pitchController.dispose();
    linkController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ExploreCubit, ExploreState>(
      listenWhen: (previous, current) {
        if (previous is! ExploreLoaded || current is! ExploreLoaded) {
          return false;
        }
        return previous.applicationSuccessMessage == null &&
            current.applicationSuccessMessage != null;
      },
      listener: (context, state) {
        if (state is ExploreLoaded) {
          if (state.applicationSuccessMessage != null) {
            showDialog(
              context: context,
              builder: (_) => AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18.r),
                ),
                title: const Text('Application sent'),
                content: Text(state.applicationSuccessMessage!),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      Navigator.pop(context);
                    },
                    child: const Text('Done'),
                  ),
                ],
              ),
            );
          }
        }
      },
      builder: (context, state) {
        final isSubmitting =
            state is ExploreLoaded && state.isSubmittingApplication;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          extendBodyBehindAppBar: true,
          appBar: const MainAppBar(title: 'Apply to join', showAction: false),
          body: TeamnaHomeBackground(
            child: MainAppBarContent(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(AppDesign.padding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ApplyProjectHeaderCard(
                      project: widget.project,
                      role: widget.role,
                    ),
                    SizedBox(height: 22.h),
                    const ApplySectionHeader(
                      title: 'Your pitch',
                      subtitle: 'Introduce yourself and explain how you can contribute.',
                      icon: Icons.edit_note_rounded,
                    ),
                    if (state is ExploreLoaded && state.errorMessage != null)
                      Padding(
                        padding: EdgeInsets.only(top: 10.h),
                        child: Text(
                          state.errorMessage!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    SizedBox(height: 10.h),
                    TextField(
                      controller: pitchController,
                      maxLines: 5,
                      maxLength: 500,
                      style: TextStyles.caption.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: AppColors.blackColor,
                        height: 1.6,
                      ),
                      decoration:
                          fieldDecoration(
                            'Tell the team why you are a good fit',
                          ).copyWith(
                            alignLabelWithHint: true,
                            counterStyle: TextStyles.caption2.copyWith(
                              color: AppColors.greyColor,
                            ),
                          ),
                    ),
                    SizedBox(height: 18.h),
                    ApplyPortfolioLinksSection(
                      linkController: linkController,
                      links: links,
                      onAddLink: addLink,
                      onRemoveLink: (link) =>
                          setState(() => links.remove(link)),
                      fieldDecoration: fieldDecoration,
                    ),
                    SizedBox(height: 22.h),
                    ApplyAvailabilitySection(
                      selectedHours: hours,
                      selectedDays: days,
                      weekDays: weekDays,
                      onHoursChanged: (val) => setState(() => hours = val),
                      onDayToggled: (day) {
                        setState(() {
                          days.contains(day) ? days.remove(day) : days.add(day);
                        });
                      },
                    ),
                    SizedBox(height: 22.h),
                    ApplyLeaderNotificationCard(
                      leaderName: widget.project.leader,
                    ),
                    SizedBox(height: 15.h),
                  ],
                ),
              ),
            ),
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: AppColors.whiteColor.withValues(alpha: 0.96),
              border: Border(
                top: BorderSide(
                  color: AppColors.primaryColor.withValues(alpha: .08),
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppDesign.padding,
                  12.h,
                  AppDesign.padding,
                  12.h,
                ),
                child: PrimaryProjectActionButton(
                  label: isSubmitting ? 'Sending...' : 'Send Application',
                  icon: Icons.send_rounded,
                  isLoading: isSubmitting,
                  backgroundColor: AppColors.orangeColor,
                  foregroundColor: AppColors.whiteColor,
                  onPressed: isSubmitting ? null : submitApplication,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  InputDecoration fieldDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyles.caption2.copyWith(color: AppColors.blurcl),
      filled: true,
      fillColor: Colors.white,
      contentPadding: EdgeInsets.all(15.w),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14.r),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14.r),
        borderSide: BorderSide(
          color: AppColors.primaryColor.withValues(alpha: .10),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14.r),
        borderSide: const BorderSide(color: AppColors.primaryColor, width: 1.3),
      ),
    );
  }

  void addLink() {
    final value = linkController.text.trim();
    if (value.isEmpty || links.contains(value)) return;
    setState(() {
      links.add(value);
      linkController.clear();
    });
  }

  void submitApplication() {
    if (pitchController.text.trim().isEmpty) {
      AppToast.showToast(
        context: context,
        title: 'Action needed',
        description: 'Please write a short pitch first',
        type: ToastificationType.warning,
      );
      return;
    }

    if (days.isEmpty) {
      AppToast.showToast(
        context: context,
        title: 'Action needed',
        description: 'Please select at least one available day',
        type: ToastificationType.warning,
      );
      return;
    }

    context.read<ExploreCubit>().submitApplication(
      project: widget.project,
      roleId: widget.role.hasPersistedDocument ? widget.role.id : null,
      roleTitle: widget.role.title,
      pitch: pitchController.text,
      portfolioLinks: links,
      weeklyHours: hours,
      availableDays: days,
    );
  }
}
