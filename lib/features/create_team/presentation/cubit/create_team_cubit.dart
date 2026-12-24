import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/shared/models/project_attachment_model.dart';
import 'package:t2mna/core/shared/recruitment_window.dart';
import 'package:t2mna/features/Explore/domain/repositories/project_attachments_repository.dart';
import 'package:t2mna/features/create_team/domain/entities/project_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/role_suggestion_engine.dart';
import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/team_role_entity.dart';
import 'package:t2mna/features/create_team/domain/usecases/get_team_options_usecase.dart';
import 'package:t2mna/features/create_team/domain/usecases/save_project_usecase.dart';

import 'create_team_state.dart';

@injectable
class CreateTeamCubit extends Cubit<CreateTeamState> {
  final GetTeamOptionsUseCase getTeamOptionsUseCase;
  final SaveProjectUseCase saveProjectUseCase;

  CreateTeamLoaded formData = _initialForm();

  static CreateTeamLoaded _initialForm() {
    final now = DateTime.now().toUtc();
    return CreateTeamLoaded(
      recruitmentOpensAt: now,
      recruitmentDeadline: now.add(const Duration(days: 7)),
    );
  }

  bool isEditingDraft = false;
  List<TeamRoleEntity> pendingDraftRoles = const [];
  String? pendingDraftHours;
  String? pendingDraftDuration;
  String? pendingDraftTerm;
  String? pendingDraftDomain;
  final List<PendingAttachmentFile> pendingAttachments = [];

  void addPendingAttachments(List<PendingAttachmentFile> files) {
    pendingAttachments.addAll(files);
  }

  void removePendingAttachmentAt(int index) {
    if (index >= 0 && index < pendingAttachments.length) {
      pendingAttachments.removeAt(index);
    }
  }

  bool _isSubmitting = false;

  CreateTeamCubit({
    required this.getTeamOptionsUseCase,
    required this.saveProjectUseCase,
  }) : super(CreateTeamInitial());

  void emitForm(CreateTeamLoaded updated) {
    formData = updated;
    emit(formData);
  }

  Future<void> loadInitialOptions() async {
    emit(CreateTeamLoading());
    try {
      final options = await getTeamOptionsUseCase();

      final draftRolesSource = pendingDraftRoles.isNotEmpty
          ? pendingDraftRoles
          : formData.roles;

      final mergedRoles = isEditingDraft
          ? (draftRolesSource.isNotEmpty
                ? draftRolesSource
                : const <TeamRoleEntity>[])
          : formData.roles;

      String resolvedDomain;
      final desiredDomain = (pendingDraftDomain ?? formData.selectedDomain)
          .trim();
      if (desiredDomain.isNotEmpty) {
        resolvedDomain = options.domains.firstWhere(
          (d) => d.toLowerCase().trim() == desiredDomain.toLowerCase(),
          orElse: () => desiredDomain,
        );
      } else {
        resolvedDomain = options.domains.isNotEmpty
            ? options.domains.first
            : '';
      }

      final resolvedHours = isEditingDraft
          ? normalizeHoursOption(pendingDraftHours ?? formData.selectedHours)
          : formData.selectedHours;

      final resolvedDuration = isEditingDraft
          ? normalizeDurationOption(
              pendingDraftDuration ?? formData.selectedDuration,
            )
          : formData.selectedDuration;

      final resolvedTerm = isEditingDraft
          ? normalizeTermOption(pendingDraftTerm ?? formData.selectedTerm)
          : formData.selectedTerm;

      // Critical: New projects start with NO selected track, specialization,
      // technology, or generated role. Drafts preserve their saved selections.
      emitForm(
        formData.copyWith(
          availableDomains: options.domains,
          selectedDomain: resolvedDomain,
          techCategories: options.techCategories,
          techCatalog: options.techCatalog,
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

  void toggleTrackExpanded(String trackId) {
    final updated = Set<String>.from(formData.expandedTrackIds);
    if (!updated.add(trackId)) {
      updated.remove(trackId);
    }
    emitForm(formData.copyWith(expandedTrackIds: updated));
  }

  void toggleSpecialization(SpecializationCatalogItem spec) {
    final updatedSpecs = Set<String>.from(formData.selectedSpecializationIds);
    if (!updatedSpecs.add(spec.id)) {
      updatedSpecs.remove(spec.id);
    }
    _applySpecializationChange(updatedSpecs);
  }

  void removeTrack(String trackId) {
    final track = formData.effectiveCatalog.findTrack(trackId);
    final updatedSpecs = Set<String>.from(formData.selectedSpecializationIds);
    if (track != null) {
      for (final spec in track.specializations) {
        updatedSpecs.remove(spec.id);
      }
    }
    _applySpecializationChange(updatedSpecs);
  }

  void clearSpecializations() {
    _applySpecializationChange(
      const <String>{},
      updatedStacks: const <String>{},
    );
  }

  String? addCustomTrack({
    required String name,
    String description = '',
    List<String> specializations = const [],
    List<String> skills = const [],
  }) {
    final cleanName = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleanName.isEmpty) return 'Track name is required.';
    final norm = cleanName.toLowerCase();
    final duplicate = formData.effectiveCatalog.tracks.any(
      (t) => t.name.trim().toLowerCase() == norm,
    );
    if (duplicate) {
      return 'A track named "$cleanName" already exists.';
    }

    final trackId =
        'custom_track_${DateTime.now().millisecondsSinceEpoch}_${norm.replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
    final entry = CustomTrackEntry(
      id: trackId,
      name: cleanName,
      description: description.trim(),
      specializationNames: specializations
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList(),
      skillNames: skills
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList(),
    );
    final updatedCustomTracks = [...formData.customTracks, entry];
    formData = formData.copyWith(customTracks: updatedCustomTracks);

    // Automatically select the custom track's specializations if provided.
    final customTrackCatalog = entry.toTrackCatalogItem();
    final updatedSpecs = Set<String>.from(formData.selectedSpecializationIds);
    for (final spec in customTrackCatalog.specializations) {
      updatedSpecs.add(spec.id);
    }
    _applySpecializationChange(updatedSpecs);
    return null;
  }

  void _applySpecializationChange(
    Set<String> updatedSpecs, {
    Set<String>? updatedStacks,
  }) {
    final catalog = formData.effectiveCatalog;
    final stacksToUse = updatedStacks ?? formData.selectedStacks;
    final updatedTracks = <String>{};
    String primaryTrackId = '';
    String primaryTrackName = '';
    for (final track in catalog.tracks) {
      final hasSpec = track.specializations.any(
        (s) => updatedSpecs.contains(s.id),
      );
      if (hasSpec) {
        updatedTracks.add(track.id);
        if (primaryTrackId.isEmpty) {
          primaryTrackId = track.id;
          primaryTrackName = track.name;
        }
      }
    }

    final result = RoleSuggestionEngine.reconcile(
      catalog: catalog,
      selectedSpecIds: updatedSpecs,
      currentRoles: formData.roles,
      dismissedRoleKeys: formData.dismissedGeneratedRoleKeys,
      selectedTechNames: stacksToUse,
    );
    pendingDraftRoles = result.activeRoles;

    emitForm(
      formData.copyWith(
        selectedTrackIds: updatedTracks,
        selectedSpecializationIds: updatedSpecs,
        selectedStacks: stacksToUse,
        selectedMainTrackId: primaryTrackId,
        selectedMainTrackName: primaryTrackName,
        roles: result.activeRoles,
        availableSuggestions: result.dismissedSuggestions,
      ),
    );
  }

  void restoreSuggestedRole(TeamRoleEntity role) {
    final key = role.identityKey;
    final titleKey = role.title.trim().toLowerCase();
    final updatedDismissed =
        Set<String>.from(formData.dismissedGeneratedRoleKeys)
          ..remove(key)
          ..remove(titleKey);
    final alreadyExists = formData.roles.any(
      (r) => r.identityKey == key || r.title.trim().toLowerCase() == titleKey,
    );
    final updatedRoles = alreadyExists
        ? formData.roles
        : [...formData.roles, role];
    final updatedAvailable = formData.availableSuggestions
        .where(
          (r) =>
              r.identityKey != key && r.title.trim().toLowerCase() != titleKey,
        )
        .toList();
    pendingDraftRoles = updatedRoles;
    emitForm(
      formData.copyWith(
        roles: updatedRoles,
        dismissedGeneratedRoleKeys: updatedDismissed,
        availableSuggestions: updatedAvailable,
      ),
    );
  }

  void updateRoleDetails({
    required int index,
    String? title,
    String? subtitle,
    int? count,
    List<ProjectSkillRequirement>? skills,
  }) {
    if (index < 0 || index >= formData.roles.length) return;
    final updatedRoles = List<TeamRoleEntity>.from(formData.roles);
    final current = updatedRoles[index];
    updatedRoles[index] = current.copyWith(
      title: title?.trim().isNotEmpty == true ? title!.trim() : current.title,
      subtitle: subtitle ?? current.subtitle,
      count: count ?? current.count,
      skills: skills ?? current.skills,
      isManuallyModified: true,
    );
    pendingDraftRoles = updatedRoles;
    emitForm(formData.copyWith(roles: updatedRoles));
  }

  void selectMainTrack(TrackCatalogItem track) {
    if (track.id == formData.selectedMainTrackId) return;
    emitForm(
      formData.copyWith(
        selectedMainTrackId: track.id,
        selectedMainTrackName: track.name,
      ),
    );
  }

  void updateProblemInfo({
    required String projectName,
    required String problemStatement,
  }) {
    emitForm(
      formData.copyWith(
        projectName: projectName,
        problemStatement: problemStatement,
      ),
    );
  }

  void selectDomain(String domain) {
    final cleanDomain = domain.trim();
    pendingDraftDomain = cleanDomain;
    emitForm(formData.copyWith(selectedDomain: cleanDomain));
  }

  void toggleStack(String stack) {
    final cleanStack = stack.trim();
    if (cleanStack.isEmpty) return;

    final updated = Set<String>.from(formData.selectedStacks);
    final existingMatch = updated
        .where((item) => item.toLowerCase() == cleanStack.toLowerCase())
        .toList();

    if (existingMatch.isNotEmpty) {
      updated.removeAll(existingMatch);
    } else {
      updated.add(cleanStack);
    }
    _applySpecializationChange(
      formData.selectedSpecializationIds,
      updatedStacks: updated,
    );
  }

  void incrementRole(int index) {
    if (index < 0 || index >= formData.roles.length) return;
    final updatedRoles = List.of(formData.roles);
    final role = updatedRoles[index];
    updatedRoles[index] = role.copyWith(
      count: role.count + 1,
      isManuallyModified: true,
    );
    pendingDraftRoles = updatedRoles;
    emitForm(formData.copyWith(roles: updatedRoles));
  }

  void decrementRole(int index) {
    if (index < 0 || index >= formData.roles.length) return;
    final updatedRoles = List.of(formData.roles);
    final role = updatedRoles[index];
    if (role.count > 0) {
      updatedRoles[index] = role.copyWith(
        count: role.count - 1,
        isManuallyModified: true,
      );
      pendingDraftRoles = updatedRoles;
      emitForm(formData.copyWith(roles: updatedRoles));
    }
  }

  void removeRole(int index) {
    if (index < 0 || index >= formData.roles.length) return;
    final removed = formData.roles[index];
    final updatedRoles = List<TeamRoleEntity>.from(formData.roles)
      ..removeAt(index);
    final updatedDismissed = Set<String>.from(
      formData.dismissedGeneratedRoleKeys,
    );
    if (removed.isGenerated) {
      updatedDismissed.add(removed.identityKey);
    }
    final updatedAvailable = removed.isGenerated
        ? [...formData.availableSuggestions, removed]
        : formData.availableSuggestions;
    pendingDraftRoles = updatedRoles;
    emitForm(
      formData.copyWith(
        roles: updatedRoles,
        dismissedGeneratedRoleKeys: updatedDismissed,
        availableSuggestions: updatedAvailable,
      ),
    );
  }

  String? addCustomRole(String title) {
    final cleanTitle = title.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (cleanTitle.isEmpty) return 'Please enter a role name.';

    final normalizedTitle = cleanTitle.toLowerCase();
    if (formData.roles.any(
      (role) => role.title.trim().toLowerCase() == normalizedTitle,
    )) {
      return 'This role has already been added.';
    }

    final updatedRoles = List<TeamRoleEntity>.from(formData.roles)
      ..add(
        TeamRoleEntity(
          title: cleanTitle,
          subtitle: 'Custom role',
          category: 'custom',
          count: 1,
          isManuallyModified: true,
        ),
      );
    final updatedDismissed = Set<String>.from(
      formData.dismissedGeneratedRoleKeys,
    )..remove(normalizedTitle);
    pendingDraftRoles = updatedRoles;
    emitForm(
      formData.copyWith(
        roles: updatedRoles,
        dismissedGeneratedRoleKeys: updatedDismissed,
      ),
    );
    return null;
  }

  void removeCustomRole(int index) {
    if (index < 0 || index >= formData.roles.length) return;
    if (formData.roles[index].category != 'custom') return;

    final updatedRoles = List<TeamRoleEntity>.from(formData.roles)
      ..removeAt(index);
    pendingDraftRoles = updatedRoles;
    emitForm(formData.copyWith(roles: updatedRoles));
  }

  void selectHours(String hours) {
    pendingDraftHours = hours;
    emitForm(formData.copyWith(selectedHours: hours));
  }

  void selectDuration(String duration) {
    pendingDraftDuration = duration;
    emitForm(formData.copyWith(selectedDuration: duration));
  }

  void selectTerm(String term) {
    pendingDraftTerm = term;
    emitForm(formData.copyWith(selectedTerm: term));
  }

  void toggleExitHandoff(bool value) {
    emitForm(formData.copyWith(requireExitHandoff: value));
  }

  void setLocalCoverImage(String filePath) {
    final clean = filePath.trim();
    if (clean.isEmpty) return;
    emitForm(
      formData.copyWith(localCoverImagePath: clean, removeCoverImage: false),
    );
  }

  void removeCoverImageSelection() {
    emitForm(
      formData.copyWith(clearLocalCoverImagePath: true, removeCoverImage: true),
    );
  }

  void updateRecruitmentSchedule({DateTime? opensAt, DateTime? deadline}) {
    emitForm(
      formData.copyWith(
        recruitmentOpensAt: opensAt?.toUtc(),
        recruitmentDeadline: deadline?.toUtc(),
      ),
    );
  }

  Future<void> submitProject({required bool isDraft}) async {
    if (_isSubmitting || isClosed) return;
    final window = RecruitmentWindow(
      opensAt: formData.recruitmentOpensAt,
      closesAt: formData.recruitmentDeadline,
    );
    if (!isDraft && !window.isValid) {
      emit(CreateTeamError('The closing time must be after the opening time.'));
      return;
    }
    _isSubmitting = true;
    emit(CreateTeamLoading());
    try {
      final projectEntity = ProjectEntity(
        id: formData.savedProject?.id,
        ownerId: '',
        projectName: formData.projectName.isEmpty
            ? 'Untitled Draft'
            : formData.projectName,
        problemStatement: formData.problemStatement,
        domain: formData.selectedDomain,
        mainTrackId: formData.selectedMainTrackId,
        mainTrackName: formData.selectedMainTrackName,
        selectedTrackIds: formData.selectedTrackIds.toList(),
        selectedSpecializationIds: formData.selectedSpecializationIds.toList(),
        customTracks: formData.customTracks,
        dismissedRoleKeys: formData.dismissedGeneratedRoleKeys.toList(),
        techStack: formData.selectedStacks.toList(),
        structuredTechnologies: formData.structuredTechnologies(),
        roles: formData.roles,
        hoursPerWeek: formData.selectedHours,
        duration: formData.selectedDuration,
        terms: formData.selectedTerm,
        requireExitHandoff: formData.requireExitHandoff,
        recruitmentOpensAt: formData.recruitmentOpensAt,
        recruitmentDeadline: formData.recruitmentDeadline,
        status: isDraft ? 'draft' : 'published',
        projectUrl: formData.savedProject?.projectUrl,
        coverImageUrl: formData.effectiveCoverImageUrl,
      );

      final result = await saveProjectUseCase(
        projectEntity,
        localCoverImagePath: formData.localCoverImagePath,
        removeCoverImage: formData.removeCoverImage,
        onUploadProgress: (progress) {
          if (!isClosed) {
            emit(CreateTeamLoading(uploadProgress: progress));
          }
        },
      );
      if (isClosed) return;
      formData = formData.copyWith(
        savedProject: result,
        coverImageUrl: result.coverImageUrl,
        clearCoverImageUrl: result.coverImageUrl == null,
        clearLocalCoverImagePath: true,
        removeCoverImage: false,
      );

      if (pendingAttachments.isNotEmpty && result.id != null) {
        final uploadResult = await sl<ProjectAttachmentsRepository>()
            .uploadAttachments(
              projectId: result.id!,
              files: List<PendingAttachmentFile>.from(pendingAttachments),
            );
        if (isClosed) return;
        if (uploadResult.hasFailures) {
          final failedSet = uploadResult.failedFileNames.toSet();
          pendingAttachments.removeWhere(
            (f) => !failedSet.contains(f.fileName),
          );
          emit(
            CreateTeamError(
              'Project saved, but failed to upload: ${uploadResult.failedFileNames.join(', ')}. Please retry.',
            ),
          );
          return;
        }
        pendingAttachments.clear();
      }
      emit(CreateTeamSuccess(project: result, isDraft: isDraft));
    } catch (e, stack) {
      debugPrint('Error saving project: $e\n$stack');
      if (!isClosed) {
        emit(CreateTeamError(_formatSaveError(e)));
      }
    } finally {
      _isSubmitting = false;
    }
  }

  String _formatSaveError(Object error) {
    final raw = error.toString();
    if (raw.startsWith('Exception: ')) {
      return raw.substring('Exception: '.length);
    }
    return raw;
  }

  void loadDraft(ProjectEntity draft) {
    if (isClosed) return;
    isEditingDraft = true;
    pendingDraftRoles = List<TeamRoleEntity>.from(draft.roles);
    pendingDraftHours = draft.hoursPerWeek.isNotEmpty
        ? draft.hoursPerWeek
        : null;
    pendingDraftDuration = draft.duration.isNotEmpty ? draft.duration : null;
    pendingDraftTerm = draft.terms.isNotEmpty ? draft.terms : null;
    pendingDraftDomain = draft.domain.isNotEmpty ? draft.domain : null;

    final updatedRoles = formData.roles.isNotEmpty
        ? mergeRolesWithDraft(
            baseRoles: formData.roles,
            draftRoles: pendingDraftRoles,
          )
        : pendingDraftRoles;

    final restoredStacks = draft.structuredTechnologies.isNotEmpty
        ? draft.structuredTechnologies
              .map((t) => t.name.trim())
              .where((n) => n.isNotEmpty)
              .toSet()
        : draft.techStack.toSet();

    emitForm(
      formData.copyWith(
        projectName: draft.projectName,
        problemStatement: draft.problemStatement,
        selectedDomain:
            pendingDraftDomain ??
            (formData.availableDomains.isNotEmpty
                ? formData.availableDomains.first
                : 'transport'),
        selectedMainTrackId: (draft.mainTrackId ?? '').trim().isNotEmpty
            ? draft.mainTrackId!.trim()
            : formData.selectedMainTrackId,
        selectedMainTrackName: (draft.mainTrackName ?? '').trim().isNotEmpty
            ? draft.mainTrackName!.trim()
            : formData.selectedMainTrackName,
        selectedTrackIds: draft.selectedTrackIds.toSet(),
        selectedSpecializationIds: draft.selectedSpecializationIds.toSet(),
        customTracks: draft.customTracks,
        dismissedGeneratedRoleKeys: draft.dismissedRoleKeys.toSet(),
        selectedStacks: restoredStacks,
        roles: updatedRoles,
        selectedHours: pendingDraftHours != null
            ? normalizeHoursOption(pendingDraftHours!)
            : formData.selectedHours,
        selectedDuration: pendingDraftDuration != null
            ? normalizeDurationOption(pendingDraftDuration!)
            : formData.selectedDuration,
        selectedTerm: pendingDraftTerm != null
            ? normalizeTermOption(pendingDraftTerm!)
            : formData.selectedTerm,
        requireExitHandoff: draft.requireExitHandoff,
        recruitmentOpensAt: draft.recruitmentOpensAt,
        recruitmentDeadline: draft.recruitmentDeadline,
        savedProject: draft,
        coverImageUrl: draft.coverImageUrl,
        clearCoverImageUrl: draft.coverImageUrl == null,
        clearLocalCoverImagePath: true,
        removeCoverImage: false,
      ),
    );
  }

  List<TeamRoleEntity> mergeRolesWithDraft({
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

  String normalizeHoursOption(String raw) {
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

  String normalizeDurationOption(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('4')) return '4 weeks';
    if (lower.contains('12')) return '12 weeks';
    if (lower.contains('8')) return '8 weeks';
    return raw.isNotEmpty ? raw : '8 weeks';
  }

  String normalizeTermOption(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('open')) return 'Open source';
    if (lower.contains('learn')) return 'Learning project';
    return raw.isNotEmpty ? raw : 'Learning project';
  }
}
