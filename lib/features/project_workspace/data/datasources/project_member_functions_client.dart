import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ProjectMemberFunctionsClient {
  ProjectMemberFunctionsClient({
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

  Future<void> removeMember({
    required String projectId,
    required String memberUid,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in before managing project members.');
    }
    final token = await user.getIdToken(true);
    if (token == null || token.isEmpty) {
      throw StateError('Your sign-in expired. Sign in again and retry.');
    }
    final response = await _client
        .post(
          Uri.parse('$_baseUrl/removeProjectMember'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'projectId': projectId, 'memberUid': memberUid}),
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode >= 400) {
      var message = 'Could not remove this project member. Please retry.';
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['error'] is String) {
          message = switch (decoded['error']) {
            'MEMBER_MANAGEMENT_NOT_ALLOWED' =>
              'You do not have permission to remove project members.',
            'CO_LEADER_MUST_BE_DEMOTED_FIRST' =>
              'Demote this co-leader before removing them.',
            'CANNOT_REMOVE_PROJECT_LEADER' =>
              'Project ownership cannot be removed from the team list.',
            'PROJECT_NOT_FOUND' ||
            'ACTIVE_PROJECT_MEMBER_NOT_FOUND' ||
            'PROJECT_MEMBER_NOT_FOUND' =>
              'This project member is no longer active.',
            _ => message,
          };
        }
      } catch (_) {
        // Retain a safe message when a proxy or function returns invalid JSON.
      }
      throw StateError(message);
    }
  }

  void close() => _client.close();
}
