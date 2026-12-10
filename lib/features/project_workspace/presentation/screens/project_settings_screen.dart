import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_management_cubit.dart';

class ProjectSettingsScreen extends StatefulWidget {
  const ProjectSettingsScreen({
    super.key,
    required this.project,
    required this.isLeader,
    required this.onOpenHandoffs,
  });
  final ProjectWorkspaceModel project;
  final bool isLeader;
  final VoidCallback onOpenHandoffs;
  @override
  State<ProjectSettingsScreen> createState() => _ProjectSettingsScreenState();
}

class _ProjectSettingsScreenState extends State<ProjectSettingsScreen> {
  late final _name = TextEditingController(text: widget.project.projectName);
  late final _statement = TextEditingController(
    text: widget.project.problemStatement,
  );
  late final _domain = TextEditingController(text: widget.project.domainId);
  late final _url = TextEditingController(text: widget.project.projectUrl);
  late String _status = widget.project.status.isEmpty
      ? 'draft'
      : widget.project.status;
  @override
  void dispose() {
    _name.dispose();
    _statement.dispose();
    _domain.dispose();
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.backgroundColor,
    appBar: AppBar(
      backgroundColor: AppColors.backgroundColor,
      scrolledUnderElevation: 0,
      title: const Text('Project settings'),
    ),
    body: BlocConsumer<WorkspaceManagementCubit, WorkspaceManagementState>(
      listener: (context, state) {
        final msg = state.error ?? state.successMessage;
        if (msg != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
          );
          context.read<WorkspaceManagementCubit>().clearFeedback();
        }
      },
      builder: (context, state) => ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
        children: [
          _Header(isLeader: widget.isLeader),
          const SizedBox(height: 16),
          if (widget.isLeader)
            _EditorCard(
              name: _name,
              statement: _statement,
              domain: _domain,
              url: _url,
              status: _status,
              onStatusChanged: (value) => setState(() => _status = value),
              saving: state.submitting,
              onSave: () {
                if (_name.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Project name is required.')),
                  );
                  return;
                }
                context.read<WorkspaceManagementCubit>().updateProject(
                  widget.project.id,
                  {
                    'projectName': _name.text.trim(),
                    'problemStatement': _statement.text.trim(),
                    'domainId': _domain.text.trim(),
                    'projectUrl': _url.text.trim(),
                    'status': _status,
                  },
                );
              },
            )
          else
            _InfoCard(project: widget.project),
          const SizedBox(height: 14),
          _SettingsGroup(
            title: 'Team and responsibilities',
            items: [
              _SettingItem(
                Icons.groups_2_outlined,
                'Team members',
                'View roles and project responsibilities',
                () => Navigator.pop(context),
              ),
              if (widget.isLeader)
                _SettingItem(
                  Icons.workspace_premium_outlined,
                  'Leadership transfer',
                  'Requires a trusted backend workflow; unavailable in this client.',
                  null,
                ),
              if (!widget.isLeader)
                _SettingItem(
                  Icons.exit_to_app_rounded,
                  'Request to leave',
                  'Submit a leave handoff before ending membership.',
                  () {
                    Navigator.pop(context);
                    widget.onOpenHandoffs();
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          _SettingsGroup(
            title: 'Project safety',
            items: [
              _SettingItem(
                Icons.archive_outlined,
                'Archive project',
                'Not available: no safe archive policy is implemented.',
                null,
              ),
              _SettingItem(
                Icons.delete_outline_rounded,
                'Delete project',
                'Not available: no safe deletion policy is implemented.',
                null,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.isLeader});
  final bool isLeader;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.primaryColor,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isLeader ? 'Manage this project' : 'Project information',
          style: TextStyles.title2.copyWith(color: Colors.white),
        ),
        const SizedBox(height: 4),
        Text(
          isLeader ? 'Changes are saved to this project only.' : 'Your membership and leave request are handled through project handoffs.',
          style: TextStyles.caption2.copyWith(
            color: Colors.white.withValues(alpha: .86),
            height: 1.4,
          ),
        ),
      ],
    ),
  );
}

class _EditorCard extends StatelessWidget {
  const _EditorCard({
    required this.name,
    required this.statement,
    required this.domain,
    required this.url,
    required this.status,
    required this.onStatusChanged,
    required this.saving,
    required this.onSave,
  });
  final TextEditingController name, statement, domain, url;
  final String status;
  final ValueChanged<String> onStatusChanged;
  final bool saving;
  final VoidCallback onSave;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: _box,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Project information',
          style: TextStyles.body.copyWith(color: AppColors.primaryColor),
        ),
        const SizedBox(height: 12),
        _field('Project name', name),
        _field('Problem statement', statement, maxLines: 4),
        _field('Domain', domain),
        _field('Project URL', url),
        DropdownButtonFormField<String>(
          initialValue: status,
          decoration: const InputDecoration(
            labelText: 'Project status',
            filled: true,
            fillColor: AppColors.backgroundColor,
          ),
          items: const ['draft', 'published', 'completed', 'archived']
              .map((item) => DropdownMenuItem(value: item, child: Text(item)))
              .toList(),
          onChanged: (value) {
            if (value != null) onStatusChanged(value);
          },
        ),
        const SizedBox(height: 12),
        const SizedBox(height: 6),
        FilledButton.icon(
          onPressed: saving ? null : onSave,
          icon: saving
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.save_outlined),
          label: const Text('Save project information'),
        ),
      ],
    ),
  );
  Widget _field(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 11),
    child: TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.backgroundColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    ),
  );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.project});
  final ProjectWorkspaceModel project;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: _box,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Project information',
          style: TextStyles.body.copyWith(color: AppColors.primaryColor),
        ),
        const SizedBox(height: 10),
        _row('Name', project.projectName),
        _row('Status', project.status),
        _row('Domain', project.domainId),
        if (project.projectUrl.isNotEmpty)
          _row('Project URL', project.projectUrl),
        if (project.problemStatement.isNotEmpty)
          _row('Description', project.problemStatement),
      ],
    ),
  );
  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 94,
          child: Text(
            label,
            style: TextStyles.caption2.copyWith(color: AppColors.greyColor),
          ),
        ),
        Expanded(
          child: Text(
            value.isEmpty ? 'Not provided' : value,
            style: TextStyles.caption2.copyWith(color: AppColors.primaryColor),
          ),
        ),
      ],
    ),
  );
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.items});
  final String title;
  final List<_SettingItem> items;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 5),
    decoration: _box,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Text(
            title,
            style: TextStyles.body.copyWith(color: AppColors.primaryColor),
          ),
        ),
        ...items.map(
          (item) => ListTile(
            leading: Icon(
              item.icon,
              color: item.onTap == null
                  ? AppColors.blurcl
                  : AppColors.primaryColor,
            ),
            title: Text(item.title),
            subtitle: Text(item.subtitle),
            trailing: item.onTap == null
                ? const Icon(Icons.lock_outline_rounded, size: 18)
                : const Icon(Icons.chevron_right_rounded),
            onTap: item.onTap,
          ),
        ),
      ],
    ),
  );
}

class _SettingItem {
  const _SettingItem(this.icon, this.title, this.subtitle, this.onTap);
  final IconData icon;
  final String title, subtitle;
  final VoidCallback? onTap;
}

final _box = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: AppColors.primaryColor.withValues(alpha: .08)),
);
