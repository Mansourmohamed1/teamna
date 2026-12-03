import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';

class HomeHeader extends StatelessWidget {
  final String userName;
  final String initials;
  final VoidCallback? onNotificationTap;

  const HomeHeader({
    super.key,
    required this.userName,
    required this.initials,
    this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 42,
        height: 42,
        decoration: const BoxDecoration(
          color: Color(0xFFFFE5CD),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Text(
          initials,
          style: TextStyles.caption2.copyWith(
            color: AppColors.orangeColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      const SizedBox(width: 11),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Good morning,',
            style: TextStyles.caption2.copyWith(color: AppColors.blurcl),
          ),
          Text(
            userName,
            style: TextStyles.body.copyWith(
              color: AppColors.primaryColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      const Spacer(),
      Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: IconButton(
          onPressed: onNotificationTap ?? () {},
          icon: const Icon(
            Icons.notifications_none,
            color: AppColors.primaryColor,
            size: 21,
          ),
        ),
      ),
    ],
  );
}
