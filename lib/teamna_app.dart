import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/routes/app_routes.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/features/offline/presentation/cubit/connectivity_cubit.dart';
import 'package:t2mna/features/offline/presentation/cubit/sync_cubit.dart';
import 'package:t2mna/features/offline/presentation/views/offline_gate.dart';

class TeamnaApp extends StatelessWidget {
  const TeamnaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          initialRoute: RouteNames.splash,
          onGenerateRoute: AppRoutes.onGenerateRoute,
          builder: (context, child) => MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => ConnectivityCubit()),
              BlocProvider(create: (_) => SyncCubit()),
            ],
            child: OfflineGate(child: child!),
          ),
        );
      },
    );
  }
}