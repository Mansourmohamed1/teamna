import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/core/shared/widgets/profile_photo_preview.dart';

import '../data/direct_chat_repository.dart';
import '../domain/direct_conversation.dart';
import 'direct_chat_screen.dart';

class WorkspaceDirectMessagesSection extends StatefulWidget {
  const WorkspaceDirectMessagesSection({
    super.key,
    required this.currentUid,
    this.repository,
  });

  final String currentUid;
  final DirectChatRepository? repository;

  @override
  State<WorkspaceDirectMessagesSection> createState() =>
      _WorkspaceDirectMessagesSectionState();
}

class _WorkspaceDirectMessagesSectionState
    extends State<WorkspaceDirectMessagesSection> {
  late final DirectChatRepository _repo;
  late final Stream<List<DirectConversation>> _stream;

  @override
  void initState() {
    super.initState();
    _repo =
        widget.repository ??
        (sl.isRegistered<DirectChatRepository>()
            ? sl<DirectChatRepository>()
            : DirectChatRepositoryImpl(FirebaseFirestore.instance));
    _stream = _repo.watchUserConversations(widget.currentUid);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return StreamBuilder<List<DirectConversation>>(
      stream: _stream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const SizedBox.shrink();
        }
        final convs = snapshot.data ?? const [];
        if (convs.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Direct Messages',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ...convs.map((conv) {
              final peerUid = conv.otherUid(widget.currentUid);
              final peerName = conv.otherName(widget.currentUid);
              final peerPhoto = conv.otherPhoto(widget.currentUid);
              final unread = conv.unreadFor(widget.currentUid);
              return Card(
                color: colors.card,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: colors.border),
                ),
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: ProfilePhotoPreview(
                    photoUrl: peerPhoto,
                    child: CircleAvatar(
                      backgroundColor: AppColors.primaryColor.withValues(
                        alpha: 0.14,
                      ),
                      backgroundImage: peerPhoto != null
                          ? NetworkImage(peerPhoto)
                          : null,
                      child: peerPhoto == null
                          ? Text(
                              peerName.isEmpty
                                  ? '?'
                                  : peerName.characters.first.toUpperCase(),
                              style: const TextStyle(
                                color: AppColors.primaryColor,
                                fontWeight: FontWeight.w700,
                              ),
                            )
                          : null,
                    ),
                  ),
                  title: Text(
                    peerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    conv.lastMessage.isEmpty
                        ? 'No messages yet'
                        : conv.lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: colors.textSecondary),
                  ),
                  trailing: unread > 0
                      ? CircleAvatar(
                          radius: 10,
                          backgroundColor: AppColors.primaryColor,
                          child: Text(
                            unread > 9 ? '9+' : '$unread',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      : null,
                  onTap: () => DirectChatScreen.open(
                    context,
                    peerUid: peerUid,
                    peerName: peerName,
                    peerPhotoUrl: peerPhoto,
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
