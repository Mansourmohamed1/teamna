import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/utils/app_toast.dart';
import 'package:t2mna/features/home/presentation/widgets/teamna_home_background.dart';

import '../widgets/help_support_data.dart';
import '../widgets/help_support_widgets.dart';
import '../widgets/help_support_dialogs.dart';

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  String searchQuery = '';

  List<HelpTopic> get filteredTopics {
    return helpTopics.where((topic) {
      final query = searchQuery.toLowerCase();

      return topic.title.toLowerCase().contains(query) ||
          topic.subtitle.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> copySupportEmail() async {
    try {
      await Clipboard.setData(const ClipboardData(text: 'support@teamna.app'));
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Could not copy email.')));
      return;
    }
    if (!mounted) return;

    AppToast.showToast(
      context: context,
      title: 'Completed successfully',
      description: 'Support email copied',
      type: ToastificationType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    return TeamnaHomeBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
        child: Column(
          children: [
            const HelpSupportHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    HelpSearchField(
                      onChanged: (value) {
                        setState(() => searchQuery = value);
                      },
                    ),
                    const SizedBox(height: 24),
                    HelpTopicsSection(
                      topics: filteredTopics,
                      onTopicTap: (topic) {
                        showHelpTopicDetails(context, topic);
                      },
                    ),
                    const SizedBox(height: 18),
                    HelpContactSection(
                      onEmailTap: copySupportEmail,
                      onReportTap: () {
                        showHelpReportDialog(context);
                      },
                    ),
                    const SizedBox(height: 16),
                    const HelpResponseTip(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
