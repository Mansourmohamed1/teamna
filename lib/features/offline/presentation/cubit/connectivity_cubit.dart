import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum ConnectionStatus { online, offline, reconnecting }

class ConnectivityCubit extends Cubit<ConnectionStatus> {
  ConnectivityCubit() : super(ConnectionStatus.online) {
    _subscription = _connectivity.onConnectivityChanged.listen(_update);
    _connectivity.checkConnectivity().then(_update);
  }

  final Connectivity _connectivity = Connectivity();
  late final StreamSubscription<List<ConnectivityResult>> _subscription;

  void _update(List<ConnectivityResult> results) {
    if (isClosed) return;
    emit(results.contains(ConnectivityResult.none)
        ? ConnectionStatus.offline
        : ConnectionStatus.online);
  }

  Future<void> retry() async {
    emit(ConnectionStatus.reconnecting);
    await Future.delayed(const Duration(seconds: 2));
    _update(await _connectivity.checkConnectivity());
  }

  @override
  Future<void> close() {
    _subscription.cancel();
    return super.close();
  }
}