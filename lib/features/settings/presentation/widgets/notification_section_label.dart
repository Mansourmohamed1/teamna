import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class NotificationSectionLabel extends StatelessWidget {
  final String title;

  const NotificationSectionLabel({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Text(
        title,
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: context.appColors.textSecondary,
        ),
      ),
    );
  }
}
