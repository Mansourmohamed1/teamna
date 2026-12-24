import 'dart:io';

import 'package:flutter/material.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/services/external_link_service.dart';
import 'package:t2mna/core/services/upload/media_upload_service.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/create_team/presentation/widgets/project_cover_upload_card.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

/// A full-page editor. Only changed fields are returned to the existing update flow.
class ProjectInformationEditor extends StatefulWidget {
  const ProjectInformationEditor({
    super.key,
    required this.project,
    required this.onSave,
    this.uploadService,
    this.imagePickerOverride,
  });

  final ProjectWorkspaceModel project;
  final Future<bool> Function(Map<String, dynamic> changes) onSave;
  final MediaUploadService? uploadService;
  final Future<String?> Function()? imagePickerOverride;

  @override
  State<ProjectInformationEditor> createState() =>
      _ProjectInformationEditorState();
}

class _ProjectInformationEditorState extends State<ProjectInformationEditor> {
  late final _name = TextEditingController(text: widget.project.projectName);
  late final _description = TextEditingController(
    text: widget.project.problemStatement,
  );
  late final _domain = TextEditingController(text: widget.project.domainId);
  late final _url = TextEditingController(text: widget.project.projectUrl);
  final _form = GlobalKey<FormState>();
  String? _localPath;
  String? _uploadedPath;
  String? _uploadedUrl;
  bool _removeImage = false;
  bool _saving = false;
  bool _confirmingDiscard = false;
  double? _progress;
  String? _error;

  String _t(String en, String ar) =>
      Localizations.localeOf(context).languageCode == 'ar' ? ar : en;

  bool get _dirty =>
      _name.text.trim() != widget.project.projectName.trim() ||
      _description.text.trim() != widget.project.problemStatement.trim() ||
      _domain.text.trim() != widget.project.domainId.trim() ||
      _url.text.trim() != widget.project.projectUrl.trim() ||
      _localPath != null ||
      (_removeImage && widget.project.coverImageUrl != null);

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _domain.dispose();
    _url.dispose();
    super.dispose();
  }

  Future<void> _cancel() async {
    if (_saving || _confirmingDiscard) return;
    if (_dirty) {
      _confirmingDiscard = true;
      final discard = await WorkspaceConfirmationDialog.show(
        context,
        title: _t('Discard changes?', 'تجاهل التغييرات؟'),
        message: _t(
          'Your unsaved edits will be lost.',
          'ستفقد التعديلات غير المحفوظة.',
        ),
        confirmLabel: _t('Discard', 'تجاهل'),
        cancelLabel: _t('Keep editing', 'متابعة التعديل'),
        isDestructive: true,
        icon: Icons.edit_off_outlined,
      );
      _confirmingDiscard = false;
      if (!mounted || !discard) return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _save() async {
    if (_saving || !_dirty || !(_form.currentState?.validate() ?? false))
      return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final changes = <String, dynamic>{};
      void addChanged(String key, String value, String original) {
        if (value.trim() != original.trim()) changes[key] = value.trim();
      }

      addChanged('projectName', _name.text, widget.project.projectName);
      addChanged(
        'problemStatement',
        _description.text,
        widget.project.problemStatement,
      );
      addChanged('domainId', _domain.text, widget.project.domainId);
      addChanged('projectUrl', _url.text, widget.project.projectUrl);
      final path = _localPath;
      if (path != null) {
        if (_uploadedPath != path || _uploadedUrl == null) {
          final service = widget.uploadService;
          if (service == null) throw StateError('Image upload unavailable');
          final uploaded = await service.uploadFile(
            file: File(path),
            fileType: UploadFileType.image,
            folder: 't2mna/project_covers',
            onProgress: (value) {
              if (mounted) setState(() => _progress = value);
            },
          );
          _uploadedPath = path;
          _uploadedUrl = uploaded;
        }
        changes['coverImage'] = _uploadedUrl;
      } else if (_removeImage && widget.project.coverImageUrl != null) {
        changes['coverImage'] = null;
      }
      if (!mounted) return;
      final saved = await widget.onSave(changes);
      if (!mounted) return;
      if (saved) {
        Navigator.of(context).pop(changes);
      } else {
        setState(
          () => _error = _t(
            'Could not save changes. Please try again.',
            'تعذر حفظ التغييرات. حاول مرة أخرى.',
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = _t(
            'Could not save changes or upload the image. Please try again.',
            'تعذر حفظ التغييرات أو رفع الصورة. حاول مرة أخرى.',
          ),
        );
      }
    } finally {
      if (mounted)
        setState(() {
          _saving = false;
          _progress = null;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PopScope(
      canPop: !_saving && !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _cancel();
      },
      child: TeamnaHomeBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              tooltip: _t('Cancel', 'إلغاء'),
              icon: const Icon(Icons.close_rounded),
              onPressed: _saving ? null : _cancel,
            ),
            title: Text(
              _t('Edit project information', 'تعديل معلومات المشروع'),
              style: WorkspaceTokens.headingStyle(
                context: context,
                fontSize: 17.5.sp,
              ),
            ),
          ),
          body: SafeArea(
            child: Form(
              key: _form,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 24.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _t(
                            'Update the details people see across T2MNA.',
                            'حدّث المعلومات التي تظهر للأعضاء في تمنا.',
                          ),
                          style: WorkspaceTokens.captionStyle(
                            context: context,
                            fontSize: 12.5.sp,
                          ),
                        ),
                        SizedBox(height: 14.h),
                        ProjectCoverUploadCard(
                          domain: _domain.text,
                          projectName: _name.text,
                          remoteImageUrl: widget.project.coverImageUrl,
                          localImagePath: _localPath,
                          removeCoverImage: _removeImage,
                          uploadProgress: _progress,
                          isBusy: _saving,
                          imagePickerOverride: widget.imagePickerOverride,
                          onImageSelected: (path) => setState(() {
                            _localPath = path;
                            _removeImage = false;
                          }),
                          onRemoveImage: () => setState(() {
                            _localPath = null;
                            _removeImage = true;
                          }),
                        ),
                        SizedBox(height: 16.h),
                        WorkspaceSurface(
                          padding: EdgeInsets.all(16.w),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              WorkspaceSectionHeader(
                                title: _t('Project identity', 'هوية المشروع'),
                                subtitle: _t(
                                  'Clear title and concise problem summary.',
                                  'عنوان واضح ووصف مختصر للمشروع.',
                                ),
                              ),
                              SizedBox(height: 14.h),
                              TextFormField(
                                controller: _name,
                                enabled: !_saving,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  labelText: _t('Project name', 'اسم المشروع'),
                                  prefixIcon: const Icon(
                                    Icons.rocket_launch_outlined,
                                  ),
                                ),
                                validator: (value) =>
                                    (value ?? '').trim().isEmpty
                                    ? _t(
                                        'Enter a project name.',
                                        'أدخل اسم المشروع.',
                                      )
                                    : null,
                              ),
                              SizedBox(height: 14.h),
                              TextFormField(
                                controller: _description,
                                enabled: !_saving,
                                minLines: 4,
                                maxLines: 8,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  labelText: _t('Description', 'الوصف'),
                                  alignLabelWithHint: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 16.h),
                        WorkspaceSurface(
                          padding: EdgeInsets.all(16.w),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              WorkspaceSectionHeader(
                                title: _t(
                                  'Category & links',
                                  'التصنيف والروابط',
                                ),
                                subtitle: _t(
                                  'Helps teammates discover your project.',
                                  'يساعد الأعضاء في اكتشاف مشروعك.',
                                ),
                              ),
                              SizedBox(height: 14.h),
                              TextFormField(
                                controller: _domain,
                                enabled: !_saving,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  labelText: _t('Domain', 'المجال'),
                                  prefixIcon: const Icon(
                                    Icons.category_outlined,
                                  ),
                                ),
                              ),
                              SizedBox(height: 10.h),
                              Wrap(
                                spacing: 7.w,
                                runSpacing: 7.h,
                                children: [
                                  for (final domain in const [
                                    'EdTech',
                                    'Health',
                                    'Transport',
                                    'E-commerce',
                                    'Social',
                                    'FinTech',
                                  ])
                                    ChoiceChip(
                                      label: Text(domain),
                                      selected: _domain.text == domain,
                                      labelStyle: WorkspaceTokens.captionStyle(
                                        context: context,
                                        color: _domain.text == domain
                                            ? colors.primary
                                            : semantic.textPrimary,
                                        fontWeight: _domain.text == domain
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                      onSelected: _saving
                                          ? null
                                          : (_) => setState(
                                              () => _domain.text = domain,
                                            ),
                                    ),
                                ],
                              ),
                              SizedBox(height: 14.h),
                              TextFormField(
                                controller: _url,
                                enabled: !_saving,
                                keyboardType: TextInputType.url,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  labelText: _t(
                                    'Project URL (optional)',
                                    'رابط المشروع (اختياري)',
                                  ),
                                  prefixIcon: const Icon(Icons.link_rounded),
                                ),
                                validator: (value) {
                                  final raw = (value ?? '').trim();
                                  return raw.isNotEmpty &&
                                          ExternalLinkService.normalizeAndValidate(
                                                raw,
                                              ) ==
                                              null
                                      ? _t(
                                          'Enter a valid HTTP or HTTPS URL.',
                                          'أدخل رابط HTTP أو HTTPS صالحاً.',
                                        )
                                      : null;
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: semantic.elevatedSurface,
              border: Border(top: BorderSide(color: semantic.border)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 12.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_error != null) ...[
                      Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 9.h,
                        ),
                        decoration: BoxDecoration(
                          color: semantic.error.withValues(
                            alpha: isDark ? 0.18 : 0.10,
                          ),
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: semantic.error.withValues(alpha: 0.28),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              size: 16.sp,
                              color: semantic.error,
                            ),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Text(
                                _error!,
                                style: WorkspaceTokens.captionStyle(
                                  context: context,
                                  color: semantic.error,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 10.h),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _saving ? null : _cancel,
                            style: OutlinedButton.styleFrom(
                              minimumSize: Size.fromHeight(46.h),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                            child: Text(_t('Cancel', 'إلغاء')),
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: FilledButton(
                            onPressed: _saving || !_dirty ? null : _save,
                            style: FilledButton.styleFrom(
                              minimumSize: Size.fromHeight(46.h),
                              backgroundColor: colors.primary,
                              foregroundColor: colors.onPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                            child: _saving
                                ? SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: colors.onPrimary,
                                    ),
                                  )
                                : Text(_t('Save changes', 'حفظ التغييرات')),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
