import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/project_workspace/data/datasources/workspace_management_remote_datasource.dart';

class ProjectInvitationScreen extends StatefulWidget {
  const ProjectInvitationScreen({
    super.key,
    required this.projectId,
    required this.inviteId,
  });

  final String projectId;
  final String inviteId;

  @override
  State<ProjectInvitationScreen> createState() =>
      _ProjectInvitationScreenState();
}

class _ProjectInvitationScreenState extends State<ProjectInvitationScreen> {
  final _dataSource = WorkspaceManagementRemoteDataSourceImpl();

  bool _loading = true;
  bool _submitting = false;
  bool _accepted = false;
  String? _error;
  String _projectName = 'Project';
  String _roleTitle = 'Member';

  @override
  void initState() {
    super.initState();
    _loadInvitation();
  }

  Future<void> _loadInvitation() async {
    if (widget.projectId.trim().isEmpty || widget.inviteId.trim().isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Invalid invitation link.';
      });
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _loading = false;
        _error = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final firestore = FirebaseFirestore.instance;
      final projectSnap = await firestore
          .collection('projects')
          .doc(widget.projectId)
          .get();
      if (!projectSnap.exists || projectSnap.data() == null) {
        throw Exception('This project no longer exists.');
      }
      final projectData = projectSnap.data()!;
      final projectStatus =
          (projectData['status'] ?? '').toString().toLowerCase();
      if (projectStatus == 'completed' || projectStatus == 'archived') {
        throw Exception('This project is $projectStatus and cannot be joined.');
      }
      if (projectData['allowFriendInvites'] == false) {
        throw Exception('Friend invitations are disabled for this project.');
      }

      final inviteSnap = await firestore
          .collection('projects')
          .doc(widget.projectId)
          .collection('invitations')
          .doc(widget.inviteId)
          .get();
      if (!inviteSnap.exists || inviteSnap.data() == null) {
        throw Exception('Invitation not found.');
      }
      final inviteData = inviteSnap.data()!;
      final inviteStatus = (inviteData['status'] ?? '').toString();
      final maxUses = (inviteData['maxUses'] as num?)?.toInt() ?? 1;
      final usedCount = (inviteData['usedCount'] as num?)?.toInt() ?? 0;
      if (inviteStatus == 'revoked') {
        throw Exception('This invitation has been revoked by a leader.');
      }
      if (inviteStatus == 'accepted') {
        throw Exception('This invitation has already been accepted.');
      }
      if (inviteStatus == 'exhausted' || usedCount >= maxUses) {
        throw Exception('This invitation has reached its usage limit.');
      }
      if (inviteStatus != 'pending') {
        throw Exception('This invitation is no longer valid.');
      }
      final expiresAt = inviteData['expiresAt'];
      if (expiresAt is Timestamp &&
          DateTime.now().isAfter(expiresAt.toDate())) {
        throw Exception('This invitation has expired.');
      }

      if (!mounted) return;
      setState(() {
        _projectName =
            (projectData['projectName'] ?? 'Project').toString().trim();
        _roleTitle = (inviteData['roleTitle'] ?? 'Member').toString().trim();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _accept() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      await Navigator.of(context).pushNamed(RouteNames.login);
      if (mounted) {
        await _loadInvitation();
      }
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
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
        _accepted = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Project Invitation')),
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: _loading
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _accepted
                          ? Icons.check_circle_outline
                          : _error != null
                          ? Icons.error_outline
                          : Icons.group_add_outlined,
                      size: 56.r,
                      color: _accepted
                          ? Colors.green
                          : _error != null
                          ? Theme.of(context).colorScheme.error
                          : AppColors.primaryColor,
                    ),
                    SizedBox(height: 16.h),
                    if (_accepted) ...[
                      Text(
                        'You joined $_projectName!',
                        style: Theme.of(context).textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 16.h),
                      ElevatedButton(
                        onPressed: () => Navigator.of(
                          context,
                        ).pushNamedAndRemoveUntil(
                          RouteNames.mainApp,
                          (route) => false,
                        ),
                        child: const Text('Go to Workspace'),
                      ),
                    ] else if (_error != null) ...[
                      Text(
                        _error!,
                        style: Theme.of(context).textTheme.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 16.h),
                      OutlinedButton(
                        onPressed: () => Navigator.of(
                          context,
                        ).pushNamedAndRemoveUntil(
                          RouteNames.mainApp,
                          (route) => false,
                        ),
                        child: const Text('Back to Home'),
                      ),
                    ] else if (user == null) ...[
                      Text(
                        'Sign in to accept this project invitation.',
                        style: Theme.of(context).textTheme.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 16.h),
                      ElevatedButton(
                        onPressed: _accept,
                        child: const Text('Sign In & Continue'),
                      ),
                    ] else ...[
                      Text(
                        'Join $_projectName',
                        style: Theme.of(context).textTheme.titleLarge,
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        'Role: $_roleTitle',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      SizedBox(height: 20.h),
                      ElevatedButton(
                        onPressed: _submitting ? null : _accept,
                        child: Text(
                          _submitting ? 'Joining...' : 'Accept Invitation',
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
