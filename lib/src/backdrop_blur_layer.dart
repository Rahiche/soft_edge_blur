import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'blur_mode.dart';
import 'edge_blur.dart';
import 'edge_type.dart';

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

  // BlurMode.progressive (default): 4-octave geometric optical pyramid
  // matching Apple's progressive variableBlur look — zero ghosting, zero
  // banding, while sharing a single BackdropGroup snapshot.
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
    required this.edges,
    required this.mode,
    required this.devicePixelRatio,
    required this.safeAreaPadding,
    this.backdropKey,
    this.paintChildAboveBlur = false,
    super.child,
  });

  final ui.FragmentProgram program;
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
    required List<EdgeBlur> edges,
    required BlurMode mode,
    required double devicePixelRatio,
    required EdgeInsets safeAreaPadding,
    required BackdropKey? backdropKey,
    required bool paintChildAboveBlur,
  }) : _program = program,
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

/// Holds a single clipped `BackdropFilterLayer` + reusable `FragmentShader`
/// and cached `ui.ImageFilter.blur` for one edge stage.
class _StagePass {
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

  final ContainerLayer clipLayer;
  final BackdropFilterLayer filterLayer;

  Rect? _lastPhysicalBounds;
  double? _lastScaleX;
  double? _lastScaleY;
  ui.ImageFilter? _cachedComposedFilter;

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
  List<EdgeBlur> _edges = const [];
  BlurMode _mode = BlurMode.progressive;
  Offset _widgetOffset = Offset.zero;
  Size _widgetSize = Size.zero;
  double _devicePixelRatio = 1.0;
  EdgeInsets _safeAreaPadding = EdgeInsets.zero;
  BackdropKey? _backdropKey;

  final List<_StagePass> _passes = <_StagePass>[];
  bool _passesDirty = true;

  // Reusable scratch Matrix4 and layer chain list to avoid per-frame GC.
  final Matrix4 _transformScratch = Matrix4.identity();
  final List<ContainerLayer> _ancestorsScratch = <ContainerLayer>[];

  @override
  bool get alwaysNeedsAddToScene => true;

  void configure({
    required ui.FragmentProgram program,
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
        !_edgesEqual(_edges, edges) ||
        _mode != mode ||
        _widgetOffset != widgetOffset ||
        _widgetSize != widgetSize ||
        _devicePixelRatio != devicePixelRatio ||
        _safeAreaPadding != safeAreaPadding ||
        _backdropKey != backdropKey;

    if (!changed) return;

    _program = program;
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
          e.dither != first.dither) {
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

    for (final stage in stages) {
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

    for (final stage in stages) {
      final stageSize = resolvedSize * stage.sizeScale;
      if (stageSize <= 0.5) continue;

      final stripRect = _edgeRect(
        edge.type,
        _widgetOffset,
        _widgetSize,
        stageSize,
      );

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
