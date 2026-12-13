import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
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
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;
  final double maxHeightFactor;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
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
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: 10.h),
              Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: AppColors.blurcl.withValues(alpha: 0.45),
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
                              fontSize: 18.sp,
                            ),
                          ),
                          if (subtitle != null &&
                              subtitle!.trim().isNotEmpty) ...[
                            SizedBox(height: 2.h),
                            Text(
                              subtitle!,
                              style: WorkspaceTokens.captionStyle(
                                context: context,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(
                        Icons.close_rounded,
                        color: AppColors.greyColor,
                        size: 22.sp,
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
    final accent = isDestructive ? AppColors.redColor : AppColors.primaryColor;
    final softBg = isDestructive
        ? AppColors.lighRedColor
        : AppColors.lightPurpleColor;
    return Dialog(
      backgroundColor: semantic.elevatedSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24.r)),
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
