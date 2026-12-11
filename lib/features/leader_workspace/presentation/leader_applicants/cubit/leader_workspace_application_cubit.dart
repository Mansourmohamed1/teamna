
import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:t2mna/features/leader_workspace/data/models/applicant_model.dart';
import 'package:t2mna/features/leader_workspace/domain/usecases/leader_workspace_usecases.dart';

part 'leader_workspace_application_state.dart';

class LeaderWorkspaceApplicationCubit
    extends Cubit<LeaderWorkspaceApplicationState> {
  final LeaderWorkspaceUsecases _usecases;

  StreamSubscription<List<ProjectApplicationModel>>?
      _applicationsSubscription;

  LeaderWorkspaceApplicationCubit({
    required LeaderWorkspaceUsecases usecases,
  })  : _usecases = usecases,
        super(const LeaderWorkspaceApplicationInitial());

  Future<void> getApplications({
    required String projectId,
  }) async {
    await _applicationsSubscription?.cancel();

    if (isClosed) return;

    emit(const LeaderWorkspaceApplicationLoading());

    try {
      _applicationsSubscription = _usecases
          .call(projectId: projectId)
          .listen(
        (applications) {
          if (isClosed) return;

          emit(
            LeaderWorkspaceApplicationSuccess(
              applications: applications,
            ),
          );
        },
        onError: (error) {
          if (isClosed) return;

          emit(
            LeaderWorkspaceApplicationError(
              message: error.toString(),
            ),
          );
        },
      );
    } catch (error) {
      if (isClosed) return;

      emit(
        LeaderWorkspaceApplicationError(
          message: error.toString(),
        ),
      );
    }
  }

  

  @override
  Future<void> close() async {
    await _applicationsSubscription?.cancel();
    await super.close();
  }
  Future<void> decideApplication({
    required String applicationId,
    required bool accepted,
    String? actorId,
  }) async {
    await _usecases.decideApplication(
      applicationId: applicationId,
      accepted: accepted,
      actorId: actorId,
    );
  }
}
