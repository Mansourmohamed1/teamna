import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';

class WorkspaceTabs extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final List<String> labels;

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
  });

  @override
  State<WorkspaceTabs> createState() => _WorkspaceTabsState();
}

class _WorkspaceTabsState extends State<WorkspaceTabs> {
  late final ScrollController _controller;
  final List<GlobalKey> _tabKeys = [];
  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
    _syncKeys();
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealSelected());
  }

  @override
  void didUpdateWidget(covariant WorkspaceTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncKeys();
    if (oldWidget.selectedIndex != widget.selectedIndex ||
        oldWidget.labels.length != widget.labels.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealSelected());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _syncKeys() {
    while (_tabKeys.length < widget.labels.length) {
      _tabKeys.add(GlobalKey());
    }
    if (_tabKeys.length > widget.labels.length) {
      _tabKeys.removeRange(widget.labels.length, _tabKeys.length);
    }
  }

  void _revealSelected() {
    if (!mounted ||
        widget.selectedIndex < 0 ||
        widget.selectedIndex >= _tabKeys.length) {
      return;
    }
    final selectedContext = _tabKeys[widget.selectedIndex].currentContext;
    if (selectedContext != null) {
      Scrollable.ensureVisible(
        selectedContext,
        alignment: .5,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .72),
        border: Border(
          bottom: BorderSide(
            color: AppColors.primaryColor.withValues(alpha: .08),
          ),
        ),
      ),
      child: SingleChildScrollView(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 14, 8),
        child: Row(
          children: List.generate(widget.labels.length, (index) {
            final active = widget.selectedIndex == index;
            return Padding(
              key: _tabKeys[index],
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Semantics(
                selected: active,
                button: true,
                label: '${widget.labels[index]} tab',
                child: InkWell(
                  onTap: () => widget.onChanged(index),
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.primaryColor
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: active
                            ? AppColors.primaryColor
                            : AppColors.primaryColor.withValues(alpha: .08),
                      ),
                    ),
                    child: Text(
                      widget.labels[index],
                      style: TextStyles.caption2.copyWith(
                        color: active
                            ? Colors.white
                            : AppColors.lightPrimaryColor,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
