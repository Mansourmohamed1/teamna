import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t2mna/core/constants/app_assets.dart';
import 'package:t2mna/features/home/presentation/widgets/home_hero_banner.dart';

Widget _wrapBanner({
  required Widget child,
  Size designSize = const Size(375, 812),
  TextDirection textDirection = TextDirection.ltr,
  bool disableAnimations = false,
}) {
  return ScreenUtilInit(
    designSize: designSize,
    builder: (_, _) => MediaQuery(
      data: MediaQueryData(
        size: designSize,
        disableAnimations: disableAnimations,
      ),
      child: Directionality(
        textDirection: textDirection,
        child: MaterialApp(
          home: Scaffold(body: Center(child: child)),
        ),
      ),
    ),
  );
}

void main() {
  group('HomeHeroBanner', () {
    testWidgets(
      'renders layered 3-slide campaign with unclipped original assets',
      (tester) async {
        var tappedIndex = -1;
        final slides = [
          HomeHeroSlide(
            imageAsset: AppAssets.heroTeamworkIdea,
            title: 'Dream Together',
            onTap: () => tappedIndex = 0,
          ),
          HomeHeroSlide(
            imageAsset: AppAssets.heroTeamworkCollaboration,
            title: 'Build Together',
            onTap: () => tappedIndex = 1,
          ),
          HomeHeroSlide(
            imageAsset: AppAssets.heroTeamworkCelebration,
            title: 'Achieve Together',
            onTap: () => tappedIndex = 2,
          ),
        ];

        await tester.pumpWidget(
          _wrapBanner(
            child: HomeHeroBanner(slides: slides, autoPlay: false),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Dream Together'), findsOneWidget);

        final slide1Image = tester.widget<Image>(find.byType(Image).first);
        expect(
          (slide1Image.image as AssetImage).assetName,
          AppAssets.heroTeamworkIdea,
        );

        // Verify the image is NOT inside a ClipRRect.
        expect(
          find.ancestor(
            of: find.byType(Image).first,
            matching: find.byType(ClipRRect),
          ),
          findsNothing,
        );

        // Tap pagination dot 2.
        await tester.tap(find.bySemanticsLabel('Slide 2 of 3'));
        await tester.pumpAndSettle();

        expect(find.text('Build Together'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image is AssetImage &&
                (w.image as AssetImage).assetName ==
                    AppAssets.heroTeamworkCollaboration,
          ),
          findsOneWidget,
        );

        // Tap pagination dot 3.
        await tester.tap(find.bySemanticsLabel('Slide 3 of 3'));
        await tester.pumpAndSettle();

        expect(find.text('Achieve Together'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image is AssetImage &&
                (w.image as AssetImage).assetName ==
                    AppAssets.heroTeamworkCelebration,
          ),
          findsOneWidget,
        );

        await tester.tap(find.text('Achieve Together'));
        await tester.pump();
        expect(tappedIndex, 2);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('supports image-only slide when title is empty', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapBanner(
          child: HomeHeroBanner(
            slides: const [
              HomeHeroSlide(imageAsset: AppAssets.heroTeamworkIdea, title: ''),
            ],
            autoPlay: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Image), findsOneWidget);
      expect(find.byType(Text), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('supports manual swipe navigation between slides', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapBanner(
          child: HomeHeroBanner(
            slides: HomeHeroSlide.defaultCampaignSlides(),
            autoPlay: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dream Together'), findsOneWidget);

      await tester.drag(find.byType(PageView), const Offset(-320, 0));
      await tester.pumpAndSettle();

      expect(find.text('Build Together'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('auto-rotates on schedule and disposes timers cleanly', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapBanner(
          child: HomeHeroBanner(
            slides: HomeHeroSlide.defaultCampaignSlides(),
            autoPlay: true,
            autoPlayInterval: const Duration(seconds: 6),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Dream Together'), findsOneWidget);

      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      expect(find.text('Build Together'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('pauses autoplay when reduced-motion accessibility is enabled', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapBanner(
          disableAnimations: true,
          child: HomeHeroBanner(
            slides: HomeHeroSlide.defaultCampaignSlides(),
            autoPlay: true,
            autoPlayInterval: const Duration(seconds: 6),
          ),
        ),
      );
      await tester.pump();

      await tester.pump(const Duration(seconds: 7));
      await tester.pump();

      expect(find.text('Dream Together'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'renders cleanly without overflow on mobile, tablet, and RTL layouts',
      (tester) async {
        for (final config in [
          (size: const Size(320, 640), dir: TextDirection.ltr),
          (size: const Size(768, 1024), dir: TextDirection.ltr),
          (size: const Size(375, 812), dir: TextDirection.rtl),
        ]) {
          tester.view.physicalSize = config.size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            _wrapBanner(
              designSize: config.size,
              textDirection: config.dir,
              child: HomeHeroBanner(
                slides: HomeHeroSlide.defaultCampaignSlides(),
                autoPlay: false,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Dream Together'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
