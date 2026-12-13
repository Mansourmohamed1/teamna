import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_theme.dart';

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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 20, color: context.appColors.selected),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: context.appColors.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: context.appColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          connected ? _connectedBadge(context) : _connectButton(context),
        ],
      ),
    );
  }

  Widget _connectedBadge(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: context.appColors.success.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'Connected',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 12,
          color: context.appColors.success,
        ),
      ),
    );
  }

  Widget _connectButton(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: context.appColors.selectedSurface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Connect',
        style: TextStyle(
          fontFamily: 'Poppins',
          fontSize: 14,
          color: context.appColors.selected,
        ),
      ),
    );
  }
}
