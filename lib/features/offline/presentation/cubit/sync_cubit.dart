import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SyncState {
  const SyncState({this.lastSynced, this.pending = 0});

  final DateTime? lastSynced;
  final int pending;
}

class SyncCubit extends Cubit<SyncState> {
  SyncCubit() : super(const SyncState()) {
    _sub = FirebaseFirestore.instance
        .collection('projects')
        .where('status', isEqualTo: 'published')
        .snapshots(includeMetadataChanges: true)
        .listen((snap) {
      if (isClosed) return;
      final fromServer = !snap.metadata.isFromCache;
      final pending =
          snap.docs.where((d) => d.metadata.hasPendingWrites).length;
      emit(SyncState(
        lastSynced: fromServer ? DateTime.now() : state.lastSynced,
        pending: pending,
      ));
    });
  }

  late final StreamSubscription<QuerySnapshot<Map<String, dynamic>>> _sub;

  @override
  Future<void> close() {
    _sub.cancel();
    return super.close();
  }
}