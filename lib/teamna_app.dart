import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/routes/app_routes.dart';
import 'package:t2mna/core/routes/routes_name.dart';

class TeamnaApp extends StatelessWidget {
  const TeamnaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          initialRoute: RouteNames.profileWizard,
          onGenerateRoute: AppRoutes.onGenerateRoute,
        );
      },
    );
  }
}
