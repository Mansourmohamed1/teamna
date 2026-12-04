import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/theme/app_colors.dart';

import '../cubit/connectivity_cubit.dart';

class OfflineCardActions extends StatelessWidget {
  const OfflineCardActions({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ConnectivityCubit, ConnectionStatus>(
      builder: (context, status) {
        if (status == ConnectionStatus.online) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const SizedBox(height: 12),
            const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.schedule, size: 14, color: AppColors.greyColor),
                SizedBox(width: 4),
                Text('Saved', style: TextStyle(fontSize: 12)),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: null,
                style: FilledButton.styleFrom(
                  disabledBackgroundColor:
                      AppColors.purple500.withValues(alpha: 0.5),
                  disabledForegroundColor: AppColors.whiteColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.wifi_off, size: 18),
                label: const Text('Apply · needs connection'),
              ),
            ),
          ],
        );
      },
    );
  }
}