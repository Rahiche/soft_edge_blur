import 'package:flutter/widgets.dart';

import 'blur_mode.dart';
import 'edge_blur.dart';
import 'edge_type.dart';
import 'experimental_options.dart';
import 'soft_edge_blur.dart';

/// A scroll-reactive wrapper that automatically ramps [SoftEdgeBlur] intensity
/// in as content scrolls underneath the edges — ideal for iOS-style fading
/// headers, toolbars, and footers.
///
/// Listen automatically to descendant [ScrollNotification]s (default), or pass
/// an explicit [controller]. When at rest at the start/end of a scroll view,
/// the inactive edge has `sigma = 0` and incurs zero GPU blur cost.
class ScrollEdgeBlur extends StatefulWidget {
  /// Creates a [ScrollEdgeBlur] around a scrollable [child].
  const ScrollEdgeBlur({
    super.key,
    required this.child,
    required this.edges,
    this.controller,
    this.scrollThreshold = 24.0,
    this.curve = Curves.easeOut,
    this.mode = BlurMode.progressive,
    this.backdropKey,
    this.experimental,
  }) : assert(scrollThreshold > 0.0, 'scrollThreshold must be > 0');

  /// The scrollable subtree (for example, a `ListView` or `CustomScrollView`).
  final Widget child;

  /// The full-intensity [EdgeBlur] configurations reached once scrolled past
  /// [scrollThreshold].
  final List<EdgeBlur> edges;

  /// Optional explicit [ScrollController]. If omitted, [ScrollEdgeBlur]
  /// observes descendant [ScrollNotification]s automatically.
  final ScrollController? controller;

  /// Scroll distance (in logical pixels) over which the edge blur ramps from
  /// `0%` to `100%` intensity. Defaults to `24.0`.
  final double scrollThreshold;

  /// Curve applied to the scroll progress ramp.
  final Curve curve;

  /// Blur quality mode.
  final BlurMode mode;

  /// Optional [BackdropKey] for [BackdropGroup].
  final BackdropKey? backdropKey;

  /// Optional opt-in experimental options (including `motionAdaptiveLod` and
  /// `kineticVelocityBlur` for 120Hz dynamic scroll LOD + anisotropic momentum).
  final SoftEdgeExperimentalOptions? experimental;

  @override
  State<ScrollEdgeBlur> createState() => _ScrollEdgeBlurState();
}

class _ScrollEdgeBlurState extends State<ScrollEdgeBlur> {
  // (startProgress, endProgress, normalizedVelocity 0..1)
  final ValueNotifier<(double, double, double)> _state = ValueNotifier((
    0.0,
    1.0,
    0.0,
  ));
  int _lastScrollMicros = 0;

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_onControllerScroll);
  }

  @override
  void didUpdateWidget(covariant ScrollEdgeBlur oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onControllerScroll);
      widget.controller?.addListener(_onControllerScroll);
    }
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_onControllerScroll);
    _state.dispose();
    super.dispose();
  }

  void _onControllerScroll() {
    final c = widget.controller;
    if (c == null || !c.hasClients) return;
    _updateFromMetrics(c.position, velocityNorm: _state.value.$3);
  }

  void _updateFromMetrics(
    ScrollMetrics metrics, {
    required double velocityNorm,
  }) {
    final startExtent = metrics.extentBefore;
    final endExtent = metrics.extentAfter;
    final startT = widget.curve.transform(
      (startExtent / widget.scrollThreshold).clamp(0.0, 1.0),
    );
    final endT = widget.curve.transform(
      (endExtent / widget.scrollThreshold).clamp(0.0, 1.0),
    );
    final next = (startT, endT, velocityNorm);
    final prev = _state.value;
    if ((next.$1 - prev.$1).abs() > 0.005 ||
        (next.$2 - prev.$2).abs() > 0.005 ||
        (next.$3 - prev.$3).abs() > 0.08) {
      _state.value = next;
    }
  }

  bool _onScrollNotification(ScrollNotification notification) {
    final exp = widget.experimental;
    final bool trackVelocity =
        exp != null && (exp.motionAdaptiveLod || exp.kineticVelocityBlur);
    double nextVel = _state.value.$3;

    if (trackVelocity) {
      if (notification is ScrollEndNotification) {
        nextVel = 0.0;
        _lastScrollMicros = 0;
      } else if (notification is ScrollUpdateNotification) {
        final now = DateTime.now().microsecondsSinceEpoch;
        final delta = (notification.scrollDelta ?? 0.0).abs();
        if (_lastScrollMicros > 0 && now > _lastScrollMicros) {
          final dtSec = (now - _lastScrollMicros) / 1000000.0;
          final pxPerSec = dtSec > 0.0005 ? delta / dtSec : 0.0;
          nextVel = (pxPerSec / 1800.0).clamp(0.0, 1.0);
        }
        _lastScrollMicros = now;
      }
    }

    if (widget.controller == null || trackVelocity) {
      _updateFromMetrics(notification.metrics, velocityNorm: nextVel);
    }
    return false;
  }

  List<EdgeBlur> _scaledEdges(
    double startT,
    double endT,
    double velocityNorm,
    bool kinetic,
  ) {
    return <EdgeBlur>[
      for (final edge in widget.edges)
        _scaleEdge(edge, startT, endT, velocityNorm, kinetic),
    ];
  }

  EdgeBlur _scaleEdge(
    EdgeBlur edge,
    double startT,
    double endT,
    double velocityNorm,
    bool kinetic,
  ) {
    final factor = switch (edge.type) {
      EdgeType.topEdge || EdgeType.leftEdge => startT,
      EdgeType.bottomEdge || EdgeType.rightEdge => endT,
    };
    if (factor <= 0.001) {
      return edge.copyWith(
        sigma: 0.0,
        sigmaY: 0.0,
        tintColor: edge.tintColor?.withValues(alpha: 0.0),
        vibrancy: 0.0,
      );
    }
    double sx = edge.sigma * factor;
    double sy = edge.effectiveSigmaY * factor;
    if (kinetic && velocityNorm > 0.05) {
      final isVertical =
          edge.type == EdgeType.topEdge || edge.type == EdgeType.bottomEdge;
      if (isVertical) {
        sx *= (1.0 - 0.35 * velocityNorm);
        sy *= (1.0 + 0.35 * velocityNorm);
      } else {
        sx *= (1.0 + 0.35 * velocityNorm);
        sy *= (1.0 - 0.35 * velocityNorm);
      }
    }
    if (factor >= 0.999 && (!kinetic || velocityNorm <= 0.05)) return edge;
    return edge.copyWith(
      sigma: sx,
      sigmaY: sy,
      tintColor: edge.tintColor?.withValues(alpha: edge.tintColor!.a * factor),
      vibrancy: edge.vibrancy * factor,
    );
  }

  @override
  Widget build(BuildContext context) {
    final exp = widget.experimental;
    final bool lodEnabled = exp?.motionAdaptiveLod ?? false;
    final bool kineticEnabled = exp?.kineticVelocityBlur ?? false;

    return NotificationListener<ScrollNotification>(
      onNotification: _onScrollNotification,
      child: ValueListenableBuilder<(double, double, double)>(
        valueListenable: _state,
        child: widget.child,
        builder: (context, values, child) {
          final edges = _scaledEdges(
            values.$1,
            values.$2,
            values.$3,
            kineticEnabled,
          );
          final bool fastFling = lodEnabled && values.$3 > 0.35;
          final effectiveMode = fastFling ? BlurMode.fast : widget.mode;
          // During fast fling with motionAdaptiveLod, temporarily drop to fast
          // 1-stage blur unless the user explicitly requested Vogel FX.
          final effectiveExp =
              fastFling && (exp == null || !exp.usesVogelShader) ? null : exp;
          return SoftEdgeBlur(
            edges: edges,
            mode: effectiveMode,
            backdropKey: widget.backdropKey,
            experimental: effectiveExp,
            child: child!,
          );
        },
      ),
    );
  }
}
