import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/core/services/deep_link_service.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/Explore/presentation/pages/project_screen.dart';
import 'package:t2mna/features/create_team/presentation/cubit/create_team_cubit.dart';
import 'package:t2mna/features/create_team/presentation/views/build_team_problem_view.dart';
import 'package:t2mna/features/home/presentation/views/home_screen.dart';
import 'package:t2mna/features/home/presentation/cubit/home_cubit.dart';
import 'package:t2mna/features/profile/presentation/views/profile_view.dart';
import 'package:t2mna/features/project_workspace/presentation/pages/project_workspace_screen.dart';

class MainScreen extends StatefulWidget {
  final int initialIndex;

  const MainScreen({super.key, this.initialIndex = 0});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late int _selectedIndex;
  late final List<Widget?> _screens;
  late final HomeCubit _homeCubit;
  bool _deepLinkReady = false;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
    _homeCubit = getIt<HomeCubit>()..loadHomeData();
    _screens = List<Widget?>.filled(4, null);
    _screens[_selectedIndex] = _createTab(_selectedIndex);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _deepLinkReady = true;
      DeepLinkService.instance.mainScreenReady();
    });
  }

  Widget _createTab(int index) {
    switch (index) {
      case 0:
        return HomeScreen(
          onActiveProjectsTap: () => _selectTab(2),
          onExploreTap: () => _selectTab(1),
        );
      case 1:
        return const ProjectScreen();
      case 2:
        return const ProjectWorkspaceScreen();
      case 3:
        return const ProfileView();
      default:
        return const SizedBox.shrink();
    }
  }

  void _selectTab(int index) {
    if (_selectedIndex == index) return;
    setState(() {
      _selectedIndex = index;
      _screens[index] ??= _createTab(index);
    });
  }

  @override
  void dispose() {
    if (_deepLinkReady) DeepLinkService.instance.mainScreenGone();
    _homeCubit.close();
    super.dispose();
  }

  // ================= CREATE BOTTOM SHEET =================

  void _showCreateSheet() {
    final semantic = context.appColors;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: semantic.elevatedSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusXxl),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: AppSizes.xl.w,
              vertical: AppSizes.lg.h,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: AppColors.blurcl.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                  ),
                ),
                SizedBox(height: AppSizes.lg.h),
                Text(
                  'Quick Actions',
                  style: TextStyles.title2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: semantic.textPrimary,
                  ),
                ),
                SizedBox(height: AppSizes.lg.h),
                _buildCreateOption(
                  icon: Icons.rocket_launch_outlined,
                  iconColor: AppColors.primaryColor,
                  iconBgColor: AppColors.purple500.withValues(alpha: 0.14),
                  title: 'Create a project',
                  subtitle: 'Start building your team',
                  onTap: () {
                    final navigator = Navigator.of(context);
                    Navigator.pop(sheetContext);

                    navigator.push(
                      MaterialPageRoute(
                        builder: (_) => BlocProvider(
                          create: (_) =>
                              getIt<CreateTeamCubit>()..loadInitialOptions(),
                          child: const BuildTeamProblemView(),
                        ),
                      ),
                    );
                  },
                ),
                SizedBox(height: AppSizes.sm.h),
                _buildCreateOption(
                  icon: Icons.layers_outlined,
                  iconColor: AppColors.primaryColor,
                  iconBgColor: AppColors.purple500.withValues(alpha: 0.14),
                  title: 'Open a workspace',
                  subtitle: 'Manage project handoffs and settings',
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _selectTab(2);
                  },
                ),
                SizedBox(height: AppSizes.md.h),
              ],
            ),
          ),
        );
      },
    );
  }

  // ================= CREATE OPTION =================

  Widget _buildCreateOption({
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final semantic = context.appColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusXl),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: semantic.card,
          borderRadius: BorderRadius.circular(AppSizes.radiusXl),
          border: Border.all(color: semantic.border),
        ),
        child: Row(
          children: [
            Container(
              width: 44.w,
              height: 44.w,
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(AppSizes.radiusLg),
              ),
              child: Icon(icon, color: iconColor, size: AppSizes.iconMedium.sp),
            ),
            SizedBox(width: AppSizes.md.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyles.caption.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: semantic.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    subtitle,
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: semantic.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14.sp,
              color: semantic.unselected,
            ),
          ],
        ),
      ),
    );
  }

  // ================= NAVIGATION BAR =================

  Widget _buildLiquidGlassNavBar() {
    final semantic = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 14.h),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radiusRound),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryColor.withValues(alpha: 0.16),
                blurRadius: 26,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSizes.radiusRound),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                height: 68.h,
                padding: EdgeInsets.symmetric(horizontal: 10.w),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      semantic.surface.withValues(alpha: isDark ? 0.92 : 0.82),
                      semantic.surface.withValues(alpha: isDark ? 0.78 : 0.66),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                  border: Border.all(
                    color: semantic.border.withValues(alpha: 0.92),
                    width: 1.4,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildNavItem(
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_rounded,
                      label: 'Home',
                      index: 0,
                    ),
                    _buildNavItem(
                      icon: Icons.explore_outlined,
                      activeIcon: Icons.explore_rounded,
                      label: 'Explore',
                      index: 1,
                    ),
                    GestureDetector(
                      onTap: _showCreateSheet,
                      child: Container(
                        width: 48.w,
                        height: 48.w,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.purple500,
                              AppColors.primaryColor,
                            ],
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.whiteColor.withValues(alpha: 0.5),
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primaryColor.withValues(
                                alpha: 0.35,
                              ),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.add_rounded,
                          color: AppColors.whiteColor,
                          size: 28.sp,
                        ),
                      ),
                    ),
                    _buildNavItem(
                      icon: Icons.layers_outlined,
                      activeIcon: Icons.layers_rounded,
                      label: 'Workspace',
                      index: 2,
                    ),
                    _buildNavItem(
                      icon: Icons.person_outline_rounded,
                      activeIcon: Icons.person_rounded,
                      label: 'Profile',
                      index: 3,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ================= NAV ITEM =================

  Widget _buildNavItem({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int index,
  }) {
    final bool isSelected = _selectedIndex == index;
    final semantic = context.appColors;

    return GestureDetector(
      onTap: () => _selectTab(index),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: isSelected
              ? (Theme.of(context).brightness == Brightness.dark
                    ? semantic.selectedSurface
                    : semantic.selected.withValues(alpha: 0.14))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(AppSizes.radiusXl),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: isSelected ? 1.08 : 1.0,
              duration: const Duration(milliseconds: 200),
              child: Icon(
                isSelected ? activeIcon : icon,
                color: isSelected ? semantic.selected : semantic.textSecondary,
                size: 22.sp,
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              Localizations.localeOf(context).languageCode == 'ar'
                  ? switch (label) {
                      'Home' => 'الرئيسية',
                      'Explore' => 'استكشاف',
                      'Workspace' => 'مساحة العمل',
                      'Profile' => 'الملف',
                      _ => label,
                    }
                  : label,
              style: TextStyles.caption2.copyWith(
                fontFamily: AppFonts.Poppins,
                fontSize: 10.sp,
                color: isSelected ? semantic.selected : semantic.textSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= BUILD =================

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return BlocProvider.value(
      value: _homeCubit,
      child: Scaffold(
        backgroundColor: semantic.background,
        body: Stack(
          children: [
            Positioned.fill(
              child: IndexedStack(
                index: _selectedIndex,
                children: List.generate(4, (index) {
                  final screen = _screens[index];
                  if (screen == null) {
                    return const SizedBox.shrink();
                  }
                  return TickerMode(
                    enabled: _selectedIndex == index,
                    child: screen,
                  );
                }),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildLiquidGlassNavBar(),
            ),
          ],
        ),
      ),
    );
  }
}
