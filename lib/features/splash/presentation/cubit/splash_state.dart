import 'package:equatable/equatable.dart';

sealed class SplashState extends Equatable {
  const SplashState();

  @override
  List<Object?> get props => [];
}

final class SplashInitial extends SplashState {
  const SplashInitial();
}

final class SplashNavigateToOnboarding extends SplashState {
  const SplashNavigateToOnboarding();
}

final class SplashNavigateToLogin extends SplashState {
  const SplashNavigateToLogin();
}

class SplashNavigateToVerifyEmail extends SplashState {
  final String email;
  const SplashNavigateToVerifyEmail(this.email);
}

final class SplashNavigateToProfileWizard extends SplashState {
  const SplashNavigateToProfileWizard();
}

final class SplashNavigateToHome extends SplashState {
  const SplashNavigateToHome();
}
