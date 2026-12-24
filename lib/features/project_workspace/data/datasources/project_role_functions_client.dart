import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ProjectRoleFunctionsClient {
  ProjectRoleFunctionsClient({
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

  Future<void> deleteRole({
    required String projectId,
    required String roleId,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in before managing project roles.');
    }
    final token = await user.getIdToken(true);
    if (token == null || token.isEmpty) {
      throw StateError('Your sign-in expired. Sign in again and retry.');
    }

    final response = await _client
        .post(
          Uri.parse('$_baseUrl/deleteProjectRole'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'projectId': projectId, 'roleId': roleId}),
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode < 400) return;

    var message = 'Could not delete this role. Please retry.';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['error'] is String) {
        message = switch (decoded['error']) {
          'ROLE_MANAGEMENT_NOT_ALLOWED' =>
            'You do not have permission to manage project roles.',
          'ROLE_HAS_MEMBERS' =>
            'This role still has assigned members or filled seats.',
          'ROLE_HAS_PENDING_APPLICATIONS' =>
            'Resolve pending applications before deleting this role.',
          'ROLE_NOT_FOUND' ||
          'PROJECT_NOT_FOUND' => 'This project role is no longer available.',
          _ => message,
        };
      }
    } catch (_) {
      // Keep a safe message when a proxy or function returns invalid JSON.
    }
    throw StateError(message);
  }

  Future<void> upsertRole({
    required String projectId,
    required String roleId,
    required String title,
    required String subtitle,
    required String category,
    required int totalSeats,
    String? trackId,
    String? templateId,
    List<String>? sourceSpecializationIds,
    bool? isManuallyModified,
    required List<Map<String, dynamic>> skills,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Sign in before managing project roles.');
    }
    final token = await user.getIdToken(true);
    if (token == null || token.isEmpty) {
      throw StateError('Your sign-in expired. Sign in again and retry.');
    }

    final payload = <String, dynamic>{
      'projectId': projectId,
      'roleId': roleId,
      'title': title,
      'subtitle': subtitle,
      'category': category,
      'totalSeats': totalSeats,
      'skills': skills,
    };
    if (trackId != null && trackId.trim().isNotEmpty) {
      payload['trackId'] = trackId.trim();
    }
    if (templateId != null && templateId.trim().isNotEmpty) {
      payload['templateId'] = templateId.trim();
    }
    if (sourceSpecializationIds != null) {
      payload['sourceSpecializationIds'] = sourceSpecializationIds;
    }
    if (isManuallyModified != null) {
      payload['isManuallyModified'] = isManuallyModified;
    }

    final response = await _client
        .post(
          Uri.parse('$_baseUrl/upsertProjectRole'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode < 400) return;

    var message = 'Could not save this role. Please retry.';
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['error'] is String) {
        message = switch (decoded['error']) {
          'ROLE_MANAGEMENT_NOT_ALLOWED' =>
            'You do not have permission to manage project roles.',
          'ROLE_HAS_MEMBERS' =>
            'Resolve assigned members before renaming this role.',
          'ROLE_HAS_PENDING_APPLICATIONS' =>
            'Resolve pending applications before renaming this role.',
          'ROLE_CAPACITY_BELOW_OCCUPANCY' => 'Role capacity cannot be lower than assigned members and pending applications.',
          'PROJECT_NOT_FOUND' => 'This project is no longer available.',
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
