import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teamna/features/auth/data/data_sources/auth_remote_dataSource.dart';
import 'package:teamna/features/auth/data/repo/auth_repository_impl.dart';
import 'package:teamna/features/auth/domain/repositories/auth_repository.dart';
import 'package:teamna/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:teamna/features/profile_wizard/data/data_sources/remoteDataSource.dart';
import 'package:teamna/features/profile_wizard/domain/repo/profile_wizard_repo.dart';
import 'package:teamna/features/profile_wizard/domain/repo/profile_wizard_repository_impl.dart';
import 'package:teamna/features/profile_wizard/presentation/cubit/profile_wizard_cubit.dart';
import 'package:teamna/features/splash/presentation/cubit/splash_cubit.dart';
import '../cache/cache_helper.dart';

final sl = GetIt.instance;

Future<void> initServiceLocator() async {

  final sharedPreferences = await SharedPreferences.getInstance();
  sl.registerLazySingleton(() => sharedPreferences);
  sl.registerLazySingleton(() => FirebaseAuth.instance);
  sl.registerLazySingleton(() => FirebaseFirestore.instance);
  sl.registerLazySingleton(() => FirebaseStorage.instance);
  sl.registerLazySingleton(() => GoogleSignIn());

  sl.registerLazySingleton(() => CacheHelper(sl()));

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
}