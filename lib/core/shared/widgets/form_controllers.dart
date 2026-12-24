import 'package:flutter/material.dart';

/// Keeps dialog controllers alive until the route's exit animation finishes.
class FormControllers extends StatefulWidget {
  const FormControllers({
    super.key,
    required this.initialValues,
    required this.builder,
  });

  final List<String> initialValues;
  final Widget Function(BuildContext, List<TextEditingController>) builder;

  @override
  State<FormControllers> createState() => _FormControllersState();
}

class _FormControllersState extends State<FormControllers> {
  late final List<TextEditingController> _controllers = [
    for (final value in widget.initialValues)
      TextEditingController(text: value),
  ];

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _controllers);
}
