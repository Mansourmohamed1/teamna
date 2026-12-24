import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_theme.dart';

/// Sliver delegate that pins [WorkspaceTabs] cleanly beneath the collapsing
/// workspace hero header.
class WorkspaceTabsSliverDelegate extends SliverPersistentHeaderDelegate {
  const WorkspaceTabsSliverDelegate({required this.child, this.height = 50});

  final Widget child;
  final double height;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox(height: height, child: child);
  }

  @override
  bool shouldRebuild(covariant WorkspaceTabsSliverDelegate oldDelegate) {
    return oldDelegate.child != child || oldDelegate.height != height;
  }
}

/// Compact, purple-accented horizontally scrollable tab bar aligned for both
/// RTL and LTR layouts with a crisp animated selected-tab indicator.
class WorkspaceTabs extends StatefulWidget {
  const WorkspaceTabs({
    super.key,
    required this.selectedIndex,
    required this.onChanged,
    this.labels = const [
      'Overview',
      'Applications',
      'Team',
      'Tasks',
      'Handoffs',
    ],
    this.icons,
    this.badgeCounts = const {},
  });

  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final List<String> labels;
  final List<IconData>? icons;
  final Map<int, int> badgeCounts;

  @override
  State<WorkspaceTabs> createState() => _WorkspaceTabsState();
}

class _WorkspaceTabsState extends State<WorkspaceTabs> {
  final List<GlobalKey> _keys = [];

  void _syncKeys() {
    while (_keys.length < widget.labels.length) {
      _keys.add(GlobalKey());
    }
    if (_keys.length > widget.labels.length) {
      _keys.removeRange(widget.labels.length, _keys.length);
    }
  }

  void _revealSelection() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          widget.selectedIndex < 0 ||
          widget.selectedIndex >= _keys.length) {
        return;
      }
      final tab = _keys[widget.selectedIndex].currentContext;
      if (tab != null) {
        Scrollable.ensureVisible(
          tab,
          alignment: 0.5,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _syncKeys();
    _revealSelection();
  }

  @override
  void didUpdateWidget(covariant WorkspaceTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncKeys();
    if (oldWidget.selectedIndex != widget.selectedIndex ||
        oldWidget.labels.length != widget.labels.length) {
      _revealSelection();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final semantic = context.appColors;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    const arabicLabels = {
      'Overview': 'نظرة عامة',
      'Applications': 'الطلبات',
      'Team': 'الفريق',
      'Tasks': 'المهام',
      'My Tasks': 'مهامي',
      'Handoffs': 'التسليمات',
    };

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark ? semantic.background : semantic.elevatedSurface,
        border: Border(
          bottom: BorderSide(color: semantic.divider.withValues(alpha: 0.85)),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(14, 4, 14, 0),
        child: Row(
          children: [
            for (var index = 0; index < widget.labels.length; index++)
              Padding(
                key: _keys[index],
                padding: const EdgeInsetsDirectional.only(end: 4),
                child: _WorkspaceTab(
                  label: ar
                      ? arabicLabels[widget.labels[index]] ??
                            widget.labels[index]
                      : widget.labels[index],
                  icon: widget.icons != null && index < widget.icons!.length
                      ? widget.icons![index]
                      : null,
                  count: widget.badgeCounts[index] ?? 0,
                  selected: widget.selectedIndex == index,
                  onTap: () => widget.onChanged(index),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WorkspaceTab extends StatelessWidget {
  const _WorkspaceTab({
    required this.label,
    required this.icon,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData? icon;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final foreground = selected ? colors.primary : semantic.textSecondary;

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          child: SizedBox(
            height: 46,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox(height: 2),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? semantic.selectedSurface.withValues(alpha: 0.90)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: 16.5, color: foreground),
                        const SizedBox(width: 6),
                      ],
                      Text(
                        label,
                        maxLines: 1,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: foreground,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          fontSize: 12.5,
                        ),
                      ),
                      if (count > 0) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: colors.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$count',
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: colors.onPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10,
                                ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  height: 3,
                  width: selected ? 34 : 0,
                  decoration: BoxDecoration(
                    color: selected ? colors.primary : Colors.transparent,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(3),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
