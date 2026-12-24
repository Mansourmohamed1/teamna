import 'package:flutter/material.dart';
import 'package:t2mna/core/shared/recruitment_window.dart';
import 'package:t2mna/core/shared/widgets/local_date_time_picker.dart';

class ApplicationScheduleCard extends StatelessWidget {
  final DateTime? opensAt;
  final DateTime? closesAt;
  final ValueChanged<DateTime> onOpeningChanged;
  final ValueChanged<DateTime> onClosingChanged;
  final bool enabled;

  const ApplicationScheduleCard({
    super.key,
    required this.opensAt,
    required this.closesAt,
    required this.onOpeningChanged,
    required this.onClosingChanged,
    this.enabled = true,
  });

  Future<void> _pick(
    BuildContext context,
    DateTime? value,
    ValueChanged<DateTime> onChanged,
  ) async {
    final selected = await pickLocalDateTime(context, initial: value);
    if (selected != null && context.mounted) onChanged(selected);
  }

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    String label(String en, String arabic) => ar ? arabic : en;
    final localizations = MaterialLocalizations.of(context);
    String format(DateTime? value) {
      if (value == null) {
        return label('Choose date and time', 'اختر التاريخ والوقت');
      }
      final local = value.toLocal();
      return '${localizations.formatMediumDate(local)} · ${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
    }

    final window = RecruitmentWindow(opensAt: opensAt, closesAt: closesAt);
    final state = window.stateAt(DateTime.now());
    final status = switch (state) {
      RecruitmentWindowState.scheduled => label('Scheduled', 'مجدول'),
      RecruitmentWindowState.open => label(
        'Open for applications',
        'الطلبات مفتوحة',
      ),
      RecruitmentWindowState.closed => label('Closed', 'مغلق'),
      RecruitmentWindowState.expired => label('Expired', 'انتهت المدة'),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label('Application schedule', 'جدول التقديم'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              label(
                'Choose when applications open and close. Times are shown in your local time zone.',
                'حدد وقت فتح الطلبات وإغلاقها. تظهر الأوقات حسب منطقتك الزمنية.',
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_available_outlined),
              title: Text(label('Opens', 'يفتح التقديم')),
              subtitle: Text(format(opensAt)),
              trailing: const Icon(Icons.edit_calendar_outlined),
              onTap: enabled
                  ? () => _pick(context, opensAt, onOpeningChanged)
                  : null,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_busy_outlined),
              title: Text(label('Closes', 'يغلق التقديم')),
              subtitle: Text(format(closesAt)),
              trailing: const Icon(Icons.edit_calendar_outlined),
              onTap: enabled
                  ? () => _pick(context, closesAt, onClosingChanged)
                  : null,
            ),
            Text(status),
            if (!window.isValid)
              Text(
                label(
                  'Closing time must be after opening time.',
                  'يجب أن يكون وقت الإغلاق بعد وقت الفتح.',
                ),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    );
  }
}
