import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';

void main() {
  group('UserProfileModel', () {
    test('handles legacy Firestore documents with missing optional fields', () {
      final profile = UserProfileModel.fromJson({
        'name': 'Ahmed Ali',
        'role': 'Flutter Developer',
        'city': 'Cairo',
        'skills': ['Flutter', 'Dart'],
      });

      expect(profile.fullName, 'Ahmed Ali');
      expect(profile.initials, 'AA');
      expect(profile.roleAndCity, 'Flutter Developer · Cairo');
      expect(profile.skills, ['Flutter', 'Dart']);
      expect(profile.linkedinUrl, '');
      expect(profile.showLinksPublicly, isTrue);
      expect(profile.lookingForProjects, isTrue);
    });

    test('round-trips new profile fields and visibility settings', () {
      final profile = UserProfileModel.fromJson({
        'uid': 'user_1',
        'fullName': 'Sara Hassan',
        'role': 'UI/UX Designer',
        'city': 'Alexandria',
        'bio': 'Designing clean mobile experiences',
        'githubUrl': 'https://github.com/sara',
        'linkedinUrl': 'https://linkedin.com/in/sara',
        'portfolioUrl': 'https://sara.design',
        'behanceUrl': 'https://behance.net/sara',
        'dribbbleUrl': 'https://dribbble.com/sara',
        'availability': 'Part-time',
        'weeklyHours': 20,
        'workMode': 'Remote',
        'lookingForProjects': false,
        'visibility': {
          'showLinks': false,
          'showStats': true,
          'showTraining': false,
        },
      });

      expect(profile.uid, 'user_1');
      expect(profile.linkedinUrl, 'https://linkedin.com/in/sara');
      expect(profile.weeklyHours, 20);
      expect(profile.lookingForProjects, isFalse);
      expect(profile.showLinksPublicly, isFalse);
      expect(profile.showStatsPublicly, isTrue);
      expect(profile.showTrainingPublicly, isFalse);

      final json = profile.toJson();
      expect(json['linkedinUrl'], 'https://linkedin.com/in/sara');
      expect(json['visibility']['showLinks'], isFalse);
    });

    test('parses both legacy String and Map customLinks', () {
      final profile = UserProfileModel.fromJson({
        'fullName': 'Omar',
        'customLinks': [
          'https://facebook.com/omar',
          {'title': 'My Blog', 'url': 'https://omar.dev'},
        ],
      });

      expect(profile.customLinks.length, 2);
      expect(profile.customLinks[0].title, 'Facebook');
      expect(profile.customLinks[0].url, 'https://facebook.com/omar');
      expect(profile.customLinks[1].title, 'My Blog');
      expect(profile.customLinks[1].url, 'https://omar.dev');
    });
  });
}
