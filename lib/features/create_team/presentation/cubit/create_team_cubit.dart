import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:t2mna/features/create_team/domain/entities/project_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/team_role_entity.dart';
import 'package:t2mna/features/create_team/domain/usecases/get_team_options_usecase.dart';
import 'package:t2mna/features/create_team/domain/usecases/save_project_usecase.dart';

import 'create_team_state.dart';

@injectable
class CreateTeamCubit extends Cubit<CreateTeamState> {
  final GetTeamOptionsUseCase getTeamOptionsUseCase;
  final SaveProjectUseCase saveProjectUseCase;

  CreateTeamLoaded _formData = CreateTeamLoaded();
  bool _isEditingDraft = false;
  List<TeamRoleEntity> _pendingDraftRoles = const [];
  String? _pendingDraftHours;
  String? _pendingDraftDuration;
  String? _pendingDraftTerm;
  String? _pendingDraftDomain;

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

      final draftRolesSource = _pendingDraftRoles.isNotEmpty
          ? _pendingDraftRoles
          : _formData.roles;

      final mergedRoles = _mergeRolesWithDraft(
        baseRoles: options.availableRoles,
        draftRoles: _isEditingDraft ? draftRolesSource : const [],
      );

      String resolvedDomain;
      final desiredDomain = _pendingDraftDomain ?? _formData.selectedDomain;
      if (_isEditingDraft && desiredDomain.isNotEmpty) {
        resolvedDomain = options.domains.firstWhere(
          (d) => d.toLowerCase().trim() == desiredDomain.toLowerCase().trim(),
          orElse: () => desiredDomain,
        );
      } else {
        resolvedDomain = options.domains.isNotEmpty
            ? options.domains.first
            : '';
      }

      final resolvedHours = _isEditingDraft
          ? _normalizeHoursOption(_pendingDraftHours ?? _formData.selectedHours)
          : _formData.selectedHours;

      final resolvedDuration = _isEditingDraft
          ? _normalizeDurationOption(
              _pendingDraftDuration ?? _formData.selectedDuration,
            )
          : _formData.selectedDuration;

      final resolvedTerm = _isEditingDraft
          ? _normalizeTermOption(_pendingDraftTerm ?? _formData.selectedTerm)
          : _formData.selectedTerm;

      emitForm(
        _formData.copyWith(
          availableDomains: options.domains,
          selectedDomain: resolvedDomain,
          techCategories: options.techCategories,
          roles: mergedRoles,
          selectedHours: resolvedHours,
          selectedDuration: resolvedDuration,
          selectedTerm: resolvedTerm,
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
    _pendingDraftDomain = domain;
    emitForm(_formData.copyWith(selectedDomain: domain));
  }

  void toggleStack(String stack) {
    final updated = Set<String>.from(_formData.selectedStacks);
    final existingMatch = updated
        .where((item) => item.toLowerCase() == stack.toLowerCase())
        .toList();

    if (existingMatch.isNotEmpty) {
      updated.removeAll(existingMatch);
    } else {
      updated.add(stack);
    }
    emitForm(_formData.copyWith(selectedStacks: updated));
  }

  void incrementRole(int index) {
    final updatedRoles = List.of(_formData.roles);
    final role = updatedRoles[index];
    updatedRoles[index] = role.copyWith(count: role.count + 1);
    _pendingDraftRoles = updatedRoles;
    emitForm(_formData.copyWith(roles: updatedRoles));
  }

  void decrementRole(int index) {
    final updatedRoles = List.of(_formData.roles);
    final role = updatedRoles[index];
    if (role.count > 0) {
      updatedRoles[index] = role.copyWith(count: role.count - 1);
      _pendingDraftRoles = updatedRoles;
      emitForm(_formData.copyWith(roles: updatedRoles));
    }
  }

  void selectHours(String hours) {
    _pendingDraftHours = hours;
    emitForm(_formData.copyWith(selectedHours: hours));
  }

  void selectDuration(String duration) {
    _pendingDraftDuration = duration;
    emitForm(_formData.copyWith(selectedDuration: duration));
  }

  void selectTerm(String term) {
    _pendingDraftTerm = term;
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

  void loadDraft(ProjectEntity draft) {
    if (isClosed) return;
    _isEditingDraft = true;
    _pendingDraftRoles = List<TeamRoleEntity>.from(draft.roles);
    _pendingDraftHours = draft.hoursPerWeek.isNotEmpty
        ? draft.hoursPerWeek
        : null;
    _pendingDraftDuration = draft.duration.isNotEmpty ? draft.duration : null;
    _pendingDraftTerm = draft.terms.isNotEmpty ? draft.terms : null;
    _pendingDraftDomain = draft.domain.isNotEmpty ? draft.domain : null;

    final updatedRoles = _formData.roles.isNotEmpty
        ? _mergeRolesWithDraft(
            baseRoles: _formData.roles,
            draftRoles: _pendingDraftRoles,
          )
        : _pendingDraftRoles;

    emitForm(
      _formData.copyWith(
        projectName: draft.projectName,
        problemStatement: draft.problemStatement,
        selectedDomain:
            _pendingDraftDomain ??
            (_formData.availableDomains.isNotEmpty
                ? _formData.availableDomains.first
                : 'transport'),
        selectedStacks: draft.techStack.toSet(),
        roles: updatedRoles,
        selectedHours: _pendingDraftHours != null
            ? _normalizeHoursOption(_pendingDraftHours!)
            : _formData.selectedHours,
        selectedDuration: _pendingDraftDuration != null
            ? _normalizeDurationOption(_pendingDraftDuration!)
            : _formData.selectedDuration,
        selectedTerm: _pendingDraftTerm != null
            ? _normalizeTermOption(_pendingDraftTerm!)
            : _formData.selectedTerm,
        requireExitHandoff: draft.requireExitHandoff,
        savedProject: draft,
      ),
    );
  }

  List<TeamRoleEntity> _mergeRolesWithDraft({
    required List<TeamRoleEntity> baseRoles,
    required List<TeamRoleEntity> draftRoles,
  }) {
    if (draftRoles.isEmpty) return baseRoles;

    final countByTitle = <String, int>{};
    for (final r in draftRoles) {
      final key = r.title.trim().toLowerCase();
      if (key.isNotEmpty) {
        countByTitle[key] = (countByTitle[key] ?? 0) + r.count;
      }
    }

    final merged = baseRoles.map((role) {
      final key = role.title.trim().toLowerCase();
      final draftCount = countByTitle[key];
      if (draftCount != null) {
        countByTitle.remove(key);
        return role.copyWith(count: draftCount);
      }
      return role;
    }).toList();

    for (final r in draftRoles) {
      final key = r.title.trim().toLowerCase();
      if (countByTitle.containsKey(key) && r.title.trim().isNotEmpty) {
        merged.add(r);
        countByTitle.remove(key);
      }
    }

    return merged;
  }

  String _normalizeHoursOption(String raw) {
    final clean = raw
        .toLowerCase()
        .replaceAll(' ', '')
        .replaceAll('/w', '')
        .replaceAll('h', '');
    if (clean.contains('under') || clean.startsWith('<')) return 'Under 5h';
    if (clean.contains('10') || clean.contains('+') || clean.startsWith('>')) {
      return '10h+';
    }
    if (clean.contains('5') && clean.contains('10')) return '5–10h';
    final numVal = int.tryParse(clean);
    if (numVal != null) {
      if (numVal < 5) return 'Under 5h';
      if (numVal <= 10) return '5–10h';
      return '10h+';
    }
    return '5–10h';
  }

  String _normalizeDurationOption(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('4')) return '4 weeks';
    if (lower.contains('12')) return '12 weeks';
    if (lower.contains('8')) return '8 weeks';
    return raw.isNotEmpty ? raw : '8 weeks';
  }

  String _normalizeTermOption(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('open')) return 'Open source';
    if (lower.contains('learn')) return 'Learning project';
    return raw.isNotEmpty ? raw : 'Learning project';
  }
}
