import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class NotificationPreferenceTile extends StatelessWidget {
  final IconData? icon;
  final Color? iconBackground;
  final Color? iconColor;
  final String title;
  final String? subtitle;
  final bool value;
  final bool alwaysOn;
  final ValueChanged<bool>? onChanged;

  const NotificationPreferenceTile({
    super.key,
    this.icon,
    this.iconBackground,
    this.iconColor,
    required this.title,
    this.subtitle,
    this.value = false,
    this.alwaysOn = false,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: alwaysOn || onChanged == null ? null : () => onChanged!(!value),
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: EdgeInsets.symmetric(
          horizontal: 14,
          vertical: icon == null ? 8 : 8,
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
              const SizedBox(width: 12),
            ],

            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        height: 1.4,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            if (alwaysOn)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: context.appColors.selectedSurface,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Always on',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              _NotificationSwitch(value: value),
          ],
        ),
      ),
    );
  }
}

class _NotificationSwitch extends StatelessWidget {
  final bool value;

  const _NotificationSwitch({required this.value});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 46,
      height: 28,
      padding: const EdgeInsets.all(3),
      alignment: value ? Alignment.centerRight : Alignment.centerLeft,
      decoration: BoxDecoration(
        color: value ? const Color(0xFFF58A2B) : const Color(0xFFD9D0E6),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.onPrimary,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).colorScheme.shadow
                  .withValues(alpha: 0.2),
              blurRadius: 3,
              offset: const Offset(0, 1),
            ),
          ],
        ),
      ),
    );
  }
}
