import 'package:flutter/material.dart';
import 'package:t2mna/core/shared/project_image_resolver.dart';
import 'package:t2mna/core/shared/widgets/teamna_image_viewer.dart';

class ProfilePhotoPreview extends StatelessWidget {
  const ProfilePhotoPreview({
    super.key,
    required this.photoUrl,
    required this.child,
  });

  final String? photoUrl;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final url = ProjectImageResolver.sanitizeNetworkUrl(photoUrl);
    if (url == null) return child;
    return Semantics(
      button: true,
      label: Localizations.localeOf(context).languageCode == 'ar'
          ? 'عرض صورة الملف الشخصي'
          : 'View profile photo',
      child: GestureDetector(
        onTap: () => TeamnaImageViewer.open(context, [url]),
        child: child,
      ),
    );
  }
}
