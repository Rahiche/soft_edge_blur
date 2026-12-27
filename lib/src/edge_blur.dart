import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/animation.dart' show Curve, Curves;
import 'package:flutter/foundation.dart' show immutable, listEquals;
import 'package:flutter/painting.dart' show Color, LinearGradient;

import 'control_point.dart';
import 'control_point_type.dart';
import 'edge_type.dart';

/// Default control points fading smoothly from full blur at the outer edge
/// (`0.0`) to transparent at the inner edge (`1.0`).
const List<ControlPoint> kDefaultEdgeControlPoints = <ControlPoint>[
  ControlPoint(position: 0.0, type: ControlPointType.visible),
  ControlPoint(position: 1.0, type: ControlPointType.transparent),
];

/// Defines the progressive blur effect applied along a single edge.
@immutable
class EdgeBlur {
  /// Creates an [EdgeBlur] configuration for [type].
  ///
  /// Specify either [size] (in logical pixels) or [sizeFraction] (a `0.0..1.0`
  /// fraction of the widget's extent along the edge axis). When [sizeFraction]
  /// is provided, it takes precedence over [size].
  const EdgeBlur({
    required this.type,
    this.size = 100.0,
    this.sizeFraction,
    this.includeSafeArea = false,
    required this.sigma,
    this.sigmaY,
    this.controlPoints = kDefaultEdgeControlPoints,
    this.curve,
    this.tintColor,
    this.tintGradient,
    this.tileMode = ui.TileMode.mirror,
    this.vibrancy = 0.0,
    this.dither = true,
    this.resolutionScale,
  }) : assert(size >= 0.0, 'size must be non-negative'),
       assert(
         sizeFraction == null || (sizeFraction >= 0.0 && sizeFraction <= 1.0),
         'sizeFraction must be between 0.0 and 1.0',
       ),
       assert(sigma >= 0.0, 'sigma must be non-negative'),
       assert(sigmaY == null || sigmaY >= 0.0, 'sigmaY must be non-negative'),
       assert(
         vibrancy >= -1.0 && vibrancy <= 1.0,
         'vibrancy must be between -1.0 and 1.0',
       ),
       assert(
         resolutionScale == null ||
             (resolutionScale >= 0.25 && resolutionScale <= 1.0),
         'resolutionScale must be between 0.25 and 1.0',
       );

  /// Convenience constructor for [EdgeType.topEdge].
  const EdgeBlur.top({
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
  }) : this(
         type: EdgeType.topEdge,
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
       );

  /// Convenience constructor for [EdgeType.bottomEdge].
  const EdgeBlur.bottom({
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
  }) : this(
         type: EdgeType.bottomEdge,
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
       );

  /// Convenience constructor for [EdgeType.leftEdge].
  const EdgeBlur.left({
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
  }) : this(
         type: EdgeType.leftEdge,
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
       );

  /// Convenience constructor for [EdgeType.rightEdge].
  const EdgeBlur.right({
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
  }) : this(
         type: EdgeType.rightEdge,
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
       );

  /// The edge on which the blur will be applied.
  final EdgeType type;

  /// The depth (in logical pixels) of the blur area along the edge.
  ///
  /// Ignored if [sizeFraction] is non-null.
  final double size;

  /// Optional fractional depth (`0.0..1.0`) relative to the widget's height
  /// (for top/bottom edges) or width (for left/right edges).
  final double? sizeFraction;

  /// Whether to add the corresponding safe-area padding from `MediaQuery`
  /// (e.g. status bar height for [EdgeType.topEdge]) to the resolved edge size.
  final bool includeSafeArea;

  /// The horizontal (or uniform) Gaussian blur sigma.
  final double sigma;

  /// Optional vertical Gaussian blur sigma. Defaults to [sigma] when `null`.
  final double? sigmaY;

  /// Effective vertical sigma.
  double get effectiveSigmaY => sigmaY ?? sigma;

  /// Control points defining how the blur intensity transitions from `0.0`
  /// (outer edge) to `1.0` (inner edge).
  final List<ControlPoint> controlPoints;

  /// Optional easing [Curve] applied to the fade transition (for example,
  /// [Curves.easeOut] or [Curves.easeInOut]).
  final Curve? curve;

  /// Optional flat tint color blended over the blurred region.
  final Color? tintColor;

  /// Optional gradient tint blended over the blurred region.
  ///
  /// Takes precedence over [tintColor] when both are provided.
  final LinearGradient? tintGradient;

  /// The [ui.TileMode] used by the Gaussian blur filter.
  final ui.TileMode tileMode;

  /// Optional saturation/vibrancy adjustment (`-1.0` to `1.0`).
  ///
  /// Positive values (such as `0.25`) boost color vibrancy for an Apple-style
  /// frosted glass appearance on Impeller. Defaults to `0.0` (neutral).
  final double vibrancy;

  /// Whether to apply subtle 1/255 interleaved-gradient-noise dithering on
  /// Impeller to prevent 8-bit banding on dark gradients. Defaults to `true`.
  final bool dither;

  /// Optional internal GPU resolution scale (`0.25` to `1.0`) for trading
  /// offscreen texture VRAM and pixel fill-rate against fine detail.
  ///
  /// On Skia/Web fallback and `cache: true` baked card grids, setting `0.5`
  /// cuts edge-strip offscreen texture VRAM and capture cost by ~4x on 3x
  /// Retina displays with virtually identical blurred output. Leave `null` for
  /// full native device pixel ratio.
  final double? resolutionScale;

  /// Whether this edge has any visible effect (blur or tint).
  bool get isEffective =>
      (sizeFraction != null ? sizeFraction! > 0.0 : size > 0.0) &&
      (sigma > 0.0 ||
          effectiveSigmaY > 0.0 ||
          tintColor != null ||
          tintGradient != null);

  /// Resolves this edge's logical pixel depth for a widget of [widgetSize]
  /// and safe-area [safeAreaPadding].
  double resolveSize(ui.Size widgetSize, double safeAreaPadding) {
    final double axisExtent =
        (type == EdgeType.topEdge || type == EdgeType.bottomEdge)
        ? widgetSize.height
        : widgetSize.width;
    final double base = sizeFraction != null
        ? axisExtent * sizeFraction!
        : size;
    final double total = includeSafeArea ? base + safeAreaPadding : base;
    return total.clamp(0.0, axisExtent);
  }

  /// Computes up to 6 sorted `(position, opacity)` stops representing
  /// [controlPoints] and optional [curve], ready for both the GLSL shader and
  /// Skia/Web gradient fallback.
  List<(double, double)> computeStops() {
    assert(
      controlPoints.length >= 2,
      'EdgeBlur.controlPoints must contain at least 2 points.',
    );
    if (controlPoints.isEmpty) {
      return const <(double, double)>[(0.0, 1.0), (1.0, 0.0)];
    }
    if (controlPoints.length == 1) {
      final p = controlPoints.first;
      return <(double, double)>[(0.0, p.opacity), (1.0, p.opacity)];
    }
    final sorted = List<ControlPoint>.of(controlPoints)
      ..sort((a, b) => a.position.compareTo(b.position));

    if (curve == null) {
      if (sorted.length <= 6) {
        return [for (final cp in sorted) (cp.position, cp.opacity)];
      }
      // Downsample cleanly to 6 evenly distributed samples preserving endpoints.
      return List.generate(6, (i) {
        final t = i / 5.0;
        return (t, _sampleSorted(sorted, t));
      });
    }

    // Bake the curve over the sorted control points into 6 stops.
    return List.generate(6, (i) {
      final t = i / 5.0;
      final curvedT = curve!.transform(t).clamp(0.0, 1.0);
      return (t, _sampleSorted(sorted, curvedT));
    });
  }

  static double _sampleSorted(List<ControlPoint> sorted, double t) {
    if (t <= sorted.first.position) return sorted.first.opacity;
    if (t >= sorted.last.position) return sorted.last.opacity;
    for (int i = 0; i < sorted.length - 1; i++) {
      final a = sorted[i];
      final b = sorted[i + 1];
      if (t >= a.position && t <= b.position) {
        final span = b.position - a.position;
        if (span <= 1e-6) return b.opacity;
        final localT = (t - a.position) / span;
        return ui.lerpDouble(a.opacity, b.opacity, localT)!;
      }
    }
    return sorted.last.opacity;
  }

  /// Returns a copy of this [EdgeBlur] with the given fields replaced.
  EdgeBlur copyWith({
    EdgeType? type,
    double? size,
    double? sizeFraction,
    bool? includeSafeArea,
    double? sigma,
    double? sigmaY,
    List<ControlPoint>? controlPoints,
    Curve? curve,
    Color? tintColor,
    LinearGradient? tintGradient,
    ui.TileMode? tileMode,
    double? vibrancy,
    bool? dither,
    double? resolutionScale,
  }) {
    return EdgeBlur(
      type: type ?? this.type,
      size: size ?? this.size,
      sizeFraction: sizeFraction ?? this.sizeFraction,
      includeSafeArea: includeSafeArea ?? this.includeSafeArea,
      sigma: sigma ?? this.sigma,
      sigmaY: sigmaY ?? this.sigmaY,
      controlPoints: controlPoints ?? this.controlPoints,
      curve: curve ?? this.curve,
      tintColor: tintColor ?? this.tintColor,
      tintGradient: tintGradient ?? this.tintGradient,
      tileMode: tileMode ?? this.tileMode,
      vibrancy: vibrancy ?? this.vibrancy,
      dither: dither ?? this.dither,
      resolutionScale: resolutionScale ?? this.resolutionScale,
    );
  }

  /// Linearly interpolates between two [EdgeBlur] configurations.
  static EdgeBlur lerp(EdgeBlur a, EdgeBlur b, double t) {
    if (identical(a, b)) return a;
    final maxLen = math.max(a.controlPoints.length, b.controlPoints.length);
    final lerpedPoints = List<ControlPoint>.generate(maxLen, (i) {
      final cpA = a.controlPoints[math.min(i, a.controlPoints.length - 1)];
      final cpB = b.controlPoints[math.min(i, b.controlPoints.length - 1)];
      return ControlPoint.lerp(cpA, cpB, t);
    });

    return EdgeBlur(
      type: t < 0.5 ? a.type : b.type,
      size: ui.lerpDouble(a.size, b.size, t)!.clamp(0.0, double.infinity),
      sizeFraction: a.sizeFraction != null || b.sizeFraction != null
          ? ui
                .lerpDouble(a.sizeFraction ?? 0.0, b.sizeFraction ?? 0.0, t)!
                .clamp(0.0, 1.0)
          : null,
      includeSafeArea: t < 0.5 ? a.includeSafeArea : b.includeSafeArea,
      sigma: ui.lerpDouble(a.sigma, b.sigma, t)!.clamp(0.0, double.infinity),
      sigmaY: a.sigmaY != null || b.sigmaY != null
          ? ui
                .lerpDouble(a.effectiveSigmaY, b.effectiveSigmaY, t)!
                .clamp(0.0, double.infinity)
          : null,
      controlPoints: lerpedPoints,
      curve: t < 0.5 ? a.curve : b.curve,
      tintColor: Color.lerp(a.tintColor, b.tintColor, t),
      tintGradient: LinearGradient.lerp(a.tintGradient, b.tintGradient, t),
      tileMode: t < 0.5 ? a.tileMode : b.tileMode,
      vibrancy: ui.lerpDouble(a.vibrancy, b.vibrancy, t)!.clamp(-1.0, 1.0),
      dither: t < 0.5 ? a.dither : b.dither,
      resolutionScale: a.resolutionScale != null || b.resolutionScale != null
          ? ui
                .lerpDouble(
                  a.resolutionScale ?? 1.0,
                  b.resolutionScale ?? 1.0,
                  t,
                )!
                .clamp(0.25, 1.0)
          : null,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EdgeBlur &&
        other.type == type &&
        other.size == size &&
        other.sizeFraction == sizeFraction &&
        other.includeSafeArea == includeSafeArea &&
        other.sigma == sigma &&
        other.sigmaY == sigmaY &&
        listEquals(other.controlPoints, controlPoints) &&
        other.curve == curve &&
        other.tintColor == tintColor &&
        other.tintGradient == tintGradient &&
        other.tileMode == tileMode &&
        other.vibrancy == vibrancy &&
        other.dither == dither &&
        other.resolutionScale == resolutionScale;
  }

  @override
  int get hashCode => Object.hash(
    type,
    size,
    sizeFraction,
    includeSafeArea,
    sigma,
    sigmaY,
    Object.hashAll(controlPoints),
    curve,
    tintColor,
    tintGradient,
    tileMode,
    vibrancy,
    dither,
    resolutionScale,
  );
}
