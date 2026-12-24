import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/profile/presentation/widgets/unified/profile_hero_section.dart';
import 'package:t2mna/features/project_workspace/presentation/widgets/workspace_tabs.dart';

void main() {
  final profile = UserProfileModel.fromJson({
    'uid': 'developer',
    'fullName': 'A very long developer name',
    'role': 'Flutter developer',
    'city': 'Cairo',
    'bio': 'Building accessible collaboration tools.',
    'skills': ['Flutter'],
  });

  for (final brightness in Brightness.values) {
    for (final direction in TextDirection.values) {
      testWidgets('profile and workspace fit narrow $brightness $direction', (
        tester,
      ) async {
        var selected = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(
              brightness: brightness,
              colorSchemeSeed: Colors.deepPurple,
            ),
            home: Directionality(
              textDirection: direction,
              child: Scaffold(
                body: StatefulBuilder(
                  builder: (context, setState) {
                    return Center(
                      child: SizedBox(
                        width: 320,
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              ProfileHeroSection(
                                profile: profile,
                                trailingAction: const Text('Edit profile'),
                              ),
                              WorkspaceTabs(
                                selectedIndex: selected,
                                badgeCounts: const {1: 3},
                                onChanged: (index) =>
                                    setState(() => selected = index),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('A very long developer name'), findsOneWidget);
        expect(
          find.text('Building accessible collaboration tools.'),
          findsOneWidget,
        );
        expect(find.text('3'), findsOneWidget);
        await tester.ensureVisible(find.text('Applications'));
        await tester.tap(find.text('Applications'));
        await tester.pumpAndSettle();
        expect(selected, 1);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
