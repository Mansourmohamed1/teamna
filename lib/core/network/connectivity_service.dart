import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:t2mna/core/network/network_error_classifier.dart';
import 'package:t2mna/core/network/retry_helper.dart';

enum ConnectivityStatus { online, offline, unstable }

typedef ReachabilityProbe = Future<bool> Function();

class ConnectivityService with WidgetsBindingObserver {
  ConnectivityService({ReachabilityProbe? probe})
    : _probe = probe ?? _defaultProbe;

  final ReachabilityProbe _probe;
  final ValueNotifier<ConnectivityStatus> statusNotifier =
      ValueNotifier<ConnectivityStatus>(ConnectivityStatus.online);

  final StreamController<ConnectivityStatus> _controller =
      StreamController<ConnectivityStatus>.broadcast();

  bool _started = false;
  bool _disposed = false;
  int _consecutiveFailures = 0;
  Future<ConnectivityStatus>? _pendingCheck;
  int _requestGeneration = 0;

  ConnectivityStatus get currentStatus => statusNotifier.value;
  Stream<ConnectivityStatus> get onStatusChanged => _controller.stream;

  void start() {
    if (_started || _disposed) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    unawaited(checkNow());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(checkNow());
    }
  }

  Future<ConnectivityStatus> checkNow() {
    if (_disposed) return Future.value(currentStatus);
    return _pendingCheck ??= _check().whenComplete(() => _pendingCheck = null);
  }

  Future<ConnectivityStatus> _check() async {
    if (_disposed) return currentStatus;
    final generation = _requestGeneration;
    bool reachable;
    try {
      reachable = await _probe().timeout(const Duration(seconds: 5));
    } catch (_) {
      reachable = false;
    }
    // A request completed while the probe was in flight. Its result is newer.
    if (_disposed || generation != _requestGeneration) return currentStatus;
    if (reachable) {
      _consecutiveFailures = 0;
      _emit(ConnectivityStatus.online);
    } else {
      _emit(ConnectivityStatus.offline);
    }
    return currentStatus;
  }

  /// Use for repeatable reads only. Writes must retain their own operation ID.
  Future<T> runRead<T>(Future<T> Function() read, {int maxAttempts = 3}) {
    return RetryHelper.run(() async {
      try {
        final result = await read();
        reportRequestSuccess();
        return result;
      } catch (error) {
        reportRequestFailure(
          isNetworkError: NetworkErrorClassifier.classify(error).isRetryable,
        );
        rethrow;
      }
    }, maxAttempts: maxAttempts);
  }

  void reportRequestSuccess() {
    if (_disposed) return;
    _requestGeneration++;
    _consecutiveFailures = 0;
    if (currentStatus != ConnectivityStatus.online) {
      _emit(ConnectivityStatus.online);
    }
  }

  void reportRequestFailure({bool isNetworkError = true}) {
    if (_disposed || !isNetworkError) return;
    _requestGeneration++;
    _consecutiveFailures++;
    if (_consecutiveFailures >= 2 &&
        currentStatus == ConnectivityStatus.online) {
      _emit(ConnectivityStatus.unstable);
    }
  }

  void _emit(ConnectivityStatus next) {
    if (_disposed || statusNotifier.value == next) return;
    statusNotifier.value = next;
    if (!_controller.isClosed) {
      _controller.add(next);
    }
  }

  static Future<bool> _defaultProbe() async {
    try {
      final result = await InternetAddress.lookup('firebase.google.com')
          .timeout(const Duration(seconds: 3));
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (_started) {
      WidgetsBinding.instance.removeObserver(this);
    }
    statusNotifier.dispose();
    _controller.close();
  }
}
