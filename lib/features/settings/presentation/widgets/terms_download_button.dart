import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';
import 'package:t2mna/core/utils/app_toast.dart';

class TermsDownloadButton extends StatelessWidget {
  const TermsDownloadButton({super.key});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        AppToast.showToast(
          context: context,
          title: 'Not available yet',
          description: 'PDF download is not connected yet.',
          type: ToastificationType.info,
        );
      },
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border.all(color: Theme.of(context).colorScheme.outline),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          'Download as PDF',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ),
    );
  }
}
