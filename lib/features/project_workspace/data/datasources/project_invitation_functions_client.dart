import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ProjectInvitationFunctionsClient {
  ProjectInvitationFunctionsClient({
    FirebaseAuth? auth,
    http.Client? client,
    String? baseUrl,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _client = client ?? http.Client(),
       _baseUrl = baseUrl ?? _defaultBaseUrl();

  final FirebaseAuth _auth;
  final http.Client _client;
  final String _baseUrl;

  static String _defaultBaseUrl() {
    if (const bool.fromEnvironment('USE_FIREBASE_EMULATORS')) {
      const configuredHost = String.fromEnvironment('FIREBASE_EMULATOR_HOST');
      const projectId = String.fromEnvironment(
        'FIREBASE_EMULATOR_PROJECT_ID',
        defaultValue: 'demo-t2mna-local',
      );
      final host = configuredHost.isNotEmpty
          ? configuredHost
          : (kIsWeb || defaultTargetPlatform != TargetPlatform.android
                ? '127.0.0.1'
                : '10.0.2.2');
      return 'http://$host:5001/$projectId/us-central1';
    }
    const configured = String.fromEnvironment('FUNCTIONS_BASE_URL');
    return configured.isNotEmpty
        ? configured
        : 'https://us-central1-t2mna-f4ab0.cloudfunctions.net';
  }

  Future<void> accept({
    required String projectId,
    required String inviteId,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in before accepting an invitation.');
    }
    final token = await user.getIdToken(true);
    if (token == null || token.isEmpty) {
      throw StateError('Your sign-in expired. Sign in again and retry.');
    }
    final response = await _client
        .post(
          Uri.parse('$_baseUrl/acceptProjectInvitation'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'projectId': projectId, 'inviteId': inviteId}),
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode < 400) {
      return;
    }

    var message = 'Could not accept this invitation. Please retry.';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['error'] is String) {
        message = switch (decoded['error']) {
          'PROJECT_NOT_FOUND' ||
          'INVITATION_NOT_FOUND' => 'This invitation is no longer available.',
          'INVITATION_EXPIRED' => 'This invitation has expired.',
          'INVITATION_EXHAUSTED' ||
          'INVITATION_NOT_ACTIVE' => 'This invitation is no longer active.',
          'INVITATION_MEMBERSHIP_INACTIVE' =>
            'This invitation was already used, but your project membership is no longer active.',
          'ALREADY_PROJECT_MEMBER' =>
            'You are already a member of this project.',
          'PROJECT_FULL' ||
          'ROLE_FULL' => 'No open seats remain for this role.',
          'INVITED_ROLE_UNAVAILABLE' =>
            'The invited role is no longer available.',
          'PROJECT_NOT_ACCEPTING_INVITATIONS' =>
            'This project is no longer accepting invitations.',
          _ => message,
        };
      }
    } catch (_) {
      // Keep a safe message when a proxy or function returns invalid JSON.
    }
    throw StateError(message);
  }

  void close() => _client.close();
}
