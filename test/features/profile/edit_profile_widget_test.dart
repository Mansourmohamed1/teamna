import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/profile/presentation/widgets/edit_links_section.dart';
import 'package:t2mna/features/profile/presentation/widgets/edit_skills_section.dart';

Widget _wrap(Widget child) {
  return ScreenUtilInit(
    designSize: const Size(390, 844),
    builder: (_, _) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(child: child),
      ),
    ),
  );
}

void main() {
  testWidgets('EditSkillsSection adds and removes skills without controller errors',
      (tester) async {
    final skills = <String>['Flutter'];

    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (_, setState) => EditSkillsSection(
            skills: skills,
            onAddSkill: (s) => setState(() => skills.add(s)),
            onRemoveSkill: (s) => setState(() => skills.remove(s)),
          ),
        ),
      ),
    );

    expect(find.text('Flutter'), findsOneWidget);

    await tester.tap(find.text('Add Skill'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, 'Dart');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Dart'), findsOneWidget);
  });

  testWidgets('EditLinksSection adds and removes custom links without controller errors',
      (tester) async {
    final github = TextEditingController();
    final linkedin = TextEditingController();
    final customLinks = <CustomProfileLink>[];

    await tester.pumpWidget(
      _wrap(
        StatefulBuilder(
          builder: (_, setState) => EditLinksSection(
            githubController: github,
            linkedinController: linkedin,
            customLinks: customLinks,
            urlValidator: (_) => null,
            onAddCustomLink: (l) => setState(() => customLinks.add(l)),
            onEditCustomLink: (i, l) => setState(() => customLinks[i] = l),
            onRemoveCustomLink: (i) => setState(() => customLinks.removeAt(i)),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Add Link'));
    await tester.pumpAndSettle();

    final fields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.at(0), 'Portfolio');
    await tester.enterText(fields.at(1), 'https://example.com');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Portfolio'), findsOneWidget);
    expect(find.text('https://example.com'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline_rounded));
    await tester.pumpAndSettle();

    expect(find.text('https://example.com'), findsNothing);

    github.dispose();
    linkedin.dispose();
  });
}
