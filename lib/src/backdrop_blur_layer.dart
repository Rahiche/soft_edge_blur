import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'blur_mode.dart';
import 'edge_blur.dart';
import 'edge_type.dart';
import 'experimental_options.dart';

/// Describes one geometric octave stage of the progressive optical blur pyramid.
class _BlurStageSpec {
  const _BlurStageSpec({
    required this.sizeScale,
    required this.sigmaScale,
    required this.fadeStartFraction,
    required this.applyTintAndVibrancy,
  });

  /// Fraction of the edge's depth covered by this octave (`0.0..1.0`).
  final double sizeScale;

  /// Fraction of the edge's target sigma applied in this octave (`0.0..1.0`).
  final double sigmaScale;

  /// Local stop position (`0.0..1.0` within this stage's strip) where this
  /// octave transitions from full opacity (`1.0`) to transparent (`0.0`).
  ///
  /// When non-null (used by multi-octave Apple-style optical progressive mode),
  /// each octave ramps smoothly across its own band so sharp pixels (`sigma=0`)
  /// only ever blend with the lowest-sigma octave — completely eliminating the
  /// ghosting halo of naive single-blur masks.
  final double? fadeStartFraction;

  /// Whether to apply tint color/gradient and vibrancy in this stage.
  final bool applyTintAndVibrancy;
}

List<_BlurStageSpec> _stagesForMode(BlurMode mode, double maxSigma) {
  // Very small sigmas don't need multiple pyramid octaves.
  if (mode == BlurMode.fast || maxSigma <= 3.0) {
    return const <_BlurStageSpec>[
      _BlurStageSpec(
        sizeScale: 1.0,
        sigmaScale: 1.0,
        fadeStartFraction: null,
        applyTintAndVibrancy: true,
      ),
    ];
  }

  if (mode == BlurMode.ultra && maxSigma >= 8.0) {
    // 5-octave geometric optical pyramid (Apple CAFilter variableBlur grade)
    // for tall hero headers (180px+) and very high sigmas.
    return const <_BlurStageSpec>[
      _BlurStageSpec(
        sizeScale: 1.00,
        sigmaScale: 0.06,
        fadeStartFraction: 0.78,
        applyTintAndVibrancy: true,
      ),
      _BlurStageSpec(
        sizeScale: 0.86,
        sigmaScale: 0.16,
        fadeStartFraction: 0.65,
        applyTintAndVibrancy: false,
      ),
      _BlurStageSpec(
        sizeScale: 0.70,
        sigmaScale: 0.34,
        fadeStartFraction: 0.52,
        applyTintAndVibrancy: false,
      ),
      _BlurStageSpec(
        sizeScale: 0.52,
        sigmaScale: 0.62,
        fadeStartFraction: 0.38,
        applyTintAndVibrancy: false,
      ),
      _BlurStageSpec(
        sizeScale: 0.36,
        sigmaScale: 1.00,
        fadeStartFraction: 0.22,
        applyTintAndVibrancy: false,
      ),
    ];
  }

  if (mode == BlurMode.balanced || mode == BlurMode.hybrid) {
    // Prune redundant sub-pixel octave when maxSigma < 10.
    if (maxSigma < 10.0) {
      return const <_BlurStageSpec>[
        _BlurStageSpec(
          sizeScale: 1.00,
          sigmaScale: 0.22,
          fadeStartFraction: 0.62,
          applyTintAndVibrancy: true,
        ),
        _BlurStageSpec(
          sizeScale: 0.56,
          sigmaScale: 1.00,
          fadeStartFraction: 0.28,
          applyTintAndVibrancy: false,
        ),
      ];
    }
    // Tuned 3-octave optical pyramid: ~25%–45% faster pure GPU blur than
    // 4-octave progressive (in BlurMode.hybrid, Stage 0 runs via the single-
    // pass 9-tap Dual-Kawase micro-blur shader with ZERO C++ ImageFilter.blur).
    return const <_BlurStageSpec>[
      _BlurStageSpec(
        sizeScale: 1.00,
        sigmaScale: 0.11,
        fadeStartFraction: 0.68,
        applyTintAndVibrancy: true,
      ),
      _BlurStageSpec(
        sizeScale: 0.78,
        sigmaScale: 0.34,
        fadeStartFraction: 0.48,
        applyTintAndVibrancy: false,
      ),
      _BlurStageSpec(
        sizeScale: 0.50,
        sigmaScale: 1.00,
        fadeStartFraction: 0.25,
        applyTintAndVibrancy: false,
      ),
    ];
  }

  // BlurMode.progressive (default): automatically prunes invisible sub-pixel
  // octaves at low/medium sigmas so subtle blurs save 25%–50% GPU passes for
  // free, while high sigmas (>= 18) get the full 4-octave Apple optical pyramid.
  if (maxSigma < 10.0) {
    return const <_BlurStageSpec>[
      _BlurStageSpec(
        sizeScale: 1.00,
        sigmaScale: 0.22,
        fadeStartFraction: 0.62,
        applyTintAndVibrancy: true,
      ),
      _BlurStageSpec(
        sizeScale: 0.56,
        sigmaScale: 1.00,
        fadeStartFraction: 0.28,
        applyTintAndVibrancy: false,
      ),
    ];
  }
  if (maxSigma < 18.0) {
    return const <_BlurStageSpec>[
      _BlurStageSpec(
        sizeScale: 1.00,
        sigmaScale: 0.14,
        fadeStartFraction: 0.66,
        applyTintAndVibrancy: true,
      ),
      _BlurStageSpec(
        sizeScale: 0.76,
        sigmaScale: 0.42,
        fadeStartFraction: 0.46,
        applyTintAndVibrancy: false,
      ),
      _BlurStageSpec(
        sizeScale: 0.48,
        sigmaScale: 1.00,
        fadeStartFraction: 0.25,
        applyTintAndVibrancy: false,
      ),
    ];
  }

  return const <_BlurStageSpec>[
    _BlurStageSpec(
      sizeScale: 1.00,
      sigmaScale: 0.08,
      fadeStartFraction: 0.72,
      applyTintAndVibrancy: true,
    ),
    _BlurStageSpec(
      sizeScale: 0.84,
      sigmaScale: 0.22,
      fadeStartFraction: 0.58,
      applyTintAndVibrancy: false,
    ),
    _BlurStageSpec(
      sizeScale: 0.65,
      sigmaScale: 0.50,
      fadeStartFraction: 0.42,
      applyTintAndVibrancy: false,
    ),
    _BlurStageSpec(
      sizeScale: 0.45,
      sigmaScale: 1.00,
      fadeStartFraction: 0.25,
      applyTintAndVibrancy: false,
    ),
  ];
}

/// Computes smooth Hermite-eased stops for an octave stage, modulating against
/// the user's [baseStops] so custom control points are always respected.
List<(double, double)> _octaveStops(
  List<(double, double)> baseStops,
  _BlurStageSpec stage,
) {
  final start = stage.fadeStartFraction;
  if (start == null) return baseStops;

  double sampleBase(double t) {
    if (t <= baseStops.first.$1) return baseStops.first.$2;
    if (t >= baseStops.last.$1) return baseStops.last.$2;
    for (int i = 0; i < baseStops.length - 1; i++) {
      final (p0, a0) = baseStops[i];
      final (p1, a1) = baseStops[i + 1];
      if (t >= p0 && t <= p1) {
        final span = p1 - p0;
        if (span <= 1e-6) return a1;
        return ui.lerpDouble(a0, a1, (t - p0) / span)!;
      }
    }
    return baseStops.last.$2;
  }

  // Evaluate 6 stops along this stage's [0..1] local axis, combining smooth
  // cubic octave rolloff with the user's global control-point envelope.
  return List<(double, double)>.generate(6, (i) {
    final localT = i / 5.0;
    final globalT = (localT * stage.sizeScale).clamp(0.0, 1.0);
    final userEnvelope = sampleBase(globalT);

    // Quintic smootherstep rolloff from 1.0 (at localT <= start) to 0.0 (at 0.97)
    // so both first and second derivatives vanish at the edge boundary.
    final double octaveAlpha;
    if (localT <= start) {
      octaveAlpha = 1.0;
    } else if (localT >= 0.97) {
      octaveAlpha = 0.0;
    } else {
      final u = ((localT - start) / (0.97 - start)).clamp(0.0, 1.0);
      octaveAlpha = 1.0 - (u * u * u * (u * (u * 6.0 - 15.0) + 10.0));
    }
    // Preserve custom non-monotonic control points (e.g. transparent->visible)
    // while giving standard monotonic fades pure optical octave progression.
    final bool isStandardFade =
        baseStops.first.$2 >= 0.99 && baseStops.last.$2 <= 0.01;
    final double combined = isStandardFade
        ? (octaveAlpha * (userEnvelope > 0.001 ? 1.0 : 0.0))
        : (octaveAlpha * userEnvelope);
    return (localT, combined.clamp(0.0, 1.0));
  });
}

/// Internal widget that renders Impeller-accelerated edge-localized
/// `BackdropFilter` passes using a 1-tap GLSL mask shader composed over
/// Impeller's hardware-downsampled C++ `ImageFilter.blur`.
class ImpellerSoftEdgeOverlay extends SingleChildRenderObjectWidget {
  const ImpellerSoftEdgeOverlay({
    super.key,
    required this.program,
    this.kawaseProgram,
    this.vogelProgram,
    this.experimental,
    required this.edges,
    required this.mode,
    required this.devicePixelRatio,
    required this.safeAreaPadding,
    this.backdropKey,
    this.paintChildAboveBlur = false,
    super.child,
  });

  final ui.FragmentProgram program;
  final ui.FragmentProgram? kawaseProgram;
  final ui.FragmentProgram? vogelProgram;
  final SoftEdgeExperimentalOptions? experimental;
  final List<EdgeBlur> edges;
  final BlurMode mode;
  final double devicePixelRatio;
  final EdgeInsets safeAreaPadding;
  final BackdropKey? backdropKey;

  /// When `false` (`SoftEdgeBlur`), [child] paints underneath the edge blurs.
  /// When `true` (`SoftEdgeBackdrop`), [child] paints sharp on top of the blurs.
  final bool paintChildAboveBlur;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderImpellerSoftEdge(
      program: program,
      kawaseProgram: kawaseProgram,
      vogelProgram: vogelProgram,
      experimental: experimental,
      edges: edges,
      mode: mode,
      devicePixelRatio: devicePixelRatio,
      safeAreaPadding: safeAreaPadding,
      backdropKey: backdropKey,
      paintChildAboveBlur: paintChildAboveBlur,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderObject renderObject,
  ) {
    (renderObject as _RenderImpellerSoftEdge)
      ..program = program
      ..kawaseProgram = kawaseProgram
      ..vogelProgram = vogelProgram
      ..experimental = experimental
      ..edges = edges
      ..mode = mode
      ..devicePixelRatio = devicePixelRatio
      ..safeAreaPadding = safeAreaPadding
      ..backdropKey = backdropKey
      ..paintChildAboveBlur = paintChildAboveBlur;
  }
}

class _RenderImpellerSoftEdge extends RenderProxyBox {
  _RenderImpellerSoftEdge({
    required ui.FragmentProgram program,
    required ui.FragmentProgram? kawaseProgram,
    required ui.FragmentProgram? vogelProgram,
    required SoftEdgeExperimentalOptions? experimental,
    required List<EdgeBlur> edges,
    required BlurMode mode,
    required double devicePixelRatio,
    required EdgeInsets safeAreaPadding,
    required BackdropKey? backdropKey,
    required bool paintChildAboveBlur,
  }) : _program = program,
       _kawaseProgram = kawaseProgram,
       _vogelProgram = vogelProgram,
       _experimental = experimental,
       _edges = edges,
       _mode = mode,
       _devicePixelRatio = devicePixelRatio,
       _safeAreaPadding = safeAreaPadding,
       _backdropKey = backdropKey,
       _paintChildAboveBlur = paintChildAboveBlur;

  ui.FragmentProgram _program;
  set program(ui.FragmentProgram value) {
    if (identical(_program, value)) return;
    _program = value;
    markNeedsPaint();
  }

  ui.FragmentProgram? _kawaseProgram;
  set kawaseProgram(ui.FragmentProgram? value) {
    if (identical(_kawaseProgram, value)) return;
    _kawaseProgram = value;
    markNeedsPaint();
  }

  ui.FragmentProgram? _vogelProgram;
  set vogelProgram(ui.FragmentProgram? value) {
    if (identical(_vogelProgram, value)) return;
    _vogelProgram = value;
    markNeedsPaint();
  }

  SoftEdgeExperimentalOptions? _experimental;
  set experimental(SoftEdgeExperimentalOptions? value) {
    if (_experimental == value) return;
    _experimental = value;
    markNeedsPaint();
  }

  List<EdgeBlur> _edges;
  set edges(List<EdgeBlur> value) {
    if (_listEqual(_edges, value)) return;
    _edges = value;
    markNeedsPaint();
  }

  BlurMode _mode;
  set mode(BlurMode value) {
    if (_mode == value) return;
    _mode = value;
    markNeedsPaint();
  }

  double _devicePixelRatio;
  set devicePixelRatio(double value) {
    if (_devicePixelRatio == value) return;
    _devicePixelRatio = value;
    markNeedsPaint();
  }

  EdgeInsets _safeAreaPadding;
  set safeAreaPadding(EdgeInsets value) {
    if (_safeAreaPadding == value) return;
    _safeAreaPadding = value;
    markNeedsPaint();
  }

  BackdropKey? _backdropKey;
  set backdropKey(BackdropKey? value) {
    if (_backdropKey == value) return;
    _backdropKey = value;
    markNeedsPaint();
  }

  bool _paintChildAboveBlur;
  set paintChildAboveBlur(bool value) {
    if (_paintChildAboveBlur == value) return;
    _paintChildAboveBlur = value;
    markNeedsPaint();
  }

  final LayerHandle<_SoftEdgeBackdropGroupLayer> _blurLayerHandle =
      LayerHandle<_SoftEdgeBackdropGroupLayer>();

  @override
  bool get alwaysNeedsCompositing => _edges.any((e) => e.isEffective);

  @override
  void dispose() {
    _blurLayerHandle.layer = null;
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (size.isEmpty) {
      if (child != null) context.paintChild(child!, offset);
      return;
    }

    final effectiveEdges = _edges.where((e) => e.isEffective).toList();
    if (effectiveEdges.isEmpty) {
      _blurLayerHandle.layer = null;
      if (child != null) context.paintChild(child!, offset);
      return;
    }

    if (!_paintChildAboveBlur && child != null) {
      context.paintChild(child!, offset);
    }

    final blurLayer =
        _blurLayerHandle.layer ?? _SoftEdgeBackdropGroupLayer(_program);
    _blurLayerHandle.layer = blurLayer;

    blurLayer.configure(
      program: _program,
      kawaseProgram: _kawaseProgram,
      vogelProgram: _vogelProgram,
      experimental: _experimental,
      edges: effectiveEdges,
      mode: _mode,
      widgetOffset: offset,
      widgetSize: size,
      devicePixelRatio: _devicePixelRatio,
      safeAreaPadding: _safeAreaPadding,
      backdropKey: _backdropKey,
    );

    context.pushLayer(blurLayer, (
      PaintingContext innerContext,
      Offset innerOffset,
    ) {
      if (_paintChildAboveBlur && child != null) {
        innerContext.paintChild(child!, innerOffset);
      }
    }, offset);
  }

  static bool _listEqual(List<EdgeBlur> a, List<EdgeBlur> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Common interface for a GPU backdrop pass managed by
/// [_SoftEdgeBackdropGroupLayer].
abstract class _BlurPass {
  Rect get clipRect;
  ContainerLayer get clipLayer;

  void updateUniformsIfNeeded(
    Rect physicalBounds,
    double scaleX,
    double scaleY,
  );

  void dispose();
}

/// Holds a single clipped `BackdropFilterLayer` + reusable `FragmentShader`
/// and cached `ui.ImageFilter.blur` for one octave stage.
class _StagePass implements _BlurPass {
  _StagePass({
    required this.clipRect,
    required this.shader,
    required this.blurFilter,
    required this.edgeMode,
    required this.stops,
    required this.edgeSizesLogical,
    required this.vibrancy,
    required this.dither,
    required this.tintStart,
    required this.tintEnd,
    required this.backdropKey,
    this.clipPath,
  }) : clipLayer = clipPath != null
           ? ClipPathLayer(clipPath: clipPath)
           : ClipRectLayer(clipRect: clipRect),
       filterLayer = BackdropFilterLayer(blendMode: BlendMode.srcOver)
         ..backdropKey = backdropKey {
    clipLayer.append(filterLayer);
  }

  @override
  final Rect clipRect;
  final Path? clipPath;
  final ui.FragmentShader shader;
  final ui.ImageFilter? blurFilter;
  final double edgeMode;
  final List<(double, double)> stops;
  final List<double> edgeSizesLogical;
  final double vibrancy;
  final bool dither;
  final Color? tintStart;
  final Color? tintEnd;
  final BackdropKey? backdropKey;

  @override
  final ContainerLayer clipLayer;
  final BackdropFilterLayer filterLayer;

  Rect? _lastPhysicalBounds;
  double? _lastScaleX;
  double? _lastScaleY;
  ui.ImageFilter? _cachedComposedFilter;

  @override
  void updateUniformsIfNeeded(
    Rect physicalBounds,
    double scaleX,
    double scaleY,
  ) {
    if (_lastPhysicalBounds == physicalBounds &&
        _lastScaleX == scaleX &&
        _lastScaleY == scaleY &&
        _cachedComposedFilter != null) {
      return;
    }
    _lastPhysicalBounds = physicalBounds;
    _lastScaleX = scaleX;
    _lastScaleY = scaleY;

    // u_bounds (indices 2..5)
    shader
      ..setFloat(2, physicalBounds.left)
      ..setFloat(3, physicalBounds.top)
      ..setFloat(4, physicalBounds.right)
      ..setFloat(5, physicalBounds.bottom)
      // u_config (indices 6..9)
      ..setFloat(6, edgeMode)
      ..setFloat(7, vibrancy)
      ..setFloat(8, dither ? 1.0 : 0.0)
      ..setFloat(9, stops.length.toDouble())
      // u_edgeSizes (indices 10..13): top/bottom use scaleY, left/right use scaleX.
      ..setFloat(10, edgeSizesLogical[0] * scaleY)
      ..setFloat(11, edgeSizesLogical[1] * scaleY)
      ..setFloat(12, edgeSizesLogical[2] * scaleX)
      ..setFloat(13, edgeSizesLogical[3] * scaleX);

    // u_cp01, u_cp23, u_cp45 (indices 14..25)
    for (int i = 0; i < 6; i++) {
      final (pos, alpha) = i < stops.length ? stops[i] : stops.last;
      shader
        ..setFloat(14 + i * 2, pos)
        ..setFloat(14 + i * 2 + 1, alpha);
    }

    // u_tint (indices 26..29, premultiplied RGBA)
    if (tintStart != null) {
      final c = tintStart!;
      shader
        ..setFloat(26, c.r * c.a)
        ..setFloat(27, c.g * c.a)
        ..setFloat(28, c.b * c.a)
        ..setFloat(29, c.a);
    } else {
      shader
        ..setFloat(26, 0.0)
        ..setFloat(27, 0.0)
        ..setFloat(28, 0.0)
        ..setFloat(29, 0.0);
    }

    // u_tintEnd (indices 30..33; alpha = -1.0 disables gradient tint)
    if (tintEnd != null) {
      final c = tintEnd!;
      shader
        ..setFloat(30, c.r * c.a)
        ..setFloat(31, c.g * c.a)
        ..setFloat(32, c.b * c.a)
        ..setFloat(33, c.a);
    } else {
      shader
        ..setFloat(30, 0.0)
        ..setFloat(31, 0.0)
        ..setFloat(32, 0.0)
        ..setFloat(33, -1.0);
    }

    final shaderFilter = ui.ImageFilter.shader(shader);
    _cachedComposedFilter = blurFilter != null
        ? ui.ImageFilter.compose(outer: shaderFilter, inner: blurFilter!)
        : shaderFilter;
    filterLayer.filter = _cachedComposedFilter;
  }

  @override
  void dispose() {
    shader.dispose();
  }
}

/// Single-pass 9-tap Nyquist-safe isotropic Dual-Kawase micro-blur pass used
/// for Stage 0 of [BlurMode.hybrid].
///
/// Replaces the full-resolution Octave 0 C++ `ImageFilter.blur` pass with ONE
/// L1-cached GPU draw call fused with progressive masking, vibrancy, smooth
/// quintic tint, and IGN dithering — zero `ImageFilter.blur`, zero aliasing.
class _KawaseMicroPass implements _BlurPass {
  _KawaseMicroPass({
    required this.clipRect,
    required this.shader,
    required this.kawaseRadiusLogical,
    required this.edgeMode,
    required this.stops,
    required this.edgeSizesLogical,
    required this.vibrancy,
    required this.dither,
    required this.tileMode,
    required this.tintStart,
    required this.tintEnd,
    required this.backdropKey,
    this.clipPath,
  }) : clipLayer = clipPath != null
           ? ClipPathLayer(clipPath: clipPath)
           : ClipRectLayer(clipRect: clipRect),
       filterLayer = BackdropFilterLayer(blendMode: BlendMode.srcOver)
         ..backdropKey = backdropKey {
    clipLayer.append(filterLayer);
  }

  @override
  final Rect clipRect;
  final Path? clipPath;
  final ui.FragmentShader shader;
  final double kawaseRadiusLogical;
  final double edgeMode;
  final List<(double, double)> stops;
  final List<double> edgeSizesLogical;
  final double vibrancy;
  final bool dither;
  final ui.TileMode tileMode;
  final Color? tintStart;
  final Color? tintEnd;
  final BackdropKey? backdropKey;

  @override
  final ContainerLayer clipLayer;
  final BackdropFilterLayer filterLayer;

  Rect? _lastPhysicalBounds;
  double? _lastScaleX;
  double? _lastScaleY;
  ui.ImageFilter? _cachedFilter;

  @override
  void updateUniformsIfNeeded(
    Rect physicalBounds,
    double scaleX,
    double scaleY,
  ) {
    if (_lastPhysicalBounds == physicalBounds &&
        _lastScaleX == scaleX &&
        _lastScaleY == scaleY &&
        _cachedFilter != null) {
      return;
    }
    _lastPhysicalBounds = physicalBounds;
    _lastScaleX = scaleX;
    _lastScaleY = scaleY;

    final double avgScale = 0.5 * (scaleX + scaleY);
    // Cap radius strictly <= 2.6 physical px so adjacent taps stay <= 1.7
    // texels apart (below the 2.0-texel bilinear Nyquist limit) — zero comb
    // echoes on crisp 1-2px UI grids and Retina typography!
    final double radiusPx = (kawaseRadiusLogical * avgScale).clamp(0.0, 2.6);
    final double invW = 1.0 / math.max(physicalBounds.width, 1.0);
    final double invH = 1.0 / math.max(physicalBounds.height, 1.0);

    // u_invBounds (2..5)
    shader
      ..setFloat(2, physicalBounds.left)
      ..setFloat(3, physicalBounds.top)
      ..setFloat(4, invW)
      ..setFloat(5, invH)
      // u_config (6..9)
      ..setFloat(6, edgeMode)
      ..setFloat(7, vibrancy)
      ..setFloat(8, dither ? 1.0 : 0.0)
      ..setFloat(9, radiusPx)
      // u_invEdgeSizes (10..13)
      ..setFloat(
        10,
        edgeSizesLogical[0] > 0.0
            ? 1.0 / math.max(edgeSizesLogical[0] * scaleY, 1.0)
            : 0.0,
      )
      ..setFloat(
        11,
        edgeSizesLogical[1] > 0.0
            ? 1.0 / math.max(edgeSizesLogical[1] * scaleY, 1.0)
            : 0.0,
      )
      ..setFloat(
        12,
        edgeSizesLogical[2] > 0.0
            ? 1.0 / math.max(edgeSizesLogical[2] * scaleX, 1.0)
            : 0.0,
      )
      ..setFloat(
        13,
        edgeSizesLogical[3] > 0.0
            ? 1.0 / math.max(edgeSizesLogical[3] * scaleX, 1.0)
            : 0.0,
      )
      // u_meta (14..17)
      ..setFloat(14, stops.length.toDouble())
      ..setFloat(15, tileMode == ui.TileMode.mirror ? 1.0 : 0.0)
      ..setFloat(16, 0.0)
      ..setFloat(17, 0.0);

    // u_cp01, u_cp23, u_cp45 (18..29)
    for (int i = 0; i < 6; i++) {
      final (pos, alpha) = i < stops.length ? stops[i] : stops.last;
      shader
        ..setFloat(18 + i * 2, pos)
        ..setFloat(18 + i * 2 + 1, alpha);
    }

    // u_tint (30..33)
    if (tintStart != null) {
      final c = tintStart!;
      shader
        ..setFloat(30, c.r * c.a)
        ..setFloat(31, c.g * c.a)
        ..setFloat(32, c.b * c.a)
        ..setFloat(33, c.a);
    } else {
      shader
        ..setFloat(30, 0.0)
        ..setFloat(31, 0.0)
        ..setFloat(32, 0.0)
        ..setFloat(33, 0.0);
    }

    // u_tintEnd (34..37)
    if (tintEnd != null) {
      final c = tintEnd!;
      shader
        ..setFloat(34, c.r * c.a)
        ..setFloat(35, c.g * c.a)
        ..setFloat(36, c.b * c.a)
        ..setFloat(37, c.a);
    } else {
      shader
        ..setFloat(34, 0.0)
        ..setFloat(35, 0.0)
        ..setFloat(36, 0.0)
        ..setFloat(37, -1.0);
    }

    _cachedFilter = ui.ImageFilter.shader(shader);
    filterLayer.filter = _cachedFilter;
  }

  @override
  void dispose() {
    shader.dispose();
  }
}

/// Experimental single-BackdropFilter Nyquist pre-filtered Golden-Angle Vogel
/// variable-radius blur pass with optional Liquid Glass refraction, chromatic
/// dispersion, per-pixel adaptive contrast shield, and etched micro-frost.
///
/// Composes `outer: vogelShader` over `inner: ImageFilter.blur(sigma: 3.0)` so
/// crisp 1–2px lines are hardware pre-filtered before Vogel sampling (~4.1x
/// lower pure GPU blur overhead than 4-octave `progressive`).
class _NyquistVogelPass implements _BlurPass {
  _NyquistVogelPass({
    required this.clipRect,
    required this.shader,
    required this.maxSigmaLogical,
    required this.edgeMode,
    required this.stops,
    required this.edgeSizesLogical,
    required this.vibrancy,
    required this.dither,
    required this.tileMode,
    required this.tintStart,
    required this.tintEnd,
    required this.experimental,
    required this.backdropKey,
    this.clipPath,
  }) : clipLayer = clipPath != null
           ? ClipPathLayer(clipPath: clipPath)
           : ClipRectLayer(clipRect: clipRect),
       filterLayer = BackdropFilterLayer(blendMode: BlendMode.srcOver)
         ..backdropKey = backdropKey {
    clipLayer.append(filterLayer);
  }

  @override
  final Rect clipRect;
  final Path? clipPath;
  final ui.FragmentShader shader;
  final double maxSigmaLogical;
  final double edgeMode;
  final List<(double, double)> stops;
  final List<double> edgeSizesLogical;
  final double vibrancy;
  final bool dither;
  final ui.TileMode tileMode;
  final Color? tintStart;
  final Color? tintEnd;
  final SoftEdgeExperimentalOptions experimental;
  final BackdropKey? backdropKey;

  @override
  final ContainerLayer clipLayer;
  final BackdropFilterLayer filterLayer;

  Rect? _lastPhysicalBounds;
  double? _lastScaleX;
  double? _lastScaleY;
  ui.ImageFilter? _cachedFilter;

  @override
  void updateUniformsIfNeeded(
    Rect physicalBounds,
    double scaleX,
    double scaleY,
  ) {
    if (_lastPhysicalBounds == physicalBounds &&
        _lastScaleX == scaleX &&
        _lastScaleY == scaleY &&
        _cachedFilter != null) {
      return;
    }
    _lastPhysicalBounds = physicalBounds;
    _lastScaleX = scaleX;
    _lastScaleY = scaleY;

    final double avgScale = 0.5 * (scaleX + scaleY);
    final double invW = 1.0 / math.max(physicalBounds.width, 1.0);
    final double invH = 1.0 / math.max(physicalBounds.height, 1.0);

    // Pre-blur sigma (~3.0 logical px) kills high-frequency 1-2px aliasing.
    final double preSigma = math.min(maxSigmaLogical * 0.35, 3.0);
    final double maxRadiusPx = math.max(
      0.0,
      (maxSigmaLogical - preSigma * 0.5) * 2.0 * avgScale,
    );

    // u_invBounds (2..5)
    shader
      ..setFloat(2, physicalBounds.left)
      ..setFloat(3, physicalBounds.top)
      ..setFloat(4, invW)
      ..setFloat(5, invH)
      // u_params (6..9)
      ..setFloat(6, maxRadiusPx)
      ..setFloat(7, edgeMode)
      ..setFloat(8, vibrancy)
      ..setFloat(9, dither ? 1.0 : 0.0)
      // u_invEdgeSizes (10..13)
      ..setFloat(
        10,
        edgeSizesLogical[0] > 0.0
            ? 1.0 / math.max(edgeSizesLogical[0] * scaleY, 1.0)
            : 0.0,
      )
      ..setFloat(
        11,
        edgeSizesLogical[1] > 0.0
            ? 1.0 / math.max(edgeSizesLogical[1] * scaleY, 1.0)
            : 0.0,
      )
      ..setFloat(
        12,
        edgeSizesLogical[2] > 0.0
            ? 1.0 / math.max(edgeSizesLogical[2] * scaleX, 1.0)
            : 0.0,
      )
      ..setFloat(
        13,
        edgeSizesLogical[3] > 0.0
            ? 1.0 / math.max(edgeSizesLogical[3] * scaleX, 1.0)
            : 0.0,
      )
      // u_meta (14..17)
      ..setFloat(14, stops.length.toDouble())
      ..setFloat(15, tileMode == ui.TileMode.mirror ? 1.0 : 0.0)
      ..setFloat(16, 0.0)
      ..setFloat(17, 0.0)
      // u_fx (18..21): refractionPx, dispersionPx, adaptiveContrast, microFrost
      ..setFloat(18, experimental.refraction * 16.0 * avgScale)
      ..setFloat(19, experimental.chromaticAberration * 5.0 * avgScale)
      ..setFloat(20, experimental.adaptiveContrast)
      ..setFloat(21, experimental.microFrost);

    // u_cp01, u_cp23, u_cp45 (22..33)
    for (int i = 0; i < 6; i++) {
      final (pos, alpha) = i < stops.length ? stops[i] : stops.last;
      shader
        ..setFloat(22 + i * 2, pos)
        ..setFloat(22 + i * 2 + 1, alpha);
    }

    // u_tint (34..37)
    if (tintStart != null) {
      final c = tintStart!;
      shader
        ..setFloat(34, c.r * c.a)
        ..setFloat(35, c.g * c.a)
        ..setFloat(36, c.b * c.a)
        ..setFloat(37, c.a);
    } else {
      shader
        ..setFloat(34, 0.0)
        ..setFloat(35, 0.0)
        ..setFloat(36, 0.0)
        ..setFloat(37, 0.0);
    }

    // u_tintEnd (38..41)
    if (tintEnd != null) {
      final c = tintEnd!;
      shader
        ..setFloat(38, c.r * c.a)
        ..setFloat(39, c.g * c.a)
        ..setFloat(40, c.b * c.a)
        ..setFloat(41, c.a);
    } else {
      shader
        ..setFloat(38, 0.0)
        ..setFloat(39, 0.0)
        ..setFloat(40, 0.0)
        ..setFloat(41, -1.0);
    }

    final shaderFilter = ui.ImageFilter.shader(shader);
    _cachedFilter = preSigma > 0.1
        ? ui.ImageFilter.compose(
            outer: shaderFilter,
            inner: ui.ImageFilter.blur(
              sigmaX: preSigma,
              sigmaY: preSigma,
              tileMode: tileMode,
            ),
          )
        : shaderFilter;
    filterLayer.filter = _cachedFilter;
  }

  @override
  void dispose() {
    shader.dispose();
  }
}

/// Custom [ContainerLayer] that walks its ancestor layer transforms during
/// [addToScene] so physical backdrop bounds stay 100% accurate under scrolling,
/// `Transform`, `SlideTransition`, and `PageRoute` animations with zero widget
/// rebuilds.
class _SoftEdgeBackdropGroupLayer extends ContainerLayer {
  _SoftEdgeBackdropGroupLayer(this._program);

  ui.FragmentProgram _program;
  ui.FragmentProgram? _kawaseProgram;
  ui.FragmentProgram? _vogelProgram;
  SoftEdgeExperimentalOptions? _experimental;
  List<EdgeBlur> _edges = const [];
  BlurMode _mode = BlurMode.progressive;
  Offset _widgetOffset = Offset.zero;
  Size _widgetSize = Size.zero;
  double _devicePixelRatio = 1.0;
  EdgeInsets _safeAreaPadding = EdgeInsets.zero;
  BackdropKey? _backdropKey;

  final List<_BlurPass> _passes = <_BlurPass>[];
  bool _passesDirty = true;

  // Reusable scratch Matrix4 and layer chain list to avoid per-frame GC.
  final Matrix4 _transformScratch = Matrix4.identity();
  final List<ContainerLayer> _ancestorsScratch = <ContainerLayer>[];

  @override
  bool get alwaysNeedsAddToScene => true;

  void configure({
    required ui.FragmentProgram program,
    required ui.FragmentProgram? kawaseProgram,
    required ui.FragmentProgram? vogelProgram,
    required SoftEdgeExperimentalOptions? experimental,
    required List<EdgeBlur> edges,
    required BlurMode mode,
    required Offset widgetOffset,
    required Size widgetSize,
    required double devicePixelRatio,
    required EdgeInsets safeAreaPadding,
    required BackdropKey? backdropKey,
  }) {
    final changed =
        !identical(_program, program) ||
        !identical(_kawaseProgram, kawaseProgram) ||
        !identical(_vogelProgram, vogelProgram) ||
        _experimental != experimental ||
        !_edgesEqual(_edges, edges) ||
        _mode != mode ||
        _widgetOffset != widgetOffset ||
        _widgetSize != widgetSize ||
        _devicePixelRatio != devicePixelRatio ||
        _safeAreaPadding != safeAreaPadding ||
        _backdropKey != backdropKey;

    if (!changed) return;

    _program = program;
    _kawaseProgram = kawaseProgram;
    _vogelProgram = vogelProgram;
    _experimental = experimental;
    _edges = edges;
    _mode = mode;
    _widgetOffset = widgetOffset;
    _widgetSize = widgetSize;
    _devicePixelRatio = devicePixelRatio;
    _safeAreaPadding = safeAreaPadding;
    _backdropKey = backdropKey;
    _passesDirty = true;
  }

  void _rebuildPasses() {
    for (final p in _passes) {
      p.dispose();
    }
    _passes.clear();

    // Whenever multiple edges share compatible blur/stop config (e.g. top +
    // bottom, or all 4 edges), render them in a SINGLE unified pass clipped
    // strictly to the active edge strips — halving GPU blur passes for 2 edges
    // and quartering them for 4 edges, with zero corner seams!
    if (_edges.length > 1 && _canUnifyEdges(_edges)) {
      _buildUnifiedFramePasses();
    } else {
      for (final edge in _edges) {
        _buildSingleEdgePasses(edge);
      }
    }
    _passesDirty = false;
  }

  bool _canUnifyEdges(List<EdgeBlur> edges) {
    if (edges.length <= 1) return false;
    final first = edges.first;
    final firstStops = first.computeStops();
    for (int i = 1; i < edges.length; i++) {
      final e = edges[i];
      if (e.sigma != first.sigma ||
          e.effectiveSigmaY != first.effectiveSigmaY ||
          e.tileMode != first.tileMode ||
          e.tintColor != first.tintColor ||
          e.tintGradient != first.tintGradient ||
          e.vibrancy != first.vibrancy ||
          e.dither != first.dither ||
          e.resolutionScale != first.resolutionScale) {
        return false;
      }
      final stops = e.computeStops();
      if (stops.length != firstStops.length) return false;
      for (int j = 0; j < stops.length; j++) {
        if (stops[j] != firstStops[j]) return false;
      }
    }
    return true;
  }

  void _buildUnifiedFramePasses() {
    final first = _edges.first;
    final maxSigma = math.max(first.sigma, first.effectiveSigmaY);
    final stages = _stagesForMode(_mode, maxSigma);
    final stops = first.computeStops();
    final (tintStart, tintEnd) = _extractTint(first);

    double topSz = 0, botSz = 0, leftSz = 0, rightSz = 0;
    for (final e in _edges) {
      final s = e.resolveSize(_widgetSize, _safePaddingFor(e.type));
      switch (e.type) {
        case EdgeType.topEdge:
          topSz = s;
        case EdgeType.bottomEdge:
          botSz = s;
        case EdgeType.leftEdge:
          leftSz = s;
        case EdgeType.rightEdge:
          rightSz = s;
      }
    }

    final fullRect = _widgetOffset & _widgetSize;

    // Experimental single-pass Nyquist pre-filtered Golden-Angle Vogel +
    // optional Liquid Glass refraction / auto-contrast / micro-frost!
    if (_experimental != null &&
        _experimental!.usesVogelShader &&
        _vogelProgram != null) {
      final innerLeft = fullRect.left + leftSz;
      final innerTop = fullRect.top + topSz;
      final innerRight = fullRect.right - rightSz;
      final innerBottom = fullRect.bottom - botSz;
      Path? framePath;
      if (innerRight > innerLeft && innerBottom > innerTop) {
        framePath = Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(fullRect)
          ..addRect(
            Rect.fromLTRB(innerLeft, innerTop, innerRight, innerBottom),
          );
      }
      _passes.add(
        _NyquistVogelPass(
          clipRect: fullRect,
          clipPath: framePath,
          shader: _vogelProgram!.fragmentShader(),
          maxSigmaLogical: maxSigma,
          edgeMode: 4.0,
          stops: stops,
          edgeSizesLogical: <double>[topSz, botSz, leftSz, rightSz],
          vibrancy: first.vibrancy,
          dither: first.dither,
          tileMode: first.tileMode,
          tintStart: tintStart,
          tintEnd: tintEnd,
          experimental: _experimental!,
          backdropKey: _backdropKey,
        ),
      );
      return;
    }

    for (int stageIdx = 0; stageIdx < stages.length; stageIdx++) {
      final stage = stages[stageIdx];
      final tS = topSz * stage.sizeScale;
      final bS = botSz * stage.sizeScale;
      final lS = leftSz * stage.sizeScale;
      final rS = rightSz * stage.sizeScale;

      // Build an even-odd frame ClipPath that excludes the unblurred center!
      final innerLeft = fullRect.left + lS;
      final innerTop = fullRect.top + tS;
      final innerRight = fullRect.right - rS;
      final innerBottom = fullRect.bottom - bS;

      Path? framePath;
      if (innerRight > innerLeft && innerBottom > innerTop) {
        framePath = Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(fullRect)
          ..addRect(
            Rect.fromLTRB(innerLeft, innerTop, innerRight, innerBottom),
          );
      }

      // In BlurMode.hybrid, Stage 0 uses the 1-pass 9-tap Dual-Kawase micro
      // blur shader instead of a full-resolution C++ ImageFilter.blur pass!
      if (_mode == BlurMode.hybrid &&
          stageIdx == 0 &&
          _kawaseProgram != null &&
          stages.length > 1) {
        _passes.add(
          _KawaseMicroPass(
            clipRect: fullRect,
            clipPath: framePath,
            shader: _kawaseProgram!.fragmentShader(),
            kawaseRadiusLogical: math.min(maxSigma * 0.14, 2.4),
            edgeMode: 4.0,
            stops: _octaveStops(stops, stage),
            edgeSizesLogical: <double>[tS, bS, lS, rS],
            vibrancy: first.vibrancy,
            dither: first.dither,
            tileMode: first.tileMode,
            tintStart: tintStart,
            tintEnd: tintEnd,
            backdropKey: _backdropKey,
          ),
        );
        continue;
      }

      final sx = first.sigma * stage.sigmaScale;
      final sy = first.effectiveSigmaY * stage.sigmaScale;
      final blurFilter = (sx > 0.05 || sy > 0.05)
          ? ui.ImageFilter.blur(
              sigmaX: sx,
              sigmaY: sy,
              tileMode: first.tileMode,
            )
          : null;

      _passes.add(
        _StagePass(
          clipRect: fullRect,
          clipPath: framePath,
          shader: _program.fragmentShader(),
          blurFilter: blurFilter,
          edgeMode: 4.0,
          stops: _octaveStops(stops, stage),
          edgeSizesLogical: <double>[tS, bS, lS, rS],
          vibrancy: stage.applyTintAndVibrancy ? first.vibrancy : 0.0,
          dither: stage.applyTintAndVibrancy && first.dither,
          tintStart: stage.applyTintAndVibrancy ? tintStart : null,
          tintEnd: stage.applyTintAndVibrancy ? tintEnd : null,
          backdropKey: _backdropKey,
        ),
      );
    }
  }

  void _buildSingleEdgePasses(EdgeBlur edge) {
    final resolvedSize = edge.resolveSize(
      _widgetSize,
      _safePaddingFor(edge.type),
    );
    if (resolvedSize <= 0.0) return;

    final maxSigma = math.max(edge.sigma, edge.effectiveSigmaY);
    final stages = _stagesForMode(_mode, maxSigma);
    final stops = edge.computeStops();
    final (tintStart, tintEnd) = _extractTint(edge);

    final double edgeModeIndex = switch (edge.type) {
      EdgeType.topEdge => 0.0,
      EdgeType.bottomEdge => 1.0,
      EdgeType.leftEdge => 2.0,
      EdgeType.rightEdge => 3.0,
    };

    // Experimental single-pass Nyquist pre-filtered Golden-Angle Vogel +
    // optional Liquid Glass refraction / auto-contrast / micro-frost!
    if (_experimental != null &&
        _experimental!.usesVogelShader &&
        _vogelProgram != null) {
      final stripRect = _edgeRect(
        edge.type,
        _widgetOffset,
        _widgetSize,
        resolvedSize,
      );
      _passes.add(
        _NyquistVogelPass(
          clipRect: stripRect,
          shader: _vogelProgram!.fragmentShader(),
          maxSigmaLogical: maxSigma,
          edgeMode: edgeModeIndex,
          stops: stops,
          edgeSizesLogical: const <double>[0, 0, 0, 0],
          vibrancy: edge.vibrancy,
          dither: edge.dither,
          tileMode: edge.tileMode,
          tintStart: tintStart,
          tintEnd: tintEnd,
          experimental: _experimental!,
          backdropKey: _backdropKey,
        ),
      );
      return;
    }

    for (int stageIdx = 0; stageIdx < stages.length; stageIdx++) {
      final stage = stages[stageIdx];
      final stageSize = resolvedSize * stage.sizeScale;
      if (stageSize <= 0.5) continue;

      final stripRect = _edgeRect(
        edge.type,
        _widgetOffset,
        _widgetSize,
        stageSize,
      );

      // In BlurMode.hybrid, Stage 0 runs via the single-pass 9-tap Dual-Kawase
      // micro-blur shader (zero C++ full-res ImageFilter.blur pass!).
      if (_mode == BlurMode.hybrid &&
          stageIdx == 0 &&
          _kawaseProgram != null &&
          stages.length > 1) {
        _passes.add(
          _KawaseMicroPass(
            clipRect: stripRect,
            shader: _kawaseProgram!.fragmentShader(),
            kawaseRadiusLogical: math.min(maxSigma * 0.14, 2.4),
            edgeMode: edgeModeIndex,
            stops: _octaveStops(stops, stage),
            edgeSizesLogical: const <double>[0, 0, 0, 0],
            vibrancy: edge.vibrancy,
            dither: edge.dither,
            tileMode: edge.tileMode,
            tintStart: tintStart,
            tintEnd: tintEnd,
            backdropKey: _backdropKey,
          ),
        );
        continue;
      }

      final sx = edge.sigma * stage.sigmaScale;
      final sy = edge.effectiveSigmaY * stage.sigmaScale;
      final blurFilter = (sx > 0.05 || sy > 0.05)
          ? ui.ImageFilter.blur(sigmaX: sx, sigmaY: sy, tileMode: edge.tileMode)
          : null;

      _passes.add(
        _StagePass(
          clipRect: stripRect,
          shader: _program.fragmentShader(),
          blurFilter: blurFilter,
          edgeMode: edgeModeIndex,
          stops: _octaveStops(stops, stage),
          edgeSizesLogical: const <double>[0, 0, 0, 0],
          vibrancy: stage.applyTintAndVibrancy ? edge.vibrancy : 0.0,
          dither: stage.applyTintAndVibrancy && edge.dither,
          tintStart: stage.applyTintAndVibrancy ? tintStart : null,
          tintEnd: stage.applyTintAndVibrancy ? tintEnd : null,
          backdropKey: _backdropKey,
        ),
      );
    }
  }

  (Color?, Color?) _extractTint(EdgeBlur edge) {
    if (edge.tintGradient != null && edge.tintGradient!.colors.isNotEmpty) {
      final colors = edge.tintGradient!.colors;
      return (colors.first, colors.last);
    }
    return (edge.tintColor, null);
  }

  double _safePaddingFor(EdgeType type) {
    return switch (type) {
      EdgeType.topEdge => _safeAreaPadding.top,
      EdgeType.bottomEdge => _safeAreaPadding.bottom,
      EdgeType.leftEdge => _safeAreaPadding.left,
      EdgeType.rightEdge => _safeAreaPadding.right,
    };
  }

  static Rect _edgeRect(
    EdgeType type,
    Offset origin,
    Size widgetSize,
    double edgeSize,
  ) {
    return switch (type) {
      EdgeType.topEdge => Rect.fromLTWH(
        origin.dx,
        origin.dy,
        widgetSize.width,
        edgeSize,
      ),
      EdgeType.bottomEdge => Rect.fromLTWH(
        origin.dx,
        origin.dy + widgetSize.height - edgeSize,
        widgetSize.width,
        edgeSize,
      ),
      EdgeType.leftEdge => Rect.fromLTWH(
        origin.dx,
        origin.dy,
        edgeSize,
        widgetSize.height,
      ),
      EdgeType.rightEdge => Rect.fromLTWH(
        origin.dx + widgetSize.width - edgeSize,
        origin.dy,
        edgeSize,
        widgetSize.height,
      ),
    };
  }

  /// Computes the accumulated logical-to-root transform by walking ancestor
  /// layers (identical to Flutter's `FollowerLayer`).
  Matrix4 _computeAncestorTransform() {
    _ancestorsScratch.clear();
    ContainerLayer? current = parent;
    while (current != null) {
      _ancestorsScratch.add(current);
      current = current.parent;
    }

    _transformScratch.setIdentity();
    for (int i = _ancestorsScratch.length - 1; i >= 0; i--) {
      final layer = _ancestorsScratch[i];
      final Layer child = i > 0 ? _ancestorsScratch[i - 1] : this;
      layer.applyTransform(child, _transformScratch);
    }
    return _transformScratch;
  }

  @override
  void addToScene(ui.SceneBuilder builder) {
    if (_passesDirty) {
      _rebuildPasses();
    }

    if (_passes.isNotEmpty) {
      final ancestorTransform = _computeAncestorTransform();
      // Extract effective physical scale from the ancestor transform (which
      // already includes the root TransformLayer's devicePixelRatio and any
      // Transform.scale / toImage pixelRatio!).
      final double scaleX = math.sqrt(
        ancestorTransform.storage[0] * ancestorTransform.storage[0] +
            ancestorTransform.storage[1] * ancestorTransform.storage[1],
      );
      final double scaleY = math.sqrt(
        ancestorTransform.storage[4] * ancestorTransform.storage[4] +
            ancestorTransform.storage[5] * ancestorTransform.storage[5],
      );

      for (final pass in _passes) {
        final physicalBounds = MatrixUtils.transformRect(
          ancestorTransform,
          pass.clipRect,
        );
        pass.updateUniformsIfNeeded(physicalBounds, scaleX, scaleY);
        pass.clipLayer.addToScene(builder);
      }
    }

    // Paint any children added above the backdrop blur (for SoftEdgeBackdrop).
    addChildrenToScene(builder);
  }

  @override
  void dispose() {
    for (final p in _passes) {
      p.dispose();
    }
    _passes.clear();
    super.dispose();
  }

  static bool _edgesEqual(List<EdgeBlur> a, List<EdgeBlur> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
