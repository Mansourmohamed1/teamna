import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/project_workspace/domain/role_application_policy.dart';

void main() {
  group('role application policy', () {
    test('matches a current application by stable role ID', () {
      expect(
        applicationMatchesRole(
          {'roleId': 'flutter', 'roleTitle': 'Flutter Developer'},
          roleId: 'flutter',
          roleTitle: 'Mobile Developer',
        ),
        isTrue,
      );
    });

    test('does not match another ID just because its title is the same', () {
      expect(
        applicationMatchesRole(
          {'roleId': 'backend', 'roleTitle': 'Developer'},
          roleId: 'frontend',
          roleTitle: 'Developer',
        ),
        isFalse,
      );
    });

    test('matches legacy application by normalized role title', () {
      expect(
        applicationMatchesRole(
          {'roleTitle': ' Flutter Developer '},
          roleId: 'flutter',
          roleTitle: 'flutter developer',
        ),
        isTrue,
      );
    });

    test(
      'pending status defaults to pending for legacy application records',
      () {
        expect(isPendingApplication({'roleTitle': 'Designer'}), isTrue);
        expect(isPendingApplication({'status': 'PENDING'}), isTrue);
        expect(isPendingApplication({'status': 'accepted'}), isFalse);
      },
    );

    test(
      'minimum role capacity includes occupied seats and pending applications',
      () {
        expect(
          minimumRoleCapacity(
            storedFilledSeats: 2,
            assignedMembers: 3,
            pendingApplications: 2,
          ),
          5,
        );
      },
    );

    test('minimum role capacity ignores negative pending counts', () {
      expect(
        minimumRoleCapacity(
          storedFilledSeats: 1,
          assignedMembers: 0,
          pendingApplications: -3,
        ),
        1,
      );
    });

    test('stable member role ID takes precedence over a reused title', () {
      expect(
        membershipMatchesRole(
          {'roleId': 'role-b', 'role': 'Designer'},
          roleId: 'role-a',
          roleTitle: 'Designer',
        ),
        isFalse,
      );
      expect(
        membershipMatchesRole(
          {'roleId': 'role-a', 'role': 'Old title'},
          roleId: 'role-a',
          roleTitle: 'Designer',
        ),
        isTrue,
      );
    });

    test('legacy member record falls back to normalized role title', () {
      expect(
        membershipMatchesRole(
          {'role': '  DESIGNER '},
          roleId: 'role-a',
          roleTitle: 'Designer',
        ),
        isTrue,
      );
    });
  });
}
