import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/theme/app_colors.dart';

import '../cubit/connectivity_cubit.dart';
import '../cubit/sync_cubit.dart';
class OfflineScreen extends StatelessWidget {
  const OfflineScreen({super.key, this.onViewSaved});

  final VoidCallback? onViewSaved;

  static const _dark = Color(0xFF2E1A55);

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ConnectivityCubit, ConnectionStatus>(
      builder: (context, status) {
        final cubit = context.read<ConnectivityCubit>();
        final online = status == ConnectionStatus.online;
        final loading = status == ConnectionStatus.reconnecting;
        final sync = context.watch<SyncCubit>().state;
        final time = sync.lastSynced == null
    ? 'Never synced'
    : TimeOfDay.fromDateTime(sync.lastSynced!).format(context);

        return Scaffold(
          backgroundColor: AppColors.backgroundColor,
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              Chip(
                                side: BorderSide.none,
                                backgroundColor: online
                                    ? AppColors.lightGreenColor
                                    : loading
                                        ? AppColors.yellowColor
                                        : AppColors.lighRedColor,
                                label: Text(online
                                    ? 'Connected'
                                    : loading
                                        ? 'Reconnecting...'
                                        : 'No connection · Last synced $time'),
                              ),
                              const SizedBox(height: 24),
                              if (!online && !loading)
                                Image.asset(
                                  'assets/images/offline_cloud.png',
                                  width: 240,
                                )
                              else
                                const CircleAvatar(
                                  radius: 80,
                                  backgroundColor: AppColors.lightPurpleColor,
                                  child: Icon(
                                    Icons.wifi,
                                    size: 80,
                                    color: AppColors.primaryColor,
                                  ),
                                ),
                              const SizedBox(height: 24),
                              Text(
                                online
                                    ? "You're back online"
                                    : loading
                                        ? 'Trying to reconnect'
                                        : "You're offline",
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: _dark,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                loading
                                    ? "Hang tight. We're checking your "
                                        'connection and will sync your '
                                        'changes automatically.'
                                    : 'Your work is safe on this device and '
                                        "will sync as soon as you're back "
                                        'online.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: AppColors.lightPrimaryColor,
                                ),
                              ),
                              const SizedBox(height: 24),
                              if (loading) ...[
                                ValueListenableBuilder<int>(
                                  valueListenable: cubit.attempt,
                                  builder: (context, attempt, _) => Column(
                                    children: [
                                      LinearProgressIndicator(
                                        value: attempt /
                                            ConnectivityCubit.maxAttempts,
                                        color: AppColors.orangeColor,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Attempt $attempt of '
                                        '${ConnectivityCubit.maxAttempts}'
                                        ' · ${sync.pending} changes waiting to sync',
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const _InfoCard(
                                  title: 'Saved on this device',
                                  icon: Icons.check,
                                  color: AppColors.greenColor,
                                  items: [
                                    'Task "Booking screen" updated',
                                    'Profile bio edited',
                                  ],
                                ),
                              ],
                              if (!online && !loading)
                                const Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: _InfoCard(
                                        title: 'Works offline',
                                        icon: Icons.check,
                                        color: AppColors.greenColor,
                                        items: [
                                          'Your profile',
                                          'Saved projects',
                                          'Task board (read-only)',
                                        ],
                                      ),
                                    ),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: _InfoCard(
                                        title: 'Needs internet',
                                        icon: Icons.close,
                                        color: AppColors.redColor,
                                        items: [
                                          'Applying to projects',
                                          'Uploading documents',
                                          'Live notifications',
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: loading ? null : () => cubit.retry(),
                          icon: const Icon(Icons.refresh),
                          label: Text(
                            loading ? 'Reconnecting...' : 'Try again',
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: loading ? cubit.cancel : onViewSaved,
                        child: Text(
                          loading ? 'Cancel' : 'View saved content',
                          style: const TextStyle(color: AppColors.orangeColor),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.items,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.whiteColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Icon(icon, size: 16, color: color),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(item, style: const TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}