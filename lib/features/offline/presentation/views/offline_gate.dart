import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/connectivity_cubit.dart';
import 'offline_screen.dart';

class OfflineGate extends StatefulWidget {
  const OfflineGate({super.key, required this.child});

  final Widget child;

  @override
  State<OfflineGate> createState() => _OfflineGateState();
}

class _OfflineGateState extends State<OfflineGate> {
  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ConnectivityCubit, ConnectionStatus>(
      listener: (context, status) {
        if (status == ConnectionStatus.online) {
          setState(() => _dismissed = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 100),
              backgroundColor: const Color(0xFF2E1A55),
              content: const Text('All changes synced'),
              action: SnackBarAction(
                label: 'Dismiss',
                textColor: Colors.orange,
                onPressed: () {},
              ),
            ),
          );
        }
      },
      builder: (context, status) {
        return Stack(
          children: [
            widget.child,
            if (status != ConnectionStatus.online && !_dismissed)
              Positioned.fill(
                child: OfflineScreen(
                  onViewSaved: () => setState(() => _dismissed = true),
                ),
              ),
          ],
        );
      },
    );
  }
}