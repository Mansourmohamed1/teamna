import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/connectivity_cubit.dart';

class OfflineScreen extends StatelessWidget {
  const OfflineScreen({super.key});

  static const _purple = Color(0xFF5B3AA8);
  static const _dark = Color(0xFF2E1A55);
  static const _background = Color(0xFFFAF0E6);

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ConnectivityCubit, ConnectionStatus>(
      builder: (context, status) {
        final online = status == ConnectionStatus.online;
        final loading = status == ConnectionStatus.reconnecting;

        final title = online
            ? "You're back online"
            : loading
                ? 'Trying to reconnect'
                : "You're offline";

        return Scaffold(
          backgroundColor: _background,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Spacer(),
                  Icon(online ? Icons.wifi : Icons.wifi_off,
                      size: 120, color: _purple),
                  const SizedBox(height: 24),
                  Text(title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: _dark)),
                  const SizedBox(height: 8),
                  const Text(
                    "Your work is safe on this device and will sync "
                    "as soon as you're back online.",
                    textAlign: TextAlign.center,
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: _purple),
                      onPressed: loading
                          ? null
                          : () => context.read<ConnectivityCubit>().retry(),
                      child: Text(loading ? 'Reconnecting...' : 'Try again'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}