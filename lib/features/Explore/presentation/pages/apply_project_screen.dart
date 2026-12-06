import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/shared/widgets/main_app_bar.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';

import '../../domain/entities/explore_project_entity.dart';
import '../cubit/explore_cubit.dart';
import '../cubit/explore_state.dart';
import '../widgets/apply_availability_section.dart';
import '../widgets/apply_leader_notification_card.dart';
import '../widgets/apply_portfolio_links_section.dart';
import '../widgets/apply_project_header_card.dart';
import '../widgets/apply_section_header.dart';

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
      listener: (context, state) {
        if (state is ExploreLoaded) {
          if (state.applicationSuccessMessage != null) {
            showDialog(
              context: context,
              builder: (_) => AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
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
          } else if (state.errorMessage != null) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(state.errorMessage!)));
          }
        }
      },
      builder: (context, state) {
        final isSubmitting =
            state is ExploreLoaded && state.isSubmittingApplication;

        return Scaffold(
          backgroundColor: AppColors.backgroundColor,
          appBar: const MainAppBar(title: 'Apply to join', showAction: false),
          body: SingleChildScrollView(
            padding: EdgeInsets.all(AppDesign.padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ApplyProjectHeaderCard(
                  project: widget.project,
                  role: widget.role,
                ),
                const SizedBox(height: 26),
                const ApplySectionHeader(
                  title: 'Your pitch',
                  subtitle:
                      'Introduce yourself and explain how you can contribute.',
                  icon: Icons.edit_note_rounded,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: pitchController,
                  maxLines: 5,
                  maxLength: 500,
                  style: TextStyles.caption.copyWith(
                    color: AppColors.blackColor,
                    height: 1.6,
                  ),
                  decoration:
                      fieldDecoration('Tell the team why you are a good fit')
                          .copyWith(
                            alignLabelWithHint: true,
                            counterStyle: TextStyles.caption2.copyWith(
                              color: AppColors.greyColor,
                            ),
                          ),
                ),
                const SizedBox(height: 22),
                ApplyPortfolioLinksSection(
                  linkController: linkController,
                  links: links,
                  onAddLink: addLink,
                  onRemoveLink: (link) => setState(() => links.remove(link)),
                  fieldDecoration: fieldDecoration,
                ),
                const SizedBox(height: 26),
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
                const SizedBox(height: 26),
                ApplyLeaderNotificationCard(leaderName: widget.project.leader),
                const SizedBox(height: 15),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                AppDesign.padding,
                12,
                AppDesign.padding,
                12,
              ),
              decoration: BoxDecoration(
                color: AppColors.backgroundColor,
                border: Border(
                  top: BorderSide(
                    color: AppColors.primaryColor.withValues(alpha: .08),
                  ),
                ),
              ),
              child: AppButton(
                backgroundColor: AppColors.orangeColor,
                foregroundColor: AppColors.whiteColor,
                textStyle: TextStyles.body.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                text: isSubmitting ? 'Sending...' : 'Send application',
                onPressed: isSubmitting ? () {} : submitApplication,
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
      contentPadding: const EdgeInsets.all(15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: AppColors.primaryColor.withValues(alpha: .10),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please write a short pitch first')),
      );
      return;
    }

    if (days.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one available day'),
        ),
      );
      return;
    }

    context.read<ExploreCubit>().submitApplication(
      project: widget.project,
      roleTitle: widget.role.title,
      pitch: pitchController.text,
      portfolioLinks: links,
      weeklyHours: hours,
      availableDays: days,
    );
  }
}
