import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class LanguageScreenHeader extends StatelessWidget {
  const LanguageScreenHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            InkWell(
              onTap: () => Navigator.pop(context),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: context.appColors.surface,
                  border: Border.all(color: context.appColors.border),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.arrow_back,
                  size: 20,
                  color: context.appColors.textPrimary,
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: Text(
                  'Language',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: context.appColors.textPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 40),
          ],
        ),
      ),
    );
  }
}
