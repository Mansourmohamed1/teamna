import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/home/domain/entities/home_summary_entity.dart';
import 'package:t2mna/features/home/presentation/widgets/developer_network_card.dart';

void main() {
  testWidgets('card exposes only supplied actions and opens the profile', (
    tester,
  ) async {
    var profiles = 0;
    var messages = 0;
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(375, 812),
        builder: (_, _) => MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 280,
                child: DeveloperNetworkCard(
                  person: const HomePersonRecommendation(
                    userId: 'b',
                    displayName: 'Mona Hassan',
                    initials: 'MH',
                    primaryRole: 'Flutter Developer',
                    skills: ['Flutter'],
                  ),
                  onProfile: () => profiles++,
                  onMessage: () => messages++,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('View profile'));
    await tester.tap(find.widgetWithText(TextButton, 'Message'));
    expect(profiles, 1);
    expect(messages, 1);
    expect(find.widgetWithText(TextButton, 'Invite'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
