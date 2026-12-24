import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/core/network/connectivity_service.dart';
import 'package:t2mna/core/theme/app_theme.dart';

class GlobalConnectionBanner extends StatefulWidget {
  const GlobalConnectionBanner({
    super.key,
    required this.connectivityService,
    required this.child,
  });

  final ConnectivityService connectivityService;
  final Widget child;

  @override
  State<GlobalConnectionBanner> createState() => _GlobalConnectionBannerState();
}

class _GlobalConnectionBannerState extends State<GlobalConnectionBanner> {
  ConnectivityStatus _lastStatus = ConnectivityStatus.online;
  bool _showReconnected = false;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _lastStatus = widget.connectivityService.currentStatus;
    widget.connectivityService.statusNotifier.addListener(_onStatusChanged);
  }

  void _onStatusChanged() {
    final next = widget.connectivityService.currentStatus;
    if (!mounted) return;
    if (_lastStatus != ConnectivityStatus.online &&
        next == ConnectivityStatus.online) {
      _hideTimer?.cancel();
      setState(() {
        _lastStatus = next;
        _showReconnected = true;
      });
      _hideTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() => _showReconnected = false);
        }
      });
    } else {
      _hideTimer?.cancel();
      setState(() {
        _lastStatus = next;
        _showReconnected = false;
      });
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    widget.connectivityService.statusNotifier.removeListener(_onStatusChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final showBanner =
        _lastStatus != ConnectivityStatus.online || _showReconnected;
    final colors = context.appColors;

    final Color bg;
    final Color fg;
    final IconData icon;
    final String message;

    if (_showReconnected) {
      bg = colors.success;
      fg = Colors.white;
      icon = Icons.wifi_rounded;
      message = 'network.reconnected_banner'.tr();
    } else if (_lastStatus == ConnectivityStatus.unstable) {
      bg = colors.warning;
      fg = Colors.black87;
      icon = Icons.signal_wifi_statusbar_connected_no_internet_4_rounded;
      message = 'network.unstable_banner'.tr();
    } else {
      bg = colors.error;
      fg = Colors.white;
      icon = Icons.wifi_off_rounded;
      message = 'network.offline_banner'.tr();
    }

    return Column(
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          child: showBanner
              ? Material(
                  color: bg,
                  child: SafeArea(
                    bottom: false,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Icon(icon, size: 18, color: fg),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              message,
                              style: TextStyle(
                                color: fg,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        Expanded(child: widget.child),
      ],
    );
  }
}
