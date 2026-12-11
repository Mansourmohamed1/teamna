import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/features/home/presentation/cubit/home_cubit.dart';
import 'package:t2mna/features/home/presentation/widgets/home_view.dart';

class HomeScreen extends StatelessWidget {
  final VoidCallback? onActiveProjectsTap;
  final VoidCallback? onExploreTap;

  const HomeScreen({super.key, this.onActiveProjectsTap, this.onExploreTap});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<HomeCubit>()..loadHomeData(),
      child: HomeView(
        onNavigateToWorkspace: onActiveProjectsTap,
        onNavigateToExplore: onExploreTap,
      ),
    );
  }
}
