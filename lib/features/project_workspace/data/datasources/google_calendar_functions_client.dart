import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

const _requestTimeout = Duration(seconds: 15);

String _defaultFunctionsBaseUrl() {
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
  return 'https://us-central1-t2mna-f4ab0.cloudfunctions.net';
}

String _functionsBaseUrl(String? baseUrl) {
  if (baseUrl != null) return baseUrl;
  const configuredUrl = String.fromEnvironment('FUNCTIONS_BASE_URL');
  return configuredUrl.isNotEmpty ? configuredUrl : _defaultFunctionsBaseUrl();
}

class GoogleFunctionsException implements Exception {
  const GoogleFunctionsException(this.message, {this.statusCode, this.stage});
  final String message;
  final int? statusCode;
  final String? stage;
  @override
  String toString() => message;
}

class GoogleConnectionStatus {
  const GoogleConnectionStatus({
    required this.connected,
    this.googleEmail = '',
    this.requiresReconnect = false,
  });

  final bool connected;
  final String googleEmail;
  final bool requiresReconnect;

  factory GoogleConnectionStatus.fromJson(Map<String, dynamic> json) {
    return GoogleConnectionStatus(
      connected: json['connected'] == true,
      googleEmail: (json['googleEmail'] ?? '').toString(),
      requiresReconnect: json['requiresReconnect'] == true,
    );
  }
}

class GoogleCalendarFunctionsClient {
  GoogleCalendarFunctionsClient({
    http.Client? httpClient,
    FirebaseAuth? auth,
    String? baseUrl,
  }) : _http = httpClient ?? http.Client(),
       _auth = auth ?? FirebaseAuth.instance,
       _baseUrl = _functionsBaseUrl(baseUrl);

  final http.Client _http;
  final FirebaseAuth _auth;
  final String _baseUrl;

  Future<Map<String, String>> _authHeaders() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const GoogleFunctionsException(
        'Sign in to T2MNA before connecting Google Calendar.',
        stage: 'Firebase Authentication',
      );
    }
    final token = await user.getIdToken(true);
    if (token == null || token.isEmpty) {
      throw const GoogleFunctionsException(
        'T2MNA could not refresh your sign-in. Sign out and sign in again.',
        stage: 'Firebase ID token',
      );
    }
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<GoogleConnectionStatus> getConnectionStatus() async {
    final uri = Uri.parse('$_baseUrl/googleConnectionStatus');
    final res = await _withTimeout(
      _http.get(uri, headers: await _authHeaders()),
    );
    if (res.statusCode >= 400) {
      throw _httpError(
        res.statusCode,
        _decodeErrorBody(res.body),
        uri,
        'Google connection status',
      );
    }
    final body = _decodeJson(res.body);
    if (body.isEmpty) {
      throw Exception('Unexpected empty response from Google Calendar status.');
    }
    return GoogleConnectionStatus.fromJson(body);
  }

  Future<String> getAuthUrl() async {
    final uri = Uri.parse('$_baseUrl/googleAuthUrl');
    final res = await _withTimeout(
      _http.get(uri, headers: await _authHeaders()),
    );
    final body = res.statusCode >= 400
        ? _decodeErrorBody(res.body)
        : _decodeJson(res.body);
    if (res.statusCode >= 400 || body['url'] == null) {
      throw _httpError(res.statusCode, body, uri, 'Google OAuth start');
    }
    final url = body['url'].toString();
    if (!url.startsWith('https://')) {
      throw const GoogleFunctionsException(
        'T2MNA received an invalid Google authorization link.',
        stage: 'Google OAuth start',
      );
    }
    return url;
  }

  Future<void> disconnect() async {
    final res = await _withTimeout(
      _http.post(
        Uri.parse('$_baseUrl/disconnectGoogleCalendar'),
        headers: await _authHeaders(),
      ),
    );
    if (res.statusCode >= 400) {
      final body = _decodeErrorBody(res.body);
      final uri = Uri.parse('$_baseUrl/disconnectGoogleCalendar');
      throw _httpError(res.statusCode, body, uri, 'Google disconnect');
    }
  }

  Future<Map<String, dynamic>> createMeetingWithGoogleMeet({
    required String projectId,
    required String meetingId,
    required String title,
    String agenda = '',
    required DateTime scheduledAtUtc,
    required int durationMinutes,
    List<String> participantIds = const [],
    String? idempotencyKey,
  }) async {
    final uri = Uri.parse('$_baseUrl/createMeetingWithGoogleMeet');
    final res = await _withTimeout(
      _http.post(
        uri,
        headers: await _authHeaders(),
        body: jsonEncode({
          'projectId': projectId,
          'meetingId': meetingId,
          'title': title,
          'agenda': agenda,
          'scheduledAtIso': scheduledAtUtc.toUtc().toIso8601String(),
          'durationMinutes': durationMinutes,
          'participantIds': participantIds,
          if (idempotencyKey != null) 'idempotencyKey': idempotencyKey,
        }),
      ),
    );
    if (res.statusCode >= 400) {
      throw _httpError(
        res.statusCode,
        _decodeErrorBody(res.body),
        uri,
        'Meeting creation',
      );
    }
    final body = _decodeJson(res.body);
    if (body['meetingId'] != meetingId || body['calendarResult'] is! Map) {
      throw const GoogleFunctionsException(
        'T2MNA received an incomplete meeting confirmation.',
        stage: 'Meeting response parsing',
      );
    }
    return body;
  }

  Future<void> updateMeetingWithGoogleCalendar({
    required String projectId,
    required String meetingId,
    String? title,
    String? agenda,
    DateTime? scheduledAtUtc,
    int? durationMinutes,
  }) async {
    final uri = Uri.parse('$_baseUrl/updateMeetingWithGoogleCalendar');
    final res = await _withTimeout(
      _http.post(
        uri,
        headers: await _authHeaders(),
        body: jsonEncode({
          'projectId': projectId,
          'meetingId': meetingId,
          if (title != null) 'title': title,
          if (agenda != null) 'agenda': agenda,
          if (scheduledAtUtc != null)
            'scheduledAtIso': scheduledAtUtc.toUtc().toIso8601String(),
          if (durationMinutes != null) 'durationMinutes': durationMinutes,
        }),
      ),
    );
    if (res.statusCode >= 400) {
      final body = _decodeErrorBody(res.body);
      throw _httpError(res.statusCode, body, uri, 'Calendar update');
    }
  }

  Future<void> cancelMeetingWithGoogleCalendar({
    required String projectId,
    required String meetingId,
  }) async {
    final uri = Uri.parse('$_baseUrl/cancelMeetingWithGoogleCalendar');
    final res = await _withTimeout(
      _http.post(
        uri,
        headers: await _authHeaders(),
        body: jsonEncode({'projectId': projectId, 'meetingId': meetingId}),
      ),
    );
    if (res.statusCode >= 400) {
      final body = _decodeErrorBody(res.body);
      throw _httpError(res.statusCode, body, uri, 'Calendar cancellation');
    }
  }

  Map<String, dynamic> _decodeJson(String raw) {
    if (raw.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const GoogleFunctionsException(
          'T2MNA received an unexpected response from its Calendar service.',
          stage: 'Response parsing',
        );
      }
      return decoded;
    } on FormatException {
      throw const GoogleFunctionsException(
        'T2MNA received an unreadable response from its Calendar service.',
        stage: 'Response parsing',
      );
    }
  }

  Map<String, dynamic> _decodeErrorBody(String raw) {
    try {
      return _decodeJson(raw);
    } on GoogleFunctionsException {
      return const {};
    }
  }

  Future<T> _withTimeout<T>(Future<T> request) async {
    try {
      return await request.timeout(_requestTimeout);
    } on TimeoutException {
      throw const GoogleFunctionsException(
        'The T2MNA Calendar service did not respond within 15 seconds. Check your connection and retry.',
        stage: 'HTTP timeout',
      );
    } on http.ClientException catch (e) {
      throw GoogleFunctionsException(
        'Could not reach the T2MNA Calendar service. Check internet access and retry (${e.message}).',
        stage: 'HTTP transport',
      );
    }
  }

  GoogleFunctionsException _httpError(
    int status,
    Map<String, dynamic> body,
    Uri uri,
    String stage,
  ) {
    final serverCode = (body['error'] ?? body['code'] ?? '').toString();
    final target = '${uri.host}${uri.path}';
    final message = switch (status) {
      401 =>
        'T2MNA could not authenticate this request. Sign in again and retry.',
      403 => 'T2MNA denied this request. Check your project permissions.',
      404 =>
        'The T2MNA Calendar service endpoint was not found ($target). Contact support; this is a server deployment or region configuration issue.',
      >= 500 when serverCode.contains('GOOGLE_OAUTH_CONFIGURATION_MISSING') =>
        'Google Calendar is not configured on the T2MNA server.',
      >= 500 =>
        'The T2MNA Calendar service failed (HTTP $status). Retry later.',
      _ =>
        'The T2MNA Calendar service rejected the request (HTTP $status)${serverCode.isEmpty ? '.' : ': $serverCode'}',
    };
    return GoogleFunctionsException(message, statusCode: status, stage: stage);
  }
}
