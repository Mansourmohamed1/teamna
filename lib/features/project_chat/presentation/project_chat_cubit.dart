import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/project_chat_message.dart';
import '../domain/project_chat_repository.dart';

class ProjectChatState {
  const ProjectChatState({
    this.messages = const [],
    this.loading = true,
    this.loadingOlder = false,
    this.hasOlder = true,
    this.error,
    this.pending = const {},
  });
  final List<ProjectChatMessage> messages;
  final bool loading, loadingOlder, hasOlder;
  final Object? error;
  final Set<String> pending;
  ProjectChatState copyWith({
    List<ProjectChatMessage>? messages,
    bool? loading,
    bool? loadingOlder,
    bool? hasOlder,
    Object? error,
    bool clearError = false,
    Set<String>? pending,
  }) => ProjectChatState(
    messages: messages ?? this.messages,
    loading: loading ?? this.loading,
    loadingOlder: loadingOlder ?? this.loadingOlder,
    hasOlder: hasOlder ?? this.hasOlder,
    error: clearError ? null : error ?? this.error,
    pending: pending ?? this.pending,
  );
}

class ProjectChatCubit extends Cubit<ProjectChatState> {
  ProjectChatCubit(this.repository, this.projectId)
    : super(const ProjectChatState());
  final ProjectChatRepository repository;
  final String projectId;
  StreamSubscription<List<ProjectChatMessage>>? _subscription;

  void start() {
    _subscription?.cancel();
    _subscription = repository.watchLatest(projectId).listen(
      (items) {
        emit(
          state.copyWith(
            messages: items,
            loading: false,
            clearError: true,
            hasOlder: items.length == 30,
          ),
        );
      },
      onError: (Object error) =>
          emit(state.copyWith(loading: false, error: error)),
    );
  }

  Future<void> loadOlder() async {
    if (state.loadingOlder || !state.hasOlder || state.messages.isEmpty) return;
    emit(state.copyWith(loadingOlder: true));
    try {
      final page = await repository.loadOlder(projectId);
      emit(
        state.copyWith(
          messages: [...state.messages, ...page],
          loadingOlder: false,
          hasOlder: page.length == 30,
        ),
      );
    } catch (error) {
      emit(state.copyWith(loadingOlder: false, error: error));
    }
  }

  Future<bool> send({
    required String uid,
    required String name,
    String? photoUrl,
    required String text,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty || clean.length > 2000) return false;
    final key = '${DateTime.now().microsecondsSinceEpoch}';
    final optimistic = ProjectChatMessage(
      id: key,
      projectId: projectId,
      senderId: uid,
      senderName: name,
      senderPhotoUrl: photoUrl,
      text: clean,
      createdAt: DateTime.now(),
      pending: true,
    );
    emit(
      state.copyWith(
        messages: [optimistic, ...state.messages],
        pending: {...state.pending, key},
      ),
    );
    try {
      await repository.send(
        projectId: projectId,
        senderId: uid,
        senderName: name,
        photoUrl: photoUrl,
        text: clean,
      );
      emit(state.copyWith(pending: {...state.pending}..remove(key)));
      return true;
    } catch (error) {
      emit(
        state.copyWith(
          messages: state.messages
              .map(
                (m) =>
                    m.id == key ? m.copyWith(failed: true, pending: false) : m,
              )
              .toList(),
          error: error,
        ),
      );
      return false;
    }
  }

  Future<void> retry(
    ProjectChatMessage message, {
    required String uid,
    required String name,
    String? photoUrl,
  }) async {
    emit(
      state.copyWith(
        messages: state.messages.where((m) => m.id != message.id).toList(),
      ),
    );
    await send(uid: uid, name: name, photoUrl: photoUrl, text: message.text);
  }

  Future<void> delete(String id) =>
      repository.deleteMessage(projectId: projectId, messageId: id);
  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
