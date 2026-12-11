import 'package:flutter/material.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';

/// Keeps Home's editorial visual language isolated from the global app scaffold.
class HomeScaffold extends StatelessWidget {
  const HomeScaffold({super.key, required this.body});

  final Widget body;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    body: TeamnaHomeBackground(child: body),
  );
}
