import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/constants/app_assets.dart';
import 'package:t2mna/core/shared/project_image_resolver.dart';
import 'package:t2mna/core/shared/widgets/project_cover_image.dart';

Widget _wrap(Widget child) {
  return ScreenUtilInit(
    designSize: const Size(375, 812),
    builder: (_, _) => MaterialApp(
      home: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  group('ProjectImageResolver', () {
    test('prefers valid custom uploaded HTTP/HTTPS image URL', () {
      final res = ProjectImageResolver.resolve(
        imageUrl: 'https://firebasestorage.googleapis.com/v0/b/t2mna/cover.png',
        domain: 'edtech',
      );
      expect(res.hasCustomImage, isTrue);
      expect(
        res.networkUrl,
        'https://firebasestorage.googleapis.com/v0/b/t2mna/cover.png',
      );
      expect(res.domainAssetPath, AppAssets.projectDomainEdtech);
    });

    test('resolves static domain assets for all supported domains', () {
      expect(
        ProjectImageResolver.resolve(domain: 'EdTech').effectiveAssetPath,
        AppAssets.projectDomainEdtech,
      );
      expect(
        ProjectImageResolver.resolve(domain: 'Health').effectiveAssetPath,
        AppAssets.projectDomainHealth,
      );
      expect(
        ProjectImageResolver.resolve(domain: 'FinTech').effectiveAssetPath,
        AppAssets.projectDomainFintech,
      );
      expect(
        ProjectImageResolver.resolve(domain: 'Transport').effectiveAssetPath,
        AppAssets.projectDomainTransport,
      );
      expect(
        ProjectImageResolver.resolve(domain: 'E-commerce').effectiveAssetPath,
        AppAssets.projectDomainEcommerce,
      );
      expect(
        ProjectImageResolver.resolve(domain: 'Social').effectiveAssetPath,
        AppAssets.projectDomainSocial,
      );
    });

    test(
      'falls back to generic T2MNA artwork for unknown or empty domains',
      () {
        expect(
          ProjectImageResolver.resolve(domain: 'AgriTech').effectiveAssetPath,
          AppAssets.projectDomainDefault,
        );
        expect(
          ProjectImageResolver.resolve(domain: '').effectiveAssetPath,
          AppAssets.projectDomainDefault,
        );
        expect(
          ProjectImageResolver.resolve(domain: null).effectiveAssetPath,
          AppAssets.projectDomainDefault,
        );
      },
    );

    test('rejects invalid image URLs and falls back to domain artwork', () {
      for (final invalid in [
        '',
        '   ',
        'not-a-url',
        'ftp://example.com/image.png',
        'https://',
        '/local/relative/path.png',
      ]) {
        final res = ProjectImageResolver.resolve(
          imageUrl: invalid,
          domain: 'fintech',
        );
        expect(res.hasCustomImage, isFalse, reason: 'Failed for "$invalid"');
        expect(res.networkUrl, isNull);
        expect(res.effectiveAssetPath, AppAssets.projectDomainFintech);
      }
    });
  });

  group('ProjectCoverImage widget', () {
    testWidgets('renders domain asset when no custom URL is provided', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const ProjectCoverImage(
            domain: 'edtech',
            projectTitle: 'Study Hub',
            width: 300,
            height: 160,
          ),
        ),
      );
      await tester.pump();

      final image = tester.widget<Image>(find.byType(Image).first);
      expect(
        (image.image as AssetImage).assetName,
        AppAssets.projectDomainEdtech,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('uses CachedNetworkImage when valid custom URL is provided', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const ProjectCoverImage(
            imageUrl: 'https://example.com/cover.jpg',
            domain: 'health',
            projectTitle: 'Care App',
            width: 300,
            height: 160,
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(CachedNetworkImage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'falls back gracefully without throwing if local file path is missing',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const ProjectCoverImage(
              localFilePath: 'non_existent_directory/missing_cover.png',
              domain: 'transport',
              projectTitle: 'Campus Carpool',
              width: 300,
              height: 160,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );
  });
}
