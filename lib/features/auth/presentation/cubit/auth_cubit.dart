import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/features/auth/domain/repositories/auth_repository.dart';

import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthRepository _authRepository;

  AuthCubit(this._authRepository) : super(const AuthInitial());

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    emit(const AuthLoading());
    final result = await _authRepository.register(
      fullName: fullName,
      email: email,
      password: password,
    );
    result.fold(
      (failure) => emit(AuthError(failure.messageKey)),
      (user) => emit(AuthRegisterSuccess(user)),
    );
  }

  Future<void> login({required String email, required String password}) async {
    emit(const AuthLoading());
    final result = await _authRepository.login(
      email: email,
      password: password,
    );
    await result.fold((failure) async => emit(AuthError(failure.messageKey)), (
      user,
    ) async {
      final verifiedResult = await _authRepository.checkEmailVerified();
      verifiedResult.fold(
        (failure) => emit(AuthError(failure.messageKey)),
        (isVerified) => isVerified
            ? emit(AuthLoginSuccess(user))
            : emit(const AuthEmailNotVerified()),
      );
    });
  }

  Future<void> signInWithGoogle() async {
    emit(const AuthLoading());
    final result = await _authRepository.signInWithGoogle();
    result.fold(
      (failure) => emit(AuthError(failure.messageKey)),
      (user) => emit(AuthLoginSuccess(user)),
    );
  }

  Future<void> resetPassword({required String email}) async {
    emit(const AuthLoading());
    final result = await _authRepository.resetPassword(email: email);
    result.fold(
      (failure) => emit(AuthError(failure.messageKey)),
      (_) => emit(const AuthPasswordResetSent()),
    );
  }

  Future<void> logout() async {
    emit(const AuthLoading());
    final result = await _authRepository.logout();
    result.fold(
      (failure) => emit(AuthError(failure.messageKey)),
      (_) => emit(const AuthLoggedOut()),
    );
  }

  Future<void> checkEmailVerified() async {
    emit(const AuthLoading());
    final result = await _authRepository.checkEmailVerified();
    result.fold(
      (failure) => emit(AuthError(failure.messageKey)),
      (isVerified) => isVerified
          ? emit(const AuthEmailVerified())
          : emit(const AuthEmailNotVerified()),
    );
  }

  Future<void> resendVerificationEmail() async {
    emit(const AuthLoading());
    final result = await _authRepository.resendVerificationEmail();
    result.fold(
      (failure) => emit(AuthError(failure.messageKey)),
      (_) => emit(const AuthVerificationEmailSent()),
    );
  }
}
