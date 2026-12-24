import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/network/connectivity_service.dart';
import 'package:t2mna/core/network/network_error_classifier.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/core/shared/widgets/profile_photo_preview.dart';
import 'package:t2mna/features/profile/presentation/views/public_profile_view.dart';

import '../data/direct_chat_repository.dart';
import '../domain/direct_conversation.dart';
import '../domain/direct_chat_drafts.dart';
import '../domain/direct_conversation_helper.dart';

class DirectChatScreen extends StatefulWidget {
  const DirectChatScreen({
    super.key,
    required this.currentUid,
    required this.peerUid,
    required this.peerName,
    this.currentName,
    this.peerPhotoUrl,
    this.repository,
    this.connectivity,
    this.drafts,
  });

  final String currentUid;
  final String peerUid;
  final String peerName;
  final String? currentName;
  final String? peerPhotoUrl;
  final DirectChatRepository? repository;
  final ConnectivityService? connectivity;
  final DirectChatDrafts? drafts;

  static Future<void> open(
    BuildContext context, {
    required String peerUid,
    required String peerName,
    String? peerPhotoUrl,
    DirectChatRepository? repository,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.uid.isEmpty || peerUid.trim().isEmpty) return;
    if (user.uid == peerUid.trim()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You cannot message yourself.')),
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DirectChatScreen(
          currentUid: user.uid,
          peerUid: peerUid.trim(),
          peerName: peerName.trim().isEmpty ? 'Team member' : peerName.trim(),
          peerPhotoUrl: peerPhotoUrl,
          repository: repository,
        ),
      ),
    );
  }

  @override
  State<DirectChatScreen> createState() => _DirectChatScreenState();
}

class _DirectChatScreenState extends State<DirectChatScreen> {
  static final _sessionDrafts = DirectChatDrafts();
  DirectChatDrafts get _drafts => widget.drafts ?? _sessionDrafts;
  final _inputCtrl = TextEditingController();
  late final DirectChatRepository _repo;
  late final String _conversationId;
  late Stream<List<DirectMessage>> _messages;
  int _messageLimit = 50;
  String? _lastReadMessageId;
  bool _initializing = true;
  bool _sending = false;
  String? _initError;
  bool _cachedHistoryOnly = false;
  bool _initInFlight = false;
  String? _retryText;
  String? _retryMessageId;
  ConnectivityService? _connectivity;
  ConnectivityStatus? _lastConnection;

  String _label(String english, String arabic) =>
      Localizations.localeOf(context).languageCode == 'ar' ? arabic : english;

  void _retryInitialization() {
    if (_initInFlight) return;
    setState(() {
      _initializing = !_cachedHistoryOnly;
      _messages = _watchMessages();
    });
    _initConversation();
  }

  void _onConnectionChanged() {
    final next = _connectivity?.currentStatus;
    final reconnected =
        _lastConnection != ConnectivityStatus.online &&
        next == ConnectivityStatus.online;
    _lastConnection = next;
    if (mounted && reconnected && _cachedHistoryOnly) {
      _retryInitialization();
    }
  }

  @override
  void initState() {
    super.initState();
    _repo =
        widget.repository ??
        (sl.isRegistered<DirectChatRepository>()
            ? sl<DirectChatRepository>()
            : DirectChatRepositoryImpl(FirebaseFirestore.instance));
    final current = widget.currentUid.trim();
    final peer = widget.peerUid.trim();
    if (current.isEmpty || peer.isEmpty || current == peer) {
      _conversationId = '';
      _messages = const Stream.empty();
      _initializing = false;
      _initError = 'Recipient unavailable.';
      return;
    }
    _conversationId = DirectConversationHelper.deterministicId(current, peer);
    _inputCtrl.text = _drafts.read(_conversationId);
    _inputCtrl.addListener(_saveDraft);
    _messages = _watchMessages();
    _connectivity =
        widget.connectivity ??
        (sl.isRegistered<ConnectivityService>()
            ? sl<ConnectivityService>()
            : null);
    _lastConnection = _connectivity?.currentStatus;
    _connectivity?.statusNotifier.addListener(_onConnectionChanged);
    _initConversation();
  }

  void _saveDraft() => _drafts.save(_conversationId, _inputCtrl.text);

  Stream<List<DirectMessage>> _watchMessages() {
    return _repo.watchMessages(_conversationId, limit: _messageLimit).map((
      messages,
    ) {
      if (mounted &&
          messages.isNotEmpty &&
          messages.first.senderId != widget.currentUid &&
          messages.first.id != _lastReadMessageId &&
          ModalRoute.of(context)?.isCurrent == true) {
        final id = messages.first.id;
        _lastReadMessageId = id;
        unawaited(_markIncomingRead(id));
      }
      return messages;
    });
  }

  void _loadOlderMessages() {
    setState(() {
      _messageLimit += 50;
      _messages = _watchMessages();
    });
  }

  Future<void> _markIncomingRead(String messageId) async {
    try {
      await _repo.markRead(_conversationId, widget.currentUid);
    } catch (_) {
      if (_lastReadMessageId == messageId) _lastReadMessageId = null;
    }
  }

  Future<void> _initConversation() async {
    if (_initInFlight) return;
    _initInFlight = true;
    try {
      final user = widget.currentName == null
          ? FirebaseAuth.instance.currentUser
          : null;
      final myName =
          widget.currentName ??
          (user?.displayName?.trim().isNotEmpty == true
              ? user!.displayName!.trim()
              : 'Team member');
      await _repo.getOrCreateConversation(
        currentUid: widget.currentUid,
        currentName: myName,
        currentPhoto: user?.photoURL,
        peerUid: widget.peerUid,
        peerName: widget.peerName,
        peerPhoto: widget.peerPhotoUrl,
      );
      await _repo.markRead(_conversationId, widget.currentUid);
      if (mounted) {
        setState(() {
          _initializing = false;
          _initError = null;
          _cachedHistoryOnly = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _initializing = false;
          _cachedHistoryOnly = NetworkErrorClassifier.classify(e).isRetryable;
          _initError = _cachedHistoryOnly
              ? _label(
                  'Connection unavailable. Showing cached history if available.',
                  'الاتصال غير متاح. يظهر سجل المحادثة المحفوظ إن توفر.',
                )
              : _label(
                  'Could not open this conversation.',
                  'تعذر فتح المحادثة.',
                );
        });
      }
    } finally {
      _initInFlight = false;
    }
  }

  Future<void> _send() async {
    final draft = _inputCtrl.text;
    final text = draft.trim();
    if (text.isEmpty || _sending || _cachedHistoryOnly) return;
    final messageId = _retryText == text && _retryMessageId != null
        ? _retryMessageId!
        : 'msg_${DateTime.now().microsecondsSinceEpoch}_${Random.secure().nextInt(1 << 32).toRadixString(16)}';
    _retryText = text;
    _retryMessageId = messageId;
    setState(() => _sending = true);
    try {
      final user = widget.currentName == null
          ? FirebaseAuth.instance.currentUser
          : null;
      final myName =
          widget.currentName ??
          (user?.displayName?.trim().isNotEmpty == true
              ? user!.displayName!.trim()
              : 'Team member');
      await _repo.sendMessage(
        conversationId: _conversationId,
        senderId: widget.currentUid,
        senderName: myName,
        peerUid: widget.peerUid,
        text: text,
        messageId: messageId,
      );
      _retryText = null;
      _retryMessageId = null;
      _drafts.clearIfUnchanged(_conversationId, draft);
      // A user may type the next message while this send is in flight.
      if (mounted && _inputCtrl.text == draft) _inputCtrl.clear();
    } catch (_) {
      // Preserve draft text in _inputCtrl on failure.
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                _label('Could not send message', 'تعذر إرسال الرسالة'),
              ),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _connectivity?.statusNotifier.removeListener(_onConnectionChanged);
    _inputCtrl.removeListener(_saveDraft);
    _inputCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final name = widget.peerName.trim().isEmpty
        ? _label('Team member', 'عضو الفريق')
        : widget.peerName.trim();
    final photo = widget.peerPhotoUrl?.trim() ?? '';
    void openProfile() {
      if (widget.peerUid.trim().isEmpty ||
          widget.peerUid == widget.currentUid) {
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PublicProfileView(userId: widget.peerUid),
        ),
      );
    }

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            ProfilePhotoPreview(
              photoUrl: photo,
              child: CircleAvatar(
                radius: 21,
                backgroundColor: colors.selectedSurface,
                child: ClipOval(
                  child: photo.isEmpty
                      ? Text(
                          name.characters.first.toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.primaryColor,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : CachedNetworkImage(
                          imageUrl: photo,
                          width: 42,
                          height: 42,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) =>
                              const Icon(Icons.person_outline),
                        ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: InkWell(
                onTap: openProfile,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      _label('Direct message', 'رسالة مباشرة'),
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: colors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        actions: [
          if (_conversationId.isNotEmpty)
            IconButton(
              tooltip: _label('View profile', 'عرض الملف الشخصي'),
              onPressed: openProfile,
              icon: const Icon(Icons.person_outline_rounded),
            ),
        ],
      ),
      body: _initializing
          ? const Center(child: CircularProgressIndicator())
          : _initError != null && !_cachedHistoryOnly
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _initError!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colors.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    if (_conversationId.isNotEmpty)
                      FilledButton(
                        onPressed: _retryInitialization,
                        child: Text(_label('Retry', 'إعادة المحاولة')),
                      ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                if (_cachedHistoryOnly)
                  MaterialBanner(
                    content: Text(_initError!),
                    actions: [
                      TextButton(
                        onPressed: _retryInitialization,
                        child: Text(_label('Retry', 'إعادة المحاولة')),
                      ),
                    ],
                  ),
                Expanded(
                  child: StreamBuilder<List<DirectMessage>>(
                    stream: _messages,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _label(
                                  'Could not load messages.',
                                  'تعذر تحميل الرسائل.',
                                ),
                              ),
                              TextButton(
                                onPressed: () => setState(
                                  () => _messages = _watchMessages(),
                                ),
                                child: Text(_label('Retry', 'إعادة المحاولة')),
                              ),
                            ],
                          ),
                        );
                      }
                      final messages = snapshot.data ?? const [];
                      if (messages.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircleAvatar(
                                  radius: 32,
                                  backgroundColor: colors.selectedSurface,
                                  child: Icon(
                                    Icons.forum_outlined,
                                    color: colors.selected,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  _label(
                                    'Start the conversation',
                                    'ابدأ المحادثة',
                                  ),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _label(
                                    'Send a message to ${widget.peerName}.',
                                    'أرسل رسالة إلى ${widget.peerName}.',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: colors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      return ListView.builder(
                        reverse: true,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        itemCount:
                            messages.length +
                            (messages.length >= _messageLimit ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == messages.length) {
                            return Center(
                              child: TextButton(
                                onPressed: _loadOlderMessages,
                                child: Text(
                                  _label(
                                    'Load older messages',
                                    'تحميل الرسائل الأقدم',
                                  ),
                                ),
                              ),
                            );
                          }
                          final msg = messages[index];
                          final isMe = msg.senderId == widget.currentUid;
                          final older = index + 1 < messages.length
                              ? messages[index + 1]
                              : null;
                          final newer = index > 0 ? messages[index - 1] : null;
                          bool sameGroup(DirectMessage? other) =>
                              other != null &&
                              other.senderId == msg.senderId &&
                              DateUtils.isSameDay(
                                other.createdAt.toLocal(),
                                msg.createdAt.toLocal(),
                              ) &&
                              other.createdAt.difference(msg.createdAt).abs() <
                                  const Duration(minutes: 5);
                          final showDate =
                              older == null ||
                              !DateUtils.isSameDay(
                                older.createdAt.toLocal(),
                                msg.createdAt.toLocal(),
                              );
                          final showTime = !sameGroup(newer);
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (showDate)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  child: Center(
                                    child: Text(
                                      MaterialLocalizations.of(context)
                                          .formatMediumDate(
                                            msg.createdAt.toLocal(),
                                          ),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            color: colors.textSecondary,
                                          ),
                                    ),
                                  ),
                                ),
                              Align(
                                alignment: isMe
                                    ? AlignmentDirectional.centerEnd
                                    : AlignmentDirectional.centerStart,
                                child: Container(
                                  margin: EdgeInsets.only(
                                    bottom: showTime ? 10 : 3,
                                  ),
                                  constraints: BoxConstraints(
                                    maxWidth:
                                        MediaQuery.sizeOf(context).width * 0.76,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isMe
                                        ? AppColors.primaryColor
                                        : colors.card,
                                    borderRadius: BorderRadiusDirectional.only(
                                      topStart: const Radius.circular(18),
                                      topEnd: const Radius.circular(18),
                                      bottomStart: Radius.circular(
                                        !isMe && showTime ? 4 : 18,
                                      ),
                                      bottomEnd: Radius.circular(
                                        isMe && showTime ? 4 : 18,
                                      ),
                                    ),
                                    border: isMe
                                        ? null
                                        : Border.all(color: colors.border),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: isMe
                                        ? CrossAxisAlignment.end
                                        : CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        msg.text,
                                        style: TextStyle(
                                          color: isMe
                                              ? Colors.white
                                              : colors.textPrimary,
                                          fontSize: 14,
                                        ),
                                      ),
                                      if (showTime) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          TimeOfDay.fromDateTime(msg.createdAt)
                                              .format(context),
                                          style: TextStyle(
                                            color: isMe
                                                ? Colors.white70
                                                : colors.textSecondary,
                                            fontSize: 10.5,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      border: Border(top: BorderSide(color: colors.border)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _inputCtrl,
                            keyboardType: TextInputType.multiline,
                            textInputAction: TextInputAction.newline,
                            minLines: 1,
                            maxLines: 4,
                            decoration: InputDecoration(
                              hintText: _label(
                                'Message ${widget.peerName}...',
                                'رسالة إلى ${widget.peerName}...',
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(22),
                                borderSide: BorderSide(color: colors.border),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _inputCtrl,
                          builder: (context, value, _) => IconButton.filled(
                            tooltip: _label('Send message', 'إرسال الرسالة'),
                            onPressed:
                                _sending ||
                                    _cachedHistoryOnly ||
                                    value.text.trim().isEmpty
                                ? null
                                : _send,
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.primaryColor,
                              foregroundColor: Colors.white,
                            ),
                            icon: _sending
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.send_rounded),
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
}
