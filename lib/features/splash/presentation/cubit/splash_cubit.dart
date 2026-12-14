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

  SplashCubit(this._firebaseAuth, this._firestore, this._cacheHelper)
    : super(const SplashInitial());

  Future<void> checkAppStart() async {
    final minSplashDelay = Future<void>.delayed(
      const Duration(milliseconds: 1200),
    );

    if (!_cacheHelper.hasSeenOnboarding) {
      await minSplashDelay;
      if (!isClosed) emit(const SplashNavigateToOnboarding());
      return;
    }

    final currentUser = _firebaseAuth.currentUser;
    if (currentUser == null) {
      await minSplashDelay;
      if (!isClosed) emit(const SplashNavigateToLogin());
      return;
    }

    bool isProfileCompleted = _cacheHelper.isProfileCompleted ?? false;

    final reloadFuture = () async {
      try {
        await currentUser.reload().timeout(const Duration(seconds: 4));
      } catch (_) {}
    }();

    final profileFuture = () async {
      try {
        final doc = await _firestore
            .collection(FirebaseConstants.usersCollection)
            .doc(currentUser.uid)
            .get()
            .timeout(const Duration(seconds: 4));

        if (doc.exists) {
          isProfileCompleted =
              doc.data()?['profileCompleted'] as bool? ?? false;
          await _cacheHelper.setProfileCompleted(isProfileCompleted);
        }
      } catch (_) {}
    }();

    await Future.wait([minSplashDelay, reloadFuture, profileFuture]);
    if (isClosed) return;

    final refreshedUser = _firebaseAuth.currentUser;
    if (refreshedUser == null) {
      emit(const SplashNavigateToLogin());
      return;
    }
    if (!refreshedUser.emailVerified) {
      emit(SplashNavigateToVerifyEmail(refreshedUser.email ?? ''));
      return;
    }

    if (isProfileCompleted) {
      emit(const SplashNavigateToHome());
    } else {
      emit(const SplashNavigateToProfileWizard());
    }
  }
}
