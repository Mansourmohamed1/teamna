import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:t2mna/features/auth/presentation/ui/login_screen.dart';
import 'package:t2mna/features/auth/presentation/ui/register_screen.dart';
import 'package:t2mna/features/main/main_screen.dart';
import 'package:t2mna/features/onboarding/presentation/ui/onboarding_screen.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/profile_success_screen.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/profile_wizard_screen.dart';
import 'package:t2mna/features/splash/presentation/splash_screen.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/presentation/pages/developer_workspace/developer_workspace_screen.dart';
import 'package:t2mna/features/project_workspace/presentation/pages/leader_workspace/leader_workspace_screen.dart';
import 'package:t2mna/features/project_workspace/presentation/pages/project_workspace_screen.dart';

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
      case RouteNames.login:
        return MaterialPageRoute(
          builder: (context) => BlocProvider(
            create: (context) => getIt<AuthCubit>(),
            child: const LoginScreen(),
          ),
          settings: settings,
        );

      case RouteNames.register:
        return MaterialPageRoute(
          builder: (context) => BlocProvider(
            create: (context) => getIt<AuthCubit>(),
            child: const RegisterScreen(),
          ),
          settings: settings,
        );
      case RouteNames.profileWizard:
        return MaterialPageRoute(
          builder: (_) => const ProfileWizardScreen(),
          settings: settings,
        );
      case RouteNames.profileSuccess:
        final args = settings.arguments as Map<String, String>?;
        return MaterialPageRoute(
          builder: (_) => ProfileSuccessScreen(
            initiativeName: args?['initiativeName'] ?? '',
            profileSummary: args?['profileSummary'] ?? '',
          ),
          settings: settings,
        );
      case RouteNames.mainApp:
        return MaterialPageRoute(
          builder: (_) => const MainScreen(),
          settings: settings,
        );
      case RouteNames.projectWorkspace:
        return MaterialPageRoute(
          builder: (_) => const ProjectWorkspaceScreen(),
          settings: settings,
        );
      case RouteNames.leaderWorkspace:
        return MaterialPageRoute(
          builder: (_) => LeaderWorkspaceScreen(
            project: settings.arguments as ProjectWorkspaceModel,
          ),
          settings: settings,
        );

      case RouteNames.developerWorkspace:
        return MaterialPageRoute(
          builder: (_) => DeveloperWorkspaceScreen(
            project: settings.arguments as ProjectWorkspaceModel,
          ),
          settings: settings,
        );

      default:
        return _placeholderRoute(settings, 'Not Found');
    }
  }

  static MaterialPageRoute<void> _placeholderRoute(
    RouteSettings settings,
    String title,
  ) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => Scaffold(body: Center(child: Text(title))),
    );
  }
}
