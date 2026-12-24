import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/constants/app_assets.dart';
import 'package:t2mna/core/shared/widgets/project_cover_image.dart';
import 'package:t2mna/core/shared/widgets/teamna_image_viewer.dart';
import 'package:t2mna/features/home/presentation/widgets/home_design_tokens.dart';

void main() {
  Widget wrap(Widget child) => ScreenUtilInit(
    designSize: const Size(390, 844),
    builder: (_, _) => MaterialApp(home: Scaffold(body: Center(child: child))),
  );

  testWidgets(
    'uses domain artwork instead of initials when no uploaded image exists',
    (tester) async {
      await tester.pumpWidget(
        wrap(
          const HomeProjectIdentityAvatar(
            projectName: 'Smart Campus',
            domain: 'edtech',
            size: 48,
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(ProjectCoverImage), findsOneWidget);
      expect(find.text('SC'), findsNothing);
      final image = tester.widget<Image>(find.byType(Image).first);
      expect(
        (image.image as AssetImage).assetName,
        AppAssets.projectDomainEdtech,
      );

      // Built-in artwork must NOT open the uploaded-image viewer on tap.
      await tester.tap(find.byType(HomeProjectIdentityAvatar));
      await tester.pump();
      expect(find.byType(TeamnaImageViewer), findsNothing);
    },
  );

  testWidgets('falls back to default artwork for unknown domain and invalid URL', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrap(
        const HomeProjectIdentityAvatar(
          projectName: 'Mystery Project',
          domain: 'unknown_domain',
          imageUrl: 'not-a-valid-url',
          size: 48,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('MP'), findsNothing);
    final image = tester.widget<Image>(find.byType(Image).first);
    expect(
      (image.image as AssetImage).assetName,
      AppAssets.projectDomainDefault,
    );
  });
}
