import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/features/profile/data/models/user_profile_model.dart';
import 'package:t2mna/features/profile/presentation/views/public_profile_view.dart';

void main() {
  testWidgets('visitor can message a profile with missing optional fields', (
    tester,
  ) async {
    var messages = 0;
    final profile = UserProfileModel.fromJson({
      'uid': 'bob',
      'fullName': 'Bob',
    });
    Widget screen(String? currentUid) => ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (_, _) => MaterialApp(
        home: Scaffold(
          body: PublicProfileContent(
            profile: profile,
            userId: 'bob',
            currentUid: currentUid,
            onMessage: () => messages++,
            onOpenUrl: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpWidget(screen('alice'));
    await tester.pumpAndSettle();
    expect(find.text('Bob'), findsOneWidget);
    await tester.tap(find.text('Message'));
    expect(messages, 1);
    await tester.pumpWidget(screen('bob'));
    await tester.pumpAndSettle();
    expect(find.text('Message'), findsNothing);
    await tester.pumpWidget(screen(null));
    await tester.pumpAndSettle();
    expect(find.text('Message'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
