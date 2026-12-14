import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class ActiveSessionTile extends StatelessWidget {
  final IconData icon;
  final String device;
  final String location;
  final bool isCurrent;
  final VoidCallback? onSignOut;
  const ActiveSessionTile({
    super.key,
    required this.icon,
    required this.device,
    required this.location,
    this.isCurrent = false,
    this.onSignOut,
  });
  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: context.appColors.selectedSurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: context.appColors.selected, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  device,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: context.appColors.textPrimary,
                  ),
                ),
                Text(
                  location,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: context.appColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (isCurrent)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFD9F2EA),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'Current',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: Color(0xFF1B7A65),
                ),
              ),
            )
          else
            TextButton(
              onPressed: onSignOut,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(49, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Sign out',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFFA8530A),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
