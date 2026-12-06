
import 'package:flutter/material.dart';
import 'account_colors.dart';

class ConnectedAccountTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final bool connected;
  final Color iconBackground;

  const ConnectedAccountTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.connected,
    required this.iconBackground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 10,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: AccountColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AccountColors.primary,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: AccountColors.secondary,
                  ),
                ),
              ],
            ),
          ),
          connected
              ? _connectedBadge()
              : _connectButton(),
        ],
      ),
    );
  }

  Widget _connectedBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: AccountColors.green,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        'Connected',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          color: AccountColors.greenText,
        ),
      ),
    );
  }

  Widget _connectButton() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AccountColors.lightPurple,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        'Connect',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 14,
          color: AccountColors.purple,
        ),
      ),
    );
  }
}
