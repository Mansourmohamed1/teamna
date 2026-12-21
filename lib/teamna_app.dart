import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/routes/app_routes.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/core/theme/theme_controller.dart';

class TeamnaApp extends StatelessWidget {
  const TeamnaApp({super.key, this.navigatorKey});

  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  Widget build(BuildContext context) {
    final themeController = sl<ThemeController>();

    return EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ar')],
      path: 'assets/translations',
      // Keep the interface in English until the localization phase wires the
      // device-following preference and Settings override.
      startLocale: const Locale('en'),
      saveLocale: false,
      fallbackLocale: const Locale('en'),
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (context, child) {
          return AnimatedBuilder(
            animation: themeController,
            builder: (context, _) {
              final brightness = themeController.themeMode == ThemeMode.dark
                  ? Brightness.dark
                  : themeController.themeMode == ThemeMode.light
                  ? Brightness.light
                  : WidgetsBinding
                        .instance
                        .platformDispatcher
                        .platformBrightness;
              final isDark = brightness == Brightness.dark;

              SystemChrome.setSystemUIOverlayStyle(
                SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness: isDark
                      ? Brightness.light
                      : Brightness.dark,
                  statusBarBrightness: isDark
                      ? Brightness.dark
                      : Brightness.light,
                  systemNavigationBarColor: isDark
                      ? AppTheme.darkScaffold
                      : AppTheme.lightScaffold,
                  systemNavigationBarIconBrightness: isDark
                      ? Brightness.light
                      : Brightness.dark,
                ),
              );

              return MaterialApp(
                locale: context.locale,
                supportedLocales: context.supportedLocales,
                localizationsDelegates: context.localizationDelegates,
                navigatorKey: navigatorKey,
                debugShowCheckedModeBanner: false,
                initialRoute: RouteNames.splash,
                // Always boot through the splash/auth flow, even when the app is
                // launched by a link; DeepLinkService opens the link afterwards.
                onGenerateInitialRoutes: (_) => [
                  AppRoutes.onGenerateRoute(
                    const RouteSettings(name: RouteNames.splash),
                  )!,
                ],
                onGenerateRoute: AppRoutes.onGenerateRoute,
                themeMode: themeController.themeMode,
                theme: AppTheme.light,
                darkTheme: AppTheme.dark,
              );
            },
          );
        },
      ),
    );
  }
}
