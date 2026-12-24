import 'dart:ui' show PlatformDispatcher;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/constants/app_links.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/features/Explore/presentation/cubit/explore_cubit.dart';
import 'package:t2mna/features/Explore/presentation/pages/project_details_screen.dart';

/// A link the app knows how to open.
sealed class DeepLink {
  const DeepLink();

  String get key;
}

/// `https://<host>/p/<projectId>` -> project details page (with Apply).
final class ProjectDeepLink extends DeepLink {
  const ProjectDeepLink(this.projectId, {this.roleId});

  final String projectId;
  final String? roleId;

  @override
  String get key => 'p:$projectId:${roleId ?? ''}';
}

/// `https://<host>/invite?projectId=..&inviteId=..` -> invitation screen.
final class InviteDeepLink extends DeepLink {
  const InviteDeepLink({required this.projectId, required this.inviteId});

  final String projectId;
  final String inviteId;

  @override
  String get key => 'invite:$projectId:$inviteId';
}

/// Opens app links (Android App Links) inside the app.
///
/// Flow:
/// * Cold start: the link is read from the platform's default route in
///   [init] and kept as "pending". The normal splash/login flow runs, and
///   once [MainScreen] is shown it calls [mainScreenReady], which opens the
///   pending link on top of it. This way a signed-out user logs in first and
///   then lands on the project.
/// * Warm start: the OS delivers the link to [didPushRouteInformation]. If the
///   user is signed in and [MainScreen] is up, it opens right away, otherwise
///   it becomes pending.
class DeepLinkService with WidgetsBindingObserver {
  DeepLinkService._();

  static final DeepLinkService instance = DeepLinkService._();

  GlobalKey<NavigatorState>? _navigatorKey;
  DeepLink? _pending;
  int _mainScreens = 0;
  bool _initialized = false;
  String? _lastKey;
  DateTime? _lastOpenedAt;

  /// Call once from `main()` before `runApp`.
  void init(GlobalKey<NavigatorState> navigatorKey) {
    if (_initialized) return;
    _initialized = true;
    _navigatorKey = navigatorKey;

    // Cold start: the engine starts with the link as the default route.
    final initial = parse(
      Uri.parse(PlatformDispatcher.instance.defaultRouteName),
    );
    if (initial != null) _pending = initial;

    // Registered before the app widget, so it sees warm-start links first.
    WidgetsBinding.instance.addObserver(this);
  }

  /// Parses a route name or URI into a [DeepLink]; null when it is not ours.
  static DeepLink? parse(Uri uri) {
    if (uri.hasScheme && uri.scheme != 'https' && uri.scheme != 'http') {
      return null;
    }
    if (uri.host.isNotEmpty && uri.host != AppLinks.host) return null;
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (segments.isEmpty) return null;

    if (segments.first == 'p' && segments.length == 2) {
      final id = segments[1].trim();
      final roleId = uri.queryParameters['role']?.trim();
      if (roleId != null && !_isDocumentId(roleId)) return null;
      return !_isDocumentId(id) ? null : ProjectDeepLink(id, roleId: roleId);
    }

    if (segments.first == 'invite' && segments.length == 1) {
      final projectId = (uri.queryParameters['projectId'] ?? '').trim();
      final inviteId = (uri.queryParameters['inviteId'] ?? '').trim();
      if (!_isDocumentId(projectId) || !_isDocumentId(inviteId)) return null;
      return InviteDeepLink(projectId: projectId, inviteId: inviteId);
    }
    return null;
  }

  static bool _isDocumentId(String id) =>
      id.isNotEmpty && id != '.' && id != '..' && !id.contains('/');

  @override
  Future<bool> didPushRouteInformation(
    RouteInformation routeInformation,
  ) async {
    final link = parse(routeInformation.uri);
    if (link == null) return false; // not ours, let Flutter handle it
    _handle(link);
    return true;
  }

  void _handle(DeepLink link) {
    // The same link can arrive twice (cold start + platform channel).
    final now = DateTime.now();
    if (_lastKey == link.key &&
        _lastOpenedAt != null &&
        now.difference(_lastOpenedAt!) < const Duration(seconds: 2)) {
      return;
    }
    _lastKey = link.key;
    _lastOpenedAt = now;

    final signedIn = FirebaseAuth.instance.currentUser != null;
    if (!signedIn || _mainScreens == 0) {
      _pending = link;
      if (!signedIn) _showLoginHint();
      return;
    }
    _open(link);
  }

  /// Queues a deep link to open as soon as [MainScreen] reports ready (for
  /// example after a signed-out user completes sign-in from an invitation).
  void setPending(DeepLink link) {
    _pending = link;
  }

  /// [MainScreen] calls this after its first frame.
  void mainScreenReady() {
    _mainScreens++;
    final link = _pending;
    _pending = null;
    if (link != null) _open(link);
  }

  /// [MainScreen] calls this when it is disposed (only if it called ready).
  void mainScreenGone() {
    if (_mainScreens > 0) _mainScreens--;
  }

  void _open(DeepLink link) {
    final navigator = _navigatorKey?.currentState;
    if (navigator == null) {
      _pending = link;
      return;
    }
    switch (link) {
      case ProjectDeepLink(:final projectId, :final roleId):
        navigator.push(projectRoute(projectId, roleId: roleId));
      case InviteDeepLink(:final projectId, :final inviteId):
        navigator.pushNamed(
          RouteNames.projectInvitation,
          arguments: {'projectId': projectId, 'inviteId': inviteId},
        );
    }
  }

  /// Project details page. It needs an [ExploreCubit] above it.
  static Route<void> projectRoute(String projectId, {String? roleId}) {
    return MaterialPageRoute<void>(
      settings: RouteSettings(
        name: AppLinks.projectUri(projectId, roleId: roleId).toString(),
      ),
      builder: (_) => BlocProvider<ExploreCubit>(
        create: (_) => getIt<ExploreCubit>(),
        child: ExploreProjectDetailsLoader(
          projectId: projectId,
          roleId: roleId,
        ),
      ),
    );
  }

  void _showLoginHint() {
    final context = _navigatorKey?.currentContext;
    if (context == null) return;
    ScaffoldMessenger.maybeOf(context)
      ?..clearSnackBars()
      ..showSnackBar(
        const SnackBar(content: Text('Log in to open this link.')),
      );
  }
}
