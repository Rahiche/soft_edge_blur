import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'blur_mode.dart';
import 'edge_blur.dart';
import 'edge_type.dart';

/// Optimized Skia / Web fallback for [SoftEdgeBlur] when Impeller's
/// `ImageFilter.shader` is unavailable (e.g., Flutter Web CanvasKit/SkWasm,
/// Skia desktop, or headless `flutter test`).
///
/// Key optimizations over v0.1.3:
/// - **Edge-cropped snapshotting**: Only rasterizes each edge strip (+ blur
///   padding) instead of snapshotting the entire child widget every frame.
/// - **No anonymous closure rebuilds**: Compares `edges`, `mode`, and `dpr`
///   by value so static children do NOT re-rasterize on parent rebuilds.
/// - **Pixel-snapped bounds**: Eliminates the thin-line artifact (Issue #21).
/// - **Multi-stage progressive blur**: Supports [BlurMode.progressive] and
///   [BlurMode.ultra] cleanly on Skia/Web too.
class SkiaEdgeCroppedBlur extends SingleChildRenderObjectWidget {
  const SkiaEdgeCroppedBlur({
    super.key,
    required this.edges,
    required this.mode,
    required this.devicePixelRatio,
    required this.safeAreaPadding,
    this.bakeEdgeImages = false,
    required super.child,
  });

  final List<EdgeBlur> edges;
  final BlurMode mode;
  final double devicePixelRatio;
  final EdgeInsets safeAreaPadding;
  final bool bakeEdgeImages;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderSkiaEdgeCroppedBlur(
      edges: edges,
      mode: mode,
      devicePixelRatio: devicePixelRatio,
      safeAreaPadding: safeAreaPadding,
      bakeEdgeImages: bakeEdgeImages,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderObject renderObject,
  ) {
    (renderObject as _RenderSkiaEdgeCroppedBlur)
      ..edges = edges
      ..mode = mode
      ..devicePixelRatio = devicePixelRatio
      ..safeAreaPadding = safeAreaPadding
      ..bakeEdgeImages = bakeEdgeImages;
  }
}

class _RenderSkiaEdgeCroppedBlur extends RenderProxyBox {
  _RenderSkiaEdgeCroppedBlur({
    required List<EdgeBlur> edges,
    required BlurMode mode,
    required double devicePixelRatio,
    required EdgeInsets safeAreaPadding,
    required bool bakeEdgeImages,
  }) : _edges = edges,
       _mode = mode,
       _devicePixelRatio = devicePixelRatio,
       _safeAreaPadding = safeAreaPadding,
       _bakeEdgeImages = bakeEdgeImages;

  List<EdgeBlur> _edges;
  set edges(List<EdgeBlur> value) {
    if (_edgesEqual(_edges, value)) return;
    _edges = value;
    markNeedsCompositedLayerUpdate();
    markNeedsCompositingBitsUpdate();
  }

  BlurMode _mode;
  set mode(BlurMode value) {
    if (_mode == value) return;
    _mode = value;
    markNeedsCompositedLayerUpdate();
  }

  double _devicePixelRatio;
  set devicePixelRatio(double value) {
    if (_devicePixelRatio == value) return;
    _devicePixelRatio = value;
    markNeedsCompositedLayerUpdate();
  }

  EdgeInsets _safeAreaPadding;
  set safeAreaPadding(EdgeInsets value) {
    if (_safeAreaPadding == value) return;
    _safeAreaPadding = value;
    markNeedsCompositedLayerUpdate();
  }

  bool _bakeEdgeImages;
  set bakeEdgeImages(bool value) {
    if (_bakeEdgeImages == value) return;
    _bakeEdgeImages = value;
    markNeedsCompositedLayerUpdate();
  }

  bool get _hasEffectiveEdges => _edges.any((e) => e.isEffective);

  @override
  bool get isRepaintBoundary => alwaysNeedsCompositing;

  @override
  bool get alwaysNeedsCompositing => _hasEffectiveEdges;

  @override
  OffsetLayer updateCompositedLayer({
    required covariant _SkiaEdgeCroppedLayer? oldLayer,
  }) {
    final layer = oldLayer ?? _SkiaEdgeCroppedLayer();
    layer.configure(
      edges: _edges,
      mode: _mode,
      size: size,
      devicePixelRatio: _devicePixelRatio,
      safeAreaPadding: _safeAreaPadding,
      bakeEdgeImages: _bakeEdgeImages,
    );
    return layer;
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

class _SkiaEdgeCroppedLayer extends OffsetLayer {
  List<EdgeBlur> _edges = const [];
  BlurMode _mode = BlurMode.progressive;
  Size _size = Size.zero;
  double _devicePixelRatio = 1.0;
  EdgeInsets _safeAreaPadding = EdgeInsets.zero;
  bool _bakeEdgeImages = false;

  ui.Picture? _overlayPicture;
  final List<ui.Image> _bakedEdgeImages = <ui.Image>[];

  void configure({
    required List<EdgeBlur> edges,
    required BlurMode mode,
    required Size size,
    required double devicePixelRatio,
    required EdgeInsets safeAreaPadding,
    required bool bakeEdgeImages,
  }) {
    if (_size == size &&
        _devicePixelRatio == devicePixelRatio &&
        _mode == mode &&
        _safeAreaPadding == safeAreaPadding &&
        _bakeEdgeImages == bakeEdgeImages &&
        _RenderSkiaEdgeCroppedBlur._edgesEqual(_edges, edges)) {
      return;
    }
    _edges = edges;
    _mode = mode;
    _size = size;
    _devicePixelRatio = devicePixelRatio;
    _safeAreaPadding = safeAreaPadding;
    _bakeEdgeImages = bakeEdgeImages;
    markNeedsAddToScene();
  }

  void _disposeBakedImages() {
    for (final img in _bakedEdgeImages) {
      img.dispose();
    }
    _bakedEdgeImages.clear();
  }

  @override
  void dispose() {
    _overlayPicture?.dispose();
    _overlayPicture = null;
    _disposeBakedImages();
    super.dispose();
  }

  double _safePaddingFor(EdgeType type) {
    return switch (type) {
      EdgeType.topEdge => _safeAreaPadding.top,
      EdgeType.bottomEdge => _safeAreaPadding.bottom,
      EdgeType.leftEdge => _safeAreaPadding.left,
      EdgeType.rightEdge => _safeAreaPadding.right,
    };
  }

  /// Rasterizes ONLY the cropped logical [captureRect] into a small [ui.Image]
  /// rather than snapshotting the entire child widget.
  ui.Image? _captureCroppedRegion(Rect captureRect, double captureDpr) {
    final int pxW = (captureRect.width * captureDpr).ceil();
    final int pxH = (captureRect.height * captureDpr).ceil();
    if (pxW <= 0 || pxH <= 0) return null;

    final sceneBuilder = ui.SceneBuilder();
    final transform = Matrix4.diagonal3Values(captureDpr, captureDpr, 1.0)
      ..multiply(
        Matrix4.translationValues(-captureRect.left, -captureRect.top, 0.0),
      );
    sceneBuilder.pushTransform(transform.storage);
    addChildrenToScene(sceneBuilder);
    sceneBuilder.pop();

    final scene = sceneBuilder.build();
    try {
      return scene.toImageSync(pxW, pxH);
    } finally {
      scene.dispose();
    }
  }

  @override
  void addToScene(ui.SceneBuilder builder) {
    if (_size.isEmpty) {
      super.addToScene(builder);
      return;
    }

    // Push retained offset layer and composite children FIRST so their
    // EngineLayers belong to the active SceneBuilder before capturing edges.
    engineLayer = builder.pushOffset(
      offset.dx,
      offset.dy,
      oldLayer: engineLayer as ui.OffsetEngineLayer?,
    );
    addChildrenToScene(builder);

    // Render ONLY the blurred edge strips into a lightweight overlay Picture
    // inside this retained OffsetLayer so ancestor scrolls (e.g. GridView of
    // blurred cards) reuse the cached GPU layer with zero per-frame blur work.
    _disposeBakedImages();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final dpr = _devicePixelRatio;
    final fullBounds = Offset.zero & _size;

    canvas.clipRect(fullBounds);

    // When multiple edges are active on a dynamic (non-baked) Skia/Web child,
    // capture ONE shared snapshot instead of triggering N synchronous GPU
    // pipeline flushes per frame. For single edges or baked cards, crop tightly
    // to only the edge strip (+ blur margin).
    final effectiveEdges = _edges.where((e) => e.isEffective).toList();
    final double sharedScale = effectiveEdges.isEmpty
        ? 1.0
        : effectiveEdges.map((e) => e.resolutionScale ?? 1.0).reduce(math.max);
    final double sharedCaptureDpr = dpr * sharedScale;
    final bool useSharedCapture = !_bakeEdgeImages && effectiveEdges.length > 1;
    final ui.Image? sharedCapture = useSharedCapture
        ? _captureCroppedRegion(fullBounds, sharedCaptureDpr)
        : null;

    try {
      for (final edge in effectiveEdges) {
        final resolvedSize = edge.resolveSize(
          _size,
          _safePaddingFor(edge.type),
        );
        if (resolvedSize <= 0.5) continue;

        final double edgeCaptureDpr = sharedCapture != null
            ? sharedCaptureDpr
            : dpr * (edge.resolutionScale ?? 1.0);

        final edgeRect = _edgeRect(edge.type, _size, resolvedSize);
        // Snap edge rect to integer physical pixels to prevent thin-line seams.
        final snappedEdge = Rect.fromLTRB(
          (edgeRect.left * dpr).floorToDouble() / dpr,
          (edgeRect.top * dpr).floorToDouble() / dpr,
          (edgeRect.right * dpr).ceilToDouble() / dpr,
          (edgeRect.bottom * dpr).ceilToDouble() / dpr,
        ).intersect(fullBounds);

        if (snappedEdge.isEmpty) continue;

        final Rect captureRect;
        final ui.Image? sourceImage;
        final bool ownsSource;

        if (sharedCapture != null) {
          captureRect = fullBounds;
          sourceImage = sharedCapture;
          ownsSource = false;
        } else {
          final maxSigma = math.max(edge.sigma, edge.effectiveSigmaY);
          final pad = (maxSigma * 2.5).ceilToDouble();
          captureRect = snappedEdge.inflate(pad).intersect(fullBounds);
          sourceImage = _captureCroppedRegion(captureRect, edgeCaptureDpr);
          ownsSource = true;
        }

        if (sourceImage == null) continue;

        try {
          if (_bakeEdgeImages) {
            // Pre-rasterize ONLY the tiny edge strip into a GPU ui.Image so
            // scrolling frames execute a single texture blit (0 saveLayers,
            // 0 blurs, 0 shaders per frame!).
            final int pxW = (snappedEdge.width * edgeCaptureDpr).ceil();
            final int pxH = (snappedEdge.height * edgeCaptureDpr).ceil();
            if (pxW > 0 && pxH > 0) {
              final edgeRec = ui.PictureRecorder();
              final edgeCanvas = Canvas(edgeRec);
              edgeCanvas.scale(edgeCaptureDpr, edgeCaptureDpr);
              edgeCanvas.translate(-snappedEdge.left, -snappedEdge.top);
              _paintEdgeStages(
                canvas: edgeCanvas,
                croppedImage: sourceImage,
                captureRect: captureRect,
                edgeRect: snappedEdge,
                edge: edge,
                dpr: edgeCaptureDpr,
              );
              final edgePic = edgeRec.endRecording();
              try {
                final baked = edgePic.toImageSync(pxW, pxH);
                _bakedEdgeImages.add(baked);
                canvas.drawImageRect(
                  baked,
                  Rect.fromLTWH(0, 0, pxW.toDouble(), pxH.toDouble()),
                  snappedEdge,
                  Paint()..filterQuality = FilterQuality.low,
                );
              } finally {
                edgePic.dispose();
              }
            }
          } else {
            _paintEdgeStages(
              canvas: canvas,
              croppedImage: sourceImage,
              captureRect: captureRect,
              edgeRect: snappedEdge,
              edge: edge,
              dpr: edgeCaptureDpr,
            );
          }
        } finally {
          if (ownsSource) {
            sourceImage.dispose();
          }
        }
      }
    } finally {
      sharedCapture?.dispose();
    }

    final picture = recorder.endRecording();
    _overlayPicture?.dispose();
    _overlayPicture = picture;

    builder.addPicture(Offset.zero, picture);
    builder.pop();
  }

  void _paintEdgeStages({
    required Canvas canvas,
    required ui.Image croppedImage,
    required Rect captureRect,
    required Rect edgeRect,
    required EdgeBlur edge,
    required double dpr,
  }) {
    final maxSigma = math.max(edge.sigma, edge.effectiveSigmaY);
    final stops = edge.computeStops();

    final stages = switch (_mode) {
      BlurMode.fast => const <(double, double, double?)>[(1.0, 1.0, null)],
      BlurMode.balanced ||
      BlurMode.hybrid when maxSigma > 3.0 => const <(double, double, double?)>[
        (1.00, 0.11, 0.66),
        (0.76, 0.36, 0.46),
        (0.50, 1.00, 0.25),
      ],
      BlurMode.progressive when maxSigma > 3.0 =>
        const <(double, double, double?)>[
          (1.00, 0.08, 0.72),
          (0.84, 0.22, 0.58),
          (0.65, 0.50, 0.42),
          (0.45, 1.00, 0.25),
        ],
      BlurMode.ultra when maxSigma >= 8.0 => const <(double, double, double?)>[
        (1.00, 0.06, 0.78),
        (0.86, 0.16, 0.65),
        (0.70, 0.34, 0.52),
        (0.52, 0.62, 0.38),
        (0.36, 1.00, 0.22),
      ],
      _ => const <(double, double, double?)>[(1.0, 1.0, null)],
    };

    for (final (sizeScale, sigmaScale, fadeStart) in stages) {
      final stageRect = _scaleEdgeRect(edge.type, edgeRect, sizeScale);
      if (stageRect.isEmpty) continue;

      // Inflate saveLayer slightly so Skia/CanvasKit never clips or produces
      // a 1px boundary seam; the dstIn mask erases everything past 0.96 to 0.
      final layerRect = stageRect.inflate(2.0);
      canvas.saveLayer(layerRect, Paint());

      final sx = edge.sigma * sigmaScale;
      final sy = edge.effectiveSigmaY * sigmaScale;
      final blurPaint = Paint();
      if (sx > 0.05 || sy > 0.05) {
        blurPaint.imageFilter = ui.ImageFilter.blur(
          sigmaX: sx,
          sigmaY: sy,
          tileMode: edge.tileMode,
        );
      }

      canvas.save();
      canvas.translate(captureRect.left, captureRect.top);
      canvas.scale(1.0 / dpr, 1.0 / dpr);
      canvas.drawImage(croppedImage, Offset.zero, blurPaint);
      canvas.restore();

      // 12 finely spaced quintic smootherstep stops reaching exact alpha=0 with
      // zero 1st & 2nd derivative at t=0.96 — zero boundary seams or Mach bands.
      final stageStops = fadeStart == null
          ? _softenTailStops(stops)
          : List<(double, double)>.generate(12, (i) {
              final localT = i / 11.0;
              final double alpha;
              if (localT <= fadeStart) {
                alpha = 1.0;
              } else if (localT >= 0.96) {
                alpha = 0.0;
              } else {
                final u = ((localT - fadeStart) / (0.96 - fadeStart)).clamp(
                  0.0,
                  1.0,
                );
                final s = u * u * u * (u * (u * 6.0 - 15.0) + 10.0);
                alpha = 1.0 - s;
              }
              return (localT, alpha);
            });
      final gradient = _buildMaskGradient(edge.type, stageRect, stageStops);
      final maskPaint = Paint()
        ..shader = gradient
        ..blendMode = BlendMode.dstIn;
      canvas.drawRect(layerRect.inflate(2.0), maskPaint);

      canvas.restore();
    }

    // Paint optional tint once across the full edge with a smooth continuous
    // falloff (never tied to an octave plateau) so there is zero tint shelf!
    if (edge.tintGradient != null || edge.tintColor != null) {
      final tintLayerRect = edgeRect.inflate(2.0);
      canvas.saveLayer(tintLayerRect, Paint());
      if (edge.tintGradient != null) {
        canvas.drawRect(
          tintLayerRect,
          Paint()..shader = edge.tintGradient!.createShader(edgeRect),
        );
      } else {
        canvas.drawRect(tintLayerRect, Paint()..color = edge.tintColor!);
      }
      final tintStops = _buildSmoothTintStops(stops);
      final tintMask = _buildMaskGradient(edge.type, edgeRect, tintStops);
      canvas.drawRect(
        tintLayerRect.inflate(2.0),
        Paint()
          ..shader = tintMask
          ..blendMode = BlendMode.dstIn,
      );
      canvas.restore();
    }
  }

  /// Builds a smooth 12-stop quintic tint mask respecting user control points.
  static List<(double, double)> _buildSmoothTintStops(
    List<(double, double)> stops,
  ) {
    final bool isDefaultFade =
        stops.length == 2 &&
        stops.first.$1 <= 0.01 &&
        stops.first.$2 >= 0.99 &&
        stops.last.$1 >= 0.99 &&
        stops.last.$2 <= 0.01;
    if (!isDefaultFade) return _softenTailStops(stops);

    return List<(double, double)>.generate(12, (i) {
      final t = i / 11.0;
      if (t >= 0.96) return (t, 0.0);
      final u = (t / 0.96).clamp(0.0, 1.0);
      final s = u * u * u * (u * (u * 6.0 - 15.0) + 10.0);
      return (t, 1.0 - s);
    });
  }

  /// Ensures single-stage user stops fade cleanly to 0.0 slightly before the
  /// inner edge when the user's last stop is transparent, preventing 1px seams.
  static List<(double, double)> _softenTailStops(List<(double, double)> stops) {
    if (stops.length < 2 || stops.last.$2 > 0.01) return stops;
    return <(double, double)>[
      for (int i = 0; i < stops.length - 1; i++) stops[i],
      (math.min(stops.last.$1, 0.97), 0.0),
      (1.0, 0.0),
    ];
  }

  static ui.Gradient _buildMaskGradient(
    EdgeType type,
    Rect rect,
    List<(double, double)> stops,
  ) {
    final positions = [for (final s in stops) s.$1];
    final colors = [
      for (final s in stops)
        Color.from(
          alpha: s.$2.clamp(0.0, 1.0),
          red: 0.0,
          green: 0.0,
          blue: 0.0,
        ),
    ];

    final (from, to) = switch (type) {
      EdgeType.topEdge => (rect.topCenter, rect.bottomCenter),
      EdgeType.bottomEdge => (rect.bottomCenter, rect.topCenter),
      EdgeType.leftEdge => (rect.centerLeft, rect.centerRight),
      EdgeType.rightEdge => (rect.centerRight, rect.centerLeft),
    };

    return ui.Gradient.linear(from, to, colors, positions);
  }

  static Rect _edgeRect(EdgeType type, Size size, double edgeSize) {
    return switch (type) {
      EdgeType.topEdge => Rect.fromLTWH(0, 0, size.width, edgeSize),
      EdgeType.bottomEdge => Rect.fromLTWH(
        0,
        size.height - edgeSize,
        size.width,
        edgeSize,
      ),
      EdgeType.leftEdge => Rect.fromLTWH(0, 0, edgeSize, size.height),
      EdgeType.rightEdge => Rect.fromLTWH(
        size.width - edgeSize,
        0,
        edgeSize,
        size.height,
      ),
    };
  }

  static Rect _scaleEdgeRect(EdgeType type, Rect rect, double scale) {
    if (scale >= 0.999) return rect;
    return switch (type) {
      EdgeType.topEdge => Rect.fromLTWH(
        rect.left,
        rect.top,
        rect.width,
        rect.height * scale,
      ),
      EdgeType.bottomEdge => Rect.fromLTWH(
        rect.left,
        rect.bottom - rect.height * scale,
        rect.width,
        rect.height * scale,
      ),
      EdgeType.leftEdge => Rect.fromLTWH(
        rect.left,
        rect.top,
        rect.width * scale,
        rect.height,
      ),
      EdgeType.rightEdge => Rect.fromLTWH(
        rect.right - rect.width * scale,
        rect.top,
        rect.width * scale,
        rect.height,
      ),
    };
  }
}

/// Stepped multi-band `BackdropFilter.grouped` fallback for [SoftEdgeBackdrop]
/// when Impeller's `ImageFilter.shader` is unavailable (Skia / Web).
class SkiaSteppedBackdrop extends StatelessWidget {
  const SkiaSteppedBackdrop({
    super.key,
    required this.edges,
    required this.mode,
    required this.safeAreaPadding,
    this.backdropKey,
    this.child,
  });

  final List<EdgeBlur> edges;
  final BlurMode mode;
  final EdgeInsets safeAreaPadding;
  final BackdropKey? backdropKey;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final effectiveEdges = edges.where((e) => e.isEffective).toList();
    if (effectiveEdges.isEmpty) {
      return child ?? const SizedBox.shrink();
    }

    final int bandCount = switch (mode) {
      BlurMode.fast => 6,
      BlurMode.balanced || BlurMode.hybrid => 8,
      BlurMode.progressive => 10,
      BlurMode.ultra => 14,
    };

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        if (!size.isFinite || size.isEmpty) {
          return child ?? const SizedBox.shrink();
        }

        final layers = <Widget>[];
        for (final edge in effectiveEdges) {
          final safePad = switch (edge.type) {
            EdgeType.topEdge => safeAreaPadding.top,
            EdgeType.bottomEdge => safeAreaPadding.bottom,
            EdgeType.leftEdge => safeAreaPadding.left,
            EdgeType.rightEdge => safeAreaPadding.right,
          };
          final resolvedSize = edge.resolveSize(size, safePad);
          if (resolvedSize <= 0.5) continue;

          final stops = edge.computeStops();
          final bandExtent = resolvedSize / bandCount;

          for (int i = 0; i < bandCount; i++) {
            final t = (i + 0.5) / bandCount;
            final rawStrength = _sampleStops(stops, t);
            // Perceptual quadratic ramp so the transition near the sharp edge
            // starts ultra-gently without a visible step line on Skia/Web.
            final strength = rawStrength * rawStrength;
            final sx = edge.sigma * strength;
            final sy = edge.effectiveSigmaY * strength;
            if (sx <= 0.15 && sy <= 0.15 && edge.tintColor == null) continue;

            final startPx = i * bandExtent;
            final extent = bandExtent + 1.0;

            Widget band = ClipRect(
              child: BackdropFilter(
                backdropGroupKey: backdropKey,
                filter: ui.ImageFilter.blur(
                  sigmaX: sx,
                  sigmaY: sy,
                  tileMode: edge.tileMode,
                ),
                child: edge.tintColor != null
                    ? ColoredBox(
                        color: edge.tintColor!.withValues(
                          alpha: edge.tintColor!.a * strength,
                        ),
                      )
                    : const SizedBox.expand(),
              ),
            );

            layers.add(
              _positionBand(
                type: edge.type,
                startPx: startPx,
                extent: extent,
                child: IgnorePointer(child: band),
              ),
            );
          }
        }

        if (child != null) {
          layers.add(child!);
        }

        return Stack(fit: StackFit.passthrough, children: layers);
      },
    );
  }

  static double _sampleStops(List<(double, double)> stops, double t) {
    if (t <= stops.first.$1) return stops.first.$2;
    if (t >= stops.last.$1) return stops.last.$2;
    for (int i = 0; i < stops.length - 1; i++) {
      final (p0, a0) = stops[i];
      final (p1, a1) = stops[i + 1];
      if (t >= p0 && t <= p1) {
        final span = p1 - p0;
        if (span <= 1e-6) return a1;
        return ui.lerpDouble(a0, a1, (t - p0) / span)!.clamp(0.0, 1.0);
      }
    }
    return stops.last.$2;
  }

  static Widget _positionBand({
    required EdgeType type,
    required double startPx,
    required double extent,
    required Widget child,
  }) {
    return switch (type) {
      EdgeType.topEdge => Positioned(
        top: startPx,
        left: 0,
        right: 0,
        height: extent,
        child: child,
      ),
      EdgeType.bottomEdge => Positioned(
        bottom: startPx,
        left: 0,
        right: 0,
        height: extent,
        child: child,
      ),
      EdgeType.leftEdge => Positioned(
        left: startPx,
        top: 0,
        bottom: 0,
        width: extent,
        child: child,
      ),
      EdgeType.rightEdge => Positioned(
        right: startPx,
        top: 0,
        bottom: 0,
        width: extent,
        child: child,
      ),
    };
  }
}
