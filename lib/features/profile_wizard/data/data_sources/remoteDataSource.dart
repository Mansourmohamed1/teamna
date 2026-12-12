import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:t2mna/core/constants/firebase_constants.dart';
import 'package:t2mna/features/profile_wizard/data/model/profile_wizard_data.dart';

abstract class ProfileWizardRemoteDataSource {
  Future<void> submitProfile({
    required ProfileWizardData data,
    required bool withVerification,
  });

  Future<void> skipProfile();
}

class ProfileWizardRemoteDataSourceImpl
    implements ProfileWizardRemoteDataSource {
  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  ProfileWizardRemoteDataSourceImpl(
    this._firebaseAuth,
    this._firestore,
    this._storage,
  );

  String get _uid => _firebaseAuth.currentUser!.uid;

  @override
  Future<void> submitProfile({
    required ProfileWizardData data,
    required bool withVerification,
  }) async {
    String? docUrl;

    if (withVerification &&
        data.filePath != null &&
        data.filePath!.isNotEmpty) {
      final file = File(data.filePath!);
      final ext = data.fileName?.split('.').last ?? 'jpg';
      final ref = _storage
          .ref()
          .child('verifications')
          .child(_uid)
          .child('proof_${DateTime.now().millisecondsSinceEpoch}.$ext');

      await ref.putFile(file);
      docUrl = await ref.getDownloadURL();
    }

    await _firestore
        .collection(FirebaseConstants.usersCollection)
        .doc(_uid)
        .set(
          data.toFirestoreMap(verificationDocUrl: docUrl),
          SetOptions(merge: true),
        );
  }

  @override
  Future<void> skipProfile() async {
    await _firestore
        .collection(FirebaseConstants.usersCollection)
        .doc(_uid)
        .set({'profileCompleted': true}, SetOptions(merge: true));
  }
}
