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
  HomeSummaryEntity? lastSummary;
  HomeApplicationFilter _selectedFilter = HomeApplicationFilter.all;
  int _activityLimit = 5;
  Completer<void>? _refreshCompleter;

  HomeCubit(this.getHomeDataUseCase, this.publishDraftUseCase)
    : super(const HomeInitial());

  void loadHomeData({bool showLoadingIfEmpty = true}) {
    if (isClosed) return;
    if (showLoadingIfEmpty && lastSummary == null) {
      emit(const HomeLoading());
    } else if (state is HomeLoaded) {
      emit((state as HomeLoaded).copyWith(isRefreshing: true));
    }

    _subscription?.cancel();
    _subscription = getHomeDataUseCase().listen(
      (summary) {
        lastSummary = summary;
        if (!isClosed) {
          emit(
            HomeLoaded(
              summary,
              isRefreshing: false,
              applicationFilter: _selectedFilter,
              activityLimit: _activityLimit,
            ),
          );
        }
        _completeRefresh();
      },
      onError: (Object error, StackTrace stack) {
        debugPrint('Error watching home data: $error\n$stack');
        if (!isClosed) {
          emit(
            HomeError(
              'Unable to load your home command center. Please try again.',
              previousSummary: lastSummary,
            ),
          );
        }
        _completeRefresh();
      },
    );
  }

  Future<void> refresh() async {
    if (isClosed) return;
    if (_subscription != null && state is HomeLoaded) {
      // Healthy real-time streams are already active; avoid tearing down
      // all Firestore listeners on pull-to-refresh.
      final current = state as HomeLoaded;
      if (!current.isRefreshing) {
        emit(current.copyWith(isRefreshing: true));
        await Future<void>.delayed(const Duration(milliseconds: 350));
        if (!isClosed && state is HomeLoaded) {
          emit((state as HomeLoaded).copyWith(isRefreshing: false));
        }
      }
      return;
    }

    _refreshCompleter?.complete();
    _refreshCompleter = Completer<void>();
    loadHomeData(showLoadingIfEmpty: false);

    await _refreshCompleter?.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () {
        if (!isClosed && state is HomeLoaded) {
          final current = state as HomeLoaded;
          if (current.isRefreshing) {
            emit(current.copyWith(isRefreshing: false));
          }
        }
      },
    );
  }

  void selectApplicationFilter(HomeApplicationFilter filter) {
    _selectedFilter = filter;
    final current = state;
    if (current is HomeLoaded && !isClosed) {
      emit(current.copyWith(applicationFilter: filter));
    }
  }

  void showMoreActivities() {
    _activityLimit += 10;
    final current = state;
    if (current is HomeLoaded && !isClosed) {
      emit(current.copyWith(activityLimit: _activityLimit));
    }
  }

  Future<void> publishDraft(String projectId) async {
    await publishDraftUseCase(projectId);
  }

  void _completeRefresh() {
    if (_refreshCompleter != null && !_refreshCompleter!.isCompleted) {
      _refreshCompleter!.complete();
    }
  }

  @override
  Future<void> close() {
    _completeRefresh();
    _subscription?.cancel();
    return super.close();
  }
}
