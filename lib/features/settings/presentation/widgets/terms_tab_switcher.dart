import 'package:flutter/material.dart';
import 'terms_colors.dart';

class TermsTabSwitcher extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const TermsTabSwitcher({
    super.key,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: TermsColors.white,
        border: Border.all(color: TermsColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          _tab('Terms of use', 0),
          _tab('Privacy policy', 1),
        ],
      ),
    );
  }

  Widget _tab(String title, int index) {
    final selected = selectedIndex == index;

    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(index),
        child: Container(
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? TermsColors.purple : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            title,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: selected
                  ? TermsColors.white
                  : TermsColors.secondary,
            ),
          ),
        ),
      ),
    );
  }
}