import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_design.dart';
import 'package:t2mna/core/constants/app_fonts.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/core/services/deep_link_service.dart';
import 'package:t2mna/core/shared/project_image_resolver.dart';
import 'package:t2mna/core/shared/widgets/project_cover_image.dart';
import 'package:t2mna/core/shared/widgets/project_shared_components.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/features/Explore/domain/entities/explore_project_entity.dart';
import 'package:t2mna/features/Explore/presentation/widgets/project_leader_card.dart';
import 'package:t2mna/features/Explore/presentation/widgets/project_open_role_card.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';
import 'package:t2mna/features/leader_workspace/presentation/screens/leader_workspace_screen.dart';
import 'package:t2mna/features/profile/presentation/views/public_profile_view.dart';
import 'package:t2mna/features/project_workspace/data/datasources/workspace_management_remote_datasource.dart';
import 'package:t2mna/features/project_workspace/data/models/project_invitation_model.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/design_system/workspace_tokens.dart';

/// Public-first project invitation experience.
///
/// Security contract:
/// - Reads ONLY public project metadata, public `requiredRoles`, the specific
///   `invitations/{inviteId}` document (via `get`, never `list`), and minimal
///   public inviter/owner display fields (`fullName`, `photoUrl`, `role`,
///   `isVerified`).
/// - NEVER reads private workspace collections (`members`, `tasks`, `handoffs`,
///   `meetings`, `messages`, `applications`).
/// - Acceptance always executes through the trusted backend Cloud Function
///   via [WorkspaceManagementRemoteDataSource.acceptProjectInvitation].
class ProjectInvitationScreen extends StatefulWidget {
  const ProjectInvitationScreen({
    super.key,
    required this.projectId,
    required this.inviteId,
    this.firestore,
    this.auth,
    this.dataSource,
  });

  final String projectId;
  final String inviteId;
  final FirebaseFirestore? firestore;
  final FirebaseAuth? auth;
  final WorkspaceManagementRemoteDataSource? dataSource;

  @override
  State<ProjectInvitationScreen> createState() =>
      _ProjectInvitationScreenState();
}

enum _InviteViewState {
  loading,
  signedOut,
  ready,
  accepted,
  expired,
  revoked,
  exhausted,
  projectUnavailable,
  invalid,
  error,
}

class _PublicProfileSnippet {
  const _PublicProfileSnippet({
    required this.uid,
    required this.displayName,
    this.photoUrl,
    this.roleLabel = '',
    this.verified = false,
  });

  final String uid;
  final String displayName;
  final String? photoUrl;
  final String roleLabel;
  final bool verified;
}

class _ProjectInvitationScreenState extends State<ProjectInvitationScreen> {
  late final WorkspaceManagementRemoteDataSource _dataSource =
      widget.dataSource ?? WorkspaceManagementRemoteDataSourceImpl();
  FirebaseFirestore get _firestore =>
      widget.firestore ?? FirebaseFirestore.instance;
  FirebaseAuth get _auth => widget.auth ?? FirebaseAuth.instance;

  _InviteViewState _viewState = _InviteViewState.loading;
  bool _submitting = false;
  bool _openingWorkspace = false;
  String? _statusMessage;
  String? _actionError;

  ProjectInvitationModel? _invitation;
  ProjectWorkspaceModel? _publicProject;
  int _publicActiveMembers = 0;
  List<ExploreRoleEntity> _publicRoles = const [];
  _PublicProfileSnippet? _ownerSnippet;
  _PublicProfileSnippet? _inviterSnippet;

  bool get _ar => Localizations.localeOf(context).languageCode == 'ar';
  String _t(String en, String ar) => _ar ? ar : en;

  @override
  void initState() {
    super.initState();
    _loadInvitation();
  }

  Future<_PublicProfileSnippet?> _readPublicUser(String uid) async {
    final cleanUid = uid.trim();
    if (cleanUid.isEmpty) return null;
    try {
      final snap = await _firestore.collection('users').doc(cleanUid).get();
      if (!snap.exists || snap.data() == null) return null;
      final data = snap.data()!;
      final name = (data['fullName'] ?? data['displayName'] ?? data['name'] ?? '')
          .toString()
          .trim();
      final role = (data['roleAndCity'] ??
              data['primaryRole'] ??
              data['role'] ??
              data['trackTag'] ??
              '')
          .toString()
          .trim();
      final rawPhoto = (data['photoUrl'] ?? data['profileImage'] ?? '')
          .toString()
          .trim();
      return _PublicProfileSnippet(
        uid: cleanUid,
        displayName: name.isEmpty ? 'Teamna Member' : name,
        photoUrl: ProjectImageResolver.sanitizeNetworkUrl(rawPhoto),
        roleLabel: role,
        verified: data['isVerified'] == true,
      );
    } catch (_) {
      return null;
    }
  }

  List<ExploreRoleEntity> _mapPublicRoles(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final list = <ExploreRoleEntity>[];
    for (final doc in docs) {
      final data = doc.data();
      final title = (data['title'] ?? data['roleName'] ?? '').toString().trim();
      if (title.isEmpty) continue;
      final totalSeats = ((data['totalSeats'] ?? data['count']) as num?)?.toInt() ?? 1;
      final filledSeats = (data['filledSeats'] as num?)?.toInt() ?? 0;
      final filled = data['filled'] == true || (totalSeats > 0 && filledSeats >= totalSeats);
      final skillNames = ExploreRoleEntity.parseSkills(
        data['skills'] ?? data['skillRequirements'],
      );
      list.add(
        ExploreRoleEntity(
          id: doc.id,
          title: title,
          subtitle: (data['subtitle'] ?? '').toString().trim(),
          totalSeats: totalSeats,
          filledSeats: filledSeats,
          filled: filled,
          skills: skillNames,
          commitment: '',
        ),
      );
    }
    return list;
  }

  Future<void> _loadInvitation() async {
    final projectId = widget.projectId.trim();
    final inviteId = widget.inviteId.trim();
    if (projectId.isEmpty || inviteId.isEmpty) {
      setState(() {
        _viewState = _InviteViewState.invalid;
        _statusMessage = 'This invitation link is missing required details.';
      });
      return;
    }

    User? user;
    try {
      user = _auth.currentUser;
    } catch (_) {
      user = null;
    }

    // Firestore rules require authentication before reading projects/invitations.
    if (user == null) {
      setState(() {
        _viewState = _InviteViewState.signedOut;
        _statusMessage = null;
        _actionError = null;
      });
      return;
    }

    setState(() {
      _viewState = _InviteViewState.loading;
      _statusMessage = null;
      _actionError = null;
    });

    try {
      final projectSnap =
          await _firestore.collection('projects').doc(projectId).get();
      if (!projectSnap.exists || projectSnap.data() == null) {
        if (!mounted) return;
        setState(() {
          _viewState = _InviteViewState.projectUnavailable;
          _statusMessage =
              'This project is no longer available or has been removed.';
        });
        return;
      }

      final projectData = projectSnap.data()!;
      final rawActiveMembers = (projectData['activeMembers'] as num?)?.toInt();
      final project = ProjectWorkspaceModel.fromMap({
        ...projectData,
        'id': projectSnap.id,
      });
      _publicActiveMembers =
          rawActiveMembers ?? project.members.length;

      final inviteSnap = await _firestore
          .collection('projects')
          .doc(projectId)
          .collection('invitations')
          .doc(inviteId)
          .get();
      if (!inviteSnap.exists || inviteSnap.data() == null) {
        if (!mounted) return;
        setState(() {
          _publicProject = project;
          _viewState = _InviteViewState.invalid;
          _statusMessage = 'This invitation was not found or has been deleted.';
        });
        return;
      }

      final invitation = ProjectInvitationModel.fromMap(
        inviteSnap.id,
        inviteSnap.data()!,
      );

      // Load strictly public metadata in parallel (roles + owner/inviter display snippet).
      final results = await Future.wait([
        _firestore
            .collection('projects')
            .doc(projectId)
            .collection('requiredRoles')
            .get()
            .then((snap) => _mapPublicRoles(snap.docs))
            .catchError((_) => const <ExploreRoleEntity>[]),
        _readPublicUser(project.createdByUserId),
        invitation.createdBy.isNotEmpty &&
                invitation.createdBy != project.createdByUserId
            ? _readPublicUser(invitation.createdBy)
            : Future<_PublicProfileSnippet?>.value(null),
      ]);

      final roles = results[0] as List<ExploreRoleEntity>;
      final owner = results[1] as _PublicProfileSnippet?;
      final inviter = (results[2] as _PublicProfileSnippet?) ?? owner;

      final effectiveStatus =
          invitation.effectiveStatusAt(DateTime.now().toUtc());
      final projectStatus = project.status.trim().toLowerCase();

      // Replayed accept check: ask the trusted backend transaction to verify
      // whether this user already accepted this invitation.
      if (effectiveStatus == EffectiveInvitationStatus.accepted ||
          effectiveStatus == EffectiveInvitationStatus.exhausted) {
        try {
          await _dataSource.acceptProjectInvitation(
            projectId: projectId,
            inviteId: inviteId,
            actorId: user.uid,
          );
          if (!mounted) return;
          setState(() {
            _publicProject = project;
            _invitation = invitation;
            _publicRoles = roles;
            _ownerSnippet = owner;
            _inviterSnippet = inviter;
            _viewState = _InviteViewState.accepted;
            _statusMessage = 'You have already joined this project.';
          });
          return;
        } catch (_) {
          if (!mounted) return;
          setState(() {
            _publicProject = project;
            _invitation = invitation;
            _publicRoles = roles;
            _ownerSnippet = owner;
            _inviterSnippet = inviter;
            _viewState = _InviteViewState.exhausted;
            _statusMessage =
                'This invitation has already reached its usage limit.';
          });
          return;
        }
      }

      if (effectiveStatus == EffectiveInvitationStatus.revoked) {
        if (!mounted) return;
        setState(() {
          _publicProject = project;
          _invitation = invitation;
          _publicRoles = roles;
          _ownerSnippet = owner;
          _inviterSnippet = inviter;
          _viewState = _InviteViewState.revoked;
          _statusMessage = 'This invitation was revoked by a project leader.';
        });
        return;
      }

      if (effectiveStatus == EffectiveInvitationStatus.expired) {
        if (!mounted) return;
        setState(() {
          _publicProject = project;
          _invitation = invitation;
          _publicRoles = roles;
          _ownerSnippet = owner;
          _inviterSnippet = inviter;
          _viewState = _InviteViewState.expired;
          _statusMessage = 'This invitation link has expired.';
        });
        return;
      }

      if (projectStatus == 'completed' || projectStatus == 'archived') {
        if (!mounted) return;
        setState(() {
          _publicProject = project;
          _invitation = invitation;
          _publicRoles = roles;
          _ownerSnippet = owner;
          _inviterSnippet = inviter;
          _viewState = _InviteViewState.projectUnavailable;
          _statusMessage =
              'This project is $projectStatus and is no longer accepting new members.';
        });
        return;
      }

      if (project.allowFriendInvites == false) {
        if (!mounted) return;
        setState(() {
          _publicProject = project;
          _invitation = invitation;
          _publicRoles = roles;
          _ownerSnippet = owner;
          _inviterSnippet = inviter;
          _viewState = _InviteViewState.projectUnavailable;
          _statusMessage =
              'Direct invitations are currently disabled for this project.';
        });
        return;
      }

      if (effectiveStatus != EffectiveInvitationStatus.active) {
        if (!mounted) return;
        setState(() {
          _publicProject = project;
          _invitation = invitation;
          _publicRoles = roles;
          _ownerSnippet = owner;
          _inviterSnippet = inviter;
          _viewState = _InviteViewState.invalid;
          _statusMessage = 'This invitation is no longer valid.';
        });
        return;
      }

      if (!mounted) return;
      setState(() {
        _publicProject = project;
        _invitation = invitation;
        _publicRoles = roles;
        _ownerSnippet = owner;
        _inviterSnippet = inviter;
        _viewState = _InviteViewState.ready;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _viewState = _InviteViewState.error;
        _statusMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _signInAndContinue() async {
    DeepLinkService.instance.setPending(
      InviteDeepLink(projectId: widget.projectId, inviteId: widget.inviteId),
    );
    await Navigator.of(context).pushNamed(RouteNames.login);
    if (mounted) {
      await _loadInvitation();
    }
  }

  Future<void> _acceptInvitation() async {
    final user = _auth.currentUser;
    if (user == null) {
      await _signInAndContinue();
      return;
    }
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _actionError = null;
    });
    try {
      await _dataSource.acceptProjectInvitation(
        projectId: widget.projectId,
        inviteId: widget.inviteId,
        actorId: user.uid,
      );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _viewState = _InviteViewState.accepted;
        _statusMessage =
            'Welcome aboard! Your membership is active. Open your workspace to get started.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _actionError = e.toString().replaceFirst('Exception: ', '').replaceFirst('StateError: ', '');
      });
    }
  }

  Future<void> _openAuthorizedWorkspace() async {
    if (_openingWorkspace) return;
    setState(() => _openingWorkspace = true);
    try {
      final uid = _auth.currentUser?.uid ?? '';
      final snap = await _firestore
          .collection('projects')
          .doc(widget.projectId)
          .get();
      if (!mounted) return;
      if (snap.exists && snap.data() != null) {
        final ws = ProjectWorkspaceModel.fromMap({
          ...snap.data()!,
          'id': snap.id,
        });
        final isLeader = ws.createdByUserId == uid ||
            ws.members[uid]?.leadershipRole == 'leader' ||
            ws.members[uid]?.leadershipRole == 'coLeader';
        Navigator.of(context).pushNamedAndRemoveUntil(
          isLeader ? RouteNames.leaderWorkspace : RouteNames.developerWorkspace,
          (route) => route.settings.name == RouteNames.mainApp || route.isFirst,
          arguments: isLeader
              ? LeaderWorkspaceRouteArguments(project: ws)
              : ws,
        );
        return;
      }
      Navigator.of(context)
          .pushNamedAndRemoveUntil(RouteNames.mainApp, (route) => false);
    } catch (_) {
      if (!mounted) return;
      Navigator.of(context)
          .pushNamedAndRemoveUntil(RouteNames.mainApp, (route) => false);
    } finally {
      if (mounted) setState(() => _openingWorkspace = false);
    }
  }

  void _openPublicProjectDetails() {
    Navigator.of(context).push(
      DeepLinkService.projectRoute(
        widget.projectId,
        roleId: _invitation?.roleId,
      ),
    );
  }

  void _openPublicProfile(String userId) {
    final cleanId = userId.trim();
    if (cleanId.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PublicProfileView(userId: cleanId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_viewState == _InviteViewState.loading) {
      return TeamnaHomeBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Text(_t('Project Invitation', 'دعوة للمشروع')),
          ),
          body: SingleChildScrollView(
            padding: EdgeInsets.all(AppDesign.padding),
            child: const ProjectLoadingSkeleton(isDetail: true),
          ),
        ),
      );
    }

    if (_viewState == _InviteViewState.signedOut) {
      return _buildStandaloneCard(
        icon: Icons.mark_email_read_outlined,
        accentColor: Theme.of(context).colorScheme.primary,
        title: _t('You are invited to a Teamna project', 'لديك دعوة لمشروع في تمنا'),
        subtitle: _t(
          'Sign in to preview the public project details, review the role, and respond safely to this invitation.',
          'سجّل الدخول لعرض تفاصيل المشروع العامة ومراجعة الدور والرد على الدعوة بأمان.',
        ),
        primaryLabel: _t('Sign In to Preview Invitation', 'تسجيل الدخول لعرض الدعوة'),
        onPrimary: _signInAndContinue,
        secondaryLabel: _t('Back to Home', 'العودة للرئيسية'),
        onSecondary: () => Navigator.of(context)
            .pushNamedAndRemoveUntil(RouteNames.mainApp, (route) => false),
      );
    }

    if (_publicProject == null) {
      return _buildStandaloneCard(
        icon: _viewState == _InviteViewState.error
            ? Icons.cloud_off_rounded
            : Icons.link_off_rounded,
        accentColor: context.appColors.error,
        title: _viewState == _InviteViewState.projectUnavailable
            ? _t('Project Unavailable', 'المشروع غير متاح')
            : _viewState == _InviteViewState.error
            ? _t('Could Not Load Invitation', 'تعذر تحميل الدعوة')
            : _t('Invalid Invitation', 'دعوة غير صالحة'),
        subtitle: _statusMessage ??
            _t(
              'Please ask the project leader for a fresh invitation link.',
              'اطلب من قائد المشروع رابط دعوة جديداً.',
            ),
        primaryLabel: _viewState == _InviteViewState.error
            ? _t('Retry', 'إعادة المحاولة')
            : _t('Back to Home', 'العودة للرئيسية'),
        onPrimary: _viewState == _InviteViewState.error
            ? _loadInvitation
            : () => Navigator.of(context)
                .pushNamedAndRemoveUntil(RouteNames.mainApp, (route) => false),
      );
    }

    return _buildPublicPreview(context, _publicProject!);
  }

  Widget _buildStandaloneCard({
    required IconData icon,
    required Color accentColor,
    required String title,
    required String subtitle,
    required String primaryLabel,
    required VoidCallback onPrimary,
    String? secondaryLabel,
    VoidCallback? onSecondary,
  }) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TeamnaHomeBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Text(_t('Project Invitation', 'دعوة للمشروع')),
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(AppDesign.padding),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: EdgeInsets.all(24.w),
              decoration: BoxDecoration(
                color: semantic.card,
                borderRadius: BorderRadius.circular(24.r),
                border: Border.all(color: semantic.border),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64.w,
                    height: 64.w,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: isDark ? 0.22 : 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 30.sp, color: accentColor),
                  ),
                  SizedBox(height: 16.h),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyles.title2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: semantic.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 18.sp,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: TextStyles.caption.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: semantic.textSecondary,
                      fontSize: 12.5.sp,
                      height: 1.5,
                    ),
                  ),
                  SizedBox(height: 22.h),
                  SizedBox(
                    width: double.infinity,
                    height: 46.h,
                    child: FilledButton(
                      onPressed: onPrimary,
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                      ),
                      child: Text(primaryLabel),
                    ),
                  ),
                  if (secondaryLabel != null && onSecondary != null) ...[
                    SizedBox(height: 10.h),
                    SizedBox(
                      width: double.infinity,
                      height: 44.h,
                      child: OutlinedButton(
                        onPressed: onSecondary,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colors.primary,
                          side: BorderSide(color: semantic.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                        ),
                        child: Text(secondaryLabel),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPublicPreview(
    BuildContext context,
    ProjectWorkspaceModel project,
  ) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topPad = MediaQuery.paddingOf(context).top;
    final horizontalPad = AppDesign.padding;
    final inv = _invitation;
    final isRoleSpecific =
        inv?.invitationType == ProjectInvitationType.roleSpecific;
    final invitedRoleTitle = (inv?.roleTitle ?? '').trim().isNotEmpty
        ? inv!.roleTitle.trim()
        : 'Member';
    final displayTitle = project.projectName.trim().isEmpty
        ? 'Untitled Project'
        : project.projectName.trim();
    final isPubliclyOpen =
        (project.status.toLowerCase() == 'published' ||
            project.status.toLowerCase() == 'active') &&
        project.effectiveRecruitmentStateAt(DateTime.now().toUtc()) ==
            EffectiveRecruitmentState.open;
    final openSeats = project.totalOpenSeats > 0
        ? project.totalOpenSeats
        : _publicRoles.fold<int>(0, (s, r) => s + r.remainingSeats);
    final activeMembersCount = _publicActiveMembers;
    final projectFadeColor =
        isDark ? semantic.background : AppColors.backgroundColor;

    final leaderCommitment = [
      if (project.commitment.weeklyHours > 0)
        '${project.commitment.weeklyHours}h/w',
      if (project.commitment.durationWeeks > 0)
        '${project.commitment.durationWeeks}w',
    ].join(' · ');

    return Scaffold(
      backgroundColor: semantic.background,
      body: TeamnaHomeBackground(
        child: CustomScrollView(
          slivers: [
            // Full-bleed public project cover header matching ProjectDetailsScreen.
            SliverToBoxAdapter(
              child: Stack(
                children: [
                  ProjectCoverImage(
                    imageUrl: project.coverImageUrl,
                    domain: project.domainId,
                    projectTitle: displayTitle,
                    height: 228.h + topPad,
                    width: double.infinity,
                    semanticLabel: '$displayTitle project cover',
                    overlayGradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.44),
                        Colors.transparent,
                        projectFadeColor.withValues(alpha: 0.92),
                      ],
                      stops: const [0.0, 0.54, 1.0],
                    ),
                  ),
                  PositionedDirectional(
                    top: topPad + 10.h,
                    start: horizontalPad,
                    child: Material(
                      color: isDark
                          ? semantic.surface.withValues(alpha: 0.88)
                          : AppColors.whiteColor.withValues(alpha: 0.92),
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: () => Navigator.maybePop(context),
                        customBorder: const CircleBorder(),
                        child: SizedBox(
                          width: 42.w,
                          height: 42.w,
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: colors.primary,
                            size: 20.sp,
                          ),
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    bottom: 14.h,
                    start: horizontalPad,
                    end: horizontalPad,
                    child: Row(
                      children: [
                        ProjectDomainBadge(
                          domain: project.domainId,
                          frosted: true,
                          compact: true,
                        ),
                        const Spacer(),
                        if (openSeats > 0)
                          ProjectStatusBadge.openSeats(openSeats),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                horizontalPad,
                14.h,
                horizontalPad,
                28.h,
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // 1. Contextual Invitation Card (distinct, clear, privacy-safe)
                  if (inv != null) ...[
                    _InvitationContextBanner(
                      viewState: _viewState,
                      invitation: inv,
                      inviter: _inviterSnippet,
                      statusMessage: _statusMessage,
                      onInviterTap: _inviterSnippet != null
                          ? () => _openPublicProfile(_inviterSnippet!.uid)
                          : null,
                    ),
                    SizedBox(height: 14.h),
                  ],

                  // 2. Public Project Identity (matches normal visitor view)
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ProjectDomainBadge(domain: project.domainId),
                      ProjectStatusBadge.status(
                        project.status,
                        isAccepting: isPubliclyOpen,
                      ),
                      if (project.commitment.term.trim().isNotEmpty)
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.5.h,
                          ),
                          decoration: BoxDecoration(
                            color: semantic.warning.withValues(
                              alpha: isDark ? 0.22 : 0.14,
                            ),
                            borderRadius: BorderRadius.circular(
                              AppSizes.radiusRound,
                            ),
                          ),
                          child: Text(
                            WorkspaceTokens.formatLabel(
                              project.commitment.term,
                            ),
                            style: TextStyles.caption2.copyWith(
                              fontFamily: AppFonts.Poppins,
                              color: semantic.warning,
                              fontWeight: FontWeight.w600,
                              fontSize: 10.5.sp,
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  Text(
                    displayTitle,
                    style: TextStyles.headline1.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: semantic.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 23.sp,
                      height: 1.2,
                    ),
                  ),
                  if (_ownerSnippet != null) ...[
                    SizedBox(height: 14.h),
                    ProjectLeaderCard(
                      leaderName: _ownerSnippet!.displayName,
                      commitment: leaderCommitment.isEmpty
                          ? _t('Flexible commitment', 'التزام مرن')
                          : leaderCommitment,
                      verified: _ownerSnippet!.verified,
                      photoUrl: _ownerSnippet!.photoUrl,
                      roleLabel: _ownerSnippet!.roleLabel.isNotEmpty
                          ? _ownerSnippet!.roleLabel
                          : _t('Project Creator', 'منشئ المشروع'),
                      onTap: () => _openPublicProfile(_ownerSnippet!.uid),
                    ),
                  ],
                  SizedBox(height: 16.h),

                  // 3. Public Project Overview
                  _PublicSectionCard(
                    title: _t('Project Overview', 'نظرة عامة على المشروع'),
                    child: Text(
                      project.problemStatement.trim().isNotEmpty
                          ? project.problemStatement.trim()
                          : _t(
                              'No overview description has been added yet.',
                              'لم تتم إضافة وصف للمشروع بعد.',
                            ),
                      style: TextStyles.caption.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: semantic.textSecondary,
                        fontSize: 13.sp,
                        height: 1.55,
                      ),
                    ),
                  ),
                  SizedBox(height: 14.h),

                  // 4. About the Project (public metadata only)
                  _PublicSectionCard(
                    title: _t('About the Project', 'عن المشروع'),
                    child: Column(
                      children: [
                        _PublicInfoRow(
                          icon: Icons.category_outlined,
                          label: _t('Domain', 'المجال'),
                          value: ProjectImageResolver.displayDomainLabel(
                            project.domainId,
                          ),
                        ),
                        if (project.commitment.term.trim().isNotEmpty) ...[
                          SizedBox(height: 10.h),
                          _PublicInfoRow(
                            icon: Icons.school_outlined,
                            label: _t('Collaboration Term', 'نطاق التعاون'),
                            value: WorkspaceTokens.formatLabel(
                              project.commitment.term,
                            ),
                          ),
                        ],
                        if (project.createdAt != null) ...[
                          SizedBox(height: 10.h),
                          _PublicInfoRow(
                            icon: Icons.calendar_today_outlined,
                            label: _t('Published', 'تاريخ النشر'),
                            value: WorkspaceTokens.formatShortDate(
                              project.createdAt!,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // 5. Skills & Technologies
                  if (project.techStack.isNotEmpty) ...[
                    SizedBox(height: 14.h),
                    _PublicSectionCard(
                      title: _t('Skills & Technologies', 'المهارات والتقنيات'),
                      child: ProjectTechnologyChips(
                        technologies: project.techStack,
                        maxVisible: 20,
                      ),
                    ),
                  ],

                  // 6. Required Positions (highlights invited role without exposing internal controls)
                  if (_publicRoles.isNotEmpty) ...[
                    SizedBox(height: 14.h),
                    _PublicSectionCard(
                      title: _t('Required Positions', 'الأدوار المطلوبة'),
                      trailing: openSeats > 0
                          ? _t('$openSeats open', '$openSeats متاح')
                          : null,
                      child: Column(
                        children: [
                          for (final role in _publicRoles) ...[
                            Container(
                              margin: EdgeInsets.only(bottom: 10.h),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16.r),
                                border: (isRoleSpecific &&
                                        (role.id == inv?.roleId ||
                                            role.title.toLowerCase() ==
                                                invitedRoleTitle.toLowerCase()))
                                    ? Border.all(
                                        color: colors.primary,
                                        width: 1.5,
                                      )
                                    : null,
                              ),
                              child: ProjectOpenRoleCard(
                                role: role,
                                canApply: false,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  // 7. Team Count Only (never leaks private member info)
                  SizedBox(height: 14.h),
                  _PublicSectionCard(
                    title: _t('Team Access', 'الفريق ومساحة العمل'),
                    child: Row(
                      children: [
                        Container(
                          width: 40.w,
                          height: 40.w,
                          decoration: BoxDecoration(
                            color: semantic.selectedSurface,
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Icon(
                            Icons.groups_outlined,
                            color: colors.primary,
                            size: 20.sp,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                activeMembersCount > 0
                                    ? _t(
                                        '$activeMembersCount active · $openSeats open seats',
                                        '$activeMembersCount نشط · $openSeats مقاعد متاحة',
                                      )
                                    : _t(
                                        '$openSeats open seats available',
                                        '$openSeats مقاعد متاحة للانضمام',
                                      ),
                                style: TextStyles.caption.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: semantic.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.sp,
                                ),
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                _t(
                                  'Internal tasks, team chat, handoffs, and member details stay private until you join.',
                                  'المهام الداخلية والدردشة والتسليمات وتفاصيل الأعضاء تبقى خاصة حتى تنضم.',
                                ),
                                style: TextStyles.caption2.copyWith(
                                  fontFamily: AppFonts.Poppins,
                                  color: semantic.textSecondary,
                                  fontSize: 11.5.sp,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 8. Project Commitment
                  if (project.commitment.weeklyHours > 0 ||
                      project.commitment.durationWeeks > 0) ...[
                    SizedBox(height: 14.h),
                    _PublicSectionCard(
                      title: _t('Project Commitment', 'الالتزام المطلوب'),
                      child: Column(
                        children: [
                          if (project.commitment.weeklyHours > 0)
                            _PublicInfoRow(
                              icon: Icons.schedule_rounded,
                              label: _t('Time Commitment', 'الالتزام الأسبوعي'),
                              value: _t(
                                '${project.commitment.weeklyHours} hours / week',
                                '${project.commitment.weeklyHours} ساعة / أسبوعياً',
                              ),
                            ),
                          if (project.commitment.durationWeeks > 0) ...[
                            SizedBox(height: 10.h),
                            _PublicInfoRow(
                              icon: Icons.timelapse_rounded,
                              label: _t('Target Duration', 'المدة المستهدفة'),
                              value: _t(
                                '${project.commitment.durationWeeks} weeks',
                                '${project.commitment.durationWeeks} أسبوع',
                              ),
                            ),
                          ],
                          SizedBox(height: 10.h),
                          _PublicInfoRow(
                            icon: Icons.swap_horiz_rounded,
                            label: _t('Exit Handoff Policy', 'سياسة التسليم عند المغادرة'),
                            value: project.commitment.requireExitHandoff
                                ? _t('Structured handoff required', 'تسليم منظم مطلوب')
                                : _t('Optional handoff', 'تسليم اختياري'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ]),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _InvitationActionBar(
        viewState: _viewState,
        isRoleSpecific: isRoleSpecific,
        invitedRoleTitle: invitedRoleTitle,
        isPubliclyOpen: isPubliclyOpen,
        submitting: _submitting || _openingWorkspace,
        actionError: _actionError,
        onAccept: _acceptInvitation,
        onOpenWorkspace: _openAuthorizedWorkspace,
        onViewPublicProject: _openPublicProjectDetails,
        onBackHome: () => Navigator.of(context)
            .pushNamedAndRemoveUntil(RouteNames.mainApp, (route) => false),
      ),
    );
  }
}

class _InvitationContextBanner extends StatelessWidget {
  const _InvitationContextBanner({
    required this.viewState,
    required this.invitation,
    this.inviter,
    this.statusMessage,
    this.onInviterTap,
  });

  final _InviteViewState viewState;
  final ProjectInvitationModel invitation;
  final _PublicProfileSnippet? inviter;
  final String? statusMessage;
  final VoidCallback? onInviterTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final isRoleSpecific =
        invitation.invitationType == ProjectInvitationType.roleSpecific;

    final (accent, badgeLabel, icon) = switch (viewState) {
      _InviteViewState.accepted => (
        semantic.success,
        ar ? 'تم قبول الدعوة' : 'Invitation Accepted',
        Icons.check_circle_rounded,
      ),
      _InviteViewState.expired => (
        semantic.warning,
        ar ? 'دعوة منتهية' : 'Invitation Expired',
        Icons.schedule_rounded,
      ),
      _InviteViewState.revoked => (
        semantic.error,
        ar ? 'دعوة ملغاة' : 'Invitation Revoked',
        Icons.block_rounded,
      ),
      _InviteViewState.exhausted => (
        semantic.warning,
        ar ? 'مكتملة الاستخدام' : 'Limit Reached',
        Icons.people_outline_rounded,
      ),
      _InviteViewState.projectUnavailable => (
        semantic.error,
        ar ? 'غير متاحة' : 'Unavailable',
        Icons.lock_outline_rounded,
      ),
      _ => (
        colors.primary,
        isRoleSpecific
            ? (ar ? 'دعوة لدور محدد' : 'Role Invitation')
            : (ar ? 'دعوة للانضمام' : 'Project Invitation'),
        Icons.mark_email_read_outlined,
      ),
    };

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.40 : 0.28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8.w,
            runSpacing: 6.h,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.28 : 0.16),
                  borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 13.5.sp, color: accent),
                    SizedBox(width: 5.w),
                    Text(
                      badgeLabel,
                      style: TextStyles.caption2.copyWith(
                        fontFamily: AppFonts.Poppins,
                        color: accent,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.sp,
                      ),
                    ),
                  ],
                ),
              ),
              if (invitation.roleTitle.trim().isNotEmpty)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: semantic.card,
                    borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                    border: Border.all(color: semantic.border),
                  ),
                  child: Text(
                    ar
                        ? 'الدور: ${invitation.roleTitle}'
                        : 'Role: ${invitation.roleTitle}',
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: semantic.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.sp,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            statusMessage ??
                (isRoleSpecific
                    ? (ar
                        ? 'لقد تمت دعوتك للانضمام لهذا المشروع في دور "${invitation.roleTitle}". يمكنك مراجعة التفاصيل العامة أدناه قبل القبول.'
                        : 'You are invited to join this project as "${invitation.roleTitle}". Review the public project details below before accepting.')
                    : (ar
                        ? 'لقد تمت دعوتك للانضمام لهذا المشروع. يمكنك مراجعة التفاصيل العامة أدناه قبل القبول.'
                        : 'You are invited to join this project. Review the public project details below before accepting.')),
            style: TextStyles.caption.copyWith(
              fontFamily: AppFonts.Poppins,
              color: semantic.textPrimary,
              fontSize: 12.sp,
              height: 1.45,
            ),
          ),
          if (inviter != null ||
              invitation.expiresAt != null ||
              invitation.maxUses > 1) ...[
            SizedBox(height: 8.h),
            Wrap(
              spacing: 12.w,
              runSpacing: 4.h,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (inviter != null)
                  InkWell(
                    onTap: onInviterTap,
                    borderRadius: BorderRadius.circular(8.r),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.person_outline_rounded,
                          size: 13.5.sp,
                          color: accent,
                        ),
                        SizedBox(width: 4.w),
                        Text(
                          ar
                              ? 'بدعوة من ${inviter!.displayName}'
                              : 'Invited by ${inviter!.displayName}',
                          style: TextStyles.caption2.copyWith(
                            fontFamily: AppFonts.Poppins,
                            color: semantic.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 11.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (invitation.expiresAt != null)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.event_outlined,
                        size: 13.5.sp,
                        color: semantic.textSecondary,
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        ar
                            ? 'تنتهي ${WorkspaceTokens.formatShortDate(invitation.expiresAt!.toLocal())}'
                            : 'Expires ${WorkspaceTokens.formatShortDate(invitation.expiresAt!.toLocal())}',
                        style: TextStyles.caption2.copyWith(
                          fontFamily: AppFonts.Poppins,
                          color: semantic.textSecondary,
                          fontSize: 11.sp,
                        ),
                      ),
                    ],
                  ),
                if (invitation.maxUses > 1)
                  Text(
                    ar
                        ? 'متبقي ${invitation.remainingUses} من ${invitation.maxUses}'
                        : '${invitation.remainingUses} of ${invitation.maxUses} uses left',
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: semantic.textSecondary,
                      fontSize: 11.sp,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _InvitationActionBar extends StatelessWidget {
  const _InvitationActionBar({
    required this.viewState,
    required this.isRoleSpecific,
    required this.invitedRoleTitle,
    required this.isPubliclyOpen,
    required this.submitting,
    this.actionError,
    required this.onAccept,
    required this.onOpenWorkspace,
    required this.onViewPublicProject,
    required this.onBackHome,
  });

  final _InviteViewState viewState;
  final bool isRoleSpecific;
  final String invitedRoleTitle;
  final bool isPubliclyOpen;
  final bool submitting;
  final String? actionError;
  final VoidCallback onAccept;
  final VoidCallback onOpenWorkspace;
  final VoidCallback onViewPublicProject;
  final VoidCallback onBackHome;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    final ar = Localizations.localeOf(context).languageCode == 'ar';

    final Widget primaryButton;
    switch (viewState) {
      case _InviteViewState.ready:
        primaryButton = PrimaryProjectActionButton(
          label: isRoleSpecific
              ? (ar
                  ? 'قبول الدعوة · $invitedRoleTitle'
                  : 'Accept Invitation · $invitedRoleTitle')
              : (ar ? 'قبول الدعوة والانضمام' : 'Accept Invitation'),
          icon: Icons.check_circle_outline_rounded,
          isLoading: submitting,
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          onPressed: submitting ? null : onAccept,
        );
      case _InviteViewState.accepted:
        primaryButton = PrimaryProjectActionButton(
          label: ar ? 'افتح مساحة العمل' : 'Open Workspace',
          icon: Icons.layers_outlined,
          isLoading: submitting,
          backgroundColor: semantic.success,
          foregroundColor: Colors.white,
          onPressed: submitting ? null : onOpenWorkspace,
        );
      default:
        primaryButton = isPubliclyOpen
            ? PrimaryProjectActionButton(
                label: ar ? 'عرض المشروع والتقديم' : 'View Project & Apply',
                icon: Icons.rocket_launch_outlined,
                backgroundColor: AppColors.orangeColor,
                foregroundColor: Colors.white,
                onPressed: onViewPublicProject,
              )
            : PrimaryProjectActionButton(
                label: ar ? 'العودة للرئيسية' : 'Back to Home',
                icon: Icons.home_outlined,
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                onPressed: onBackHome,
              );
    }

    return Container(
      decoration: BoxDecoration(
        color: semantic.elevatedSurface,
        border: Border(top: BorderSide(color: semantic.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppDesign.padding,
            10.h,
            AppDesign.padding,
            12.h,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (actionError != null) ...[
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                  margin: EdgeInsets.only(bottom: 8.h),
                  decoration: BoxDecoration(
                    color: semantic.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(
                      color: semantic.error.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Text(
                    actionError!,
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: semantic.error,
                      fontWeight: FontWeight.w600,
                      fontSize: 11.5.sp,
                    ),
                  ),
                ),
              ],
              primaryButton,
            ],
          ),
        ),
      ),
    );
  }
}

class _PublicSectionCard extends StatelessWidget {
  const _PublicSectionCard({
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(15.w),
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
              Expanded(
                child: Text(
                  title,
                  style: TextStyles.body.copyWith(
                    fontFamily: AppFonts.Poppins,
                    color: semantic.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15.sp,
                  ),
                ),
              ),
              if (trailing != null)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: semantic.selectedSurface,
                    borderRadius: BorderRadius.circular(AppSizes.radiusRound),
                  ),
                  child: Text(
                    trailing!,
                    style: TextStyles.caption2.copyWith(
                      fontFamily: AppFonts.Poppins,
                      color: colors.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 10.5.sp,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 10.h),
          child,
        ],
      ),
    );
  }
}

class _PublicInfoRow extends StatelessWidget {
  const _PublicInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final semantic = context.appColors;
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 34.w,
          height: 34.w,
          decoration: BoxDecoration(
            color: semantic.selectedSurface,
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Icon(icon, size: 17.sp, color: colors.primary),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: Text(
            label,
            style: TextStyles.caption2.copyWith(
              fontFamily: AppFonts.Poppins,
              color: semantic.textSecondary,
              fontSize: 12.sp,
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyles.caption2.copyWith(
              fontFamily: AppFonts.Poppins,
              color: semantic.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 12.sp,
            ),
          ),
        ),
      ],
    );
  }
}
