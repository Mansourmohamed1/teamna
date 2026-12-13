import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';

class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      effect: AppTheme.shimmerEffect(context),
      containersColor: context.appColors.card,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppDesign.padding,
          12.h,
          AppDesign.padding,
          104.h,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(radius: 24.r),
                SizedBox(width: 12.w),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Good morning · Welcome back'),
                      SizedBox(height: 4),
                      Text('Developer Name'),
                    ],
                  ),
                ),
                CircleAvatar(radius: 22.r),
              ],
            ),
            SizedBox(height: 10.h),
            const Text('Your next opportunity is waiting.'),
            SizedBox(height: 22.h),
            const Text('Featured Opportunities'),
            SizedBox(height: 12.h),
            HomeGlassSurface(
              padding: EdgeInsets.all(18.w),
              radius: 26.r,
              child: SizedBox(
                height: 186.h,
                width: double.infinity,
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('EdTech'),
                    Spacer(),
                    Text('Featured Project Title'),
                    SizedBox(height: 6),
                    Text(
                      'Short description of the featured project opportunity.',
                    ),
                    SizedBox(height: 12),
                    Text('Flutter · View Project'),
                  ],
                ),
              ),
            ),
            SizedBox(height: 24.h),
            const Text('My Applications'),
            SizedBox(height: 12.h),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Total 0'),
                Text('Pending 0'),
                Text('Accepted 0'),
                Text('Rejected 0'),
              ],
            ),
            SizedBox(height: 12.h),
            HomeGlassSurface(
              padding: EdgeInsets.all(16.w),
              radius: 22.r,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Application Project Title'),
                  SizedBox(height: 6),
                  Text('Flutter Developer · Pending'),
                  SizedBox(height: 10),
                  Text('Your application is waiting for review.'),
                ],
              ),
            ),
            SizedBox(height: 24.h),
            const Text('Continue Your Journey'),
            SizedBox(height: 12.h),
            HomeGlassSurface(
              padding: EdgeInsets.all(16.w),
              radius: 24.r,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Active Project Name'),
                  SizedBox(height: 6),
                  Text('Role · 3 members'),
                  SizedBox(height: 12),
                  Text('Open Workspace'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
