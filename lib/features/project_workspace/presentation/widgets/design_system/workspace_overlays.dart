import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_buttons.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

class WorkspaceBottomSheet extends StatelessWidget {
  const WorkspaceBottomSheet({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    this.footer,
    this.maxHeightFactor = 0.9,
    this.scrollable = true,
    this.canClose = true,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;
  final double maxHeightFactor;
  final bool scrollable;
  final bool canClose;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * maxHeightFactor;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          constraints: BoxConstraints(maxHeight: maxHeight),
          decoration: BoxDecoration(
            color: semantic.elevatedSurface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(WorkspaceTokens.sheetRadius),
            ),
            border: isDark
                ? Border(top: BorderSide(color: semantic.border))
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: 10.h),
              Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: semantic.border,
                  borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                ),
              ),
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(20.w, 12.h, 12.w, 12.h),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: WorkspaceTokens.headingStyle(
                              context: context,
                              fontSize: 17.5.sp,
                            ),
                          ),
                          if (subtitle != null &&
                              subtitle!.trim().isNotEmpty) ...[
                            SizedBox(height: 3.h),
                            Text(
                              subtitle!,
                              style: WorkspaceTokens.captionStyle(
                                context: context,
                                fontSize: 12.sp,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: colors.primaryContainer.withValues(
                          alpha: isDark ? 0.35 : 0.45,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: canClose
                            ? () => Navigator.pop(context)
                            : null,
                        icon: Icon(
                          Icons.close_rounded,
                          color: semantic.textSecondary,
                          size: 20.sp,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: semantic.divider),
              Flexible(
                child: scrollable
                    ? SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          20.w,
                          16.h,
                          20.w,
                          footer == null ? 22.h : 12.h,
                        ),
                        child: child,
                      )
                    : Padding(
                        padding: EdgeInsets.fromLTRB(
                          20.w,
                          16.h,
                          20.w,
                          footer == null ? 22.h : 12.h,
                        ),
                        child: child,
                      ),
              ),
              if (footer != null)
                Container(
                  padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 16.h),
                  decoration: BoxDecoration(
                    color: semantic.surface,
                    border: Border(top: BorderSide(color: semantic.border)),
                  ),
                  child: footer!,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class WorkspaceConfirmationDialog extends StatelessWidget {
  const WorkspaceConfirmationDialog({
    super.key,
    required this.title,
    required this.message,
    required this.confirmLabel,
    this.cancelLabel = 'Cancel',
    this.isDestructive = false,
    this.icon,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final bool isDestructive;
  final IconData? icon;

  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    String cancelLabel = 'Cancel',
    bool isDestructive = false,
    IconData? icon,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => WorkspaceConfirmationDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        isDestructive: isDestructive,
        icon: icon,
      ),
    );
    return result == true;
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDestructive ? semantic.error : colors.primary;
    final softBg = accent.withValues(alpha: isDark ? 0.20 : 0.12);
    return Dialog(
      backgroundColor: semantic.elevatedSurface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24.r),
        side: BorderSide(color: semantic.border.withValues(alpha: 0.85)),
      ),
      child: Padding(
        padding: EdgeInsets.all(22.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52.w,
              height: 52.w,
              decoration: BoxDecoration(
                color: softBg,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(color: accent.withValues(alpha: 0.22)),
              ),
              child: Icon(
                icon ??
                    (isDestructive
                        ? Icons.warning_amber_rounded
                        : Icons.help_outline_rounded),
                color: accent,
                size: 26.sp,
              ),
            ),
            SizedBox(height: 14.h),
            Text(
              title,
              textAlign: TextAlign.center,
              style: WorkspaceTokens.headingStyle(
                context: context,
                fontSize: 17.sp,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              message,
              textAlign: TextAlign.center,
              style: WorkspaceTokens.captionStyle(
                context: context,
                fontSize: 12.5.sp,
              ).copyWith(height: 1.5),
            ),
            SizedBox(height: 20.h),
            Row(
              children: [
                Expanded(
                  child: WorkspaceSecondaryButton(
                    label: cancelLabel,
                    compact: true,
                    onPressed: () => Navigator.pop(context, false),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: isDestructive
                      ? WorkspaceDangerButton(
                          label: confirmLabel,
                          compact: true,
                          solid: true,
                          onPressed: () => Navigator.pop(context, true),
                        )
                      : WorkspacePrimaryButton(
                          label: confirmLabel,
                          compact: true,
                          onPressed: () => Navigator.pop(context, true),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
