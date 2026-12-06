
import 'package:flutter/material.dart';

class NotificationSectionLabel extends StatelessWidget {
  final String title;

  const NotificationSectionLabel({
    super.key,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Text(
        title,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Color(0xFF6E6584),
        ),
      ),
    );
  }
}
