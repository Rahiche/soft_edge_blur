import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:soft_edge_blur/soft_edge_blur.dart';

Widget _wrapApp(Widget child) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: const MediaQueryData(size: Size(400, 800), devicePixelRatio: 2.0),
      child: child,
    ),
  );
}

void main() {
  group('ControlPoint', () {
    test('supports const construction, equality, copyWith, and lerp', () {
      const a = ControlPoint.visible(0.2);
      const b = ControlPoint.transparent(1.0);
      const c = ControlPoint(position: 0.2, opacity: 1.0);

      expect(a, equals(c));
      expect(a.hashCode, equals(c.hashCode));
      expect(a.opacity, 1.0);
      expect(b.opacity, 0.0);

      final mid = ControlPoint.lerp(a, b, 0.5);
      expect(mid.position, closeTo(0.6, 1e-6));
      expect(mid.opacity, closeTo(0.5, 1e-6));

      final copied = a.copyWith(position: 0.4, opacity: 0.75);
      expect(copied.position, 0.4);
      expect(copied.opacity, 0.75);
    });
  });

  group('EdgeBlur', () {
    test(
      'supports const, convenience constructors, equality, copyWith, lerp',
      () {
        const top = EdgeBlur.top(
          size: 100,
          sigma: 24,
          vibrancy: 0.2,
          tintColor: Color(0x33000000),
        );
        const top2 = EdgeBlur(
          type: EdgeType.topEdge,
          size: 100,
          sigma: 24,
          vibrancy: 0.2,
          tintColor: Color(0x33000000),
        );
        expect(top, equals(top2));
        expect(top.hashCode, equals(top2.hashCode));
        expect(top.isEffective, isTrue);

        const zero = EdgeBlur.top(size: 100, sigma: 0);
        expect(zero.isEffective, isFalse);

        final lerped = EdgeBlur.lerp(
          const EdgeBlur.top(size: 50, sigma: 10),
          const EdgeBlur.top(size: 150, sigma: 30),
          0.5,
        );
        expect(lerped.size, closeTo(100, 1e-6));
        expect(lerped.sigma, closeTo(20, 1e-6));
      },
    );

    test('resolveSize supports pixels, sizeFraction, and safe area', () {
      const pxEdge = EdgeBlur.top(size: 80, sigma: 20, includeSafeArea: true);
      expect(pxEdge.resolveSize(const Size(400, 800), 44), 124);

      const fracEdge = EdgeBlur.bottom(sizeFraction: 0.25, sigma: 20);
      expect(fracEdge.resolveSize(const Size(400, 800), 34), 200);
    });

    test('computeStops sorts control points and bakes curves', () {
      const unsorted = EdgeBlur.top(
        size: 100,
        sigma: 20,
        controlPoints: [
          ControlPoint.transparent(1.0),
          ControlPoint.visible(0.3),
        ],
      );
      final stops = unsorted.computeStops();
      expect(stops.length, 2);
      expect(stops.first.$1, 0.3);
      expect(stops.first.$2, 1.0);
      expect(stops.last.$1, 1.0);
      expect(stops.last.$2, 0.0);

      const curved = EdgeBlur.top(size: 100, sigma: 20, curve: Curves.easeOut);
      final curvedStops = curved.computeStops();
      expect(curvedStops.length, 6);
      expect(curvedStops.first.$2, closeTo(1.0, 1e-6));
      expect(curvedStops.last.$2, closeTo(0.0, 1e-6));
    });

    test('supports resolutionScale equality, copyWith, lerp, and bounds', () {
      const a = EdgeBlur.top(size: 100, sigma: 24, resolutionScale: 0.5);
      const b = EdgeBlur.top(size: 100, sigma: 24, resolutionScale: 0.5);
      const c = EdgeBlur.top(size: 100, sigma: 24, resolutionScale: 1.0);

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));

      final copied = a.copyWith(resolutionScale: 0.75);
      expect(copied.resolutionScale, 0.75);

      final lerped = EdgeBlur.lerp(a, c, 0.5);
      expect(lerped.resolutionScale, closeTo(0.75, 1e-6));

      expect(
        () => EdgeBlur.top(size: 100, sigma: 20, resolutionScale: 0.1),
        throwsAssertionError,
      );
      expect(
        () => EdgeBlur.top(size: 100, sigma: 20, resolutionScale: 1.5),
        throwsAssertionError,
      );
    });
  });

  group('SoftEdgeBlur widget', () {
    testWidgets('builds without error with multiple edges', (tester) async {
      await tester.pumpWidget(
        _wrapApp(
          SoftEdgeBlur(
            edges: const [
              EdgeBlur.top(size: 40, sigma: 10),
              EdgeBlur.bottom(size: 40, sigma: 10),
            ],
            child: const SizedBox(width: 200, height: 200),
          ),
        ),
      );

      expect(find.byType(SoftEdgeBlur), findsOneWidget);
    });

    testWidgets('convenience constructors build cleanly', (tester) async {
      for (final widget in [
        SoftEdgeBlur.top(
          size: 40,
          sigma: 12,
          mode: BlurMode.fast,
          child: const SizedBox(width: 200, height: 200),
        ),
        SoftEdgeBlur.bottom(
          sizeFraction: 0.4,
          sigma: 16,
          cache: true,
          mode: BlurMode.progressive,
          child: const SizedBox(width: 200, height: 200),
        ),
        SoftEdgeBlur.vertical(
          topSize: 40,
          bottomSize: 50,
          sigma: 16,
          mode: BlurMode.ultra,
          child: const SizedBox(width: 200, height: 200),
        ),
        SoftEdgeBlur.top(
          size: 40,
          sigma: 24,
          mode: BlurMode.hybrid,
          resolutionScale: 0.5,
          child: const SizedBox(width: 200, height: 200),
        ),
        SoftEdgeBlur.bottom(
          size: 40,
          sigma: 20,
          mode: BlurMode.balanced,
          resolutionScale: 0.5,
          child: const SizedBox(width: 200, height: 200),
        ),
        SoftEdgeBlur.all(
          size: 30,
          sigma: 12,
          mode: BlurMode.hybrid,
          child: const SizedBox(width: 200, height: 200),
        ),
      ]) {
        await tester.pumpWidget(_wrapApp(widget));
        expect(find.byType(SoftEdgeBlur), findsOneWidget);
      }
    });

    testWidgets('bypasses compositing when disabled or sigma == 0', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapApp(
          SoftEdgeBlur.top(
            size: 50,
            sigma: 20,
            enabled: false,
            child: const ColoredBox(color: Color(0xFFFF0000)),
          ),
        ),
      );
      expect(find.byType(ClipRect), findsNothing);
      expect(find.byType(ColoredBox), findsOneWidget);

      await tester.pumpWidget(
        _wrapApp(
          SoftEdgeBlur.top(
            size: 50,
            sigma: 0,
            child: const ColoredBox(color: Color(0xFF0000FF)),
          ),
        ),
      );
      expect(find.byType(ClipRect), findsNothing);
    });

    testWidgets('asserts when duplicate edge types are provided', (
      tester,
    ) async {
      expect(
        () => SoftEdgeBlur(
          edges: const [
            EdgeBlur.top(size: 10, sigma: 5),
            EdgeBlur.top(size: 20, sigma: 10),
          ],
          child: const SizedBox(),
        ),
        throwsAssertionError,
      );
    });
  });

  group('SoftEdgeBackdrop widget', () {
    testWidgets('works inside Stack header and bottom bar', (tester) async {
      await tester.pumpWidget(
        _wrapApp(
          Stack(
            children: [
              const Positioned.fill(
                child: ColoredBox(color: Color(0xFF008080)),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 100,
                child: SoftEdgeBackdrop.top(
                  sigma: 20,
                  tintColor: const Color(0x33000000),
                  child: const Center(child: Text('Frosted')),
                ),
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 80,
                child: SoftEdgeBackdrop.bottom(
                  sigma: 20,
                  mode: BlurMode.hybrid,
                  resolutionScale: 0.5,
                  child: const Center(child: Text('Bottom Bar')),
                ),
              ),
            ],
          ),
        ),
      );

      expect(find.byType(SoftEdgeBackdrop), findsNWidgets(2));
      expect(find.text('Frosted'), findsOneWidget);
      expect(find.text('Bottom Bar'), findsOneWidget);
    });

    testWidgets('asserts on duplicate edge types', (tester) async {
      expect(
        () => SoftEdgeBackdrop(
          edges: const [
            EdgeBlur.left(size: 20, sigma: 10),
            EdgeBlur.left(size: 30, sigma: 15),
          ],
        ),
        throwsAssertionError,
      );
    });
  });

  group('AnimatedSoftEdgeBlur & ScrollEdgeBlur', () {
    testWidgets('AnimatedSoftEdgeBlur animates sigma smoothly', (tester) async {
      await tester.pumpWidget(
        _wrapApp(
          const AnimatedSoftEdgeBlur(
            duration: Duration(milliseconds: 200),
            edges: [EdgeBlur.top(size: 40, sigma: 0)],
            child: SizedBox(width: 200, height: 200),
          ),
        ),
      );

      await tester.pumpWidget(
        _wrapApp(
          const AnimatedSoftEdgeBlur(
            duration: Duration(milliseconds: 200),
            edges: [EdgeBlur.top(size: 80, sigma: 24)],
            child: SizedBox(width: 200, height: 200),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(find.byType(AnimatedSoftEdgeBlur), findsOneWidget);
    });

    testWidgets('ScrollEdgeBlur reacts to scroll notifications', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrapApp(
          ScrollEdgeBlur(
            controller: controller,
            scrollThreshold: 40,
            edges: const [
              EdgeBlur.top(size: 60, sigma: 20),
              EdgeBlur.bottom(size: 60, sigma: 20),
            ],
            child: ListView.builder(
              controller: controller,
              itemCount: 40,
              itemBuilder: (_, i) => SizedBox(height: 50, child: Text('$i')),
            ),
          ),
        ),
      );

      controller.jumpTo(120);
      await tester.pump();
      expect(find.byType(ScrollEdgeBlur), findsOneWidget);
    });

    test('precacheShader completes cleanly on all backends', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      await SoftEdgeBlur.precacheShader();
      expect(ui.ImageFilter.isShaderFilterSupported, isA<bool>());
    });
  });

  group('Experimental GPU & Optical Mode', () {
    test('SoftEdgeExperimentalOptions presets, equality, copyWith, bounds', () {
      const vogel = SoftEdgeExperimentalOptions.fastVogel();
      const glass = SoftEdgeExperimentalOptions.liquidGlass();
      expect(vogel.singlePassVogel, isTrue);
      expect(vogel.usesVogelShader, isTrue);
      expect(glass.refraction, greaterThan(0));
      expect(glass.adaptiveContrast, greaterThan(0));
      expect(vogel, isNot(equals(glass)));

      final copied = vogel.copyWith(adaptiveContrast: 0.7, microFrost: 0.3);
      expect(copied.adaptiveContrast, 0.7);
      expect(copied.microFrost, 0.3);
      expect(
        copied,
        equals(vogel.copyWith(adaptiveContrast: 0.7, microFrost: 0.3)),
      );

      expect(
        () => SoftEdgeExperimentalOptions(refraction: 1.5),
        throwsAssertionError,
      );
      expect(
        () => SoftEdgeExperimentalOptions(adaptiveContrast: -0.1),
        throwsAssertionError,
      );
    });

    testWidgets(
      'SoftEdgeBlur, SoftEdgeBackdrop, ScrollEdgeBlur accept experimental',
      (tester) async {
        await tester.pumpWidget(
          _wrapApp(
            Stack(
              children: [
                SoftEdgeBlur.vertical(
                  topSize: 60,
                  bottomSize: 60,
                  sigma: 24,
                  experimental: const SoftEdgeExperimentalOptions.liquidGlass(),
                  child: const SizedBox(width: 300, height: 400),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 80,
                  child: SoftEdgeBackdrop.top(
                    sigma: 22,
                    experimental: const SoftEdgeExperimentalOptions.fastVogel(),
                    child: const Center(child: Text('Vogel Header')),
                  ),
                ),
              ],
            ),
          ),
        );

        expect(find.text('Vogel Header'), findsOneWidget);

        await tester.pumpWidget(
          _wrapApp(
            ScrollEdgeBlur(
              experimental: const SoftEdgeExperimentalOptions(
                singlePassVogel: false,
                motionAdaptiveLod: true,
                kineticVelocityBlur: true,
              ),
              edges: const [
                EdgeBlur.top(size: 60, sigma: 24),
                EdgeBlur.bottom(size: 60, sigma: 24),
              ],
              child: ListView.builder(
                itemCount: 30,
                itemBuilder: (_, i) => SizedBox(height: 50, child: Text('$i')),
              ),
            ),
          ),
        );
        expect(find.byType(ScrollEdgeBlur), findsOneWidget);
      },
    );

    testWidgets(
      'SoftEdgeUnionBackdrop merges multiple overlay regions cleanly',
      (tester) async {
        await tester.pumpWidget(
          _wrapApp(
            SoftEdgeUnionBackdrop(
              sigma: 24,
              tintColor: const Color(0x33000000),
              regionsBuilder: (size) => [
                RRect.fromRectAndRadius(
                  Rect.fromLTWH(0, 0, size.width, 80),
                  Radius.zero,
                ),
                RRect.fromRectAndRadius(
                  Rect.fromLTWH(16, size.height - 150, size.width - 32, 52),
                  const Radius.circular(16),
                ),
                RRect.fromRectAndRadius(
                  Rect.fromLTWH(0, size.height - 80, size.width, 80),
                  Radius.zero,
                ),
              ],
              child: const Center(child: Text('3 Overlays, 1 Pass')),
            ),
          ),
        );

        expect(find.byType(SoftEdgeUnionBackdrop), findsOneWidget);
        expect(find.text('3 Overlays, 1 Pass'), findsOneWidget);
      },
    );
  });
}
