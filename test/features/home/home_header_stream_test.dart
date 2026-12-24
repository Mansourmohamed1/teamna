import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/di/injection.dart';
import 'package:t2mna/features/home/presentation/widgets/home_header.dart';
import 'package:t2mna/features/notifications/domain/usecases/notification_usecases.dart';

class _UnreadCount implements WatchUnreadNotificationCountUseCase {
  final controller = StreamController<int>.broadcast();
  int calls = 0;

  @override
  Stream<int> call() {
    calls++;
    return controller.stream;
  }
}

void main() {
  testWidgets('Home header retains its unread stream across rebuilds', (
    tester,
  ) async {
    final unread = _UnreadCount();
    getIt.registerSingleton<WatchUnreadNotificationCountUseCase>(unread);
    addTearDown(() async {
      await getIt.unregister<WatchUnreadNotificationCountUseCase>();
      await unread.controller.close();
    });

    Widget buildHeader(String name) => ScreenUtilInit(
      designSize: const Size(375, 812),
      builder: (context, child) => MaterialApp(
        home: Scaffold(
          body: HomeHeader(userName: name, initials: 'A'),
        ),
      ),
    );

    await tester.pumpWidget(buildHeader('Alex'));
    unread.controller.add(2);
    await tester.pump();
    await tester.pumpWidget(buildHeader('Alex Morgan'));
    await tester.pump();
    expect(unread.calls, 1);
    expect(unread.controller.hasListener, isTrue);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(unread.controller.hasListener, isFalse);
  });
}
