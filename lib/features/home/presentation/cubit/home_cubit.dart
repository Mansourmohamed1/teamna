import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/domain/usecases/get_home_data_usecase.dart';
import 'package:t2mna/features/home/domain/usecases/publish_draft_usecase.dart';

import 'home_state.dart';

@injectable
class HomeCubit extends Cubit<HomeState> {
  final GetHomeDataUseCase getHomeDataUseCase;
  final PublishDraftUseCase publishDraftUseCase;
  StreamSubscription<HomeSummaryEntity>? _subscription;

  HomeSummaryEntity? _lastSummary;
  HomeSummaryEntity? get lastSummary => _lastSummary;

  HomeCubit(this.getHomeDataUseCase, this.publishDraftUseCase)
    : super(HomeInitial());

  void loadHomeData() {
    if (isClosed) return;
    if (_lastSummary == null) {
      emit(HomeLoading());
    }

    _subscription?.cancel();
    _subscription = getHomeDataUseCase().listen(
      (summary) {
        _lastSummary = summary;
        if (!isClosed) {
          emit(HomeLoaded(summary));
        }
      },
      onError: (e, stack) {
        debugPrint('Error watching home data: $e\n$stack');
        if (!isClosed) {
          emit(HomeError(e.toString()));
        }
      },
    );
  }

  

  Future<void> publishDraft(String projectId) async {
    await publishDraftUseCase(projectId);
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
  
}
