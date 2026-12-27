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

/// A progressive backdrop blur widget that behaves like [BackdropFilter],
/// blurring everything painted *behind* it progressively from its edges while
/// keeping its optional [child] completely sharp on top.
///
/// Ideal for `AppBar.flexibleSpace`, `SliverAppBar`, `BottomNavigationBar`,
/// floating headers/footers, and overlays stacked above real-time widgets such
/// as `CameraPreview`, `GoogleMap`, or `VideoPlayer`.
///
/// ```dart
/// AppBar(
///   backgroundColor: Colors.transparent,
///   flexibleSpace: const SoftEdgeBackdrop.top(sigma: 24),
/// )
/// ```
class SoftEdgeBackdrop extends StatefulWidget {
  /// Creates a [SoftEdgeBackdrop] with custom [edges] and an optional sharp
  /// foreground [child].
  SoftEdgeBackdrop({
    super.key,
    required this.edges,
    this.child,
    this.enabled = true,
    this.mode = BlurMode.progressive,
    this.backdropKey,
    this.experimental,
  }) : assert(
         _hasUniqueEdgeTypes(edges),
         'Duplicate edge types are not allowed in SoftEdgeBackdrop.edges.',
       );

  /// Creates a [SoftEdgeBackdrop] that fades progressively from the top edge
  /// (`0.0`) down to the bottom of the widget (`1.0`).
  ///
  /// When [size] is omitted, [sizeFraction] defaults to `1.0` so the gradient
  /// spans the entire height of this widget (e.g. an `AppBar.flexibleSpace`).
  SoftEdgeBackdrop.top({
    super.key,
    this.child,
    double? size,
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
    this.experimental,
  }) : edges = <EdgeBlur>[
         EdgeBlur.top(
           size: size ?? 0.0,
           sizeFraction: size != null ? sizeFraction : (sizeFraction ?? 1.0),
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

  /// Creates a [SoftEdgeBackdrop] that fades progressively from the bottom edge
  /// upward across the widget.
  SoftEdgeBackdrop.bottom({
    super.key,
    this.child,
    double? size,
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
    this.experimental,
  }) : edges = <EdgeBlur>[
         EdgeBlur.bottom(
           size: size ?? 0.0,
           sizeFraction: size != null ? sizeFraction : (sizeFraction ?? 1.0),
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

  /// Creates a [SoftEdgeBackdrop] that fades progressively from the left edge.
  SoftEdgeBackdrop.left({
    super.key,
    this.child,
    double? size,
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
    this.experimental,
  }) : edges = <EdgeBlur>[
         EdgeBlur.left(
           size: size ?? 0.0,
           sizeFraction: size != null ? sizeFraction : (sizeFraction ?? 1.0),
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

  /// Creates a [SoftEdgeBackdrop] that fades progressively from the right edge.
  SoftEdgeBackdrop.right({
    super.key,
    this.child,
    double? size,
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
    this.experimental,
  }) : edges = <EdgeBlur>[
         EdgeBlur.right(
           size: size ?? 0.0,
           sizeFraction: size != null ? sizeFraction : (sizeFraction ?? 1.0),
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

  /// The list of [EdgeBlur] configurations applied to the backdrop.
  final List<EdgeBlur> edges;

  /// Optional widget painted *sharp* above the blurred backdrop.
  final Widget? child;

  /// Whether the backdrop blur is enabled.
  final bool enabled;

  /// Controls optical quality vs. GPU pass count.
  final BlurMode mode;

  /// Optional [BackdropKey] to share backdrop snapshots with an ancestor
  /// [BackdropGroup].
  final BackdropKey? backdropKey;

  /// Optional opt-in experimental GPU & optical features (1-pass Nyquist Vogel
  /// engine, Liquid Glass refraction, per-pixel adaptive contrast, micro-frost).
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
  State<SoftEdgeBackdrop> createState() => _SoftEdgeBackdropState();
}

class _SoftEdgeBackdropState extends State<SoftEdgeBackdrop> {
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
      return widget.child ?? const SizedBox.expand();
    }

    final dpr = MediaQuery.devicePixelRatioOf(context);
    final safePadding = widget.edges.any((e) => e.includeSafeArea)
        ? MediaQuery.paddingOf(context)
        : EdgeInsets.zero;
    final resolvedKey =
        widget.backdropKey ??
        BackdropGroup.of(context)?.backdropKey ??
        _ownBackdropKey;

    final manager = SoftEdgeShaderManager.instance;
    Widget overlay;
    if (manager.isReady) {
      overlay = ClipRect(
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
          paintChildAboveBlur: true,
          child: widget.child ?? const SizedBox.expand(),
        ),
      );
    } else {
      overlay = ClipRect(
        child: SkiaSteppedBackdrop(
          edges: widget.edges,
          mode: widget.mode,
          safeAreaPadding: safePadding,
          backdropKey: resolvedKey,
          child: widget.child ?? const SizedBox.expand(),
        ),
      );
    }

    if (widget.backdropKey == null && BackdropGroup.of(context) == null) {
      return BackdropGroup(backdropKey: _ownBackdropKey, child: overlay);
    }
    return overlay;
  }
}
