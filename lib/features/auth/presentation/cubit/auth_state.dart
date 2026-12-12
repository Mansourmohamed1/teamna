import 'package:equatable/equatable.dart';
import 'package:t2mna/features/auth/domain/entities/user_entity.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

final class AuthInitial extends AuthState {
  const AuthInitial();
}

final class AuthLoading extends AuthState {
  const AuthLoading();
}

final class AuthLoginSuccess extends AuthState {
  final UserEntity user;
  const AuthLoginSuccess(this.user);

  @override
  List<Object?> get props => [user];
}

final class AuthRegisterSuccess extends AuthState {
  final UserEntity user;
  const AuthRegisterSuccess(this.user);

  @override
  List<Object?> get props => [user];
}

final class AuthPasswordResetSent extends AuthState {
  const AuthPasswordResetSent();
}

final class AuthLoggedOut extends AuthState {
  const AuthLoggedOut();
}

final class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);

  @override
  List<Object?> get props => [message];
}

final class AuthEmailVerified extends AuthState {
  const AuthEmailVerified();
}

final class AuthEmailNotVerified extends AuthState {
  const AuthEmailNotVerified();
}

final class AuthVerificationEmailSent extends AuthState {
  const AuthVerificationEmailSent();
}
