import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/profile/domain/profile_membership_display.dart';

void main() {
  group('Profile membership display', () {
    test('keeps legacy active records and excludes ended memberships', () {
      expect(isProfileMembershipActive({}), isTrue);
      expect(isProfileMembershipActive({'status': ' active '}), isTrue);
      for (final status in ['removed', 'LEFT', ' inactive ']) {
        expect(isProfileMembershipActive({'status': status}), isFalse);
      }
    });

    test('formats leader, co-leader and member labels', () {
      expect(profileMembershipRole(null, isOwner: true), 'Leader');
      for (final role in ['coLeader', 'co-leader', 'co_leader']) {
        expect(
          profileMembershipRole({'leadershipRole': role}, isOwner: false),
          'Co-Leader',
        );
      }
      expect(profileMembershipRole({}, isOwner: false), 'Member');
      expect(
        profileMembershipRole({'role': 'Designer'}, isOwner: false),
        'Designer',
      );
    });
  });
}
