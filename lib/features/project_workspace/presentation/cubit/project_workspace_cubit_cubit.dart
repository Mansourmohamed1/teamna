import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:meta/meta.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/project_workspace_usecase.dart';

part 'project_workspace_cubit_state.dart';

class ProjectWorkspaceCubitCubit extends Cubit<ProjectWorkspaceCubitState> {
  ProjectWorkspaceCubitCubit(this._projectWorkspaceUsecase)
    : super(ProjectWorkspaceCubitInitial());

  final ProjectWorkspaceUsecase _projectWorkspaceUsecase;

  StreamSubscription<List<ProjectWorkspaceModel>>? _projectsSubscription;

  void watchMyProjects(String userId) {
    emit(ProjectWorkspaceCubitLoading());

    _projectsSubscription?.cancel();

    _projectsSubscription = _projectWorkspaceUsecase
        .call(userId)
        .listen(
          (projects) {
            if (isClosed) return;
            emit(ProjectWorkspaceCubitSuccess(projects));
          },
          onError: (error, stackTrace) {
            if (isClosed) return;

            emit(ProjectWorkspaceCubitError(error.toString()));
          },
        );
  }

  @override
  Future<void> close() async {
    await _projectsSubscription?.cancel();
    return super.close();
  }
}
