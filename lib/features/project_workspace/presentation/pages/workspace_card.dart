
import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

class WorkspaceCard extends StatelessWidget {
  final ProjectWorkspaceModel project;
  final String currentUserId;
  final VoidCallback onTap;
  final VoidCallback onMorePressed;

  const WorkspaceCard({
    super.key,
    required this.project,
    required this.currentUserId,
    required this.onTap,
    required this.onMorePressed,
  });

  static const Color purple = Color(0xFF6040A5);
  static const Color darkPurple = Color(0xFF29164F);

  @override
  Widget build(BuildContext context) {
    final currentMember = project.members[currentUserId];

    final isLeader = currentMember?.role == 'leader';

    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 390;

    final membersCount = project.members.length;

    final totalSeats = project.requiredRoles.values.fold<int>(
      0,
      (sum, role) => sum + role.totalSeats,
    );

    final progress = totalSeats > 0
        ? (project.requiredRoles.values.fold<int>(
              0,
              (sum, role) => sum + role.filledSeats,
            ) /
            totalSeats)
        : 0.0;

    return Container(
      padding: EdgeInsets.all(compact ? 14 : 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFF1ECF6),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF38205F).withValues(alpha: 0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Project Header
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.projectName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: darkPurple,
                        fontSize: compact ? 16 : 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      project.domainId,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF625777),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              _RoleBadge(
                role: isLeader ? 'Leader' : 'Member',
              ),
            ],
          ),

          const SizedBox(height: 17),

          // Team Filling Progress
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: const Color(0xFFEDE7F8),
                    valueColor: const AlwaysStoppedAnimation(purple),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(
                  color: darkPurple,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Project Information
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              _ProjectInfo(
                icon: Icons.groups_rounded,
                text: '$membersCount Members',
              ),
              _ProjectInfo(
                icon: Icons.event_seat_rounded,
                text: '${project.totalOpenSeats} Open Seats',
              ),
              _ProjectInfo(
                icon: Icons.schedule_rounded,
                text: '${project.commitment.weeklyHours}h / Week',
              ),
            ],
          ),

          const SizedBox(height: 17),

          // Status + Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _StatusBadge(
                status: project.status,
              ),
              ElevatedButton(
                onPressed: onTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryColor,
                  foregroundColor: AppColors.whiteColor,
                  elevation: 0,
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 14 : 18,
                    vertical: 12,
                  ),
                  shape: const StadiumBorder(),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Open Project',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    SizedBox(width: 7),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ================= ROLE BADGE =================

class _RoleBadge extends StatelessWidget {
  final String role;

  const _RoleBadge({required this.role});

  @override
  Widget build(BuildContext context) {
    final isLeader = role == 'Leader';

    final color = isLeader
        ? const Color(0xFF168653)
        : const Color(0xFF2457B9);

    final background = isLeader
        ? const Color(0xFFE1F5E9)
        : const Color(0xFFE5EEFF);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isLeader
                ? Icons.workspace_premium
                : Icons.code_rounded,
            color: color,
            size: 15,
          ),
          const SizedBox(width: 5),
          Text(
            role,
            style: TextStyles.caption2.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

// ================= STATUS BADGE =================

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final normalizedStatus = status.toLowerCase();

    late final Color color;
    late final Color background;
    late final String label;

    switch (normalizedStatus) {
      case 'published':
        color = const Color(0xFF168653);
        background = const Color(0xFFE1F5E9);
        label = 'Published';
        break;

      case 'draft':
        color = const Color(0xFF75658D);
        background = const Color(0xFFF0ECF5);
        label = 'Draft';
        break;

      case 'completed':
        color = const Color(0xFF2457B9);
        background = const Color(0xFFE5EEFF);
        label = 'Completed';
        break;

      case 'archived':
        color = const Color(0xFF75658D);
        background = const Color(0xFFF0ECF5);
        label = 'Archived';
        break;

      default:
        color = const Color(0xFFB87512);
        background = const Color(0xFFFFEFCF);
        label = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

// ================= PROJECT INFO =================

class _ProjectInfo extends StatelessWidget {
  final IconData icon;
  final String text;

  const _ProjectInfo({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 5,
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 13,
          color: const Color(0xFF7052AD),
        ),
        Text(
          text,
          style: TextStyles.caption2.copyWith(
            color: AppColors.textColor,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
