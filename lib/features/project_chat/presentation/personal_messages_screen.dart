import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/core/shared/widgets/profile_photo_preview.dart';

import '../data/direct_chat_repository.dart';
import '../domain/direct_conversation.dart';
import 'direct_chat_screen.dart';

class PersonalMessagesScreen extends StatefulWidget {
  const PersonalMessagesScreen({
    super.key,
    required this.currentUid,
    this.repository,
  });
  final String currentUid;
  final DirectChatRepository? repository;

  @override
  State<PersonalMessagesScreen> createState() => _PersonalMessagesScreenState();
}

class _PersonalMessagesScreenState extends State<PersonalMessagesScreen> {
  late DirectChatRepository _repository;
  late Stream<List<DirectConversation>> _conversations;
  final _search = ValueNotifier<String>('');

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  void _subscribe() {
    _repository =
        widget.repository ??
        (sl.isRegistered<DirectChatRepository>()
            ? sl<DirectChatRepository>()
            : DirectChatRepositoryImpl(FirebaseFirestore.instance));
    _conversations = _repository.watchUserConversations(widget.currentUid);
  }

  @override
  void didUpdateWidget(covariant PersonalMessagesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentUid != widget.currentUid ||
        oldWidget.repository != widget.repository) {
      _subscribe();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    String label(String en, String arabic) => ar ? arabic : en;
    return Scaffold(
      appBar: AppBar(title: Text(label('Messages', 'الرسائل'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: label('Search conversations', 'ابحث في المحادثات'),
              ),
              onChanged: (value) => _search.value = value.trim().toLowerCase(),
            ),
          ),
          Expanded(
            child: ValueListenableBuilder<String>(
              valueListenable: _search,
              builder: (context, search, _) =>
                  StreamBuilder<List<DirectConversation>>(
                    stream: _conversations,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                label(
                                  'Could not load conversations.',
                                  'تعذر تحميل المحادثات.',
                                ),
                              ),
                              TextButton(
                                onPressed: () => setState(_subscribe),
                                child: Text(label('Try again', 'حاول مجدداً')),
                              ),
                            ],
                          ),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final items = snapshot.data!
                          .where(
                            (c) => c
                                .otherName(widget.currentUid)
                                .toLowerCase()
                                .contains(search),
                          )
                          .toList();
                      if (items.isEmpty) {
                        return Center(
                          child: Text(
                            search.isEmpty
                                ? label(
                                    'No conversations yet',
                                    'لا توجد محادثات بعد',
                                  )
                                : label(
                                    'No matching conversations',
                                    'لا توجد محادثات مطابقة',
                                  ),
                          ),
                        );
                      }
                      return ListView.separated(
                        itemCount: items.length,
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final name = item.otherName(widget.currentUid);
                          final photo = item.otherPhoto(widget.currentUid);
                          final unread = item.unreadFor(widget.currentUid);
                          final date = item.lastMessageAt;
                          final colors = context.appColors;
                          return Material(
                            color: colors.card,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: BorderSide(color: colors.border),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              leading: ProfilePhotoPreview(
                                photoUrl: photo ?? '',
                                child: CircleAvatar(
                                  child: photo == null
                                      ? Text(
                                          name.isEmpty
                                              ? '?'
                                              : name.characters.first
                                                    .toUpperCase(),
                                        )
                                      : ClipOval(
                                          child: CachedNetworkImage(
                                            imageUrl: photo,
                                            width: 40,
                                            height: 40,
                                            fit: BoxFit.cover,
                                            errorWidget: (_, _, _) => Text(
                                              name.isEmpty
                                                  ? '?'
                                                  : name.characters.first
                                                        .toUpperCase(),
                                            ),
                                            placeholder: (_, _) =>
                                                const Icon(Icons.person),
                                          ),
                                        ),
                                ),
                              ),
                              title: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                item.lastMessage.isEmpty
                                    ? label(
                                        'No messages yet',
                                        'لا توجد رسائل بعد',
                                      )
                                    : item.lastMessage,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (date != null)
                                    Text(
                                      MaterialLocalizations.of(context)
                                          .formatShortDate(date),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall,
                                    ),
                                  if (unread > 0) Badge(label: Text('$unread')),
                                ],
                              ),
                              onTap: () => DirectChatScreen.open(
                                context,
                                peerUid: item.otherUid(widget.currentUid),
                                peerName: name,
                                peerPhotoUrl: photo,
                                repository: _repository,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
