import 'package:flutter/widgets.dart';

import 'blur_mode.dart';
import 'edge_blur.dart';
import 'edge_type.dart';
import 'soft_edge_backdrop.dart';
import 'soft_edge_blur.dart';

/// A [Tween] that smoothly interpolates between two lists of [EdgeBlur]
/// configurations matched by [EdgeType].
class EdgeBlurListTween extends Tween<List<EdgeBlur>> {
  /// Creates an [EdgeBlurListTween].
  EdgeBlurListTween({super.begin, super.end});

  @override
  List<EdgeBlur> lerp(double t) {
    final a = begin ?? const <EdgeBlur>[];
    final b = end ?? const <EdgeBlur>[];
    if (t <= 0.0) return a;
    if (t >= 1.0) return b;

    final mapA = <EdgeType, EdgeBlur>{for (final e in a) e.type: e};
    final mapB = <EdgeType, EdgeBlur>{for (final e in b) e.type: e};
    final allTypes = <EdgeType>{...mapA.keys, ...mapB.keys};

    return <EdgeBlur>[
      for (final type in allTypes) _lerpEdge(mapA[type], mapB[type], type, t),
    ];
  }

  static EdgeBlur _lerpEdge(EdgeBlur? a, EdgeBlur? b, EdgeType type, double t) {
    if (a != null && b != null) return EdgeBlur.lerp(a, b, t);
    if (a != null) {
      return EdgeBlur.lerp(
        a,
        a.copyWith(size: 0.0, sigma: 0.0, vibrancy: 0.0),
        t,
      );
    }
    return EdgeBlur.lerp(
      b!.copyWith(size: 0.0, sigma: 0.0, vibrancy: 0.0),
      b,
      t,
    );
  }
}

/// Implicitly animated version of [SoftEdgeBlur] that smoothly transitions
/// `sigma`, `size`, `tintColor`, `controlPoints`, and `vibrancy` whenever
/// [edges] changes.
class AnimatedSoftEdgeBlur extends ImplicitlyAnimatedWidget {
  /// Creates an [AnimatedSoftEdgeBlur].
  const AnimatedSoftEdgeBlur({
    super.key,
    required this.child,
    required this.edges,
    required super.duration,
    super.curve,
    super.onEnd,
    this.enabled = true,
    this.mode = BlurMode.progressive,
    this.backdropKey,
    this.isolate = false,
  });

  /// The child widget to blur.
  final Widget child;

  /// Target edge blur configurations.
  final List<EdgeBlur> edges;

  /// Whether the blur effect is enabled.
  final bool enabled;

  /// Blur quality mode.
  final BlurMode mode;

  /// Optional [BackdropKey] for [BackdropGroup].
  final BackdropKey? backdropKey;

  /// Whether to isolate the child from content behind it.
  final bool isolate;

  @override
  AnimatedWidgetBaseState<AnimatedSoftEdgeBlur> createState() =>
      _AnimatedSoftEdgeBlurState();
}

class _AnimatedSoftEdgeBlurState
    extends AnimatedWidgetBaseState<AnimatedSoftEdgeBlur> {
  EdgeBlurListTween? _edgesTween;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _edgesTween =
        visitor(
              _edgesTween,
              widget.edges,
              (dynamic value) =>
                  EdgeBlurListTween(begin: value as List<EdgeBlur>),
            )
            as EdgeBlurListTween?;
  }

  @override
  Widget build(BuildContext context) {
    final animatedEdges = _edgesTween?.evaluate(animation) ?? widget.edges;
    return SoftEdgeBlur(
      edges: animatedEdges,
      enabled: widget.enabled,
      mode: widget.mode,
      backdropKey: widget.backdropKey,
      isolate: widget.isolate,
      child: widget.child,
    );
  }
}

/// Implicitly animated version of [SoftEdgeBackdrop].
class AnimatedSoftEdgeBackdrop extends ImplicitlyAnimatedWidget {
  /// Creates an [AnimatedSoftEdgeBackdrop].
  const AnimatedSoftEdgeBackdrop({
    super.key,
    required this.edges,
    required super.duration,
    super.curve,
    super.onEnd,
    this.child,
    this.enabled = true,
    this.mode = BlurMode.progressive,
    this.backdropKey,
  });

  /// Target edge blur configurations.
  final List<EdgeBlur> edges;

  /// Optional sharp child rendered above the blurred backdrop.
  final Widget? child;

  /// Whether the backdrop blur is enabled.
  final bool enabled;

  /// Blur quality mode.
  final BlurMode mode;

  /// Optional [BackdropKey] for [BackdropGroup].
  final BackdropKey? backdropKey;

  @override
  AnimatedWidgetBaseState<AnimatedSoftEdgeBackdrop> createState() =>
      _AnimatedSoftEdgeBackdropState();
}

class _AnimatedSoftEdgeBackdropState
    extends AnimatedWidgetBaseState<AnimatedSoftEdgeBackdrop> {
  EdgeBlurListTween? _edgesTween;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _edgesTween =
        visitor(
              _edgesTween,
              widget.edges,
              (dynamic value) =>
                  EdgeBlurListTween(begin: value as List<EdgeBlur>),
            )
            as EdgeBlurListTween?;
  }

  @override
  Widget build(BuildContext context) {
    final animatedEdges = _edgesTween?.evaluate(animation) ?? widget.edges;
    return SoftEdgeBackdrop(
      edges: animatedEdges,
      enabled: widget.enabled,
      mode: widget.mode,
      backdropKey: widget.backdropKey,
      child: widget.child,
    );
  }
}
