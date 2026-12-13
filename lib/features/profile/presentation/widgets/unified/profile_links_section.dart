import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

class ProfileLinksSection extends StatelessWidget {
  const ProfileLinksSection({
    super.key,
    required this.profile,
    required this.onOpenUrl,
    this.extraLinks = const [],
    this.title = 'Links & Portfolio',
  });

  final UserProfileModel profile;
  final ValueChanged<String> onOpenUrl;
  final List<String> extraLinks;
  final String title;

  static IconData iconForLink(String title, String url) {
    final key = '${title.toLowerCase()} ${url.toLowerCase()}';
    if (key.contains('github')) return Icons.code_rounded;
    if (key.contains('linkedin')) return Icons.work_outline_rounded;
    if (key.contains('behance')) return Icons.palette_outlined;
    if (key.contains('dribbble')) return Icons.sports_basketball_outlined;
    if (key.contains('facebook')) return Icons.facebook_rounded;
    if (key.contains('instagram')) return Icons.camera_alt_outlined;
    if (key.contains('portfolio') || key.contains('blog')) {
      return Icons.language_rounded;
    }
    return Icons.link_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final entries = <_LinkEntry>[
      if (profile.githubUrl.trim().isNotEmpty)
        _LinkEntry('GitHub', profile.githubUrl.trim(), Icons.code_rounded),
      if (profile.linkedinUrl.trim().isNotEmpty)
        _LinkEntry(
          'LinkedIn',
          profile.linkedinUrl.trim(),
          Icons.work_outline_rounded,
        ),
      if (profile.portfolioUrl.trim().isNotEmpty)
        _LinkEntry(
          'Portfolio',
          profile.portfolioUrl.trim(),
          Icons.language_rounded,
        ),
      if (profile.behanceUrl.trim().isNotEmpty)
        _LinkEntry(
          'Behance',
          profile.behanceUrl.trim(),
          Icons.palette_outlined,
        ),
      if (profile.dribbbleUrl.trim().isNotEmpty)
        _LinkEntry(
          'Dribbble',
          profile.dribbbleUrl.trim(),
          Icons.sports_basketball_outlined,
        ),
      for (final link in profile.customLinks)
        if (link.url.trim().isNotEmpty)
          _LinkEntry(
            link.title.trim().isEmpty ? 'Website' : link.title.trim(),
            link.url.trim(),
            iconForLink(link.title, link.url),
          ),
      for (final url in extraLinks)
        if (url.trim().isNotEmpty)
          _LinkEntry(
            CustomProfileLink.inferTitle(url.trim()),
            url.trim(),
            iconForLink('', url.trim()),
          ),
    ];

    if (entries.isEmpty) return const SizedBox.shrink();

    return WorkspaceSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WorkspaceSectionHeader(title: title),
          SizedBox(height: 10.h),
          ...entries.map(
            (entry) => Padding(
              padding: EdgeInsets.only(bottom: 8.h),
              child: InkWell(
                borderRadius: BorderRadius.circular(12.r),
                onTap: () => onOpenUrl(entry.url),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: semantic.inputBackground,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(7.w),
                        decoration: BoxDecoration(
                          color: AppColors.lightPurpleColor,
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Icon(
                          entry.icon,
                          size: 16.sp,
                          color: AppColors.primaryColor,
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.label,
                              style: WorkspaceTokens.bodyStyle(
                                context: context,
                                fontSize: 12.5.sp,
                              ).copyWith(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              entry.url,
                              style: WorkspaceTokens.captionStyle(
                                context: context,
                                fontSize: 11.5.sp,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.open_in_new_rounded,
                        size: 16.sp,
                        color: AppColors.primaryColor,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkEntry {
  const _LinkEntry(this.label, this.url, this.icon);
  final String label;
  final String url;
  final IconData icon;
}
