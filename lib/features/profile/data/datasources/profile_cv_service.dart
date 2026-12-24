import 'dart:io';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

/// CVs are stored separately from public profile documents. No download
/// tokens are requested or persisted. Reads use the authenticated Storage SDK.
class ProfileCvService {
  ProfileCvService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;
  static const maxBytes = 10 * 1024 * 1024;

  /// Validate the same original PDF in onboarding and profile uploads.
  static Future<void> validatePdf(File file, String name) async {
    final size = await file.length();
    if (!name.toLowerCase().endsWith('.pdf') || size < 5 || size > maxBytes) {
      throw const FormatException('Choose a PDF up to 10 MB');
    }
    final handle = await file.open();
    try {
      if (String.fromCharCodes(await handle.read(5)) != '%PDF-') {
        throw const FormatException('The selected file is not a PDF');
      }
    } finally {
      await handle.close();
    }
  }

  /// Remove documents downloaded for the previous session on a best-effort basis.
  static Future<void> clearTemporaryFiles() async {
    try {
      final directory = await getTemporaryDirectory();
      await for (final entry in directory.list()) {
        final name = entry.uri.pathSegments.last;
        if (entry is File &&
            RegExp(r'^teamna_cv_[A-Za-z0-9_-]+\.pdf$').hasMatch(name)) {
          try {
            await entry.delete();
          } on FileSystemException {
            // A viewer may still have the document open.
          }
        }
      }
    } catch (_) {
      // Cache cleanup must not prevent sign-out.
    }
  }

  static String get _functionsBase {
    if (const bool.fromEnvironment('USE_FIREBASE_EMULATORS')) {
      const configured = String.fromEnvironment('FIREBASE_EMULATOR_HOST');
      const project = String.fromEnvironment(
        'FIREBASE_EMULATOR_PROJECT_ID',
        defaultValue: 'demo-t2mna-local',
      );
      final host = configured.isNotEmpty
          ? configured
          : (kIsWeb || defaultTargetPlatform != TargetPlatform.android
                ? '127.0.0.1'
                : '10.0.2.2');
      return 'http://$host:5001/$project/us-central1';
    }
    const configured = String.fromEnvironment('FUNCTIONS_BASE_URL');
    return configured.isNotEmpty
        ? configured
        : 'https://us-central1-t2mna-f4ab0.cloudfunctions.net';
  }

  Future<Map<String, dynamic>> _request(
    String uid,
    String id, {
    bool checkOnly = false,
  }) async {
    final token = await _auth.currentUser?.getIdToken();
    if (token == null) throw StateError('Sign in required');
    final response = await http
        .post(
          Uri.parse('$_functionsBase/getProfileCv'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'uid': uid, 'fileId': id, 'checkOnly': checkOnly}),
        )
        .timeout(const Duration(seconds: 45));
    if (response.statusCode != 200) throw StateError('CV unavailable');
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _firestore.collection('cvAccess').doc(uid);

  Future<Map<String, dynamic>?> read(String uid) async {
    final snap = await _doc(uid).get();
    return snap.data();
  }

  /// Older profiles may contain a URL. It remains owner-only in this flow
  /// until the owner replaces it with a private Storage upload.
  Future<String?> legacyUrl() async {
    final data = (await _firestore.collection('users').doc(_uid).get()).data();
    final raw = data?['cvUrl'];
    if (raw is! String) return null;
    final uri = Uri.tryParse(raw.trim());
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty
        ? uri.toString()
        : null;
  }

  Future<void> removeLegacyReference() async {
    await _firestore.collection('users').doc(_uid).update({
      'cvUrl': FieldValue.delete(),
    });
  }

  Stream<Map<String, dynamic>?> watch(String uid) =>
      _doc(uid).snapshots().map((snapshot) => snapshot.data());

  Future<bool> exists(String uid, String fileId) async {
    if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(uid) ||
        !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(fileId))
      return false;
    try {
      return (await _request(uid, fileId, checkOnly: true))['available'] ==
          true;
    } catch (_) {
      return false;
    }
  }

  String get _uid =>
      _auth.currentUser?.uid ?? (throw StateError('Sign in required'));

  Future<void> upload(
    File file,
    String name,
    void Function(double) onProgress,
  ) async {
    final uid = _uid;
    await validatePdf(file, name);
    // A new object protects the current CV if the upload fails.
    final id = _firestore.collection('cvAccess').doc().id;
    final ref = _storage.ref('profileCvs/$uid/$id.pdf');
    final task = ref.putFile(
      file,
      SettableMetadata(contentType: 'application/pdf'),
    );
    final subscription = task.snapshotEvents.listen((s) {
      if (s.totalBytes > 0) onProgress(s.bytesTransferred / s.totalBytes);
    });
    try {
      await task;
      final previous = await _firestore.runTransaction<Map<String, dynamic>?>((
        tx,
      ) async {
        final old = (await tx.get(_doc(uid))).data();
        final userRef = _firestore.collection('users').doc(uid);
        final user = (await tx.get(userRef)).data();
        tx.set(_doc(uid), {
          'fileId': id,
          'name': name,
          'visibility': old?['visibility'] == 'members' ? 'members' : 'private',
          'updatedAt': FieldValue.serverTimestamp(),
        });
        if (user != null && user.containsKey('cvUrl')) {
          tx.update(userRef, {'cvUrl': FieldValue.delete()});
        }
        return old;
      });
      await _removeOld(uid, previous);
    } catch (_) {
      // Never remove a file that may already be the committed pointer.
      // An orphan is private and can be removed by the owner.
      rethrow;
    } finally {
      await subscription.cancel();
    }
  }

  Future<void> setVisibility(bool members) async {
    await _doc(_uid).update({
      'visibility': members ? 'members' : 'private',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> remove() async {
    final uid = _uid;
    final old = await _firestore.runTransaction<Map<String, dynamic>?>((
      tx,
    ) async {
      final data = (await tx.get(_doc(uid))).data();
      tx.delete(_doc(uid));
      return data;
    });
    await _removeOld(uid, old);
  }

  Future<void> _removeOld(String uid, Map<String, dynamic>? old) async {
    final id = old?['fileId'];
    if (id is! String || !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(id)) return;
    try {
      await _storage.ref('profileCvs/$uid/$id.pdf').delete();
    } on FirebaseException {
      // The pointer has already been removed. Storage cleanup can be retried.
    }
  }

  Future<void> open(String uid, String fileId) async {
    if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(uid) ||
        !RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(fileId)) {
      throw ArgumentError('Invalid CV reference');
    }
    final bytes = base64Decode((await _request(uid, fileId))['data'] as String);
    if (bytes.isEmpty || bytes.length > maxBytes)
      throw StateError('CV unavailable');
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/teamna_cv_$fileId.pdf');
    await file.writeAsBytes(bytes, flush: true);
    final result = await OpenFilex.open(file.path, type: 'application/pdf');
    if (result.type != ResultType.done) throw StateError('Unable to open PDF');
  }
}
