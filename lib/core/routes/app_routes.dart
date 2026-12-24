import 'package:flutter/material.dart';
import 'package:t2mna/features/notifications/presentation/pages/notification_center_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/core/services/deep_link_service.dart';
import 'package:t2mna/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:t2mna/features/auth/presentation/ui/forget_pass.dart';
import 'package:t2mna/features/auth/presentation/ui/login_screen.dart';
import 'package:t2mna/features/auth/presentation/ui/register_screen.dart';
import 'package:t2mna/features/auth/presentation/ui/verify_email_screen.dart';
import 'package:t2mna/features/developer_workspace/presentation/screens/developer_workspace_screen.dart';
import 'package:t2mna/features/home/presentation/cubit/application_detail_cubit.dart';
import 'package:t2mna/features/home/presentation/views/application_details_screen.dart';
import 'package:t2mna/features/leader_workspace/presentation/screens/leader_workspace_screen.dart';
import 'package:t2mna/features/main/main_screen.dart';
import 'package:t2mna/features/onboarding/presentation/ui/onboarding_screen.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/profile_success_screen.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/profile_wizard_screen.dart';
import 'package:t2mna/features/splash/presentation/splash_screen.dart';
import 'package:t2mna/features/project_workspace/data/models/project_workspace.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/meeting_room_cubit.dart';
import 'package:t2mna/features/project_workspace/presentation/pages/project_workspace_screen.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/meeting_room_screen.dart';
import 'package:t2mna/features/project_workspace/presentation/screens/project_invitation_screen.dart';
import 'package:t2mna/features/task_management/data/repositories/task_repository_impl.dart';
import 'package:t2mna/features/task_management/domain/usecases/task_usecases.dart';
import 'package:t2mna/features/task_management/presentation/cubit/task_cubit.dart';
import 'package:t2mna/features/task_management/presentation/screens/task_board_screen.dart';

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
      case RouteNames.forgotPassword:
        return MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) => sl<AuthCubit>(),
            child: const ForgotPasswordScreen(),
          ),
        );
      case RouteNames.mainApp:
        return MaterialPageRoute(
          builder: (_) => const MainScreen(),
          settings: settings,
        );
      case RouteNames.applicationDetails:
        final args = settings.arguments;
        final String applicationId;
        final initialApp = args is ApplicationDetailsArguments
            ? args.initialApplication
            : null;
        if (args is ApplicationDetailsArguments) {
          applicationId = args.applicationId;
        } else if (args is String) {
          applicationId = args;
        } else {
          applicationId = '';
        }
        return MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) => getIt<ApplicationDetailCubit>(),
            child: ApplicationDetailsScreen(
              applicationId: applicationId,
              initialApplication: initialApp,
            ),
          ),
          settings: settings,
        );
      case RouteNames.projectWorkspace:
        return MaterialPageRoute(
          builder: (_) => const ProjectWorkspaceScreen(),
          settings: settings,
        );
      case RouteNames.leaderWorkspace:
        final arguments = settings.arguments;
        final workspaceArguments = arguments is LeaderWorkspaceRouteArguments
            ? arguments
            : null;
        return MaterialPageRoute(
          builder: (_) => LeaderWorkspaceScreen(
            project:
                workspaceArguments?.project ??
                arguments as ProjectWorkspaceModel,
            initialTab: workspaceArguments?.initialTab ?? 0,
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

      case RouteNames.meetingRoom:
        final args = settings.arguments as MeetingRoomRouteArguments;
        return MaterialPageRoute(
          builder: (_) => BlocProvider<MeetingRoomCubit>(
            create: (_) =>
                sl<MeetingRoomCubit>()..watchMeetings(args.projectId),
            child: MeetingRoomScreen(
              projectId: args.projectId,
              actorId: args.actorId,
              isPrimaryLeader: args.isPrimaryLeader,
              canCreateMeetings: args.canCreateMeetings,
              canManageMeetings: args.canManageMeetings,
            ),
          ),
          settings: settings,
        );
      case RouteNames.verifyEmail:
        final email = settings.arguments as String;
        return MaterialPageRoute(
          builder: (_) => BlocProvider(
            create: (_) => sl<AuthCubit>(),
            child: VerifyEmailScreen(email: email),
          ),
        );

      case RouteNames.taskBoard:
        final arguments = settings.arguments;
        final taskBoardArguments = arguments is TaskBoardArguments
            ? arguments
            : TaskBoardArguments(project: arguments as ProjectWorkspaceModel);
        return MaterialPageRoute(
          builder: (_) => TaskBoardScreen(
            project: taskBoardArguments.project,
            cubit: TaskCubit(TaskUseCases(TaskRepositoryImpl())),
            onlyAssignedToCurrentUser:
                taskBoardArguments.onlyAssignedToCurrentUser,
          ),
          settings: settings,
        );

      case RouteNames.notifications:
        return MaterialPageRoute(
          builder: (_) => const NotificationCenterScreen(),
          settings: settings,
        );

      case RouteNames.projectInvitation:
        final args = settings.arguments as Map<String, String>?;
        return MaterialPageRoute(
          builder: (_) => ProjectInvitationScreen(
            projectId: args?['projectId'] ?? '',
            inviteId: args?['inviteId'] ?? '',
          ),
          settings: settings,
        );

      default:
        final uri = Uri.tryParse(settings.name ?? '');
        // Safety net: `/p/<id>` pushed by name (normally DeepLinkService
        // opens it).
        if (uri != null) {
          final link = DeepLinkService.parse(uri);
          if (link is ProjectDeepLink) {
            return DeepLinkService.projectRoute(
              link.projectId,
              roleId: link.roleId,
            );
          }
        }
        if (uri != null && uri.path == RouteNames.projectInvitation) {
          return MaterialPageRoute(
            builder: (_) => ProjectInvitationScreen(
              projectId: uri.queryParameters['projectId'] ?? '',
              inviteId: uri.queryParameters['inviteId'] ?? '',
            ),
            settings: settings,
          );
        }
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

class MeetingRoomRouteArguments {
  const MeetingRoomRouteArguments({
    required this.projectId,
    required this.actorId,
    this.isPrimaryLeader = false,
    this.canCreateMeetings = false,
    this.canManageMeetings = false,
  });

  final String projectId;
  final String actorId;
  final bool isPrimaryLeader;
  final bool canCreateMeetings;
  final bool canManageMeetings;
}
