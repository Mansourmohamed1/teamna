import 'package:flutter/material.dart';

import 'account_colors.dart';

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
          style: const TextStyle(
            fontFamily: 'Poppins',
            fontSize: 13,
            color: AccountColors.secondary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AccountColors.white,
            border: Border.all(color: AccountColors.border),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AccountColors.secondary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 15,
                    color: AccountColors.primary,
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
                    color: AccountColors.green,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Verified',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: AccountColors.greenText,
                    ),
                  ),
                ),
              if (actionText != null)
                Text(
                  actionText!,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AccountColors.orange,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
