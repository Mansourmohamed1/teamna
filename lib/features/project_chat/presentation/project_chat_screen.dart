import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/services/external_link_service.dart';
import 'package:t2mna/core/shared/widgets/profile_photo_preview.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';

import '../domain/project_chat_message.dart';
import '../data/project_chat_repository_impl.dart';
import 'project_chat_cubit.dart';

class ProjectChatScreen extends StatefulWidget {
  const ProjectChatScreen({
    super.key,
    required this.project,
    required this.uid,
    this.canModerate = false,
  });
  final ProjectWorkspaceModel project;
  final String uid;
  final bool canModerate;
  @override
  State<ProjectChatScreen> createState() => _ProjectChatScreenState();
}

class _ProjectChatScreenState extends State<ProjectChatScreen>
    with WidgetsBindingObserver {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  Timer? _readDebounce;
  bool _isVisible = true;
  late final ProjectChatRepositoryImpl _repo;
  StreamSubscription<ProjectChatMessage?>? _latestSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _repo = ProjectChatRepositoryImpl(FirebaseFirestore.instance);
    _latestSubscription = _repo.watchLatestMessage(widget.project.id).listen((
      _,
    ) {
      if (mounted && _isVisible) _scheduleRead();
    });
    _scheduleRead();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _readDebounce?.cancel();
    _latestSubscription?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isVisible = state == AppLifecycleState.resumed;
    if (_isVisible) _scheduleRead();
  }

  void _scheduleRead() {
    _readDebounce?.cancel();
    _readDebounce = Timer(const Duration(milliseconds: 700), () {
      if (mounted && _isVisible) {
        _repo.markRead(widget.project.id, widget.uid);
      }
    });
  }

  String get _name =>
      FirebaseAuth.instance.currentUser?.displayName?.trim().isNotEmpty == true
      ? FirebaseAuth.instance.currentUser!.displayName!.trim()
      : 'chat.member'.tr();
  String? get _photo => FirebaseAuth.instance.currentUser?.photoURL;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: GestureDetector(
        onTap: () => showModalBottomSheet<void>(
          context: context,
          builder: (_) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'chat.members'.tr(),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                for (final entry in widget.project.members.entries)
                  ListTile(
                    leading: CircleAvatar(
                      child: Text(
                        (entry.value.userId.isEmpty
                                ? entry.key
                                : entry.value.userId)
                            .characters
                            .first
                            .toUpperCase(),
                      ),
                    ),
                    title: Text(
                      entry.key == widget.uid
                          ? _name
                          : entry.value.role.isEmpty
                          ? 'chat.member'.tr()
                          : entry.value.role,
                    ),
                    subtitle: Text(entry.value.leadershipRole),
                  ),
              ],
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.project.projectName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              'chat.member_count'.tr(
                args: ['${widget.project.members.length}'],
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    ),
    body: Column(
      children: [
        Expanded(
          child: BlocBuilder<ProjectChatCubit, ProjectChatState>(
            builder: (context, state) {
              if (state.loading)
                return const Center(child: CircularProgressIndicator());
              if (state.error != null && state.messages.isEmpty)
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('chat.load_error'.tr()),
                      TextButton(
                        onPressed: context.read<ProjectChatCubit>().start,
                        child: Text('chat.retry'.tr()),
                      ),
                    ],
                  ),
                );
              if (state.messages.isEmpty)
                return Center(child: Text('chat.empty'.tr()));
              final messages = state.messages;
              return NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  if (n.metrics.pixels >= n.metrics.maxScrollExtent - 80)
                    context.read<ProjectChatCubit>().loadOlder();
                  return false;
                },
                child: ListView.builder(
                  controller: _scroll,
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
                  itemCount: messages.length + (state.loadingOlder ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == messages.length)
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    final m = messages[index];
                    final mine = m.senderId == widget.uid;
                    final newer = index == 0 ? null : messages[index - 1];
                    final showDate =
                        newer == null ||
                        newer.createdAt.year != m.createdAt.year ||
                        newer.createdAt.month != m.createdAt.month ||
                        newer.createdAt.day != m.createdAt.day;
                    return Column(
                      children: [
                        if (showDate)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Text(
                              MaterialLocalizations.of(context)
                                  .formatMediumDate(m.createdAt),
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ),
                        _MessageBubble(
                          message: m,
                          mine: mine,
                          onDelete: () =>
                              context.read<ProjectChatCubit>().delete(m.id),
                          canDelete: mine || widget.canModerate,
                          onRetry: () => context.read<ProjectChatCubit>().retry(
                            m,
                            uid: widget.uid,
                            name: _name,
                            photoUrl: _photo,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 5,
                    maxLength: 2000,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'chat.message_hint'.tr(),
                      counterText: '',
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: () async {
                    final text = _input.text.trim();
                    if (text.isEmpty) return;
                    final ok = await context.read<ProjectChatCubit>().send(
                      uid: widget.uid,
                      name: _name,
                      photoUrl: _photo,
                      text: text,
                    );
                    if (ok) {
                      _input.clear();
                      _scheduleRead();
                    }
                  },
                  icon: const Icon(Icons.send_rounded),
                  color: Colors.white,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.mine,
    required this.onDelete,
    required this.onRetry,
    required this.canDelete,
  });
  final ProjectChatMessage message;
  final bool mine;
  final VoidCallback onDelete, onRetry;
  final bool canDelete;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Align(
      alignment: mine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: GestureDetector(
        onLongPress: () => showModalBottomSheet<void>(
          context: context,
          builder: (context) => SafeArea(
            child: Wrap(
              children: [
                ListTile(
                  leading: const Icon(Icons.copy),
                  title: Text('chat.copy'.tr()),
                  onTap: () {
                    Navigator.pop(context);
                    Clipboard.setData(ClipboardData(text: message.text));
                  },
                ),
                if (canDelete && !message.deleted && !message.pending)
                  ListTile(
                    leading: const Icon(Icons.delete_outline),
                    title: Text('chat.delete'.tr()),
                    onTap: () {
                      Navigator.pop(context);
                      onDelete();
                    },
                  ),
              ],
            ),
          ),
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(11),
          constraints: const BoxConstraints(maxWidth: 320),
          decoration: BoxDecoration(
            color: mine
                ? AppColors.primaryColor
                : colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!mine)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ProfilePhotoPreview(
                      photoUrl: message.senderPhotoUrl,
                      child: CircleAvatar(
                        radius: 12,
                        backgroundImage: message.senderPhotoUrl == null
                            ? null
                            : NetworkImage(message.senderPhotoUrl!),
                        child: message.senderPhotoUrl == null
                            ? Text(
                                message.senderName.characters.first
                                    .toUpperCase(),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      message.senderName,
                      style: TextStyle(
                        color: colors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              if (message.deleted)
                Text(
                  'chat.deleted'.tr(),
                  style: const TextStyle(fontStyle: FontStyle.italic),
                )
              else
                _linkedText(context, message.text, mine),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    MaterialLocalizations.of(context).formatTimeOfDay(
                      TimeOfDay.fromDateTime(message.createdAt),
                    ),
                    style: TextStyle(
                      fontSize: 10,
                      color: mine ? Colors.white70 : colors.onSurfaceVariant,
                    ),
                  ),
                  if (message.pending)
                    const Padding(
                      padding: EdgeInsetsDirectional.only(start: 5),
                      child: SizedBox(
                        width: 10,
                        height: 10,
                        child: CircularProgressIndicator(strokeWidth: 1),
                      ),
                    ),
                  if (message.failed)
                    TextButton(
                      onPressed: onRetry,
                      child: Text('chat.retry'.tr()),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _linkedText(BuildContext context, String text, bool mine) {
    final matches = RegExp(r'https?://[^\s]+').allMatches(text).toList();
    if (matches.isEmpty)
      return Text(text, style: TextStyle(color: mine ? Colors.white : null));
    final spans = <InlineSpan>[];
    var start = 0;
    for (final match in matches) {
      if (match.start > start)
        spans.add(TextSpan(text: text.substring(start, match.start)));
      final url = match.group(0)!;
      spans.add(
        WidgetSpan(
          child: InkWell(
            onTap: () => ExternalLinkService.openWithFeedback(context, url),
            child: Text(
              url,
              style: TextStyle(
                color: mine ? Colors.white : colors(context).primary,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
      );
      start = match.end;
    }
    if (start < text.length) spans.add(TextSpan(text: text.substring(start)));
    return RichText(
      text: TextSpan(
        style: TextStyle(
          color: mine ? Colors.white : colors(context).onSurface,
        ),
        children: spans,
      ),
    );
  }

  ColorScheme colors(BuildContext context) => Theme.of(context).colorScheme;
}
