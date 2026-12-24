import 'package:flutter/material.dart';
import 'package:t2mna/features/create_team/domain/entities/master_track_catalog.dart';
import 'package:t2mna/features/create_team/domain/entities/tech_catalog_entity.dart';

/// Shared role form for team creation and workspace editing. The caller owns
/// persistence and supplies the minimum capacity and existing role titles.
class TeamnaRoleEditor extends StatefulWidget {
  const TeamnaRoleEditor({
    super.key,
    required this.onSave,
    this.title = '',
    this.description = '',
    this.seats = 1,
    this.minimumSeats = 1,
    this.skills = const [],
    this.templates = const [],
    this.specializationIds = const {},
    this.existingTitles = const [],
    this.lockTitle = false,
    this.editing = false,
  });

  final String title;
  final String description;
  final int seats;
  final int minimumSeats;
  final List<ProjectSkillRequirement> skills;
  final List<SuggestedRoleTemplate> templates;
  final Set<String> specializationIds;
  final List<String> existingTitles;
  final bool lockTitle;
  final bool editing;

  /// Return an error message to retain the form after a failed save.
  final Future<String?> Function(
    String title,
    String description,
    int seats,
    List<ProjectSkillRequirement> skills,
  )
  onSave;

  @override
  State<TeamnaRoleEditor> createState() => _TeamnaRoleEditorState();
}

class _TeamnaRoleEditorState extends State<TeamnaRoleEditor> {
  late final _title = TextEditingController(text: widget.title);
  late final _description = TextEditingController(text: widget.description);
  late final _seats = TextEditingController(text: '${widget.seats}');
  final _search = TextEditingController();
  late final _skills = List<ProjectSkillRequirement>.of(widget.skills);
  bool _saving = false;
  String? _error;

  String _t(String en, String ar) =>
      Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _seats.dispose();
    _search.dispose();
    super.dispose();
  }

  void _addSkill(ProjectSkillRequirement skill) {
    if (_skills.any((s) => s.name.toLowerCase() == skill.name.toLowerCase())) {
      setState(
        () => _error = _t('Skill already added.', 'المهارة مضافة بالفعل.'),
      );
      return;
    }
    setState(() {
      _skills.add(skill);
      _search.clear();
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final title = _title.text.trim();
    final seats = int.tryParse(_seats.text.trim());
    if (title.isEmpty || seats == null || seats < widget.minimumSeats) {
      setState(
        () => _error = _t(
          'Enter a title and a valid seat count.',
          'أدخل اسم الدور وعدد مقاعد صالحاً.',
        ),
      );
      return;
    }
    if (widget.existingTitles.any(
      (s) => s.trim().toLowerCase() == title.toLowerCase(),
    )) {
      setState(
        () => _error = _t(
          'A role with this title already exists.',
          'يوجد دور بهذا الاسم بالفعل.',
        ),
      );
      return;
    }
    final pending = _search.text.trim();
    if (pending.isNotEmpty) {
      if (_skills.any((s) => s.name.toLowerCase() == pending.toLowerCase())) {
        setState(
          () => _error = _t('Skill already added.', 'المهارة مضافة بالفعل.'),
        );
        return;
      }
      _skills.add(ProjectSkillRequirement(name: pending, isCustom: true));
      _search.clear();
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final error = await widget.onSave(
        title,
        _description.text.trim(),
        seats,
        List<ProjectSkillRequirement>.of(_skills),
      );
      if (!mounted) return;
      if (error == null) {
        Navigator.of(context).pop();
      } else {
        setState(() {
          _saving = false;
          _error = error;
        });
      }
    } catch (error) {
      if (mounted)
        setState(() {
          _saving = false;
          _error = error.toString();
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final query = _search.text.trim().toLowerCase();
    final suggestions =
        MasterTrackCatalog.skills
            .where(
              (s) =>
                  s.isActive &&
                  !_skills.any(
                    (selected) =>
                        selected.name.toLowerCase() == s.name.toLowerCase(),
                  ) &&
                  (query.isEmpty || s.name.toLowerCase().contains(query)),
            )
            .toList()
          ..sort((a, b) {
            final ar = a.relatedSpecIds.any(widget.specializationIds.contains);
            final br = b.relatedSpecIds.any(widget.specializationIds.contains);
            return ar != br ? (ar ? -1 : 1) : a.name.compareTo(b.name);
          });
    return PopScope(
      canPop: !_saving,
      child: Dialog(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: colors.outline.withValues(alpha: 0.7)),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460, maxHeight: 680),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(
                          alpha: isDark ? 0.22 : 0.12,
                        ),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        widget.editing
                            ? Icons.edit_note_rounded
                            : Icons.person_add_alt_1_outlined,
                        color: colors.primary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.editing
                                ? _t('Edit role', 'تعديل الدور')
                                : _t('Add role', 'إضافة دور'),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _t(
                              'Configure title, seat capacity, and skills.',
                              'حدد الاسم والمقاعد والمهارات المطلوبة.',
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurface.withValues(alpha: 0.65),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Divider(height: 1, color: colors.outline.withValues(alpha: 0.6)),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!widget.editing && widget.templates.isNotEmpty) ...[
                          DropdownButtonFormField<SuggestedRoleTemplate>(
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: _t('Role template', 'قالب الدور'),
                              prefixIcon: const Icon(Icons.auto_awesome_outlined),
                            ),
                            items: [
                              for (final template in widget.templates)
                                DropdownMenuItem(
                                  value: template,
                                  child: Text(
                                    template.title,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: _saving
                                ? null
                                : (template) {
                                    if (template == null) return;
                                    setState(() {
                                      _title.text = template.title;
                                      _description.text = template.subtitle;
                                      _seats.text = '${template.defaultCount}';
                                      _skills
                                        ..clear()
                                        ..addAll(
                                          MasterTrackCatalog.skills
                                              .where(
                                                (s) => template.defaultSkillIds
                                                    .contains(s.id),
                                              )
                                              .map(
                                                (s) => ProjectSkillRequirement(
                                                  id: s.id,
                                                  name: s.name,
                                                ),
                                              ),
                                        );
                                      _search.clear();
                                      _error = null;
                                    });
                                  },
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextField(
                          controller: _title,
                          readOnly: widget.lockTitle,
                          enabled: !_saving,
                          decoration: InputDecoration(
                            labelText: _t('Role title', 'اسم الدور'),
                            prefixIcon: const Icon(Icons.badge_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _description,
                          enabled: !_saving,
                          minLines: 2,
                          maxLines: 4,
                          decoration: InputDecoration(
                            labelText: _t('Description', 'الوصف'),
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _seats,
                          enabled: !_saving,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: _t('Total seats', 'إجمالي المقاعد'),
                            prefixIcon: const Icon(Icons.event_seat_outlined),
                            helperText: _t(
                              'Minimum ${widget.minimumSeats}',
                              'الحد الأدنى ${widget.minimumSeats}',
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _t('Required skills', 'المهارات المطلوبة'),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (var i = 0; i < _skills.length; i++)
                          Container(
                            margin: const EdgeInsets.only(bottom: 7),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: colors.primary.withValues(
                                alpha: isDark ? 0.14 : 0.06,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: colors.outline.withValues(alpha: 0.65),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: _saving
                                        ? null
                                        : () => setState(() {
                                            final s = _skills[i];
                                            _skills[i] = s.copyWith(
                                              priority:
                                                  s.priority ==
                                                      SkillPriority.mustHave
                                                  ? SkillPriority.niceToHave
                                                  : SkillPriority.mustHave,
                                            );
                                          }),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _skills[i].name,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _skills[i].priority ==
                                                  SkillPriority.mustHave
                                              ? _t(
                                                  'Must have · tap to toggle',
                                                  'مطلوبة · اضغط للتبديل',
                                                )
                                              : _t(
                                                  'Nice to have · tap to toggle',
                                                  'مفضلة · اضغط للتبديل',
                                                ),
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color:
                                                    _skills[i].priority ==
                                                        SkillPriority.mustHave
                                                    ? colors.primary
                                                    : colors.onSurface
                                                          .withValues(
                                                            alpha: 0.65,
                                                          ),
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  tooltip: _t('Remove skill', 'إزالة المهارة'),
                                  onPressed: _saving
                                      ? null
                                      : () =>
                                            setState(() => _skills.removeAt(i)),
                                  icon: const Icon(Icons.close, size: 18),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 4),
                        TextField(
                          controller: _search,
                          enabled: !_saving,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            labelText: _t(
                              'Search or add skill',
                              'ابحث أو أضف مهارة',
                            ),
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: IconButton(
                              onPressed: _saving || query.isEmpty
                                  ? null
                                  : () => _addSkill(
                                      ProjectSkillRequirement(
                                        name: _search.text.trim(),
                                        isCustom: true,
                                      ),
                                    ),
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ),
                        ),
                        if (suggestions.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final s in suggestions.take(6))
                                ActionChip(
                                  visualDensity: VisualDensity.compact,
                                  backgroundColor: colors.primary.withValues(
                                    alpha: isDark ? 0.18 : 0.08,
                                  ),
                                  side: BorderSide(
                                    color: colors.primary.withValues(
                                      alpha: 0.22,
                                    ),
                                  ),
                                  label: Text(s.name),
                                  labelStyle: theme.textTheme.labelMedium
                                      ?.copyWith(
                                        color: colors.onSurface,
                                        fontWeight: FontWeight.w500,
                                      ),
                                  onPressed: _saving
                                      ? null
                                      : () => _addSkill(
                                          ProjectSkillRequirement(
                                            id: s.id,
                                            name: s.name,
                                          ),
                                        ),
                                ),
                            ],
                          ),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: colors.error.withValues(
                                alpha: isDark ? 0.20 : 0.10,
                              ),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: colors.error.withValues(alpha: 0.30),
                              ),
                            ),
                            child: Text(
                              _error!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Divider(height: 1, color: colors.outline.withValues(alpha: 0.6)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(context).pop(),
                        child: Text(_t('Cancel', 'إلغاء')),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: _saving ? null : _save,
                        child: Text(
                          _saving
                              ? _t('Saving…', 'جارٍ الحفظ…')
                              : _t('Save', 'حفظ'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
