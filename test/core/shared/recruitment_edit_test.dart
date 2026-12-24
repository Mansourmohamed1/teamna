import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/shared/recruitment_edit.dart';

void main() {
  final now = DateTime.utc(2026, 1, 1, 12);
  RecruitmentEditIssue? validate({
    String project = 'published',
    String previous = 'closed',
    String next = 'open',
    DateTime? opens,
    DateTime? deadline,
    DateTime? previousDeadline,
    int seats = 1,
  }) => validateRecruitmentEdit(
    projectStatus: project,
    previousStatus: previous,
    nextStatus: next,
    now: now,
    opensAt: opens,
    deadline: deadline,
    previousDeadline: previousDeadline,
    availableSeats: seats,
  );

  test('reopening requires a future deadline and an available seat', () {
    expect(validate(), RecruitmentEditIssue.deadlineRequired);
    expect(validate(deadline: now), RecruitmentEditIssue.deadlinePassed);
    expect(
      validate(deadline: now.add(const Duration(days: 1)), seats: 0),
      RecruitmentEditIssue.noSeats,
    );
    expect(validate(deadline: now.add(const Duration(days: 1))), isNull);
  });

  test('terminal projects cannot reopen and can still close', () {
    for (final status in [
      'completed',
      'cancelled',
      'canceled',
      'archived',
      'draft',
    ]) {
      expect(
        validate(project: status, deadline: now.add(const Duration(days: 1))),
        RecruitmentEditIssue.terminalProject,
      );
      expect(validate(project: status, next: 'closed'), isNull);
    }
  });

  test(
    'rejects inverted windows and treats an expired open window as reopening',
    () {
      expect(
        validate(
          opens: now.add(const Duration(days: 2)),
          deadline: now.add(const Duration(days: 1)),
        ),
        RecruitmentEditIssue.invalidWindow,
      );
      expect(
        validate(
          previous: 'open',
          previousDeadline: now,
          deadline: now.add(const Duration(days: 1)),
          seats: 0,
        ),
        RecruitmentEditIssue.noSeats,
      );
    },
  );

  test('legacy open schedules may remain without a deadline', () {
    expect(validate(previous: 'open'), isNull);
  });

  test('cannot remove an existing deadline while recruitment is open', () {
    expect(
      validate(
        previous: 'open',
        previousDeadline: now.add(const Duration(days: 1)),
      ),
      RecruitmentEditIssue.deadlineRequired,
    );
    expect(validate(previous: 'open', next: 'closed'), isNull);
  });
}
