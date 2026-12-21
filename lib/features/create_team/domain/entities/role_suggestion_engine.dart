import 'package:t2mna/features/create_team/domain/entities/master_track_catalog.dart';
import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';
import 'package:t2mna/features/create_team/domain/entities/team_role_entity.dart';

class RoleReconciliationResult {
  final List<TeamRoleEntity> activeRoles;
  final List<TeamRoleEntity> dismissedSuggestions;

  const RoleReconciliationResult({
    required this.activeRoles,
    required this.dismissedSuggestions,
  });
}

class RoleSuggestionEngine {
  const RoleSuggestionEngine._();

  static String _templateKey(SuggestedRoleTemplate tpl) {
    final cleanId = tpl.id.trim();
    return cleanId.isNotEmpty ? cleanId : tpl.title.trim().toLowerCase();
  }

  static RoleReconciliationResult reconcile({
    required TechCatalogData catalog,
    required Set<String> selectedSpecIds,
    required List<TeamRoleEntity> currentRoles,
    required Set<String> dismissedRoleKeys,
    Set<String> selectedTechNames = const {},
  }) {
    final desiredByKey = <String, _RoleSuggestionAcc>{};
    final specsWithSpecificTechRoles = <String>{};

    // 1a. Collect technology-specific role templates first.
    for (final techName in selectedTechNames) {
      final tech =
          catalog.findTechByName(techName) ??
          MasterTrackCatalog.catalog.findTechByName(techName);
      if (tech == null || tech.suggestedRoles.isEmpty) continue;
      specsWithSpecificTechRoles.addAll(tech.relatedSpecIds);
      for (final tpl in tech.suggestedRoles) {
        final key = _templateKey(tpl);
        final acc = desiredByKey.putIfAbsent(
          key,
          () => _RoleSuggestionAcc(
            templateId: tpl.id.trim().isNotEmpty ? tpl.id.trim() : null,
            title: tpl.title.trim(),
            subtitle: tpl.subtitle.trim(),
            category: tpl.category,
            defaultCount: tpl.defaultCount,
            sourceSpecIds: <String>{},
            skillIds: <String>{},
          ),
        );
        if (tech.relatedSpecIds.isNotEmpty) {
          acc.sourceSpecIds.addAll(tech.relatedSpecIds);
        } else {
          acc.sourceSpecIds.add('tech:${tech.id}');
        }
        acc.skillIds.addAll(tpl.defaultSkillIds);
      }
    }

    // 1b. Collect role templates from selected specializations using stable IDs.
    // Suppress generic Frontend/Backend fallbacks when specific tech roles exist.
    for (final specId in selectedSpecIds) {
      final spec =
          catalog.findSpecialization(specId) ??
          MasterTrackCatalog.catalog.findSpecialization(specId);
      if (spec == null) continue;
      final suppressGeneric =
          (specId == 'frontend_web' || specId == 'backend_dev') &&
          specsWithSpecificTechRoles.contains(specId);
      if (suppressGeneric) continue;
      for (final tpl in spec.suggestedRoles) {
        final key = _templateKey(tpl);
        final acc = desiredByKey.putIfAbsent(
          key,
          () => _RoleSuggestionAcc(
            templateId: tpl.id.trim().isNotEmpty ? tpl.id.trim() : null,
            title: tpl.title.trim(),
            subtitle: tpl.subtitle.trim(),
            category: tpl.category,
            defaultCount: tpl.defaultCount,
            sourceSpecIds: <String>{},
            skillIds: <String>{},
          ),
        );
        acc.sourceSpecIds.add(specId);
        acc.skillIds.addAll(
          tpl.defaultSkillIds.isNotEmpty
              ? tpl.defaultSkillIds
              : spec.suggestedSkillIds,
        );
      }
    }

    List<ProjectSkillRequirement> buildSkills(Set<String> skillIds) {
      return skillIds
          .map((id) {
            final item =
                catalog.findSkill(id) ??
                MasterTrackCatalog.catalog.findSkill(id);
            if (item == null) return null;
            return ProjectSkillRequirement(
              id: item.id,
              name: item.name,
              priority: SkillPriority.mustHave,
              isCustom: false,
            );
          })
          .whereType<ProjectSkillRequirement>()
          .toList();
    }

    // Lookup helper supporting both stable templateId and legacy normalized title.
    _RoleSuggestionAcc? matchDesired(TeamRoleEntity role) {
      if (role.templateId != null && role.templateId!.trim().isNotEmpty) {
        final byId = desiredByKey[role.templateId!.trim()];
        if (byId != null) return byId;
      }
      final titleLower = role.title.trim().toLowerCase();
      for (final acc in desiredByKey.values) {
        if (acc.title.toLowerCase() == titleLower) return acc;
      }
      return null;
    }

    bool isDismissed(String key, String title) {
      return dismissedRoleKeys.contains(key) ||
          dismissedRoleKeys.contains(title.trim().toLowerCase());
    }

    final nextRoles = <TeamRoleEntity>[];
    final handledKeys = <String>{};
    final dismissedSuggestions = <TeamRoleEntity>[];

    // 2. Preserve custom, modified, and still-valid generated roles.
    for (final existing in currentRoles) {
      final matched = matchDesired(existing);
      final matchedKey = matched != null
          ? (matched.templateId ?? matched.title.toLowerCase())
          : existing.identityKey;

      if (existing.category == 'custom' ||
          !existing.isGenerated ||
          existing.isManuallyModified) {
        nextRoles.add(
          matched != null
              ? existing.copyWith(
                  templateId: existing.templateId ?? matched.templateId,
                  sourceSpecializationIds: matched.sourceSpecIds.toList(),
                )
              : existing,
        );
        handledKeys.add(matchedKey);
        continue;
      }

      if (matched != null) {
        nextRoles.add(
          existing.copyWith(
            templateId: existing.templateId ?? matched.templateId,
            sourceSpecializationIds: matched.sourceSpecIds.toList(),
            skills: existing.skills.isNotEmpty
                ? existing.skills
                : buildSkills(matched.skillIds),
          ),
        );
        handledKeys.add(matchedKey);
      }
    }

    // 3. Add genuinely new suggestions or list them as recoverable if dismissed.
    for (final entry in desiredByKey.entries) {
      if (handledKeys.contains(entry.key)) continue;
      final acc = entry.value;
      final candidate = TeamRoleEntity(
        templateId: acc.templateId,
        title: acc.title,
        subtitle: acc.subtitle,
        category: acc.category,
        count: acc.defaultCount,
        sourceSpecializationIds: acc.sourceSpecIds.toList(),
        skills: buildSkills(acc.skillIds),
      );
      if (isDismissed(entry.key, acc.title)) {
        dismissedSuggestions.add(candidate);
      } else {
        nextRoles.add(candidate);
      }
    }

    // 4. Full Stack optional alternative: if both frontend_web and backend_dev
    // are selected (and fullstack_web wasn't separately selected), offer Full Stack
    // Developer ONLY as an optional suggestion in dismissedSuggestions/availableSuggestions,
    // never auto-activating it into activeRoles.
    final hasFrontend =
        selectedSpecIds.contains('frontend_web') ||
        specsWithSpecificTechRoles.contains('frontend_web');
    final hasBackend =
        selectedSpecIds.contains('backend_dev') ||
        specsWithSpecificTechRoles.contains('backend_dev');
    if (hasFrontend &&
        hasBackend &&
        !selectedSpecIds.contains('fullstack_web')) {
      const fullStackId = 'role_fullstack_dev';
      final alreadyActive = nextRoles.any(
        (r) =>
            r.templateId == fullStackId ||
            r.title.trim().toLowerCase() == 'full stack developer',
      );
      if (!alreadyActive) {
        dismissedSuggestions.add(
          TeamRoleEntity(
            templateId: fullStackId,
            title: 'Full Stack Developer',
            subtitle: 'Web · Frontend + Backend (Optional)',
            category: 'backend',
            count: 1,
            sourceSpecializationIds: const ['frontend_web', 'backend_dev'],
            skills: buildSkills({'sk_react', 'sk_api', 'sk_db', 'sk_auth'}),
          ),
        );
      }
    }

    return RoleReconciliationResult(
      activeRoles: nextRoles,
      dismissedSuggestions: dismissedSuggestions,
    );
  }
}

class _RoleSuggestionAcc {
  _RoleSuggestionAcc({
    required this.templateId,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.defaultCount,
    required this.sourceSpecIds,
    required this.skillIds,
  });

  final String? templateId;
  final String title;
  final String subtitle;
  final String category;
  final int defaultCount;
  final Set<String> sourceSpecIds;
  final Set<String> skillIds;
}
