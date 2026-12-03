import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_cubit.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_state.dart';
import 'package:t2mna/features/create_team/presentation/views/build_team_roles_view.dart';
import 'package:t2mna/features/create_team/presentation/widgets/build_team_app_bar.dart';
import 'package:t2mna/features/create_team/presentation/widgets/selectable_chip_group.dart';
import 'package:t2mna/features/create_team/presentation/widgets/tip_info_card.dart';

class BuildTeamStackView extends StatelessWidget {
  const BuildTeamStackView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CreateTeamCubit, CreateTeamState>(
      listener: (context, state) {
        if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
        if (state is CreateTeamSuccess && state.isDraft) {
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

        final categories = form.techCategories.isEmpty
            ? {
                'Mobile': ['Flutter', 'React Native'],
                'Back-End': ['Firebase', 'Node.js'],
              }
            : form.techCategories;

        final normalizedSelected = form.selectedStacks
            .map((s) => s.trim().toLowerCase())
            .toSet();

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
                    currentStep: 2,
                    totalSteps: 5,
                    leadingIcon: Icons.arrow_back,
                    onLeadingTap: () => Navigator.pop(context),
                    onDraftTap: () => cubit.submitProject(isDraft: true),
                  ),
                  Expanded(
                    child: Skeletonizer(
                      enabled: isLoading,
                      child: SingleChildScrollView(
                        padding: EdgeInsets.only(
                          top: AppSizes.xxl.h,
                          bottom: AppSizes.lg.h,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pick your tech stack',
                              style: TextStyles.headline2.copyWith(
                                fontFamily: AppFonts.Poppins,
                                color: AppColors.blackColor,
                              ),
                            ),
                            SizedBox(height: AppSizes.sm.h),
                            Text(
                              'Tell people what they will work with.',
                              style: TextStyles.caption.copyWith(
                                fontFamily: AppFonts.Poppins,
                                color: AppColors.lightPrimaryColor,
                              ),
                            ),
                            SizedBox(height: AppSizes.xxl.h),
                            ...categories.entries.map((entry) {
                              final matchedItems = entry.value
                                  .where(
                                    (item) => normalizedSelected.contains(
                                      item.trim().toLowerCase(),
                                    ),
                                  )
                                  .toSet();

                              return Padding(
                                padding: EdgeInsets.only(bottom: AppSizes.xl.h),
                                child: SelectableChipGroup(
                                  title: entry.key,
                                  items: entry.value,
                                  selectedItems: matchedItems,
                                  onItemToggle: cubit.toggleStack,
                                ),
                              );
                            }),
                            SizedBox(height: AppSizes.sm.h),
                            const TipInfoCard(
                              description: 'Your stack decides which roles we suggest in the next step.',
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
                              if (form.selectedStacks.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Please select at least one technology',
                                    ),
                                  ),
                                );
                                return;
                              }
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => BlocProvider.value(
                                    value: cubit,
                                    child: const BuildTeamRolesView(),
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
        );
      },
    );
  }
}
