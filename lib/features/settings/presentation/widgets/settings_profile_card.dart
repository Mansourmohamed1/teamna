import 'package:t2mna/core/shared/widgets/app_loading_indicator.dart';
import 'package:t2mna/core/shared/widgets/profile_photo_preview.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:t2mna/core/theme/app_theme.dart';

import 'package:t2mna/features/profile/data/datasources/profile_firebase_datasource.dart';

class SettingsProfileCard extends StatefulWidget {
  const SettingsProfileCard({super.key});

  @override
  State<SettingsProfileCard> createState() => _SettingsProfileCardState();
}

class _SettingsProfileCardState extends State<SettingsProfileCard> {
  final ProfileFirebaseDataSource _dataSource = ProfileFirebaseDataSource();

  String _name = 'Loading...';
  String _email = '';
  String? _photoUrl;
  bool _isLoading = true;
  bool _isVerified = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final data = await _dataSource.getProfileData();
      final currentUser = FirebaseAuth.instance.currentUser;

      if (!mounted) return;

      setState(() {
        _name =
            (data?['fullName'] ??
                    data?['name'] ??
                    currentUser?.displayName ??
                    'User')
                .toString();

        _email = (data?['email'] ?? currentUser?.email ?? '').toString();

        _photoUrl = (data?['photoUrl'] ?? data?['profileImage'])?.toString();
        _isVerified =
            data?['verificationStatus']?.toString().toLowerCase() == 'verified';

        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      final currentUser = FirebaseAuth.instance.currentUser;

      setState(() {
        _name = currentUser?.displayName ?? 'User';
        _email = currentUser?.email ?? '';
        _isLoading = false;
      });

      debugPrint('Settings profile loading error: $e');
    }
  }

  String _buildInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) return 'U';

    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }

    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final hasPhoto = _photoUrl != null && _photoUrl!.isNotEmpty;
    final semantic = Theme.of(context).extension<AppSemanticColors>()!;

    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: semantic.surface,
        border: Border.all(color: semantic.border),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: semantic.overlay.withValues(alpha: 0.05),
            blurRadius: 7,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          ProfilePhotoPreview(
            photoUrl: _photoUrl,
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFE3DCFB),
                borderRadius: BorderRadius.circular(22),
              ),
              clipBehavior: Clip.antiAlias,
              child: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: const AppLoadingIndicator(),
                    )
                  : hasPhoto
                  ? CachedNetworkImage(
                      imageUrl: _photoUrl!,
                      fit: BoxFit.cover,
                      width: 44,
                      height: 44,
                      errorWidget: (_, __, ___) => Center(
                        child: Text(
                          _buildInitials(_name),
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    )
                  : Text(
                      _buildInitials(_name),
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: semantic.textPrimary,
                  ),
                ),
                Text(
                  _email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 12,
                    color: semantic.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (_isVerified)
            Container(
              height: 24,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFD9F2EA),
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle, size: 13, color: Color(0xFF1B7A65)),
                  SizedBox(width: 4),
                  Text(
                    'Verified',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      color: Color(0xFF1B7A65),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
