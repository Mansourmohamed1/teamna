class HelpTopic {
  final String title;
  final String subtitle;
  final String details;

  const HelpTopic({
    required this.title,
    required this.subtitle,
    required this.details,
  });
}

const helpTopics = [
  HelpTopic(
    title: 'How verification works',
    subtitle: 'Documents, timing and statuses',
    details:
        'Learn which documents are needed for verification, '
        'how the review process works, and what each verification '
        'status means. Make sure your submitted information is clear '
        'and up to date.',
  ),
  HelpTopic(
    title: 'Joining and leaving a team',
    subtitle: 'Applications and exit handoff',
    details:
        'You can explore available teams and send an application '
        'to join. If you decide to leave a team, make sure to '
        'complete the handoff process so your teammates can continue '
        'working without interruption.',
  ),
  HelpTopic(
    title: 'Flagging a blocker',
    subtitle: 'Tell your team what you’re waiting on',
    details:
        'Use the blocker feature to let your team know what is '
        'stopping your progress. Add a clear description so your '
        'teammates understand what you need.',
  ),
  HelpTopic(
    title: 'Account and password',
    subtitle: 'Sign-in and recovery',
    details:
        'If you have trouble signing in or accessing your account, '
        'check your login details and use the available recovery '
        'options. Contact support if you still need help.',
  ),
];
