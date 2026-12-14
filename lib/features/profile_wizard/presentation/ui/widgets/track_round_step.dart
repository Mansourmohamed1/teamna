import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:t2mna/core/constants/app_sizes.dart';
import 'package:t2mna/core/shared/widgets/app_text_field.dart';
import 'package:t2mna/features/profile_wizard/data/model/profile_wizard_data.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/widgets/chip_group.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/widgets/section_label.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/widgets/selector.dart';
import 'package:t2mna/features/profile_wizard/presentation/ui/widgets/wizard_layout.dart';

class TrackRoundStep extends StatelessWidget {
  final ProfileWizardData data;
  final VoidCallback onChanged;

  const TrackRoundStep({
    super.key,
    required this.data,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return WizardStepLayout(
      title: data.isDepi ? 'Your track & round' : 'Your track & status',
      subtitle: 'This is how teammates will find and trust you.',
      children: [
        const SectionLabel('Track'),
        ChipGroup(
          options: ProfileOptions.tracks,
          selected: {data.track},
          onTap: (v) {
            data.track = v;
            onChanged();
          },
        ),
        if (data.track == ProfileOptions.other) ...[
          SizedBox(height: AppSizes.md.h),
          AppTextField(
            label: 'Specify your track',
            hint: 'e.g. Cybersecurity, AI, Embedded',
            controller: data.otherTrackController,
            prefixIcon: Icons.info_outline,
          ),
        ],
        if (data.isDepi) ...[
          SizedBox(height: AppSizes.xl.h),
          const SectionLabel('Round'),
          SegmentedSelector(
            options: ProfileOptions.rounds,
            selected: data.round,
            onChanged: (v) {
              data.round = v;
              onChanged();
            },
          ),
          if (data.round == ProfileOptions.other) ...[
            SizedBox(height: AppSizes.md.h),
            AppTextField(
              label: 'Specify your round',
              hint: 'e.g. Round 4, Round 9',
              controller: data.otherRoundController,
              prefixIcon: Icons.info_outline,
            ),
          ],
        ],
        SizedBox(height: AppSizes.xl.h),
        const SectionLabel('Status'),
        SegmentedSelector(
          options: ProfileOptions.statuses,
          selected: data.status,
          onChanged: (v) {
            data.status = v;
            onChanged();
          },
        ),
        if (data.status == ProfileOptions.other) ...[
          SizedBox(height: AppSizes.md.h),
          AppTextField(
            label: 'Specify your status',
            hint: 'e.g. Freelancer, Mentor',
            controller: data.otherStatusController,
            prefixIcon: Icons.info_outline,
          ),
        ],
      ],
    );
  }
}
