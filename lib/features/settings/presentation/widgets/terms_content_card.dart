import 'package:flutter/material.dart';

import 'terms_section.dart';

class TermsContentCard extends StatelessWidget {
  final bool isPrivacy;

  const TermsContentCard({super.key, required this.isPrivacy});

  static const terms = [
    [
      '1. Using Teamna',
      'Teamna connects learners and graduates to build projects together. You agree to share accurate information and to treat teammates with respect.',
    ],
    [
      '2. Verification',
      'Verified badges are granted after an admin reviews your documents. We may ask for a new document if a record changes, and can remove a badge if the proof is found to be inaccurate.',
    ],
    [
      '3. Teams and handoffs',
      'When you leave a project you agree to file a handoff so your team can continue. Leaders agree to transfer leadership before exiting.',
    ],
    [
      '4. Your documents',
      'Verification files are stored privately and are only opened by Teamna admins for the purpose of review.',
    ],
    [
      '5. Changes',
      "If these terms change in a way that affects you, we'll ask you to review and accept the new version.",
    ],
  ];

  static const privacy = [
    [
      '1. Information we collect',
      'Teamna may collect the account details and information you provide when using the application.',
    ],
    [
      '2. How we use information',
      'Your information helps us provide the app features, manage accounts, and improve your experience.',
    ],
    [
      '3. Verification documents',
      'Documents submitted for verification are used for review purposes by authorized Teamna admins.',
    ],
    [
      '4. Data sharing',
      'Your information is handled for the purposes of operating and maintaining Teamna services.',
    ],
    [
      '5. Your privacy',
      'You can contact the Teamna support team if you have questions about your personal information.',
    ],
  ];

  @override
  Widget build(BuildContext context) {
    final sections = isPrivacy ? privacy : terms;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ListView.separated(
        padding: const EdgeInsets.only(top: 2, bottom: 8),
        itemCount: sections.length,
        separatorBuilder: (_, __) => const SizedBox(height: 22),
        itemBuilder: (context, index) {
          return TermsSection(
            title: sections[index][0],
            description: sections[index][1],
          );
        },
      ),
    );
  }
}
