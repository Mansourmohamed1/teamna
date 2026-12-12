import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lottie/lottie.dart';
import 'package:t2mna/core/constants/app_assets.dart';
import 'package:t2mna/core/di/service_locator.dart';
import 'package:t2mna/core/routes/routes_name.dart';
import 'package:t2mna/features/splash/presentation/cubit/splash_cubit.dart';
import 'package:t2mna/features/splash/presentation/cubit/splash_state.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _isAnimationCompleted = false;
  String? _pendingRoute;
  Object? _pendingArguments;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _isAnimationCompleted = true;
        _tryNavigate();
      }
    });

    _controller.forward();
  }

  void _tryNavigate() {
    if (!mounted) return;
    if (_isAnimationCompleted && _pendingRoute != null) {
      Navigator.pushReplacementNamed(
        context,
        _pendingRoute!,
        arguments: _pendingArguments,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<SplashCubit>()..checkAppStart(),
      child: BlocListener<SplashCubit, SplashState>(
        listener: (context, state) {
          final route = switch (state) {
            SplashNavigateToOnboarding() => RouteNames.onboarding,
            SplashNavigateToLogin() => RouteNames.login,
            SplashNavigateToProfileWizard() => RouteNames.profileWizard,
            SplashNavigateToHome() => RouteNames.mainApp,
            SplashNavigateToVerifyEmail(:final email) => () {
              _pendingArguments = email;
              return RouteNames.verifyEmail;
            }(),
            SplashInitial() => null,
          };

          if (route != null) {
            _pendingRoute = route;
            _tryNavigate();
          }
        },
        child: Scaffold(
          body: SizedBox(
            width: double.infinity,
            height: double.infinity,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: Lottie.asset(
                    AppAssets.splashWavesLottie,
                    controller: _controller,
                    fit: BoxFit.cover,
                  ),
                ),
                Lottie.asset(
                  AppAssets.splashLogoLottie,
                  controller: _controller,
                  width: 250.w,
                  fit: BoxFit.contain,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
