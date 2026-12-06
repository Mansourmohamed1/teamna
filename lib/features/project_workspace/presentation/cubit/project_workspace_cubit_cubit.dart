
import 'package:bloc/bloc.dart';
import 'package:meta/meta.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

import 'package:t2mna/features/project_workspace/domain/usecase/project_workspace_usecase.dart';

part 'project_workspace_cubit_state.dart';

class ProjectWorkspaceCubitCubit
    extends Cubit<ProjectWorkspaceCubitState> {

  ProjectWorkspaceCubitCubit(this._projectWorkspaceUsecase)
      : super(ProjectWorkspaceCubitInitial());

  final ProjectWorkspaceUsecase _projectWorkspaceUsecase;

  Future<void> getMyProjects(String userId) async {
    emit(ProjectWorkspaceCubitLoading());

    try {
      final projects = await _projectWorkspaceUsecase.call(userId);

      emit(ProjectWorkspaceCubitSuccess(projects));
    } catch (e) {
      emit(ProjectWorkspaceCubitError(e.toString()));
    }
  }
}
