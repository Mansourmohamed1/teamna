import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/features/profile/domain/usecases/profile_usecases.dart';
import 'package:t2mna/features/profile/presentation/cubit/profile_projects_state.dart';

class ProfileProjectsCubit extends Cubit<ProfileProjectsState> {
  ProfileProjectsCubit(this._useCases) : super(const ProfileProjectsInitial());

  final ProfileUseCases _useCases;

  Future<void> loadProjects({String? userId}) async {
    if (isClosed) return;
    emit(const ProfileProjectsLoading());
    try {
      final data = await _useCases.getUserProjects(userId: userId);
      if (isClosed) return;
      emit(ProfileProjectsLoaded(projects: data.projects, stats: data.stats));
    } catch (e) {
      if (isClosed) return;
      emit(ProfileProjectsError(e.toString()));
    }
  }
}
