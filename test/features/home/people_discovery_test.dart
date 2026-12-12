import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/widgets/people_recommendations_section.dart';

Widget _wrap(Widget child) {
  return ScreenUtilInit(
    designSize: const Size(375, 812),
    builder: (_, _) => MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

void main() {
  group('HomePersonRecommendation.effectiveBio', () {
    test('returns stored bio when non-empty', () {
      const person = HomePersonRecommendation(
        userId: 'u1',
        displayName: 'Sara',
        initials: 'S',
        primaryRole: 'Flutter Developer',
        bio: 'Building open-source mobile tools.',
      );
      expect(person.effectiveBio, 'Building open-source mobile tools.');
    });

    test('returns role-based local fallback when bio is empty', () {
      const backend = HomePersonRecommendation(
        userId: 'u1',
        displayName: 'Ali',
        initials: 'A',
        primaryRole: 'Backend Developer',
      );
      const flutter = HomePersonRecommendation(
        userId: 'u2',
        displayName: 'Nour',
        initials: 'N',
        primaryRole: 'Flutter Developer',
      );
      const designer = HomePersonRecommendation(
        userId: 'u3',
        displayName: 'Lina',
        initials: 'L',
        primaryRole: 'UI/UX Designer',
      );
      const neutral = HomePersonRecommendation(
        userId: 'u4',
        displayName: 'Omar',
        initials: 'O',
      );

      expect(backend.effectiveBio, 'Builds powerful server-side solutions.');
      expect(
        flutter.effectiveBio,
        'Creates beautiful cross-platform applications.',
      );
      expect(designer.effectiveBio, 'Designs intuitive digital experiences.');
      expect(
        neutral.effectiveBio,
        'Passionate about collaborating on meaningful projects.',
      );
    });
  });

  group('PeopleRecommendationsSection', () {
    testWidgets('renders header, View All action, and role-fallback bio', (
      tester,
    ) async {
      var viewAllTapped = false;
      HomePersonRecommendation? tappedPerson;

      await tester.pumpWidget(
        _wrap(
          PeopleRecommendationsSection(
            people: const [
              HomePersonRecommendation(
                userId: 'u1',
                displayName: 'Mona Hassan',
                initials: 'MH',
                primaryRole: 'Flutter Developer',
                skills: ['Flutter', 'Firebase'],
              ),
            ],
            onViewAllTap: () => viewAllTapped = true,
            onPersonTap: (p) => tappedPerson = p,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('People You Should Meet'), findsOneWidget);
      expect(
        find.text('Discover talented people to build something together.'),
        findsOneWidget,
      );
      expect(find.text('View All'), findsOneWidget);
      expect(find.text('Mona Hassan'), findsOneWidget);
      expect(
        find.text('Creates beautiful cross-platform applications.'),
        findsOneWidget,
      );

      await tester.tap(find.text('View All'));
      await tester.pump();
      expect(viewAllTapped, isTrue);

      await tester.tap(find.text('Mona Hassan'));
      await tester.pump();
      expect(tappedPerson?.userId, 'u1');
    });

    testWidgets('renders empty state cleanly when no people are available', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(const PeopleRecommendationsSection(people: [])),
      );
      await tester.pumpAndSettle();

      expect(find.text('People You Should Meet'), findsOneWidget);
      expect(
        find.text(
          'New community recommendations will appear here as public profiles become available.',
        ),
        findsOneWidget,
      );
    });
  });
}
