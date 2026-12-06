import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/theme/app_colors.dart';

import '../cubit/connectivity_cubit.dart';

class ConnectionBanner extends StatefulWidget {
  const ConnectionBanner({super.key});

  @override
  State<ConnectionBanner> createState() => _ConnectionBannerState();
}

class _ConnectionBannerState extends State<ConnectionBanner> {
  bool _showBackOnline = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ConnectivityCubit, ConnectionStatus>(
      listener: (context, status) {
        _timer?.cancel();
        setState(() => _showBackOnline = status == ConnectionStatus.online);
        if (_showBackOnline) {
          _timer = Timer(const Duration(seconds: 4), () {
            setState(() => _showBackOnline = false);
          });
        }
      },
      builder: (context, status) {
        final online = status == ConnectionStatus.online;
        if (online && !_showBackOnline) return const SizedBox.shrink();

        final loading = status == ConnectionStatus.reconnecting;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: online
                ? AppColors.lightGreenColor
                : AppColors.lighRedColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                online ? Icons.wifi : Icons.wifi_off,
                color: online ? AppColors.greenColor : AppColors.redColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  online
                      ? 'Back online\nUpdated just now · 2 changes synced'
                      : loading
                          ? 'Reconnecting...'
                          : "You're offline\n"
                              'Showing projects saved at 9:12 AM',
                ),
              ),
              if (!online && !loading)
                TextButton(
                  onPressed: () => context.read<ConnectivityCubit>().retry(),
                  child: const Text('Retry'),
                ),
            ],
          ),
        );
      },
    );
  }
}