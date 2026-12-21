enum SkillPriority { mustHave, niceToHave }

class ProjectSkillRequirement {
  final String? id;
  final String name;
  final SkillPriority priority;
  final bool isCustom;

  const ProjectSkillRequirement({
    this.id,
    required this.name,
    this.priority = SkillPriority.mustHave,
    this.isCustom = false,
  });

  ProjectSkillRequirement copyWith({
    String? id,
    String? name,
    SkillPriority? priority,
    bool? isCustom,
  }) {
    return ProjectSkillRequirement(
      id: id ?? this.id,
      name: name ?? this.name,
      priority: priority ?? this.priority,
      isCustom: isCustom ?? this.isCustom,
    );
  }

  Map<String, dynamic> toMap() => {
    if (id != null && id!.isNotEmpty) 'id': id,
    'name': name,
    'priority': priority.name,
    'isCustom': isCustom,
  };

  factory ProjectSkillRequirement.fromDynamic(dynamic raw) {
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      final rawPriority = (map['priority'] ?? 'mustHave').toString();
      return ProjectSkillRequirement(
        id: map['id']?.toString(),
        name: (map['name'] ?? '').toString().trim(),
        priority: rawPriority == SkillPriority.niceToHave.name
            ? SkillPriority.niceToHave
            : SkillPriority.mustHave,
        isCustom: map['isCustom'] == true || map['id'] == null,
      );
    }
    return ProjectSkillRequirement(name: raw.toString().trim(), isCustom: true);
  }
}

class SkillCatalogItem {
  final String id;
  final String name;
  final String normalizedName;
  final String category;
  final List<String> relatedSpecIds;
  final List<String> relatedTechIds;
  final bool isActive;

  const SkillCatalogItem({
    required this.id,
    required this.name,
    required this.normalizedName,
    this.category = 'General',
    this.relatedSpecIds = const [],
    this.relatedTechIds = const [],
    this.isActive = true,
  });
}

class SuggestedRoleTemplate {
  final String id;
  final String title;
  final String subtitle;
  final String category;
  final int defaultCount;
  final List<String> defaultSkillIds;

  const SuggestedRoleTemplate({
    this.id = '',
    required this.title,
    required this.subtitle,
    required this.category,
    this.defaultCount = 1,
    this.defaultSkillIds = const [],
  });
}

class SpecializationCatalogItem {
  final String id;
  final String trackId;
  final String name;
  final String normalizedName;
  final String description;
  final List<String> suggestedTechIds;
  final List<String> suggestedSkillIds;
  final List<SuggestedRoleTemplate> suggestedRoles;
  final int sortOrder;
  final bool isActive;

  const SpecializationCatalogItem({
    required this.id,
    required this.trackId,
    required this.name,
    String? normalizedName,
    this.description = '',
    this.suggestedTechIds = const [],
    this.suggestedSkillIds = const [],
    this.suggestedRoles = const [],
    this.sortOrder = 0,
    this.isActive = true,
  }) : normalizedName = normalizedName ?? name;
}

class TrackCatalogItem {
  final String id;
  final String name;
  final String normalizedName;
  final String description;
  final String? localAsset;
  final String? remoteImageUrl;
  final bool isActive;
  final int sortOrder;
  final int version;
  final bool isCustom;
  final List<String> recommendedTechIds;
  final List<SpecializationCatalogItem> specializations;

  const TrackCatalogItem({
    required this.id,
    required this.name,
    String? normalizedName,
    this.description = '',
    this.localAsset,
    this.remoteImageUrl,
    this.isActive = true,
    this.sortOrder = 0,
    this.version = 1,
    this.isCustom = false,
    this.recommendedTechIds = const [],
    this.specializations = const [],
  }) : normalizedName = normalizedName ?? name;
}

class CustomTrackEntry {
  final String id;
  final String name;
  final String description;
  final List<String> specializationNames;
  final List<String> skillNames;

  const CustomTrackEntry({
    required this.id,
    required this.name,
    this.description = '',
    this.specializationNames = const [],
    this.skillNames = const [],
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'description': description,
    if (specializationNames.isNotEmpty) 'specializations': specializationNames,
    if (skillNames.isNotEmpty) 'skills': skillNames,
  };

  factory CustomTrackEntry.fromMap(Map<String, dynamic> map) {
    return CustomTrackEntry(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString().trim(),
      description: (map['description'] ?? '').toString().trim(),
      specializationNames:
          (map['specializations'] as List?)
              ?.map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList() ??
          const [],
      skillNames:
          (map['skills'] as List?)
              ?.map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList() ??
          const [],
    );
  }

  TrackCatalogItem toTrackCatalogItem() {
    return TrackCatalogItem(
      id: id,
      name: name,
      normalizedName: name.toLowerCase(),
      description: description.isEmpty ? 'Custom project track' : description,
      isCustom: true,
      specializations: specializationNames.asMap().entries.map((entry) {
        final specName = entry.value;
        final specId =
            '${id}_spec_${specName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
        return SpecializationCatalogItem(
          id: specId,
          trackId: id,
          name: specName,
          normalizedName: specName.toLowerCase(),
          sortOrder: entry.key + 1,
          suggestedRoles: [
            SuggestedRoleTemplate(
              id: 'custom_role_$specId',
              title: '$specName Specialist',
              subtitle: '$name · $specName',
              category: 'custom',
            ),
          ],
        );
      }).toList(),
    );
  }
}

class TechCatalogItem {
  final String id;
  final String name;
  final String normalizedName;
  final String category;
  final List<String> relatedSpecIds;
  final List<SuggestedRoleTemplate> suggestedRoles;
  final bool isActive;
  final int sortOrder;

  const TechCatalogItem({
    required this.id,
    required this.name,
    required this.normalizedName,
    this.category = 'General',
    this.relatedSpecIds = const [],
    this.suggestedRoles = const [],
    this.isActive = true,
    this.sortOrder = 0,
  });
}

class ProjectTechnologyEntry {
  final String? id;
  final String name;
  final bool isCustom;

  const ProjectTechnologyEntry({
    this.id,
    required this.name,
    this.isCustom = false,
  });

  Map<String, dynamic> toMap() => {
    if (id != null && id!.isNotEmpty) 'id': id,
    'name': name,
    'isCustom': isCustom,
  };

  factory ProjectTechnologyEntry.fromDynamic(dynamic raw) {
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      return ProjectTechnologyEntry(
        id: map['id']?.toString(),
        name: (map['name'] ?? '').toString().trim(),
        isCustom: map['isCustom'] == true || map['id'] == null,
      );
    }
    final label = raw.toString().trim();
    return ProjectTechnologyEntry(name: label, isCustom: true);
  }
}

class TechCatalogData {
  final List<TrackCatalogItem> tracks;
  final List<TechCatalogItem> technologies;
  final List<SkillCatalogItem> skills;

  const TechCatalogData({
    this.tracks = const [],
    this.technologies = const [],
    this.skills = const [],
  });

  List<TechCatalogItem> recommendedForTrack(String trackId) {
    final track = findTrack(trackId);
    if (track == null || track.recommendedTechIds.isEmpty) return const [];
    final idSet = track.recommendedTechIds.toSet();
    return technologies.where((t) => idSet.contains(t.id)).toList();
  }

  List<SpecializationCatalogItem> get allSpecializations => tracks
      .where((t) => t.isActive)
      .expand((t) => t.specializations)
      .where((s) => s.isActive)
      .toList();

  SpecializationCatalogItem? findSpecialization(String specId) {
    for (final track in tracks) {
      for (final spec in track.specializations) {
        if (spec.id == specId) return spec;
      }
    }
    return null;
  }

  TrackCatalogItem? findTrack(String trackId) {
    for (final track in tracks) {
      if (track.id == trackId) return track;
    }
    return null;
  }

  SkillCatalogItem? findSkill(String skillId) {
    for (final skill in skills) {
      if (skill.id == skillId) return skill;
    }
    return null;
  }

  TechCatalogItem? findTechByName(String name) {
    final norm = name.trim().toLowerCase();
    if (norm.isEmpty) return null;
    for (final tech in technologies) {
      if (tech.name.trim().toLowerCase() == norm ||
          tech.normalizedName.trim().toLowerCase() == norm) {
        return tech;
      }
    }
    return null;
  }

  List<TechCatalogItem> suggestedTechnologiesForSpecializations(
    Set<String> specIds,
  ) {
    if (specIds.isEmpty) return const [];
    final techIds = <String>{};
    for (final specId in specIds) {
      final spec = findSpecialization(specId);
      if (spec != null) {
        techIds.addAll(spec.suggestedTechIds);
      }
    }
    if (techIds.isEmpty) return const [];
    return technologies.where((t) => techIds.contains(t.id)).toList();
  }

  List<SkillCatalogItem> suggestedSkillsForSpecializations(
    Set<String> specIds,
  ) {
    if (specIds.isEmpty) return const [];
    final skillIds = <String>{};
    for (final specId in specIds) {
      final spec = findSpecialization(specId);
      if (spec != null) {
        skillIds.addAll(spec.suggestedSkillIds);
      }
    }
    if (skillIds.isEmpty) return const [];
    return skills.where((s) => skillIds.contains(s.id)).toList();
  }
}
