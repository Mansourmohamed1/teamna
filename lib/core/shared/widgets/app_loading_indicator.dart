import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:t2mna/core/constants/app_assets.dart';

class AppLoadingIndicator extends StatelessWidget {
  const AppLoadingIndicator({
    super.key,
    this.size = 48,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Lottie.asset(
        AppAssets.loadingAnimation,
        width: size,
        height: size,
        fit: BoxFit.contain,
      ),
    );
  }
}
