import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/core/services/external_link_service.dart';
import 'package:t2mna/features/profile/data/datasources/profile_cv_service.dart';

class ProfileCvPanel extends StatefulWidget {
  const ProfileCvPanel({super.key, required this.uid, this.isOwner = false});
  final String uid;
  final bool isOwner;

  @override
  State<ProfileCvPanel> createState() => _ProfileCvPanelState();
}

class _ProfileCvPanelState extends State<ProfileCvPanel> {
  late final ProfileCvService _service = ProfileCvService();
  late Stream<Map<String, dynamic>?> _stream = _service.watch(widget.uid);
  String? _checkedId;
  Future<bool>? _availability;
  Future<String?>? _legacy;
  bool _busy = false;
  double? _progress;

  bool get _ar => Localizations.localeOf(context).languageCode == 'ar';
  String _t(String en, String ar) => _ar ? ar : en;

  @override
  void didUpdateWidget(covariant ProfileCvPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid) {
      _stream = _service.watch(widget.uid);
      _checkedId = null;
      _availability = null;
      _legacy = null;
    }
  }

  Future<bool> _checkAvailability(String id) {
    if (_checkedId != id) {
      _checkedId = id;
      _availability = _service.exists(widget.uid, id);
    }
    return _availability!;
  }

  void _feedback(bool success) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            success
                ? _t(
                    'CV updated successfully.',
                    'تم تحديث السيرة الذاتية بنجاح.',
                  )
                : _t(
                    'Could not complete the CV action. Please try again.',
                    'تعذر إكمال العملية. حاول مجدداً.',
                  ),
          ),
        ),
      );
  }

  Future<void> _upload() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (!mounted || files.isEmpty || files.single.path == null) return;
      final selected = files.single;
      await _service.upload(File(selected.path!), selected.name, (progress) {
        if (mounted) setState(() => _progress = progress);
      });
      _legacy = null;
      _feedback(true);
    } catch (_) {
      _feedback(false);
    } finally {
      if (mounted)
        setState(() {
          _busy = false;
          _progress = null;
        });
    }
  }

  Future<void> _visibility(bool members) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _service.setVisibility(members);
      _feedback(true);
    } catch (_) {
      _feedback(false);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_t('Remove CV?', 'حذف السيرة الذاتية؟')),
        content: Text(
          _t(
            'Visitors will no longer be able to access it.',
            'لن يتمكن الزوار من الوصول إليها بعد الآن.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_t('Cancel', 'إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(_t('Remove', 'حذف')),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _busy) return;
    setState(() => _busy = true);
    try {
      await _service.remove();
      _feedback(true);
    } catch (_) {
      _feedback(false);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(String id) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _service.open(widget.uid, id);
    } catch (_) {
      _feedback(false);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _removeLegacy() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_t('Remove the old CV link?', 'حذف رابط السيرة السابق؟')),
        content: Text(
          _t(
            'This removes the saved link from your profile.',
            'سيتم حذف الرابط المحفوظ من ملفك الشخصي.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_t('Cancel', 'إلغاء')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(_t('Remove', 'حذف')),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _busy) return;
    setState(() => _busy = true);
    try {
      await _service.removeLegacyReference();
      if (mounted) setState(() => _legacy = Future.value(null));
      _feedback(true);
    } catch (_) {
      _feedback(false);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Map<String, dynamic>?>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          if (!widget.isOwner) return const SizedBox.shrink();
          return TextButton(
            onPressed: () =>
                setState(() => _stream = _service.watch(widget.uid)),
            child: Text(_t('Retry loading CV', 'إعادة تحميل السيرة الذاتية')),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return widget.isOwner
              ? const LinearProgressIndicator()
              : const SizedBox.shrink();
        }
        final data = snapshot.data;
        final id = data?['fileId'];
        if (!widget.isOwner) {
          if (data?['visibility'] != 'members' || id is! String)
            return const SizedBox.shrink();
          return FutureBuilder<bool>(
            future: _checkAvailability(id),
            builder: (context, exists) => exists.data == true
                ? FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Theme.of(context)
                          .colorScheme
                          .primaryContainer,
                      foregroundColor: Theme.of(context)
                          .colorScheme
                          .onPrimaryContainer,
                    ),
                    onPressed: _busy ? null : () => _open(id),
                    icon: const Icon(Icons.download_rounded),
                    label: Text(_t('Download CV', 'تحميل السيرة الذاتية')),
                  )
                : const SizedBox.shrink(),
          );
        }
        final hasCv = id is String && id.isNotEmpty;
        if (!hasCv) _legacy ??= _service.legacyUrl();
        final colors = Theme.of(context).colorScheme;
        final isShared = data?['visibility'] == 'members';
        return Container(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.description_outlined,
                        size: 20,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _t('Curriculum vitae', 'السيرة الذاتية'),
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            hasCv
                                ? (data?['name'] ?? '').toString().trim().isEmpty
                                      ? _t(
                                          'PDF saved to your profile',
                                          'ملف PDF محفوظ في ملفك الشخصي',
                                        )
                                      : (data?['name'] ?? '').toString()
                                : _t(
                                    'Add a PDF to your professional profile',
                                    'أضف ملف PDF إلى ملفك المهني',
                                  ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: colors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    if (hasCv) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isShared
                              ? colors.primaryContainer
                              : colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isShared
                              ? _t('Members', 'للأعضاء')
                              : _t('Private', 'خاص'),
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: isShared
                                    ? colors.onPrimaryContainer
                                    : colors.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (!hasCv) ...[
                  const SizedBox(height: 8),
                  FutureBuilder<String?>(
                    future: _legacy,
                    builder: (context, snapshot) {
                      final url = snapshot.data;
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const LinearProgressIndicator();
                      }
                      if (url == null) {
                        return Text(
                          _t('No CV uploaded', 'لم يتم رفع سيرة ذاتية'),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colors.onSurfaceVariant),
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _t(
                              'Existing CV link. Replace it to manage private access.',
                              'رابط سيرة سابق. استبدله لإدارة الوصول الخاص.',
                            ),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Wrap(
                            children: [
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () =>
                                          ExternalLinkService.openWithFeedback(
                                            context,
                                            url,
                                          ),
                                child: Text(
                                  _t('Open existing link', 'فتح الرابط السابق'),
                                ),
                              ),
                              TextButton(
                                onPressed: _busy ? null : _removeLegacy,
                                child: Text(_t('Remove link', 'حذف الرابط')),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ],
                if (_busy) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: _progress),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.primaryContainer,
                        foregroundColor: colors.onPrimaryContainer,
                        minimumSize: const Size(0, 36),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: _busy ? null : _upload,
                      icon: const Icon(Icons.upload_file_outlined, size: 17),
                      label: Text(
                        hasCv
                            ? _t('Replace CV', 'استبدال السيرة')
                            : _t('Upload CV', 'رفع السيرة'),
                      ),
                    ),
                    if (hasCv)
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: _busy ? null : () => _open(id),
                        icon: const Icon(Icons.download_rounded, size: 17),
                        label: Text(_t('Download CV', 'تحميل السيرة الذاتية')),
                      ),
                    if (hasCv)
                      TextButton(
                        style: TextButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: _busy ? null : _remove,
                        child: Text(_t('Remove', 'حذف')),
                      ),
                  ],
                ),
                if (hasCv) ...[
                  const SizedBox(height: 6),
                  Divider(height: 1, color: colors.outlineVariant),
                  SwitchListTile.adaptive(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    visualDensity: const VisualDensity(vertical: -2),
                    title: Text(
                      _t(
                        'Share with signed-in members',
                        'المشاركة مع الأعضاء المسجلين',
                      ),
                    ),
                    subtitle: Text(
                      _t(
                        'Off keeps your CV private.',
                        'عند الإيقاف تبقى سيرتك خاصة.',
                      ),
                    ),
                    value: isShared,
                    onChanged: _busy ? null : _visibility,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
