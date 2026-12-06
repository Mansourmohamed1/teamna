
import 'package:flutter/material.dart';

class ProfileVisibilitySelector extends StatelessWidget {
  final String selectedValue;
  final ValueChanged<String> onChanged;

  const ProfileVisibilitySelector({
    super.key,
    required this.selectedValue,
    required this.onChanged,
  });

  static const options = [
    'Everyone',
    'Teams only',
    'Only me',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: const Color(0xFFEBDDCF),
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: options.map((option) {
          final selected = selectedValue == option;

          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(option),
              child: Container(
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFF5B3AA8)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  option,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: selected
                        ? Colors.white
                        : const Color(0xFF6E6584),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
