import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/services/external_link_service.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/create_team/presentation/widgets/custom_labeled_text_field.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/profile/presentation/widgets/unified/profile_links_section.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

class EditLinksSection extends StatelessWidget {
  const EditLinksSection({
    super.key,
    required this.githubController,
    required this.linkedinController,
    required this.customLinks,
    required this.onAddCustomLink,
    required this.onEditCustomLink,
    required this.onRemoveCustomLink,
    required this.urlValidator,
  });

  final TextEditingController githubController;
  final TextEditingController linkedinController;
  final List<CustomProfileLink> customLinks;
  final ValueChanged<CustomProfileLink> onAddCustomLink;
  final void Function(int index, CustomProfileLink updated) onEditCustomLink;
  final ValueChanged<int> onRemoveCustomLink;
  final FormFieldValidator<String> urlValidator;

  Future<void> _showLinkDialog(
    BuildContext context, {
    CustomProfileLink? initial,
    int? index,
  }) async {
    final result = await showDialog<CustomProfileLink>(
      context: context,
      builder: (_) => _CustomLinkDialog(initial: initial),
    );

    if (result != null) {
      if (index != null) {
        onEditCustomLink(index, result);
      } else {
        onAddCustomLink(result);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return WorkspaceSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WorkspaceSectionHeader(
            title: 'Social & Portfolio Links',
            trailing: TextButton.icon(
              onPressed: () => _showLinkDialog(context),
              icon: Icon(Icons.add_link_rounded, size: 18.sp),
              label: const Text('Add Link'),
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            'GitHub and LinkedIn are optional. Add any other links you want to share.',
            style: WorkspaceTokens.captionStyle(
              context: context,
              fontSize: 12.sp,
            ),
          ),
          SizedBox(height: 12.h),
          CustomLabeledTextField(
            label: 'GitHub (Optional)',
            hintText: 'https://github.com/username',
            controller: githubController,
            validator: urlValidator,
          ),
          SizedBox(height: 12.h),
          CustomLabeledTextField(
            label: 'LinkedIn (Optional)',
            hintText: 'https://linkedin.com/in/username',
            controller: linkedinController,
            validator: urlValidator,
          ),
          if (customLinks.isNotEmpty) ...[
            SizedBox(height: 14.h),
            Text(
              'Custom Links',
              style: WorkspaceTokens.bodyStyle(
                context: context,
                fontSize: 12.5.sp,
              ).copyWith(fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 8.h),
            ...customLinks.asMap().entries.map((entry) {
              final idx = entry.key;
              final link = entry.value;
              return Container(
                margin: EdgeInsets.only(bottom: 8.h),
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: AppColors.accentColor.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Row(
                  children: [
                    Icon(
                      ProfileLinksSection.iconForLink(link.title, link.url),
                      size: 18.sp,
                      color: AppColors.primaryColor,
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            link.title,
                            style: WorkspaceTokens.bodyStyle(
                              context: context,
                              fontSize: 12.5.sp,
                            ).copyWith(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            link.url,
                            style: WorkspaceTokens.captionStyle(
                              context: context,
                              fontSize: 11.sp,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.edit_outlined, size: 18.sp),
                      onPressed: () =>
                          _showLinkDialog(context, initial: link, index: idx),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 18.sp,
                        color: AppColors.redColor,
                      ),
                      onPressed: () => onRemoveCustomLink(idx),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _CustomLinkDialog extends StatefulWidget {
  const _CustomLinkDialog({this.initial});

  final CustomProfileLink? initial;

  @override
  State<_CustomLinkDialog> createState() => _CustomLinkDialogState();
}

class _CustomLinkDialogState extends State<_CustomLinkDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _urlController;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initial?.title ?? '');
    _urlController = TextEditingController(text: widget.initial?.url ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  void _submit() {
    final rawUrl = _urlController.text.trim();
    final normalized = ExternalLinkService.normalizeAndValidate(rawUrl);
    if (normalized == null) {
      setState(() => _errorText = 'Enter a valid URL');
      return;
    }
    final title = _titleController.text.trim().isEmpty
        ? CustomProfileLink.inferTitle(normalized.toString())
        : _titleController.text.trim();
    Navigator.pop(
      context,
      CustomProfileLink(title: title, url: normalized.toString()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initial == null ? 'Add Custom Link' : 'Edit Link'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _titleController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Title / Platform',
                hintText: 'e.g. Portfolio, Behance, Facebook, Blog',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 12.h),
            TextField(
              controller: _urlController,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: 'URL',
                hintText: 'https://...',
                errorText: _errorText,
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(widget.initial == null ? 'Add' : 'Save'),
        ),
      ],
    );
  }
}
