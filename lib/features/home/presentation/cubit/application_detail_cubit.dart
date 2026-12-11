import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/domain/usecases/resolve_application_workspace_usecase.dart';
import 'package:t2mna/features/home/domain/usecases/watch_application_detail_usecase.dart';

import 'application_detail_state.dart';

@injectable
class ApplicationDetailCubit extends Cubit<ApplicationDetailState> {
  ApplicationDetailCubit(
    this._watchApplicationDetailUseCase,
    this._resolveApplicationWorkspaceUseCase,
  ) : super(const ApplicationDetailInitial());

  final WatchApplicationDetailUseCase _watchApplicationDetailUseCase;
  final ResolveApplicationWorkspaceUseCase _resolveApplicationWorkspaceUseCase;

  StreamSubscription<HomeApplicationItem?>? _subscription;
  String? _applicationId;

  void watchApplication(
    String applicationId, {
    HomeApplicationItem? initialItem,
  }) {
    final cleanId = applicationId.trim();
    _applicationId = cleanId;

    if (cleanId.isEmpty) {
      emit(const ApplicationDetailNotFound());
      return;
    }

    if (initialItem != null) {
      emit(ApplicationDetailLoaded(application: initialItem));
    } else {
      emit(const ApplicationDetailLoading());
    }

    _subscription?.cancel();
    _subscription = _watchApplicationDetailUseCase(cleanId).listen(
      (item) {
        if (isClosed) return;
        if (item == null) {
          emit(const ApplicationDetailNotFound());
          return;
        }
        final current = state;
        if (current is ApplicationDetailLoaded) {
          emit(current.copyWith(application: item));
        } else {
          emit(ApplicationDetailLoaded(application: item));
        }
      },
      onError: (Object error) {
        if (isClosed) return;
        emit(ApplicationDetailError('Unable to load application: $error'));
      },
    );
  }

  void retry() {
    final id = _applicationId;
    if (id != null) {
      watchApplication(id);
    }
  }

  Future<ApplicationWorkspaceResolution?> openWorkspace() async {
    final current = state;
    if (current is! ApplicationDetailLoaded || isClosed) return null;
    if (current.application.status != HomeApplicationStatus.accepted) {
      return null;
    }

    emit(
      current.copyWith(
        isCheckingWorkspace: true,
        clearWorkspaceResolution: true,
        clearWorkspaceMessage: true,
      ),
    );

    final resolution = await _resolveApplicationWorkspaceUseCase(
      current.application.projectId,
    );
    if (isClosed) return resolution;

    final latest = state;
    if (latest is ApplicationDetailLoaded) {
      emit(
        latest.copyWith(
          isCheckingWorkspace: false,
          workspaceResolution: resolution,
          workspaceMessage: resolution.status == WorkspaceAccessStatus.granted
              ? null
              : resolution.message,
        ),
      );
    }
    return resolution;
  }

  void clearWorkspaceMessage() {
    final current = state;
    if (current is ApplicationDetailLoaded && !isClosed) {
      emit(
        current.copyWith(
          clearWorkspaceMessage: true,
          clearWorkspaceResolution: true,
        ),
      );
    }
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
