import 'package:flutter/material.dart';
import 'package:t2mna/core/theme/app_colors.dart';
import 'package:t2mna/core/theme/app_text_style.dart';

import 'apply_section_header.dart';

class ApplyAvailabilitySection extends StatelessWidget {
  final String selectedHours;
  final Set<String> selectedDays;
  final List<String> weekDays;
  final ValueChanged<String> onHoursChanged;
  final ValueChanged<String> onDayToggled;

  const ApplyAvailabilitySection({
    super.key,
    required this.selectedHours,
    required this.selectedDays,
    required this.weekDays,
    required this.onHoursChanged,
    required this.onDayToggled,
  });

  @override
  Widget build(BuildContext context) {
    const hourOptions = ['5h', '10h', '15h'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ApplySectionHeader(
          title: 'Weekly availability',
          subtitle: 'Let the project leader know when you are available.',
          icon: Icons.calendar_month_rounded,
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.primaryColor.withValues(alpha: .08),
            ),
          ),
          child: Row(
            children: hourOptions.map((item) {
              final selected = selectedHours == item;

              return Expanded(
                child: GestureDetector(
                  onTap: () => onHoursChanged(item),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primaryColor
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        '$item / week',
                        style: TextStyles.caption2.copyWith(
                          color: selected ? Colors.white : AppColors.greyColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Available days',
          style: TextStyles.caption.copyWith(
            color: AppColors.blackColor,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 10,
          children: weekDays.map((day) {
            final selected = selectedDays.contains(day);
            return GestureDetector(
              onTap: () => onDayToggled(day),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 47,
                height: 47,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? AppColors.primaryColor : Colors.white,
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: selected
                        ? AppColors.primaryColor
                        : AppColors.primaryColor.withValues(alpha: .12),
                  ),
                ),
                child: Text(
                  day,
                  style: TextStyles.caption2.copyWith(
                    color: selected ? Colors.white : AppColors.primaryColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
