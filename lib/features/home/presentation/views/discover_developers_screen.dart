import 'package:t2mna/core/shared/widgets/app_loading_indicator.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/shared/widgets/main_app_bar.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/profile/presentation/views/public_profile_view.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

/// Paginated developer discovery screen backed by the Firestore `users`
/// collection. Excludes the current user and private profiles, and never
/// exposes contact details.
class DiscoverDevelopersScreen extends StatefulWidget {
  const DiscoverDevelopersScreen({super.key, this.firestore, this.auth});

  final FirebaseFirestore? firestore;
  final FirebaseAuth? auth;

  @override
  State<DiscoverDevelopersScreen> createState() =>
      _DiscoverDevelopersScreenState();
}

class _DiscoverDevelopersScreenState extends State<DiscoverDevelopersScreen> {
  static const int _pageSize = 15;

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<HomePersonRecommendation> _people = [];
  DocumentSnapshot<Map<String, dynamic>>? _lastDoc;

  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;

  String _query = '';
  String _selectedRole = 'All';
  String _selectedSkill = 'All';

  FirebaseFirestore get _firestore =>
      widget.firestore ?? FirebaseFirestore.instance;
  FirebaseAuth get _auth => widget.auth ?? FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadInitial();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 240 &&
        !_isLoading &&
        !_isLoadingMore &&
        _hasMore) {
      _loadMore();
    }
  }

  Future<void> _loadInitial() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _people.clear();
      _lastDoc = null;
      _hasMore = true;
    });

    await _fetchPage();
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);
    await _fetchPage();
  }

  Future<void> _fetchPage() async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection('users')
          .limit(_pageSize);
      if (_lastDoc != null) {
        query = query.startAfterDocument(_lastDoc!);
      }

      final snapshot = await query.get();
      if (!mounted) return;

      final currentUid = _auth.currentUser?.uid ?? '';
      final existingIds = _people.map((p) => p.userId).toSet();
      final added = <HomePersonRecommendation>[];

      for (final doc in snapshot.docs) {
        if (doc.id == currentUid || existingIds.contains(doc.id)) continue;
        final data = doc.data();
        if (_isPrivateProfile(data)) continue;

        final person = _mapUserDoc(doc.id, data);
        if (person != null) {
          existingIds.add(person.userId);
          added.add(person);
        }
      }

      setState(() {
        _people.addAll(added);
        _lastDoc = snapshot.docs.isNotEmpty ? snapshot.docs.last : _lastDoc;
        _hasMore = snapshot.docs.length == _pageSize;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
        _errorMessage = 'Could not load developers. Please try again.';
      });
    }
  }

  static bool _isPrivateProfile(Map<String, dynamic> data) {
    final visibility = (data['visibility'] ?? data['profileVisibility'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    return visibility == 'private' ||
        visibility == 'only me' ||
        data['isPrivate'] == true;
  }

  static HomePersonRecommendation? _mapUserDoc(
    String uid,
    Map<String, dynamic> data,
  ) {
    final name = (data['fullName'] ?? data['name'] ?? data['displayName'] ?? '')
        .toString()
        .trim();
    if (name.isEmpty) return null;

    final role = (data['role'] ?? data['discipline'] ?? data['track'] ?? '')
        .toString()
        .trim();
    final bio = (data['bio'] ?? '').toString().trim();
    final level = (data['level'] ?? '').toString().trim();
    final rawPhoto = (data['photoUrl'] ?? data['profileImage'] ?? '')
        .toString()
        .trim();
    final skills = _parseSkills(data['skills'] ?? data['techStack']);

    return HomePersonRecommendation(
      userId: uid,
      displayName: name,
      initials: _buildInitials(name),
      photoUrl: rawPhoto.isEmpty ? null : rawPhoto,
      primaryRole: role,
      skills: skills,
      bio: bio,
      experienceLevel: level,
    );
  }

  static List<String> _parseSkills(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .where((e) => e != null)
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  static String _buildInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'D';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  List<String> get _availableRoles {
    final roles = <String>{'All'};
    for (final p in _people) {
      if (p.primaryRole.isNotEmpty) roles.add(p.primaryRole);
    }
    return roles.toList();
  }

  List<String> get _availableSkills {
    final skills = <String>{'All'};
    for (final p in _people) {
      for (final s in p.skills) {
        skills.add(s);
        if (skills.length >= 12) return skills.toList();
      }
    }
    return skills.toList();
  }

  List<HomePersonRecommendation> get _filteredPeople {
    final q = _query.trim().toLowerCase();
    return _people.where((p) {
      if (_selectedRole != 'All' &&
          p.primaryRole.toLowerCase() != _selectedRole.toLowerCase()) {
        return false;
      }
      if (_selectedSkill != 'All' &&
          !p.skills.any(
            (s) => s.toLowerCase() == _selectedSkill.toLowerCase(),
          )) {
        return false;
      }
      if (q.isEmpty) return true;
      return [
        p.displayName,
        p.primaryRole,
        p.skills.join(' '),
      ].join(' ').toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredPeople;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final semantic = context.appColors;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        iconTheme: IconThemeData(color: context.appColors.icon),
        title: Text(
          'Discover Developers',
          style: TextStyles.subtitle.copyWith(
            fontFamily: AppFonts.Poppins,
            color: context.appColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: TeamnaHomeBackground(
        child: MainAppBarContent(
          toolbarHeight: kToolbarHeight,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: AppDesign.padding),
                child: WorkspaceSearchField(
                  controller: _searchController,
                  query: _query,
                  hintText: 'Search by name, role, or skill...',
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
              if (_availableRoles.length > 1) ...[
                SizedBox(height: 10.h),
                _FilterChipRow(
                  items: _availableRoles,
                  selected: _selectedRole,
                  onSelected: (value) => setState(() => _selectedRole = value),
                ),
              ],
              if (_availableSkills.length > 1) ...[
                SizedBox(height: 6.h),
                _FilterChipRow(
                  items: _availableSkills,
                  selected: _selectedSkill,
                  onSelected: (value) => setState(() => _selectedSkill = value),
                ),
              ],
              SizedBox(height: 10.h),
              Expanded(
                child: _isLoading
                    ? Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppDesign.padding,
                        ),
                        child: const WorkspaceLoadingSkeleton(itemCount: 4),
                      )
                    : _errorMessage != null && _people.isEmpty
                    ? Padding(
                        padding: EdgeInsets.all(AppDesign.padding),
                        child: Center(
                          child: WorkspaceErrorState(
                            title: 'Could Not Load Developers',
                            message: _errorMessage!,
                            onRetry: _loadInitial,
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        color: isDark
                            ? semantic.selected
                            : AppColors.primaryColor,
                        onRefresh: _loadInitial,
                        child: filtered.isEmpty
                            ? ListView(
                                padding: EdgeInsets.all(AppDesign.padding),
                                children: [
                                  SizedBox(height: 36.h),
                                  WorkspaceEmptyState(
                                    icon: Icons.people_outline_rounded,
                                    title: _people.isEmpty
                                        ? 'No developers available yet'
                                        : 'No matching developers',
                                    subtitle: _people.isEmpty
                                        ? 'Public developer profiles will appear here.'
                                        : 'Try adjusting your search or role/skill filters.',
                                    actionLabel: _people.isEmpty
                                        ? null
                                        : 'Reset Filters',
                                    onAction: _people.isEmpty
                                        ? null
                                        : () {
                                            _searchController.clear();
                                            setState(() {
                                              _query = '';
                                              _selectedRole = 'All';
                                              _selectedSkill = 'All';
                                            });
                                          },
                                  ),
                                ],
                              )
                            : ListView.separated(
                                controller: _scrollController,
                                padding: EdgeInsets.fromLTRB(
                                  AppDesign.padding,
                                  4.h,
                                  AppDesign.padding,
                                  28.h,
                                ),
                                itemCount:
                                    filtered.length +
                                    (_isLoadingMore || _hasMore ? 1 : 0),
                                separatorBuilder: (_, _) =>
                                    SizedBox(height: 12.h),
                                itemBuilder: (context, index) {
                                  if (index == filtered.length) {
                                    if (_isLoadingMore) {
                                      return Padding(
                                        padding: EdgeInsets.symmetric(
                                          vertical: 12.h,
                                        ),
                                        child: const Center(
                                          child: CircularProgressIndicator(),
                                        ),
                                      );
                                    }
                                    return Center(
                                      child: TextButton(
                                        onPressed: _loadMore,
                                        child: Text(
                                          'Load more developers',
                                          style: TextStyles.caption.copyWith(
                                            fontFamily: AppFonts.Poppins,
                                            color: AppColors.primaryColor,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                              ],
                            )
                          : ListView.separated(
                              controller: _scrollController,
                              padding: EdgeInsets.fromLTRB(
                                AppDesign.padding,
                                4.h,
                                AppDesign.padding,
                                28.h,
                              ),
                              itemCount:
                                  filtered.length +
                                  (_isLoadingMore || _hasMore ? 1 : 0),
                              separatorBuilder: (_, _) =>
                                  SizedBox(height: 12.h),
                              itemBuilder: (context, index) {
                                if (index == filtered.length) {
                                  if (_isLoadingMore) {
                                    return Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 12.h,
                                      ),
                                      child: const Center(
                                        child: const AppLoadingIndicator(),
                                      ),
                                    );
                                  }

                                  final person = filtered[index];
                                  return _DeveloperListCard(
                                    person: person,
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => PublicProfileView(
                                          userId: person.userId,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChipRow extends StatelessWidget {
  const _FilterChipRow({
    required this.items,
    required this.selected,
    required this.onSelected,
  });

  final List<String> items;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 34.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: AppDesign.padding),
        itemCount: items.length,
        separatorBuilder: (_, _) => SizedBox(width: 8.w),
        itemBuilder: (context, index) {
          final item = items[index];
          final isSelected = item == selected;
          return ChoiceChip(
            label: Text(item),
            selected: isSelected,
            onSelected: (_) => onSelected(item),
            selectedColor: AppColors.primaryColor,
            backgroundColor: Theme.of(context).colorScheme.surface,
            labelStyle: TextStyles.caption2.copyWith(
              fontFamily: AppFonts.Poppins,
              color: isSelected
                  ? Theme.of(context).colorScheme.onPrimary
                  : context.appColors.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 11.sp,
            ),
            side: BorderSide(
              color: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : context.appColors.border,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSizes.radiusRound),
            ),
          );
        },
      ),
    );
  }
}

class _DeveloperListCard extends StatelessWidget {
  const _DeveloperListCard({required this.person, required this.onTap});

  final HomePersonRecommendation person;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final semantic = context.appColors;
    return HomeGlassSurface(
      onTap: onTap,
      radius: 20.r,
      padding: EdgeInsets.all(14.w),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 50.w,
            height: 50.w,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isDark
                  ? semantic.selectedSurface
                  : AppColors.lightPurpleColor,
            ),
            alignment: Alignment.center,
            child: person.photoUrl == null
                ? Text(
                    person.initials,
                    style: TextStyles.caption.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: AppColors.primaryColor,
                      fontWeight: FontWeight.w700,
                    ),
                  )
                : CachedNetworkImage(
                    imageUrl: person.photoUrl!,
                    fit: BoxFit.cover,
                    width: 50.w,
                    height: 50.w,
                    errorWidget: (_, _, _) => Text(
                      person.initials,
                      style: TextStyles.caption.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: AppColors.primaryColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  person.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WorkspaceTokens.cardTitleStyle(
                    context: context,
                    fontSize: 14.5.sp,
                  ),
                ),
                if (person.primaryRole.isNotEmpty) ...[
                  SizedBox(height: 2.h),
                  Text(
                    person.primaryRole,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WorkspaceTokens.captionStyle(
                      context: context,
                      color: AppColors.primaryColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.5.sp,
                    ),
                  ),
                ],
                SizedBox(height: 5.h),
                Text(
                  person.effectiveBio,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: WorkspaceTokens.captionStyle(
                    context: context,
                    color: semantic.textSecondary,
                    fontSize: 11.5.sp,
                  ),
                ),
                if (person.skills.isNotEmpty) ...[
                  SizedBox(height: 8.h),
                  Wrap(
                    spacing: 6.w,
                    runSpacing: 5.h,
                    children: person.skills
                        .take(4)
                        .map((skill) => WorkspaceTagPill(label: skill))
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: 6.w),
          Icon(
            Icons.arrow_forward_ios_rounded,
            size: 13.sp,
            color: isDark ? semantic.selected : AppColors.primaryColor,
          ),
        ],
      ),
    );
  }
}
