import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:t2mna/features/create_team/domain/entities/project_entity.dart';
import 'package:t2mna/features/create_team/domain/usecases/get_team_options_usecase.dart';
import 'package:t2mna/features/create_team/domain/usecases/save_project_usecase.dart';

import 'create_team_state.dart';

@injectable
class CreateTeamCubit extends Cubit<CreateTeamState> {
  final GetTeamOptionsUseCase getTeamOptionsUseCase;
  final SaveProjectUseCase saveProjectUseCase;

  CreateTeamLoaded _formData = CreateTeamLoaded();

  CreateTeamCubit({
    required this.getTeamOptionsUseCase,
    required this.saveProjectUseCase,
  }) : super(CreateTeamInitial());

  CreateTeamLoaded get formData => _formData;

  void emitForm(CreateTeamLoaded updated) {
    _formData = updated;
    emit(_formData);
  }

  Future<void> loadInitialOptions() async {
    emit(CreateTeamLoading());
    try {
      final options = await getTeamOptionsUseCase();
      emitForm(
        _formData.copyWith(
          availableDomains: options.domains,
          selectedDomain: options.domains.isNotEmpty
              ? options.domains.first
              : '',
          techCategories: options.techCategories,
          roles: options.availableRoles,
        ),
      );
    } catch (e, stack) {
      debugPrint('Error loading team options: $e\n$stack');
      emit(CreateTeamError('Failed to load options: $e'));
    }
  }

  void updateProblemInfo({
    required String projectName,
    required String problemStatement,
  }) {
    emitForm(
      _formData.copyWith(
        projectName: projectName,
        problemStatement: problemStatement,
      ),
    );
  }

  void selectDomain(String domain) {
    emitForm(_formData.copyWith(selectedDomain: domain));
  }

  void toggleStack(String stack) {
    final updated = Set<String>.from(_formData.selectedStacks);
    if (updated.contains(stack)) {
      updated.remove(stack);
    } else {
      updated.add(stack);
    }
    emitForm(_formData.copyWith(selectedStacks: updated));
  }

  void incrementRole(int index) {
    final updatedRoles = List.of(_formData.roles);
    final role = updatedRoles[index];
    updatedRoles[index] = role.copyWith(count: role.count + 1);
    emitForm(_formData.copyWith(roles: updatedRoles));
  }

  void decrementRole(int index) {
    final updatedRoles = List.of(_formData.roles);
    final role = updatedRoles[index];
    if (role.count > 0) {
      updatedRoles[index] = role.copyWith(count: role.count - 1);
      emitForm(_formData.copyWith(roles: updatedRoles));
    }
  }

  void selectHours(String hours) {
    emitForm(_formData.copyWith(selectedHours: hours));
  }

  void selectDuration(String duration) {
    emitForm(_formData.copyWith(selectedDuration: duration));
  }

  void selectTerm(String term) {
    emitForm(_formData.copyWith(selectedTerm: term));
  }

  void toggleExitHandoff(bool value) {
    emitForm(_formData.copyWith(requireExitHandoff: value));
  }

  Future<void> submitProject({required bool isDraft}) async {
    emit(CreateTeamLoading());
    try {
      final projectEntity = ProjectEntity(
        id: _formData.savedProject?.id,
        ownerId: '',
        projectName: _formData.projectName.isEmpty
            ? 'Untitled Draft'
            : _formData.projectName,
        problemStatement: _formData.problemStatement,
        domain: _formData.selectedDomain,
        techStack: _formData.selectedStacks.toList(),
        roles: _formData.roles,
        hoursPerWeek: _formData.selectedHours,
        duration: _formData.selectedDuration,
        terms: _formData.selectedTerm,
        requireExitHandoff: _formData.requireExitHandoff,
        status: isDraft ? 'draft' : 'published',
      );

      final result = await saveProjectUseCase(projectEntity);
      _formData = _formData.copyWith(savedProject: result);
      emit(CreateTeamSuccess(project: result, isDraft: isDraft));
    } catch (e, stack) {
      debugPrint('Error saving project: $e\n$stack');
      emit(CreateTeamError(e.toString()));
    }
  }
}
