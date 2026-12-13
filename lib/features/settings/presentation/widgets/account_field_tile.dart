import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class AccountFieldTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool verified;
  final String? actionText;

  const AccountFieldTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.verified = false,
    this.actionText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            color: context.appColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border.all(color: Theme.of(context).colorScheme.outline),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: context.appColors.icon),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    color: context.appColors.textPrimary,
                  ),
                ),
              ),
              if (verified)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: context.appColors.success.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Verified',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: context.appColors.success,
                    ),
                  ),
                ),
              if (actionText != null)
                Text(
                  actionText!,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: context.appColors.warning,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
