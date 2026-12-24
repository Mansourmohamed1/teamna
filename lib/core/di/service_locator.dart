import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:t2mna/features/auth/data/data_sources/auth_remote_data_source.dart';
import 'package:t2mna/features/auth/data/repo/auth_repository_impl.dart';
import 'package:t2mna/features/auth/domain/repositories/auth_repository.dart';
import 'package:t2mna/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:t2mna/features/project_workspace/data/datasources/google_calendar_data_source.dart';
import 'package:t2mna/features/project_workspace/data/datasources/meeting_room_remote_datasource.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/meeting_room_cubit.dart';
import 'package:t2mna/features/leader_workspace/data/datasource/leader_workspace_remote_datasources.dart';
import 'package:t2mna/features/leader_workspace/data/repo/leader_workspace_repo_impl.dart';
import 'package:t2mna/features/leader_workspace/domain/repo/leader_workspace_repo.dart';
import 'package:t2mna/features/leader_workspace/domain/usecases/get_user_data_usecase.dart';
import 'package:t2mna/features/leader_workspace/domain/usecases/leader_workspace_usecases.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/cubit/leader_workspace_application_cubit.dart';
import 'package:t2mna/features/leader_workspace/presentation/leader_applicants/cubit/user_profile_cubit.dart';
import 'package:t2mna/features/profile/data/datasources/profile_firebase_datasource.dart';
import 'package:t2mna/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:t2mna/features/profile/domain/repositories/profile_repository.dart';
import 'package:t2mna/features/profile/domain/usecases/profile_usecases.dart';
import 'package:t2mna/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:t2mna/features/profile/presentation/cubit/profile_projects_cubit.dart';
import 'package:t2mna/features/Explore/data/datasources/project_attachments_datasource.dart';
import 'package:t2mna/features/Explore/domain/repositories/project_attachments_repository.dart';
import 'package:t2mna/features/Explore/presentation/cubit/project_attachments_cubit.dart';
import 'package:t2mna/features/profile_wizard/data/data_sources/profile_wizard_remote_data_source.dart';
import 'package:t2mna/features/profile_wizard/domain/repo/profile_wizard_repo.dart';
import 'package:t2mna/features/profile_wizard/domain/repo/profile_wizard_repository_impl.dart';
import 'package:t2mna/features/profile_wizard/presentation/cubit/profile_wizard_cubit.dart';
import 'package:t2mna/features/project_workspace/data/datasources/workspace_overview_remote_datasource.dart';
import 'package:t2mna/features/project_workspace/data/repo/workspace_overview_repository_impl.dart';
import 'package:t2mna/features/project_workspace/domain/repo/workspace_overview_repository.dart';
import 'package:t2mna/features/project_workspace/domain/usecase/watch_workspace_overview_usecase.dart';
import 'package:t2mna/features/project_workspace/presentation/cubit/workspace_overview_cubit.dart';
import 'package:t2mna/features/splash/presentation/cubit/splash_cubit.dart';
import 'package:t2mna/features/project_chat/data/direct_chat_repository.dart';
import 'package:t2mna/features/project_chat/data/project_chat_repository_impl.dart';
import 'package:t2mna/features/project_chat/domain/project_chat_repository.dart';

import '../cache/cache_helper.dart';

import 'package:t2mna/core/network/connectivity_service.dart';
import 'package:t2mna/core/services/upload/cloudinary_upload_service.dart';
import 'package:t2mna/core/services/upload/media_upload_service.dart';
import 'package:t2mna/core/theme/theme_controller.dart';

final sl = GetIt.instance;

Future<void> initServiceLocator() async {
  final sharedPreferences = await SharedPreferences.getInstance();
  final googleSignIn = GoogleSignIn.instance;
  await googleSignIn.initialize();
  sl.registerLazySingleton(() => sharedPreferences);
  sl.registerLazySingleton<ConnectivityService>(
    () => ConnectivityService()..start(),
  );
  sl.registerLazySingleton(() => FirebaseAuth.instance);
  sl.registerLazySingleton(() => FirebaseFirestore.instance);
  sl.registerLazySingleton(() => FirebaseStorage.instance);
  sl.registerLazySingleton<ProjectChatRepository>(
    () => ProjectChatRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<DirectChatRepository>(
    () => DirectChatRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => googleSignIn);

  sl.registerLazySingleton(() => CacheHelper(sl()));
  sl.registerLazySingleton(() => ThemeController(sl()));
  sl.registerLazySingleton<MediaUploadService>(() => CloudinaryUploadService());

  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(sl(), sl(), sl()),
  );
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(sl(), sl()),
  );
  sl.registerFactory(() => AuthCubit(sl()));
  sl.registerFactory(() => SplashCubit(sl(), sl(), sl()));

  sl.registerLazySingleton<ProfileWizardRemoteDataSource>(
    () => ProfileWizardRemoteDataSourceImpl(sl(), sl(), sl()),
  );
  sl.registerLazySingleton<ProfileWizardRepository>(
    () => ProfileWizardRepositoryImpl(sl(), sl()),
  );
  sl.registerFactory(() => ProfileWizardCubit(sl()));

  sl.registerLazySingleton<LeaderWorkspaceRemoteDataSource>(
    () => LeaderWorkspaceRemoteDataSourceImpl(firestore: sl()),
  );

  sl.registerLazySingleton<LeaderWorkspaceRepo>(
    () => LeaderWorkspaceRepoImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<LeaderWorkspaceUsecases>(
    () => LeaderWorkspaceUsecases(sl()),
  );

  sl.registerFactory<LeaderWorkspaceApplicationCubit>(
    () => LeaderWorkspaceApplicationCubit(usecases: sl()),
  );
  sl.registerLazySingleton<GetUserProfileUseCase>(
    () => GetUserProfileUseCase(sl()),
  );
  sl.registerFactory<UserProfileCubit>(() => UserProfileCubit(useCase: sl()));

  sl.registerLazySingleton<WorkspaceOverviewRemoteDataSource>(
    () => WorkspaceOverviewRemoteDataSourceImpl(firestore: sl()),
  );
  sl.registerLazySingleton<WorkspaceOverviewRepository>(
    () => WorkspaceOverviewRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton<WatchWorkspaceOverviewUseCase>(
    () => WatchWorkspaceOverviewUseCase(sl()),
  );
  sl.registerFactory<WorkspaceOverviewCubit>(
    () => WorkspaceOverviewCubit(useCase: sl()),
  );

  // Meeting Room
  sl.registerLazySingleton<GoogleCalendarDataSource>(
    () => GoogleCalendarDataSource(googleSignIn: sl(), firestore: sl()),
  );
  sl.registerLazySingleton<MeetingRoomRemoteDataSource>(
    () => MeetingRoomRemoteDataSourceImpl(firestore: sl()),
  );
  sl.registerFactory<MeetingRoomCubit>(
    () => MeetingRoomCubit(sl(), googleCalendar: sl()),
  );

  // Unified Profile
  sl.registerLazySingleton<ProfileFirebaseDataSource>(
    () => ProfileFirebaseDataSource(firestore: sl(), auth: sl()),
  );
  sl.registerLazySingleton<ProfileRepository>(
    () => ProfileRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<ProfileUseCases>(() => ProfileUseCases(sl()));
  sl.registerFactory<ProfileCubit>(() => ProfileCubit(sl()));
  sl.registerFactory<ProfileProjectsCubit>(() => ProfileProjectsCubit(sl()));

  // Project Attachments
  sl.registerLazySingleton<ProjectAttachmentsDataSource>(
    () => ProjectAttachmentsDataSource(
      uploadService: sl(),
      firestore: sl(),
      auth: sl(),
    ),
  );
  sl.registerLazySingleton<ProjectAttachmentsRepository>(
    () => ProjectAttachmentsRepositoryImpl(sl()),
  );
  sl.registerFactory<ProjectAttachmentsCubit>(
    () => ProjectAttachmentsCubit(sl()),
  );
}
