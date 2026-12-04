import 'package:flutter/material.dart';
import 'package:t2mna/core/shared/widgets/custom_button.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';

class HomeBanner extends StatelessWidget {
  final int matchingCount;
  final List<String> userStack;
  final VoidCallback? onSeeMatches;

  const HomeBanner({
    super.key,
    required this.matchingCount,
    required this.userStack,
    this.onSeeMatches,
  });

  @override
  Widget build(BuildContext context) {
    final stackLabel = userStack.isNotEmpty
        ? userStack.take(2).join(' + ')
        : 'your stack';

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 150,
        width: double.infinity,
        child: Stack(
          children: [
            Container(color: AppColors.primaryColor),
            Positioned(
              top: -35,
              right: -16,
              child: Container(
                width: 125,
                height: 125,
                decoration: BoxDecoration(
                  color: AppColors.purple500,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              bottom: -20,
              right: -4,
              child: Container(
                width: 65,
                height: 65,
                decoration: const BoxDecoration(
                  color: AppColors.orangeColor,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              left: 17,
              top: 16,
              right: 90,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ready to build?',
                    style: TextStyles.title2.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '$matchingCount projects match $stackLabel.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.caption2.copyWith(
                      color: Colors.white.withValues(alpha: .85),
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    text: 'See matches',
                    onPressed: onSeeMatches ?? () {},
                    backgroundColor: AppColors.orangeColor,
                    foregroundColor: Colors.white,
                    width: 112,
                    height: 40,
                    textStyle: TextStyles.caption2.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
