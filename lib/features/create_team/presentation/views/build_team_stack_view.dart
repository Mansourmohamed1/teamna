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
import 'package:t2mna/features/create_team/presentation/cubit/create_team_cubit.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_state.dart';
import 'package:t2mna/features/create_team/presentation/views/build_team_roles_view.dart';
import 'package:t2mna/features/create_team/presentation/widgets/build_team_app_bar.dart';
import 'package:t2mna/features/create_team/presentation/widgets/selectable_chip_group.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/create_team/presentation/widgets/tip_info_card.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class BuildTeamStackView extends StatefulWidget {
  const BuildTeamStackView({super.key});

  @override
  State<BuildTeamStackView> createState() => _BuildTeamStackViewState();
}

class _BuildTeamStackViewState extends State<BuildTeamStackView> {
  // بنسجل كل قيمة مخصصة انضافت من أنهي كاتيجوري عشان تفضل في مكانها الصح
  final Map<String, Set<String>> _categoryCustomItems = {};

  void _onCategoryItemToggle(
    CreateTeamCubit cubit,
    String categoryName,
    String item,
    List<String> presetItemsInCategory,
  ) {
    final cleanItem = item.trim();
    if (cleanItem.isEmpty) return;

    final isPresetInThisCategory = presetItemsInCategory.any(
      (p) => p.trim().toLowerCase() == cleanItem.toLowerCase(),
    );

    final alreadySelectedInCubit = cubit.formData.selectedStacks.any(
      (s) => s.trim().toLowerCase() == cleanItem.toLowerCase(),
    );

    if (!isPresetInThisCategory) {
      final catSet = _categoryCustomItems.putIfAbsent(
        categoryName,
        () => <String>{},
      );

      // لو كان متحدد وبيتعمله toggle لإلغائه
      if (alreadySelectedInCubit) {
        catSet.removeWhere(
          (e) => e.trim().toLowerCase() == cleanItem.toLowerCase(),
        );
      } else {
        catSet.removeWhere(
          (e) => e.trim().toLowerCase() == cleanItem.toLowerCase(),
        );
        catSet.add(cleanItem);
      }
    }

    cubit.toggleStack(cleanItem);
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

        final categories = form.techCategories.isEmpty
            ? {
                'Mobile': ['Flutter', 'React Native'],
                'Back-End': ['Firebase', 'Node.js'],
              }
            : form.techCategories;

        final normalizedSelected = form.selectedStacks
            .map((s) => s.trim().toLowerCase())
            .where((s) => s.isNotEmpty)
            .toSet();

        final allPredefinedLower = categories.values
            .expand((list) => list)
            .map((e) => e.trim().toLowerCase())
            .toSet();

        // العناصر المخصصة اللي تم تتبعها جوه كاتيجوري معينة
        final trackedCustomLower = _categoryCustomItems.values
            .expand((set) => set)
            .map((e) => e.trim().toLowerCase())
            .toSet();

        // أي عنصر مخصص جاي من Draft ومش متسجل في خريطة الكاتيجوريز
        final untrackedDraftCustomStacks = form.selectedStacks.where((s) {
          final lower = s.trim().toLowerCase();
          return lower.isNotEmpty &&
              !allPredefinedLower.contains(lower) &&
              !trackedCustomLower.contains(lower);
        }).toSet();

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
                      currentStep: 2,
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
                                'Pick your tech stack',
                                style: TextStyles.headline2.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                ),
                              ),
                              SizedBox(height: AppSizes.sm.h),
                              Text(
                                'Tell people what they will work with.',
                                style: TextStyles.caption.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                              SizedBox(height: AppSizes.xxl.h),
                              ...categories.entries.map((entry) {
                                final categoryName = entry.key;
                                final presetItems = entry.value;
                                final isFirstCategory =
                                    categoryName == categories.keys.first;

                                final customForThisCategory =
                                    (_categoryCustomItems[categoryName] ??
                                            const <String>{})
                                        .where(
                                          (item) => normalizedSelected.contains(
                                            item.trim().toLowerCase(),
                                          ),
                                        )
                                        .toSet();

                                final displayItems = <String>[
                                  ...presetItems,
                                  ...customForThisCategory,
                                  if (isFirstCategory)
                                    ...untrackedDraftCustomStacks,
                                ];

                                final matchedItems = <String>{
                                  ...presetItems.where(
                                    (item) => normalizedSelected.contains(
                                      item.trim().toLowerCase(),
                                    ),
                                  ),
                                  ...customForThisCategory,
                                  if (isFirstCategory)
                                    ...untrackedDraftCustomStacks,
                                };

                                return Padding(
                                  padding: EdgeInsets.only(
                                    bottom: AppSizes.xl.h,
                                  ),
                                  child: SelectableChipGroup(
                                    title: categoryName,
                                    items: displayItems,
                                    selectedItems: matchedItems,
                                    allowOther: true,
                                    singleSelect: false,
                                    otherHintText:
                                        'Add custom $categoryName stack...',
                                    onItemToggle: (item) =>
                                        _onCategoryItemToggle(
                                          cubit,
                                          categoryName,
                                          item,
                                          presetItems,
                                        ),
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
                                  AppToast.showToast(
                                    context: context,
                                    title: 'Action needed',
                                    description:
                                        'Please select at least one technology',
                                    type: ToastificationType.warning,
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
          ),
        );
      },
    );
  }
}
