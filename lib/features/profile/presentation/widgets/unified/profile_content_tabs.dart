import 'package:flutter/material.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';

/// Compact Teamna-styled pill tab switcher for Profile content sections.
class ProfileContentTabs extends StatefulWidget {
  const ProfileContentTabs({
    super.key,
    required this.projects,
    required this.skills,
  });

  final Widget projects;
  final Widget skills;

  @override
  State<ProfileContentTabs> createState() => _ProfileContentTabsState();
}

class _ProfileContentTabsState extends State<ProfileContentTabs> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final tabs = [
      (0, ar ? 'المشاريع' : 'Projects', Icons.folder_outlined),
      (1, ar ? 'المهارات' : 'Skills', Icons.code_rounded),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: semantic.surface.withValues(alpha: 0.90),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: semantic.border),
          ),
          child: Row(
            children: [
              for (final tab in tabs)
                Expanded(
                  child: Semantics(
                    selected: _selected == tab.$1,
                    button: true,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setState(() => _selected = tab.$1),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _selected == tab.$1
                                ? colors.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                tab.$3,
                                size: 16,
                                color: _selected == tab.$1
                                    ? colors.onPrimary
                                    : semantic.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                tab.$2,
                                style: TextStyles.caption2.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: _selected == tab.$1
                                      ? colors.onPrimary
                                      : semantic.textPrimary,
                                  fontWeight: _selected == tab.$1
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Offstage(
          offstage: _selected != 0,
          child: TickerMode(enabled: _selected == 0, child: widget.projects),
        ),
        Offstage(
          offstage: _selected != 1,
          child: TickerMode(enabled: _selected == 1, child: widget.skills),
        ),
      ],
    );
  }
}
