import 'package:flutter/material.dart';
import 'package:teamna/core/routes/routes_name.dart';
import 'package:teamna/features/auth/presentation/ui/login_screen.dart';
import 'package:teamna/features/auth/presentation/ui/register_screen.dart';
import 'package:teamna/features/onboarding/presentation/ui/onboarding_screen.dart';
import 'package:teamna/features/profile_wizard/presentation/ui/profile_success.dart';
import 'package:teamna/features/profile_wizard/presentation/ui/profile_wizard_screen.dart';
import 'package:teamna/features/splash/presentation/splash_screen.dart';

abstract final class AppRoutes {
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      //  AUTH 

      case RouteNames.splash:
        return MaterialPageRoute(
          builder: (_) => const SplashScreen(),
          settings: settings,
        );
      case RouteNames.onboarding:
        return MaterialPageRoute(
          builder: (_) => const OnboardingScreen(),
          settings: settings,
        );
        case RouteNames.register:
        return MaterialPageRoute(
          builder: (_) => const RegisterScreen(),
          settings: settings,
        );
        case RouteNames.login:
        return MaterialPageRoute(
          builder: (_) => const LoginScreen(),
          settings: settings,
        );
        case RouteNames.profileWizard:
        return MaterialPageRoute(
          builder: (_) => const ProfileWizardScreen(),
          settings: settings,
        );
        case RouteNames.profileSuccess:
        return MaterialPageRoute(
          builder: (_) => const ProfileSuccessScreen(),
          settings: settings,
        );
        



    

      



      //  NOT FOUND 

      default:
        return _placeholderRoute(
          settings,
          'Not Found',
        );
    }
  }

  static MaterialPageRoute<void> _placeholderRoute(
    RouteSettings settings,
    String title,
  ) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => Scaffold(
        body: Center(
          child: Text(title),
        ),
      ),
    );
  }
}
