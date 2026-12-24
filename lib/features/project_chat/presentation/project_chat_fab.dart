import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

import '../domain/project_chat_message.dart';
import '../domain/project_chat_repository.dart';
import 'project_chat_cubit.dart';
import 'project_chat_screen.dart';

class ProjectChatFab extends StatelessWidget {
  const ProjectChatFab({super.key, required this.project, required this.uid});
  final ProjectWorkspaceModel project;
  final String uid;

  @override
  Widget build(BuildContext context) {
    final membership = project.members[uid];
    if (uid.isEmpty || membership == null || project.members.length <= 1) {
      return const SizedBox.shrink();
    }
    final repo = sl<ProjectChatRepository>();
    return StreamBuilder<ProjectChatMessage?>(
      stream: repo.watchLatestMessage(project.id),
      builder: (context, latest) => StreamBuilder<DateTime?>(
        stream: repo.watchLastRead(project.id, uid),
        builder: (context, read) {
          final message = latest.data;
          final unread =
              message != null &&
              message.senderId != uid &&
              (read.data == null || message.createdAt.isAfter(read.data!));
          return FloatingActionButton(
            heroTag: 'project-chat-${project.id}',
            tooltip: 'chat.title'.tr(),
            backgroundColor: AppColors.primaryColor,
            foregroundColor: Colors.white,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => BlocProvider(
                  create: (_) => ProjectChatCubit(repo, project.id)..start(),
                  child: ProjectChatScreen(
                    project: project,
                    uid: uid,
                    canModerate:
                        project.createdByUserId == uid ||
                        membership.permissions['manageMembers'] == true,
                  ),
                ),
              ),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Center(child: Icon(Icons.forum_outlined)),
                if (unread)
                  PositionedDirectional(
                    top: -2,
                    end: -2,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
