import 'package:flutter/material.dart';
import 'package:t2mna/features/home/presentation/widgets/home_view.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback? onActiveProjectsTap;
  final VoidCallback? onExploreTap;

  const HomeScreen({super.key, this.onActiveProjectsTap, this.onExploreTap});

  @override
  Widget build(BuildContext context) {
    return HomeView(
      onNavigateToWorkspace: onActiveProjectsTap,
      onNavigateToExplore: onExploreTap,
    );
  }
}
