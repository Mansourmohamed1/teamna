
import 'package:flutter/material.dart';

class SettingsLogoutButton extends StatelessWidget {
  final VoidCallback onTap;

  const SettingsLogoutButton({
    super.key,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
      child: SizedBox(
        height: 52,
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: const Icon(
            Icons.logout_rounded,
            size: 18,
            color: Color(0xFFE5584F),
          ),
          label: const Text(
            'Log out',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: Color(0xFFE5584F),
            ),
          ),
          style: OutlinedButton.styleFrom(
            backgroundColor: const Color(0xFFFFF8F3),
            side: const BorderSide(
              color: Color(0xFFEBDDCF),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }
}
