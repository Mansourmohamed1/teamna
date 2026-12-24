import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ProjectOwnershipFunctionsClient {
  ProjectOwnershipFunctionsClient({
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

  Future<void> transferOwnership({
    required String projectId,
    required String targetUid,
    required String idempotencyKey,
  }) async {
    final user = _auth.currentUser;
    if (user == null)
      throw StateError('Sign in before transferring ownership.');
    final token = await user.getIdToken(true);
    if (token == null || token.isEmpty) {
      throw StateError('Your sign-in expired. Sign in again and retry.');
    }
    final response = await _client
        .post(
          Uri.parse('$_baseUrl/transferProjectOwnership'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'projectId': projectId,
            'targetUid': targetUid,
            'idempotencyKey': idempotencyKey,
          }),
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode >= 400) {
      String message = 'Ownership transfer failed. Please retry.';
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['error'] is String) {
          message = switch (decoded['error']) {
            'NOT_CURRENT_PROJECT_OWNER' =>
              'Only the current project owner can transfer ownership.',
            'TRANSFER_TARGET_NOT_ACTIVE_MEMBER' =>
              'Choose an active project member.',
            'CANNOT_TRANSFER_TO_SELF' => 'Choose another project member.',
            'PROJECT_NOT_FOUND' => 'This project is no longer available.',
            _ => 'Ownership transfer failed. Please retry.',
          };
        }
      } catch (_) {
        // Keep a safe user-facing error when the endpoint response is invalid.
      }
      throw StateError(message);
    }
  }

  void close() => _client.close();
}
