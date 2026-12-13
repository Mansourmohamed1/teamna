import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class LogoutConfirmationSheet {
  static void show(
    BuildContext context, {
    String userEmail = '',
    required Future<bool> Function() onConfirm,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        bool isLoading = false;

        return StatefulBuilder(
          builder: (sheetContext, setModalState) {
            return Container(
              height: 281,
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              decoration: BoxDecoration(
                color: sheetContext.appColors.elevatedSurface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: sheetContext.appColors.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),

                  const SizedBox(height: 26),

                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Theme.of(sheetContext).colorScheme.error
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.logout_rounded,
                          size: 20,
                          color: Theme.of(sheetContext).colorScheme.error,
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Log out of Teamna?',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Theme.of(sheetContext)
                                    .colorScheme
                                    .onSurface,
                              ),
                            ),

                            const SizedBox(height: 2),

                            Text(
                              userEmail,
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 12,
                                color: Theme.of(sheetContext)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  Text(
                    "Your drafts and team progress are saved. "
                    "You'll need to sign in again to continue.",
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 14,
                      height: 1.4,
                      color: Theme.of(sheetContext)
                          .colorScheme
                          .onSurfaceVariant,
                    ),
                  ),

                  const Spacer(),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: isLoading
                          ? null
                          : () async {
                              setModalState(() {
                                isLoading = true;
                              });

                              final success = await onConfirm();

                              if (!sheetContext.mounted) return;

                              if (!success) {
                                setModalState(() {
                                  isLoading = false;
                                });
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(sheetContext)
                            .colorScheme
                            .error,
                        foregroundColor: Theme.of(sheetContext)
                            .colorScheme
                            .onError,
                        disabledBackgroundColor: Theme.of(sheetContext)
                            .colorScheme
                            .error
                            .withValues(alpha: 0.6),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: isLoading
                          ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                color: Theme.of(sheetContext)
                                    .colorScheme
                                    .onError,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'Log out',
                              style: TextStyle(
                                fontFamily: 'Poppins',
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: TextButton(
                      onPressed: isLoading
                          ? null
                          : () {
                              Navigator.pop(sheetContext);
                            },
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(sheetContext)
                            .colorScheme
                            .onSurface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Stay logged in',
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
