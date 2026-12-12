import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/cache/cache_helper.dart';
import 'package:t2mna/core/constants/firebase_constants.dart';
import 'splash_state.dart';

class SplashCubit extends Cubit<SplashState> {
  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;
  final CacheHelper _cacheHelper;

  SplashCubit(
    this._firebaseAuth,
    this._firestore,
    this._cacheHelper,
  ) : super(const SplashInitial());

  Future<void> checkAppStart() async {
    await Future.delayed(const Duration(seconds: 2));

    if (!_cacheHelper.hasSeenOnboarding) {
      emit(const SplashNavigateToOnboarding());
      return;
    }

    final currentUser = _firebaseAuth.currentUser;
    if (currentUser == null) {
      emit(const SplashNavigateToLogin());
      return;
    }

    try {
      await currentUser.reload();
    } catch (_) {}

    final refreshedUser = _firebaseAuth.currentUser;
    if (refreshedUser != null && !refreshedUser.emailVerified) {
      emit(SplashNavigateToVerifyEmail(refreshedUser.email ?? ''));
      return;
    }

    bool isProfileCompleted = _cacheHelper.isProfileCompleted ?? false;

    try {
      final doc = await _firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(currentUser.uid)
          .get();

      if (doc.exists) {
        isProfileCompleted = doc.data()?['profileCompleted'] as bool? ?? false;
        await _cacheHelper.setProfileCompleted(isProfileCompleted);
      }
    } catch (_) {}

    if (isProfileCompleted) {
      emit(const SplashNavigateToHome());
    } else {
      emit(const SplashNavigateToProfileWizard());
    }
  }
}