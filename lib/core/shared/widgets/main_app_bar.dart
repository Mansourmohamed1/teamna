import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class MainAppBar extends StatelessWidget implements PreferredSizeWidget {
  static const double defaultHeight = 60;
  final String title;

  final Widget? leading;
  final VoidCallback? onLeadingPressed;
  final bool showLeading;

  final Widget? action;
  final VoidCallback? onActionPressed;
  final bool showAction;

  final double height;
  final bool centerTitle;

  const MainAppBar({
    required this.title,
    this.leading,
    this.onLeadingPressed,
    this.showLeading = true,
    this.action,
    this.onActionPressed,
    this.showAction = true,
    this.height = defaultHeight,
    this.centerTitle = true,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      toolbarHeight: height,
      centerTitle: centerTitle,
      automaticallyImplyLeading: false,
      leadingWidth: showLeading ? 56 : 0,

      leading: showLeading
          ? Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _roundButton(
                context: context,
                child: leading ?? const Icon(Icons.arrow_back),
                onTap: onLeadingPressed ?? () => Navigator.maybePop(context),
              ),
            )
          : null,

      title: Text(
        title,
        style: TextStyles.title1.copyWith(color: semantic.textPrimary),
      ),

      actions: showAction
          ? [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _roundButton(
                  context: context,
                  child: action ?? const Icon(Icons.star_border),
                  onTap: onActionPressed,
                ),
              ),
            ]
          : null,
    );
  }

  Widget _roundButton({
    required BuildContext context,
    required Widget child,
    VoidCallback? onTap,
  }) {
    final semantic = context.appColors;
    return Material(
      color: semantic.surface,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 42,
          height: 42,
          child: Center(
            child: IconTheme(
              data: IconThemeData(color: AppColors.primaryColor, size: 20),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(height);
}

/// Keeps page content below a [MainAppBar] while its background extends
/// uninterrupted behind the transparent app bar.
///
/// Use this as the body child of a Scaffold with
/// `extendBodyBehindAppBar: true`; it avoids each page inventing slightly
/// different status-bar and toolbar padding.
class MainAppBarContent extends StatelessWidget {
  const MainAppBarContent({
    super.key,
    required this.child,
    this.toolbarHeight = MainAppBar.defaultHeight,
    this.bottom = true,
  });

  final Widget child;
  final double toolbarHeight;
  final bool bottom;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: bottom,
      child: Padding(
        padding: EdgeInsets.only(
          top: MediaQuery.paddingOf(context).top + toolbarHeight - 50,
        ),
        child: child,
      ),
    );
  }
}
