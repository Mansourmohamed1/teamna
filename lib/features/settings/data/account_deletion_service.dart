import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class DeletionProject {
  const DeletionProject({required this.id, required this.name, required this.targets});
  final String id;
  final String name;
  final List<Map<String, String>> targets;
}

class AccountDeletionService {
  AccountDeletionService({FirebaseAuth? auth, http.Client? client})
    : _auth = auth ?? FirebaseAuth.instance,
      _client = client ?? http.Client();

  final FirebaseAuth _auth;
  final http.Client _client;
  static final Uri _endpoint = Uri.parse('https://us-central1-t2mna-f4ab0.cloudfunctions.net/deleteMyAccount');

  Future<List<DeletionProject>> preview() async {
    final data = await _call({'operation': 'preview'});
    final raw = data['projects'];
    if (raw is! List) return const [];
    return raw.map((item) {
      final map = Map<String, dynamic>.from(item as Map);
      final targets = (map['transferTargets'] as List? ?? const []).map((target) {
        final value = Map<String, dynamic>.from(target as Map);
        return {'uid': '${value['uid']}', 'name': '${value['name']}'};
      }).toList();
      return DeletionProject(id: '${map['projectId']}', name: '${map['name']}', targets: targets);
    }).toList();
  }

  Future<void> delete(List<Map<String, Object?>> actions) async {
    await _call({'operation': 'delete', 'actions': actions});
  }

  Future<Map<String, dynamic>> _call(Map<String, Object?> data) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('UNAUTHENTICATED');
    final token = await user.getIdToken(true);
    final response = await _client.post(_endpoint,
      headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
      body: jsonEncode({'data': data}));
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300 || decoded['error'] != null) {
      final error = decoded['error'];
      final message = error is Map ? '${error['message'] ?? error['status']}' : 'CLEANUP_FAILED';
      throw StateError(message);
    }
    return Map<String, dynamic>.from(decoded['result'] as Map? ?? const {});
  }
}
