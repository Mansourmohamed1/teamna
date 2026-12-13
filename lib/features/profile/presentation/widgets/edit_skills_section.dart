import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

class EditSkillsSection extends StatelessWidget {
  const EditSkillsSection({
    super.key,
    required this.skills,
    required this.onAddSkill,
    required this.onRemoveSkill,
  });

  final List<String> skills;
  final ValueChanged<String> onAddSkill;
  final ValueChanged<String> onRemoveSkill;

  Future<void> _showAddSkillDialog(BuildContext context) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _AddSkillDialog(existingSkills: skills),
    );

    if (result != null && result.isNotEmpty) {
      onAddSkill(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return WorkspaceSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WorkspaceSectionHeader(
            title: 'Skills',
            trailing: TextButton.icon(
              onPressed: () => _showAddSkillDialog(context),
              icon: Icon(Icons.add_rounded, size: 18.sp),
              label: const Text('Add Skill'),
            ),
          ),
          SizedBox(height: 8.h),
          if (skills.isEmpty)
            Text(
              'No skills added yet. Tap "Add Skill" to highlight your stack.',
              style: WorkspaceTokens.captionStyle(
                context: context,
                fontSize: 12.5.sp,
              ),
            )
          else
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: skills
                  .map(
                    (skill) => InputChip(
                      label: Text(
                        skill,
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryColor,
                        ),
                      ),
                      backgroundColor: AppColors.lightPurpleColor,
                      deleteIconColor: AppColors.primaryColor,
                      side: BorderSide.none,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      onDeleted: () => onRemoveSkill(skill),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }
}

class _AddSkillDialog extends StatefulWidget {
  const _AddSkillDialog({required this.existingSkills});

  final List<String> existingSkills;

  @override
  State<_AddSkillDialog> createState() => _AddSkillDialogState();
}

class _AddSkillDialogState extends State<_AddSkillDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _controller.text.trim();
    if (trimmed.isEmpty) {
      setState(() => _errorText = 'Please enter a skill');
      return;
    }
    final exists = widget.existingSkills.any(
      (s) => s.toLowerCase() == trimmed.toLowerCase(),
    );
    if (exists) {
      setState(() => _errorText = 'Skill already added');
      return;
    }
    Navigator.pop(context, trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Skill'),
      content: SingleChildScrollView(
        child: TextField(
          controller: _controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: 'e.g. Flutter, Firebase, REST APIs',
            errorText: _errorText,
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (_) => _submit(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(onPressed: _submit, child: const Text('Add')),
      ],
    );
  }
}
