import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum ConnectionStatus { online, offline, reconnecting }

class ConnectivityCubit extends Cubit<ConnectionStatus> {
  ConnectivityCubit() : super(ConnectionStatus.online) {
    _subscription = _connectivity.onConnectivityChanged.listen(_update);
    _connectivity.checkConnectivity().then(_update);
  }

  static const maxAttempts = 3;

  final Connectivity _connectivity = Connectivity();
  late final StreamSubscription<List<ConnectivityResult>> _subscription;
  final ValueNotifier<int> attempt = ValueNotifier(0);
  int _session = 0;

  void _update(List<ConnectivityResult> results) {
    if (isClosed) return;
    if (!results.contains(ConnectivityResult.none)) {
      _session++;
      if (state != ConnectionStatus.online) emit(ConnectionStatus.online);
    } else if (state != ConnectionStatus.reconnecting) {
      emit(ConnectionStatus.offline);
    }
  }

  Future<void> retry() async {
    final session = ++_session;
    attempt.value = 1;
    emit(ConnectionStatus.reconnecting);
    for (var i = 1; i <= maxAttempts; i++) {
      attempt.value = i;
      await Future.delayed(const Duration(seconds: 2));
      if (isClosed || session != _session) return;
      final results = await _connectivity.checkConnectivity();
      if (isClosed || session != _session) return;
      if (!results.contains(ConnectivityResult.none)) {
        emit(ConnectionStatus.online);
        return;
      }
    }
    emit(ConnectionStatus.offline);
  }

  void cancel() {
    _session++;
    emit(ConnectionStatus.offline);
  }

  @override
  Future<void> close() {
    _subscription.cancel();
    attempt.dispose();
    return super.close();
  }
}