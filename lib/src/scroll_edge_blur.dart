import 'package:flutter/widgets.dart';

import 'blur_mode.dart';
import 'edge_blur.dart';
import 'edge_type.dart';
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

  @override
  State<ScrollEdgeBlur> createState() => _ScrollEdgeBlurState();
}

class _ScrollEdgeBlurState extends State<ScrollEdgeBlur> {
  final ValueNotifier<(double, double)> _progress = ValueNotifier((0.0, 1.0));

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
    _progress.dispose();
    super.dispose();
  }

  void _onControllerScroll() {
    final c = widget.controller;
    if (c == null || !c.hasClients) return;
    _updateFromMetrics(c.position);
  }

  void _updateFromMetrics(ScrollMetrics metrics) {
    final startExtent = metrics.extentBefore;
    final endExtent = metrics.extentAfter;
    final startT = widget.curve.transform(
      (startExtent / widget.scrollThreshold).clamp(0.0, 1.0),
    );
    final endT = widget.curve.transform(
      (endExtent / widget.scrollThreshold).clamp(0.0, 1.0),
    );
    final next = (startT, endT);
    if ((next.$1 - _progress.value.$1).abs() > 0.005 ||
        (next.$2 - _progress.value.$2).abs() > 0.005) {
      _progress.value = next;
    }
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (widget.controller == null) {
      _updateFromMetrics(notification.metrics);
    }
    return false;
  }

  List<EdgeBlur> _scaledEdges(double startT, double endT) {
    return <EdgeBlur>[
      for (final edge in widget.edges) _scaleEdge(edge, startT, endT),
    ];
  }

  EdgeBlur _scaleEdge(EdgeBlur edge, double startT, double endT) {
    final factor = switch (edge.type) {
      EdgeType.topEdge || EdgeType.leftEdge => startT,
      EdgeType.bottomEdge || EdgeType.rightEdge => endT,
    };
    if (factor >= 0.999) return edge;
    if (factor <= 0.001) {
      return edge.copyWith(
        sigma: 0.0,
        sigmaY: 0.0,
        tintColor: edge.tintColor?.withValues(alpha: 0.0),
        vibrancy: 0.0,
      );
    }
    return edge.copyWith(
      sigma: edge.sigma * factor,
      sigmaY: edge.effectiveSigmaY * factor,
      tintColor: edge.tintColor?.withValues(alpha: edge.tintColor!.a * factor),
      vibrancy: edge.vibrancy * factor,
    );
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _onScrollNotification,
      child: ValueListenableBuilder<(double, double)>(
        valueListenable: _progress,
        child: widget.child,
        builder: (context, values, child) {
          final edges = _scaledEdges(values.$1, values.$2);
          return SoftEdgeBlur(
            edges: edges,
            mode: widget.mode,
            backdropKey: widget.backdropKey,
            child: child!,
          );
        },
      ),
    );
  }
}
