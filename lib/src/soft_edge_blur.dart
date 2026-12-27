import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'backdrop_blur_layer.dart';
import 'blur_mode.dart';
import 'control_point.dart';
import 'edge_blur.dart';
import 'edge_type.dart';
import 'experimental_options.dart';
import 'shader_manager.dart';
import 'skia_fallback.dart';

/// A high-performance Flutter widget that applies a soft progressive blur
/// effect to one or more edges of its [child].
///
/// On Impeller-backed platforms (iOS, Android, macOS, Windows, Linux), this
/// widget uses hardware-downsampled native blurs composed with a 1-tap GPU
/// fragment shader inside a shared [BackdropGroup] — eliminating full-screen
/// offscreen snapshots and supporting live children like `CameraPreview`,
/// `VideoPlayer`, and 120Hz `ListView`s.
///
/// On Skia and Web backends, it automatically falls back to an edge-cropped
/// compositing path that only rasterizes the blurred edge strips.
class SoftEdgeBlur extends StatefulWidget {
  /// Creates a [SoftEdgeBlur] widget applying [edges] over [child].
  SoftEdgeBlur({
    super.key,
    required this.child,
    required this.edges,
    this.enabled = true,
    this.mode = BlurMode.progressive,
    this.backdropKey,
    this.isolate = false,
    this.cache = false,
    this.experimental,
  }) : assert(
         _hasUniqueEdgeTypes(edges),
         'Duplicate edge types are not allowed in SoftEdgeBlur.edges.',
       );

  /// Creates a [SoftEdgeBlur] with a single top edge blur.
  SoftEdgeBlur.top({
    super.key,
    required this.child,
    double size = 100.0,
    double? sizeFraction,
    bool includeSafeArea = false,
    double sigma = 24.0,
    double? sigmaY,
    List<ControlPoint> controlPoints = kDefaultEdgeControlPoints,
    Curve? curve,
    Color? tintColor,
    LinearGradient? tintGradient,
    ui.TileMode tileMode = ui.TileMode.mirror,
    double vibrancy = 0.0,
    bool dither = true,
    double? resolutionScale,
    this.enabled = true,
    this.mode = BlurMode.progressive,
    this.backdropKey,
    this.isolate = false,
    this.cache = false,
    this.experimental,
  }) : edges = <EdgeBlur>[
         EdgeBlur.top(
           size: size,
           sizeFraction: sizeFraction,
           includeSafeArea: includeSafeArea,
           sigma: sigma,
           sigmaY: sigmaY,
           controlPoints: controlPoints,
           curve: curve,
           tintColor: tintColor,
           tintGradient: tintGradient,
           tileMode: tileMode,
           vibrancy: vibrancy,
           dither: dither,
           resolutionScale: resolutionScale,
         ),
       ];

  /// Creates a [SoftEdgeBlur] with a single bottom edge blur.
  SoftEdgeBlur.bottom({
    super.key,
    required this.child,
    double size = 100.0,
    double? sizeFraction,
    bool includeSafeArea = false,
    double sigma = 24.0,
    double? sigmaY,
    List<ControlPoint> controlPoints = kDefaultEdgeControlPoints,
    Curve? curve,
    Color? tintColor,
    LinearGradient? tintGradient,
    ui.TileMode tileMode = ui.TileMode.mirror,
    double vibrancy = 0.0,
    bool dither = true,
    double? resolutionScale,
    this.enabled = true,
    this.mode = BlurMode.progressive,
    this.backdropKey,
    this.isolate = false,
    this.cache = false,
    this.experimental,
  }) : edges = <EdgeBlur>[
         EdgeBlur.bottom(
           size: size,
           sizeFraction: sizeFraction,
           includeSafeArea: includeSafeArea,
           sigma: sigma,
           sigmaY: sigmaY,
           controlPoints: controlPoints,
           curve: curve,
           tintColor: tintColor,
           tintGradient: tintGradient,
           tileMode: tileMode,
           vibrancy: vibrancy,
           dither: dither,
           resolutionScale: resolutionScale,
         ),
       ];

  /// Creates a [SoftEdgeBlur] with both top and bottom edge blurs.
  SoftEdgeBlur.vertical({
    super.key,
    required this.child,
    double topSize = 100.0,
    double bottomSize = 100.0,
    bool includeSafeArea = false,
    double sigma = 24.0,
    List<ControlPoint> controlPoints = kDefaultEdgeControlPoints,
    Curve? curve,
    Color? tintColor,
    ui.TileMode tileMode = ui.TileMode.mirror,
    double vibrancy = 0.0,
    bool dither = true,
    double? resolutionScale,
    this.enabled = true,
    this.mode = BlurMode.progressive,
    this.backdropKey,
    this.isolate = false,
    this.cache = false,
    this.experimental,
  }) : edges = <EdgeBlur>[
         if (topSize > 0)
           EdgeBlur.top(
             size: topSize,
             includeSafeArea: includeSafeArea,
             sigma: sigma,
             controlPoints: controlPoints,
             curve: curve,
             tintColor: tintColor,
             tileMode: tileMode,
             vibrancy: vibrancy,
             dither: dither,
             resolutionScale: resolutionScale,
           ),
         if (bottomSize > 0)
           EdgeBlur.bottom(
             size: bottomSize,
             includeSafeArea: includeSafeArea,
             sigma: sigma,
             controlPoints: controlPoints,
             curve: curve,
             tintColor: tintColor,
             tileMode: tileMode,
             vibrancy: vibrancy,
             dither: dither,
             resolutionScale: resolutionScale,
           ),
       ];

  /// Creates a [SoftEdgeBlur] applying the same blur configuration to all four
  /// edges simultaneously with seamless corner blending.
  SoftEdgeBlur.all({
    super.key,
    required this.child,
    double size = 80.0,
    double? sizeFraction,
    bool includeSafeArea = false,
    double sigma = 20.0,
    List<ControlPoint> controlPoints = kDefaultEdgeControlPoints,
    Curve? curve,
    Color? tintColor,
    ui.TileMode tileMode = ui.TileMode.mirror,
    double vibrancy = 0.0,
    bool dither = true,
    double? resolutionScale,
    this.enabled = true,
    this.mode = BlurMode.progressive,
    this.backdropKey,
    this.isolate = false,
    this.cache = false,
    this.experimental,
  }) : edges = <EdgeBlur>[
         for (final type in EdgeType.values)
           EdgeBlur(
             type: type,
             size: size,
             sizeFraction: sizeFraction,
             includeSafeArea: includeSafeArea,
             sigma: sigma,
             controlPoints: controlPoints,
             curve: curve,
             tintColor: tintColor,
             tileMode: tileMode,
             vibrancy: vibrancy,
             dither: dither,
             resolutionScale: resolutionScale,
           ),
       ];

  /// Preloads the internal GPU fragment shader so the very first frame renders
  /// immediately without async warmup delay.
  ///
  /// Calling this in `main()` after `WidgetsFlutterBinding.ensureInitialized()`
  /// is optional but recommended for instant first-frame rendering.
  static Future<void> precacheShader() async {
    await SoftEdgeShaderManager.instance.precache();
  }

  /// The child widget to which the edge blur effect is applied.
  final Widget child;

  /// The list of [EdgeBlur] configurations defining which edges to blur.
  final List<EdgeBlur> edges;

  /// Whether the blur effect is active.
  ///
  /// When `false` (or when no edge is effective), [child] is returned directly
  /// with zero compositing or GPU overhead.
  final bool enabled;

  /// Controls optical quality vs. GPU pass count.
  ///
  /// Defaults to [BlurMode.progressive].
  final BlurMode mode;

  /// Optional [BackdropKey] to share backdrop snapshots with an ancestor
  /// [BackdropGroup]. When `null`, [SoftEdgeBlur] automatically creates an
  /// internal [BackdropGroup] to batch its own edge stages.
  final BackdropKey? backdropKey;

  /// When `true`, forces strict child-only isolation so transparent pixels in
  /// [child] never pick up content rendered behind [SoftEdgeBlur].
  ///
  /// Defaults to `false` for maximum GPU performance and native support for
  /// real-time platform views like `CameraPreview` and `VideoPlayer`.
  final bool isolate;

  /// When `true`, caches the blurred edge strip inside a retained layer so
  /// static children (such as photo cards scrolling inside a `GridView` or
  /// `ListView`) incur zero per-frame blur work while scrolling.
  ///
  /// Leave `false` (default) when [child] itself animates or scrolls every
  /// frame (such as a `ListView`, `Map`, or `CameraPreview`).
  final bool cache;

  /// Optional opt-in experimental GPU & optical features (such as the 1-pass
  /// Nyquist Vogel blur engine, Liquid Glass refraction, per-pixel adaptive
  /// contrast, and etched micro-frost). Leave `null` (default) for the stable
  /// pipeline.
  final SoftEdgeExperimentalOptions? experimental;

  static bool _hasUniqueEdgeTypes(List<EdgeBlur> edges) {
    if (edges.length <= 1) return true;
    final seen = <EdgeType>{};
    for (final e in edges) {
      if (!seen.add(e.type)) return false;
    }
    return true;
  }

  @override
  State<SoftEdgeBlur> createState() => _SoftEdgeBlurState();
}

class _SoftEdgeBlurState extends State<SoftEdgeBlur> {
  final BackdropKey _ownBackdropKey = BackdropKey();

  @override
  void initState() {
    super.initState();
    final manager = SoftEdgeShaderManager.instance;
    if (ui.ImageFilter.isShaderFilterSupported &&
        !manager.isReady &&
        !manager.hasFailed) {
      manager.addListener(_onShaderReady);
      manager.precache();
    }
  }

  void _onShaderReady() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    SoftEdgeShaderManager.instance.removeListener(_onShaderReady);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || !widget.edges.any((e) => e.isEffective)) {
      return widget.child;
    }

    final dpr = MediaQuery.devicePixelRatioOf(context);
    final safePadding = widget.edges.any((e) => e.includeSafeArea)
        ? MediaQuery.paddingOf(context)
        : EdgeInsets.zero;

    final manager = SoftEdgeShaderManager.instance;
    if (!widget.isolate && !widget.cache && manager.isReady) {
      final resolvedKey =
          widget.backdropKey ??
          BackdropGroup.of(context)?.backdropKey ??
          _ownBackdropKey;

      Widget content = RepaintBoundary(
        child: ClipRect(
          child: ImpellerSoftEdgeOverlay(
            program: manager.program!,
            kawaseProgram: manager.kawaseProgram,
            vogelProgram: manager.vogelProgram,
            experimental: widget.experimental,
            edges: widget.edges,
            mode: widget.mode,
            devicePixelRatio: dpr,
            safeAreaPadding: safePadding,
            backdropKey: resolvedKey,
            paintChildAboveBlur: false,
            child: widget.child,
          ),
        ),
      );

      if (widget.backdropKey == null && BackdropGroup.of(context) == null) {
        content = BackdropGroup(backdropKey: _ownBackdropKey, child: content);
      }

      return content;
    }

    return ClipRect(
      child: SkiaEdgeCroppedBlur(
        edges: widget.edges,
        mode: widget.mode,
        devicePixelRatio: dpr,
        safeAreaPadding: safePadding,
        bakeEdgeImages: widget.cache,
        child: widget.child,
      ),
    );
  }
}
