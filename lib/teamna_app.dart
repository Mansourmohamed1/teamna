import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/cache/cache_helper.dart';
import 'package:t2mna/core/network/connection_banner.dart';
import 'package:t2mna/core/network/connectivity_service.dart';
import 'package:t2mna/core/routes/app_routes.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/core/theme/app_theme.dart';
import 'package:t2mna/core/theme/theme_controller.dart';
import 'package:toastification/toastification.dart';

class TeamnaApp extends StatelessWidget {
  const TeamnaApp({super.key, this.navigatorKey});

  final GlobalKey<NavigatorState>? navigatorKey;

  @override
  Widget build(BuildContext context) {
    final themeController = sl<ThemeController>();

    return EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ar')],
      path: 'assets/translations',
      startLocale: switch (sl<CacheHelper>().languagePreference) {
        'en' => const Locale('en'),
        'ar' => const Locale('ar'),
        _ => null,
      },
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

              return ToastificationWrapper(
                child: MaterialApp(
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
                  theme: _contrast(
                    AppTheme.forBrightness(
                      Brightness.light,
                      context.locale.languageCode,
                    ),
                    themeController.highContrast,
                  ),
                  darkTheme: _contrast(
                    AppTheme.forBrightness(
                      Brightness.dark,
                      context.locale.languageCode,
                    ),
                    themeController.highContrast,
                  ),
                  builder: (context, child) {
                    if (child == null) return const SizedBox.shrink();
                    final media = MediaQuery.of(context);
                    final content = sl.isRegistered<ConnectivityService>()
                        ? GlobalConnectionBanner(
                            connectivityService: sl<ConnectivityService>(),
                            child: child,
                          )
                        : child;
                    return MediaQuery(
                      data: media.copyWith(
                        textScaler: TextScaler.linear(
                          media.textScaler.scale(14) /
                              14 *
                              themeController.textScale,
                        ),
                        boldText: media.boldText || themeController.boldText,
                        disableAnimations:
                            media.disableAnimations ||
                            themeController.reduceMotion,
                      ),
                      child: content,
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }

  static ThemeData _contrast(ThemeData theme, bool enabled) {
    if (!enabled) return theme;
    final dark = theme.brightness == Brightness.dark;
    return theme.copyWith(
      colorScheme: theme.colorScheme.copyWith(
        onSurface: dark ? Colors.white : Colors.black,
        onSurfaceVariant: dark ? Colors.white : const Color(0xFF292433),
        outline: dark ? Colors.white70 : const Color(0xFF534B60),
      ),
    );
  }
}
