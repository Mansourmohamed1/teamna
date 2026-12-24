import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/widgets/main_app_bar.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/core/utils/people_search_ranker.dart';
import 'package:t2mna/features/Explore/presentation/pages/project_details_screen.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/widgets/debounced_people_query.dart';
import 'package:t2mna/features/home/presentation/widgets/developer_network_card.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/profile/presentation/views/public_profile_view.dart';
import 'package:t2mna/features/project_chat/data/direct_chat_repository.dart';
import 'package:t2mna/features/project_chat/presentation/direct_chat_screen.dart';
import 'package:t2mna/features/project_workspace/data/datasources/workspace_management_remote_datasource.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_ui.dart';

enum _DiscoverTab { all, byRole, topSkills }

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

  final _query = DebouncedPeopleQuery();
  int _loadGeneration = 0;
  _DiscoverTab _activeTab = _DiscoverTab.all;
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
    _query.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _query.update(value);
  }

  void _clearSearch() {
    _searchController.clear();
    _onSearchChanged('');
  }

  void _resetFilters() {
    _clearSearch();
    setState(() {
      _selectedRole = 'All';
      _selectedSkill = 'All';
    });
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
    _loadGeneration++;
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
    final generation = _loadGeneration;
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection('users')
          .limit(_pageSize);
      if (_lastDoc != null) {
        query = query.startAfterDocument(_lastDoc!);
      }

      final snapshot = await query.get();
      if (!mounted || generation != _loadGeneration) return;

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
      if (!mounted || generation != _loadGeneration) return;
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

  Map<String, int> get _skillCounts {
    final counts = <String, int>{};
    for (final p in _people) {
      for (final s in p.skills) {
        counts.update(s, (v) => v + 1, ifAbsent: () => 1);
      }
    }
    final entries = counts.entries.toList()
      ..sort((a, b) {
        final cmp = b.value.compareTo(a.value);
        return cmp != 0 ? cmp : a.key.compareTo(b.key);
      });
    return Map<String, int>.fromEntries(entries.take(18));
  }

  List<String> get _availableSkills => ['All', ..._skillCounts.keys.take(11)];

  List<HomePersonRecommendation> _filteredPeople(String query) {
    final base = _people.where((p) {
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
      return true;
    }).toList();

    if (query.isEmpty) return base;
    return PeopleSearchRanker.rank<HomePersonRecommendation>(
      items: base,
      query: query,
      nameOf: (p) => p.displayName,
      secondaryFieldsOf: (p) => [p.primaryRole, ...p.skills],
    );
  }

  DeveloperNetworkCard _buildPersonCard(
    BuildContext context,
    HomePersonRecommendation person, {
    bool compact = false,
  }) {
    final canAct =
        person.userId.isNotEmpty && person.userId != _auth.currentUser?.uid;
    return DeveloperNetworkCard(
      person: person,
      compact: compact,
      onProfile: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PublicProfileView(userId: person.userId),
        ),
      ),
      onMessage: canAct
          ? () => DirectChatScreen.open(
              context,
              peerUid: person.userId,
              peerName: person.displayName,
              peerPhotoUrl: person.photoUrl,
            )
          : null,
      onInvite: canAct ? () => showInviteToProjectSheet(context, person) : null,
      onProjects: canAct
          ? () => _showApplyToPersonProjectsSheet(context, person)
          : null,
    );
  }

  Widget _buildLoadMoreFooter(bool ar) {
    String label(String en, String arabic) => ar ? arabic : en;
    final colors = Theme.of(context).colorScheme;
    final semantic = context.appColors;
    if (!_isLoadingMore && !_hasMore) return const SizedBox.shrink();
    if (_isLoadingMore) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 14.h),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: colors.primary,
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      child: Center(
        child: OutlinedButton.icon(
          onPressed: _loadMore,
          style: OutlinedButton.styleFrom(
            backgroundColor: semantic.surface,
            foregroundColor: colors.primary,
            side: BorderSide(color: colors.primary.withValues(alpha: 0.22)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSizes.radiusRound),
            ),
            padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 10.h),
          ),
          icon: const Icon(Icons.expand_more_rounded, size: 18),
          label: Text(
            label('Load more developers', 'تحميل المزيد من المطورين'),
            style: TextStyles.caption.copyWith(
              fontFamily: AppFonts.Poppins,
              color: colors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    String label(String en, String arabic) => ar ? arabic : en;
    final hasActiveFilters =
        _selectedRole != 'All' ||
        _selectedSkill != 'All' ||
        _searchController.text.trim().isNotEmpty;

    return TeamnaHomeBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          leadingWidth: 64,
          leading: Padding(
            padding: EdgeInsetsDirectional.only(start: 16.w),
            child: Center(
              child: Material(
                color: semantic.surface.withValues(alpha: 0.88),
                shape: CircleBorder(side: BorderSide(color: semantic.border)),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.maybePop(context),
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.arrow_back_rounded,
                      size: 20,
                      color: semantic.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label('Discover Developers', 'اكتشف المطورين'),
                style: TextStyles.subtitle.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: semantic.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 17.5.sp,
                ),
              ),
              Text(
                label(
                  'Connect, message & invite collaborators',
                  'تواصل مع المطورين وادعهم لمشاريعك',
                ),
                style: TextStyles.caption2.copyWith(
                  fontFamily: AppFonts.Poppins,
                  color: semantic.textSecondary,
                  fontSize: 10.5.sp,
                ),
              ),
            ],
          ),
          actions: [
            if (!_isLoading && _people.isNotEmpty)
              Padding(
                padding: EdgeInsetsDirectional.only(end: 16.w),
                child: Center(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: semantic.selectedSurface,
                      borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                      border: Border.all(
                        color: colors.primary.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Text(
                      '${_people.length}',
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: colors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.sp,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        body: MainAppBarContent(
          toolbarHeight: kToolbarHeight + 10,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: AppDesign.padding),
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _searchController,
                  builder: (context, value, _) => WorkspaceSearchField(
                    controller: _searchController,
                    query: value.text,
                    hintText: label(
                      'Search by name, role, or skill...',
                      'ابحث بالاسم أو الدور أو المهارة',
                    ),
                    onChanged: _onSearchChanged,
                  ),
                ),
              ),
              SizedBox(height: 12.h),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: AppDesign.padding),
                child: _DiscoverTabBar(
                  selected: _activeTab,
                  onSelected: (tab) => setState(() => _activeTab = tab),
                ),
              ),
              if (_activeTab == _DiscoverTab.all &&
                  (_availableRoles.length > 1 ||
                      _availableSkills.length > 1)) ...[
                SizedBox(height: 10.h),
                if (_availableRoles.length > 1)
                  _FilterChipRow(
                    prefixLabel: label('Role', 'الدور'),
                    items: _availableRoles,
                    selected: _selectedRole,
                    onSelected: (value) =>
                        setState(() => _selectedRole = value),
                  ),
                if (_availableSkills.length > 1) ...[
                  SizedBox(height: 6.h),
                  _FilterChipRow(
                    prefixLabel: label('Skill', 'المهارة'),
                    items: _availableSkills,
                    selected: _selectedSkill,
                    onSelected: (value) =>
                        setState(() => _selectedSkill = value),
                  ),
                ],
              ],
              SizedBox(height: 10.h),
              Expanded(
                child: ValueListenableBuilder<String>(
                  valueListenable: _query,
                  builder: (context, query, _) {
                    if (_isLoading) {
                      return const _DiscoverSkeletonList();
                    }
                    if (_errorMessage != null && _people.isEmpty) {
                      return Padding(
                        padding: EdgeInsets.all(AppDesign.padding),
                        child: Center(
                          child: WorkspaceErrorState(
                            title: label(
                              'Could Not Load Developers',
                              'تعذر تحميل المطورين',
                            ),
                            message: label(
                              'Please try again.',
                              'يرجى المحاولة مجدداً.',
                            ),
                            onRetry: _loadInitial,
                          ),
                        ),
                      );
                    }

                    final filtered = _filteredPeople(query);

                    return RefreshIndicator(
                      color: colors.primary,
                      backgroundColor: semantic.surface,
                      onRefresh: _loadInitial,
                      child: filtered.isEmpty
                          ? _buildEmptyState(ar, hasActiveFilters)
                          : switch (_activeTab) {
                              _DiscoverTab.all => _buildAllTab(
                                context,
                                filtered,
                                query,
                                ar,
                                hasActiveFilters,
                              ),
                              _DiscoverTab.byRole => _buildByRoleTab(
                                context,
                                filtered,
                                ar,
                              ),
                              _DiscoverTab.topSkills => _buildTopSkillsTab(
                                context,
                                filtered,
                                ar,
                              ),
                            },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool ar, bool hasActiveFilters) {
    String label(String en, String arabic) => ar ? arabic : en;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.all(AppDesign.padding),
      children: [
        SizedBox(height: 36.h),
        WorkspaceEmptyState(
          icon: _people.isEmpty
              ? Icons.people_outline_rounded
              : Icons.person_search_rounded,
          title: _people.isEmpty
              ? label('No developers available yet', 'لا يوجد مطورون متاحون بعد')
              : label('No matching developers', 'لا يوجد مطورون مطابقون'),
          subtitle: _people.isEmpty
              ? label(
                  'Public developer profiles will appear here.',
                  'ستظهر ملفات المطورين العامة هنا.',
                )
              : label(
                  'Try adjusting your search or role/skill filters.',
                  'جرّب تعديل البحث أو مرشحات الدور والمهارة.',
                ),
          actionLabel: hasActiveFilters
              ? label('Reset Filters', 'إعادة ضبط المرشحات')
              : null,
          onAction: hasActiveFilters ? _resetFilters : null,
        ),
        if (_hasMore) _buildLoadMoreFooter(ar),
      ],
    );
  }

  Widget _buildAllTab(
    BuildContext context,
    List<HomePersonRecommendation> filtered,
    String query,
    bool ar,
    bool hasActiveFilters,
  ) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    String label(String en, String arabic) => ar ? arabic : en;

    return ListView.separated(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        AppDesign.padding,
        2.h,
        AppDesign.padding,
        28.h,
      ),
      itemCount: filtered.length + 2,
      separatorBuilder: (_, index) =>
          SizedBox(height: index == 0 ? 10.h : 12.h),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Row(
            children: [
              Icon(
                query.isNotEmpty
                    ? Icons.auto_awesome_rounded
                    : Icons.groups_outlined,
                size: 15.sp,
                color: colors.primary,
              ),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  query.isNotEmpty
                      ? label(
                          '${filtered.length} ranked matches for "$query"',
                          '${filtered.length} نتيجة مرتبة لـ "$query"',
                        )
                      : label(
                          'Showing ${filtered.length} public developer${filtered.length == 1 ? '' : 's'}',
                          'عرض ${filtered.length} من ملفات المطورين العامة',
                        ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: semantic.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5.sp,
                  ),
                ),
              ),
              if (hasActiveFilters)
                TextButton(
                  onPressed: _resetFilters,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 4.h,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    label('Reset', 'إعادة ضبط'),
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: colors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 11.sp,
                    ),
                  ),
                ),
            ],
          );
        }
        if (index == filtered.length + 1) {
          return _buildLoadMoreFooter(ar);
        }
        return _buildPersonCard(context, filtered[index - 1]);
      },
    );
  }

  Widget _buildByRoleTab(
    BuildContext context,
    List<HomePersonRecommendation> filtered,
    bool ar,
  ) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final grouped = <String, List<HomePersonRecommendation>>{};
    for (final person in filtered) {
      final key = person.primaryRole.trim().isEmpty
          ? (ar ? 'تخصصات أخرى' : 'Other Roles')
          : person.primaryRole.trim();
      grouped.putIfAbsent(key, () => []).add(person);
    }
    final roleEntries = grouped.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));

    return ListView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        AppDesign.padding,
        4.h,
        AppDesign.padding,
        28.h,
      ),
      children: [
        for (var g = 0; g < roleEntries.length; g++) ...[
          if (g > 0) SizedBox(height: 18.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: semantic.selectedSurface.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(color: colors.primary.withValues(alpha: 0.14)),
            ),
            child: Row(
              children: [
                Icon(Icons.work_outline_rounded, size: 16.sp, color: colors.primary),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    roleEntries[g].key,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles.caption.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: semantic.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5.sp,
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                  decoration: BoxDecoration(
                    color: colors.primary,
                    borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                  ),
                  child: Text(
                    '${roleEntries[g].value.length}',
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: colors.onPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 10.5.sp,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 10.h),
          for (var i = 0; i < roleEntries[g].value.length; i++) ...[
            if (i > 0) SizedBox(height: 10.h),
            _buildPersonCard(context, roleEntries[g].value[i], compact: true),
          ],
        ],
        _buildLoadMoreFooter(ar),
      ],
    );
  }

  Widget _buildTopSkillsTab(
    BuildContext context,
    List<HomePersonRecommendation> filtered,
    bool ar,
  ) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final skills = _skillCounts;
    String label(String en, String arabic) => ar ? arabic : en;

    return ListView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        AppDesign.padding,
        4.h,
        AppDesign.padding,
        28.h,
      ),
      children: [
        if (skills.isNotEmpty)
          Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: semantic.surface.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(color: semantic.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.code_rounded, size: 16.sp, color: colors.primary),
                    SizedBox(width: 6.w),
                    Expanded(
                      child: Text(
                        label(
                          'Browse by popular skills',
                          'تصفح حسب أبرز المهارات',
                        ),
                        style: TextStyles.caption.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: semantic.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.sp,
                        ),
                      ),
                    ),
                    if (_selectedSkill != 'All')
                      TextButton(
                        onPressed: () => setState(() => _selectedSkill = 'All'),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.symmetric(horizontal: 6.w),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(label('Show all', 'عرض الكل')),
                      ),
                  ],
                ),
                SizedBox(height: 10.h),
                Wrap(
                  spacing: 7.w,
                  runSpacing: 7.h,
                  children: skills.entries.map((entry) {
                    final selected =
                        _selectedSkill.toLowerCase() == entry.key.toLowerCase();
                    return InkWell(
                      borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                      onTap: () => setState(
                        () => _selectedSkill = selected ? 'All' : entry.key,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 6.h,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? colors.primary
                              : semantic.selectedSurface,
                          borderRadius: BorderRadius.circular(
                            AppSizes.radiusRound,
                          ),
                          border: Border.all(
                            color: selected
                                ? colors.primary
                                : colors.primary.withValues(alpha: 0.14),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              entry.key,
                              style: TextStyles.caption2.copyWith(
                                fontFamily: AppFonts.Poppins,
                                color: selected
                                    ? colors.onPrimary
                                    : semantic.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 11.sp,
                              ),
                            ),
                            SizedBox(width: 5.w),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 5.5.w,
                                vertical: 1.h,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? colors.onPrimary.withValues(alpha: 0.22)
                                    : colors.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(
                                  AppSizes.radiusRound,
                                ),
                              ),
                              child: Text(
                                '${entry.value}',
                                style: TextStyles.caption2.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: selected
                                      ? colors.onPrimary
                                      : colors.primary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 9.5.sp,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        SizedBox(height: 14.h),
        Text(
          _selectedSkill == 'All'
              ? label('All matching developers', 'جميع المطورين المطابقين')
              : label(
                  'Developers skilled in $_selectedSkill (${filtered.length})',
                  'مطورون بمهارة $_selectedSkill (${filtered.length})',
                ),
          style: TextStyles.caption.copyWith(
            fontFamily: AppFonts.Poppins,
            color: semantic.textSecondary,
            fontWeight: FontWeight.w700,
            fontSize: 12.sp,
          ),
        ),
        SizedBox(height: 10.h),
        for (var i = 0; i < filtered.length; i++) ...[
          if (i > 0) SizedBox(height: 12.h),
          _buildPersonCard(context, filtered[i]),
        ],
        _buildLoadMoreFooter(ar),
      ],
    );
  }
}

class _DiscoverTabBar extends StatelessWidget {
  const _DiscoverTabBar({required this.selected, required this.onSelected});

  final _DiscoverTab selected;
  final ValueChanged<_DiscoverTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final tabs = [
      (_DiscoverTab.all, ar ? 'الكل' : 'All', Icons.groups_outlined),
      (_DiscoverTab.byRole, ar ? 'حسب الدور' : 'By Role', Icons.work_outline_rounded),
      (_DiscoverTab.topSkills, ar ? 'المهارات' : 'Top Skills', Icons.code_rounded),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: semantic.surface.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: semantic.border),
      ),
      child: Row(
        children: [
          for (final tab in tabs)
            Expanded(
              child: Semantics(
                selected: selected == tab.$1,
                button: true,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12.r),
                    onTap: () => onSelected(tab.$1),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: selected == tab.$1
                            ? colors.primary
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            tab.$3,
                            size: 15.sp,
                            color: selected == tab.$1
                                ? colors.onPrimary
                                : semantic.textSecondary,
                          ),
                          SizedBox(width: 5.w),
                          Flexible(
                            child: Text(
                              tab.$2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyles.caption2.copyWith(
                                fontFamily: AppFonts.Poppins,
                                color: selected == tab.$1
                                    ? colors.onPrimary
                                    : semantic.textPrimary,
                                fontWeight: selected == tab.$1
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                fontSize: 11.5.sp,
                              ),
                            ),
                          ),
                        ],
                      ),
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

class _DiscoverSkeletonList extends StatelessWidget {
  const _DiscoverSkeletonList();

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    return Skeletonizer(
      enabled: true,
      effect: AppTheme.shimmerEffect(context),
      containersColor: semantic.card,
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: AppDesign.padding),
        itemCount: 4,
        separatorBuilder: (_, _) => SizedBox(height: 12.h),
        itemBuilder: (_, _) => Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: semantic.card,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(color: semantic.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(radius: 23.r),
                  SizedBox(width: 12.w),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Developer Full Name'),
                        SizedBox(height: 4),
                        Text('Primary Role Title'),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10.h),
              const Text('Short developer summary describing experience.'),
              SizedBox(height: 8.h),
              const Wrap(
                spacing: 6,
                children: [Text('Skill A'), Text('Skill B'), Text('Skill C')],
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
    required this.prefixLabel,
    required this.items,
    required this.selected,
    required this.onSelected,
  });

  final String prefixLabel;
  final List<String> items;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final semantic = context.appColors;
    return SizedBox(
      height: 34.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: AppDesign.padding),
        itemCount: items.length + 1,
        separatorBuilder: (_, _) => SizedBox(width: 7.w),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Center(
              child: Padding(
                padding: EdgeInsetsDirectional.only(end: 2.w),
                child: Text(
                  prefixLabel,
                  style: TextStyles.caption2.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: semantic.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 10.5.sp,
                  ),
                ),
              ),
            );
          }
          final item = items[index - 1];
          final isSelected = item == selected;
          return ChoiceChip(
            label: Text(item),
            selected: isSelected,
            showCheckmark: false,
            onSelected: (_) => onSelected(item),
            selectedColor: colors.primary,
            backgroundColor: semantic.surface.withValues(alpha: 0.90),
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: const VisualDensity(horizontal: -2, vertical: -2),
            labelStyle: TextStyles.caption2.copyWith(
              fontFamily: AppFonts.Poppins,
              color: isSelected ? colors.onPrimary : semantic.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 11.sp,
            ),
            side: BorderSide(
              color: isSelected ? colors.primary : semantic.border,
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

Future<void> showInviteToProjectSheet(
  BuildContext context,
  HomePersonRecommendation person,
) async {
  final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  if (uid.isEmpty || uid == person.userId) return;

  final firestore = FirebaseFirestore.instance;
  final messenger = ScaffoldMessenger.of(context);
  final inviteDs = WorkspaceManagementRemoteDataSourceImpl(
    firestore: firestore,
  );

  final projects = firestore
      .collection('projects')
      .where('createdByUserId', isEqualTo: uid)
      .get();
  final invitationKeys = <String, String>{};
  var sending = false;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    enableDrag: false,
    builder: (sheetCtx) => StatefulBuilder(
      builder: (sheetCtx, setSheetState) => PopScope(
        canPop: !sending,
        child: SafeArea(
          child: FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
            future: projects,
            builder: (ctx, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Could not load your projects.'),
                );
              }
              final eligible = (snapshot.data?.docs ?? const []).where((doc) {
                final d = doc.data();
                final project = ProjectWorkspaceModel.fromMap({
                  ...d,
                  'id': doc.id,
                });
                final status = project.status.trim().toLowerCase();
                return (status == 'published' || status == 'active') &&
                    project.allowFriendInvites &&
                    !project.members.containsKey(person.userId);
              }).toList();

              if (eligible.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No eligible projects available for invitations.',
                  ),
                );
              }

              return ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  Text(
                    'Invite ${person.displayName}',
                    style: Theme.of(ctx).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'The invitation will be sent in a direct message.',
                    style: TextStyle(color: ctx.appColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  ...eligible.map((doc) {
                    final data = doc.data();
                    final title =
                        (data['projectName'] ??
                                data['title'] ??
                                'Untitled Project')
                            .toString();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Material(
                        color: ctx.appColors.elevatedSurface,
                        borderRadius: BorderRadius.circular(14),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(color: ctx.appColors.border),
                          ),
                          enabled: !sending,
                          title: Text(
                            title,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            (data['domainId'] ?? data['domain'] ?? '')
                                .toString(),
                          ),
                          trailing: sending
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Icon(
                                  Icons.send_rounded,
                                  color: Theme.of(ctx).colorScheme.primary,
                                ),
                          onTap: () async {
                            if (sending) return;
                            setSheetState(() => sending = true);
                            try {
                              final chat = DirectChatRepositoryImpl(firestore);
                              final user = FirebaseAuth.instance.currentUser;
                              final name = user?.displayName?.trim();
                              final senderName = name == null || name.isEmpty
                                  ? 'T2MNA member'
                                  : name;
                              final conversation = await chat
                                  .getOrCreateConversation(
                                    currentUid: uid,
                                    currentName: senderName,
                                    currentPhoto: user?.photoURL,
                                    peerUid: person.userId,
                                    peerName: person.displayName,
                                    peerPhoto: person.photoUrl,
                                  );
                              final url = await inviteDs
                                  .createProjectInvitation(
                                    projectId: doc.id,
                                    actorId: uid,
                                    invitationType: 'general',
                                    roleTitle: 'Member',
                                    maxUses: 1,
                                    idempotencyKey: invitationKeys.putIfAbsent(
                                      doc.id,
                                      () => base64UrlEncode(
                                        List<int>.generate(
                                          24,
                                          (_) => Random.secure().nextInt(256),
                                        ),
                                      ).replaceAll('=', ''),
                                    ),
                                  );
                              final inviteId = Uri.tryParse(url)
                                  ?.queryParameters['inviteId'];
                              await chat.sendMessage(
                                conversationId: conversation.id,
                                senderId: uid,
                                senderName: senderName,
                                peerUid: person.userId,
                                text: 'T2MNA · Invitation to $title\n$url',
                                messageId: inviteId == null || inviteId.isEmpty
                                    ? null
                                    : 'project_invite_$inviteId',
                              );
                              if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                              if (messenger.mounted) {
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text('Invitation sent.'),
                                  ),
                                );
                              }
                            } catch (e) {
                              final message = e.toString().replaceFirst(
                                'Exception: ',
                                '',
                              );
                              if (message.contains(
                                'expired or is no longer active',
                              )) {
                                invitationKeys.remove(doc.id);
                              }
                              if (sheetCtx.mounted) {
                                setSheetState(() => sending = false);
                              }
                              if (messenger.mounted) {
                                messenger
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Could not send the invitation: $message',
                                      ),
                                    ),
                                  );
                              }
                            }
                          },
                        ),
                      ),
                    );
                  }),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

Future<void> _showApplyToPersonProjectsSheet(
  BuildContext context,
  HomePersonRecommendation person,
) async {
  final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  if (uid.isEmpty || uid == person.userId) return;

  final firestore = FirebaseFirestore.instance;
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetCtx) {
      return SafeArea(
        child: FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
          future: firestore
              .collection('projects')
              .where('createdByUserId', isEqualTo: person.userId)
              .get(),
          builder: (ctx, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Could not load projects.'),
              );
            }
            final eligible = (snapshot.data?.docs ?? const []).where((doc) {
              final d = doc.data();
              final project = ProjectWorkspaceModel.fromMap({
                ...d,
                'id': doc.id,
              });
              final status = project.status.trim().toLowerCase();
              return (status == 'published' || status == 'active') &&
                  project.effectiveRecruitmentStateAt(DateTime.now().toUtc()) ==
                      EffectiveRecruitmentState.open &&
                  (project.requiredRoles.isEmpty
                      ? project.totalOpenSeats > 0
                      : project.requiredRoles.values.any(
                          (role) => role.openSeats > 0,
                        )) &&
                  !project.members.containsKey(uid);
            }).toList();

            if (eligible.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  '${person.displayName} has no open projects accepting applications right now.',
                ),
              );
            }

            return ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Text(
                  'Open projects by ${person.displayName}',
                  style: Theme.of(ctx).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                ...eligible.map((doc) {
                  final data = doc.data();
                  final title =
                      (data['projectName'] ??
                              data['title'] ??
                              'Untitled Project')
                          .toString();
                  final project = ProjectWorkspaceModel.fromMap({
                    ...data,
                    'id': doc.id,
                  });
                  final openSeats = project.requiredRoles.isEmpty
                      ? project.totalOpenSeats
                      : project.requiredRoles.values.fold<int>(
                          0,
                          (count, role) =>
                              count + (role.openSeats > 0 ? role.openSeats : 0),
                        );
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: ctx.appColors.elevatedSurface,
                      borderRadius: BorderRadius.circular(14),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(color: ctx.appColors.border),
                        ),
                        title: Text(
                          title,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          openSeats > 0
                              ? '$openSeats open seat(s)'
                              : 'Tap to view details & apply',
                        ),
                        trailing: Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 16,
                          color: Theme.of(ctx).colorScheme.primary,
                        ),
                        onTap: () {
                          Navigator.pop(sheetCtx);
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ProjectDetailsScreen(projectId: doc.id),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        ),
      );
    },
  );
}
