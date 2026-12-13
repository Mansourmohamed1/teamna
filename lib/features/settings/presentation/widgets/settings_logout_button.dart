import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class SettingsLogoutButton extends StatelessWidget {
  final VoidCallback onTap;

  const SettingsLogoutButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
      child: SizedBox(
        height: 52,
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: Icon(
            Icons.logout_rounded,
            size: 18,
            color: context.appColors.error,
          ),
          label: Text(
            'Log out',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: context.appColors.error,
            ),
          ),
          style: OutlinedButton.styleFrom(
            backgroundColor: context.appColors.surface,
            side: BorderSide(color: context.appColors.border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }
}
