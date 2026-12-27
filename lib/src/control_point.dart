import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart' show immutable;

import 'control_point_type.dart';

/// An immutable control point used to define the gradient mask for an edge blur.
@immutable
class ControlPoint {
  /// Creates a [ControlPoint] at [position] (between `0.0` and `1.0`).
  ///
  /// Either [type] or [opacity] determines the blur visibility at this point.
  /// When [opacity] is omitted, [ControlPointType.visible] maps to `1.0` and
  /// [ControlPointType.transparent] maps to `0.0`.
  const ControlPoint({
    required this.position,
    this.type = ControlPointType.visible,
    double? opacity,
  }) : assert(
         position >= 0.0 && position <= 1.0,
         'position must be between 0.0 and 1.0',
       ),
       assert(
         opacity == null || (opacity >= 0.0 && opacity <= 1.0),
         'opacity must be between 0.0 and 1.0',
       ),
       _opacity = opacity;

  /// Creates a fully visible (`opacity = 1.0`) control point at [position].
  const ControlPoint.visible(this.position)
    : assert(
        position >= 0.0 && position <= 1.0,
        'position must be between 0.0 and 1.0',
      ),
      type = ControlPointType.visible,
      _opacity = 1.0;

  /// Creates a fully transparent (`opacity = 0.0`) control point at [position].
  const ControlPoint.transparent(this.position)
    : assert(
        position >= 0.0 && position <= 1.0,
        'position must be between 0.0 and 1.0',
      ),
      type = ControlPointType.transparent,
      _opacity = 0.0;

  /// Position along the edge from `0.0` (outer edge) to `1.0` (inner edge).
  final double position;

  /// Semantic type of the control point ([ControlPointType.visible] or
  /// [ControlPointType.transparent]).
  final ControlPointType type;

  final double? _opacity;

  /// Effective blur opacity at this control point (`0.0` to `1.0`).
  double get opacity =>
      _opacity ?? (type == ControlPointType.visible ? 1.0 : 0.0);

  /// Returns a copy of this [ControlPoint] with the given fields replaced.
  ControlPoint copyWith({
    double? position,
    ControlPointType? type,
    double? opacity,
  }) {
    return ControlPoint(
      position: position ?? this.position,
      type: type ?? this.type,
      opacity: opacity ?? _opacity,
    );
  }

  /// Linearly interpolates between two [ControlPoint] values.
  static ControlPoint lerp(ControlPoint a, ControlPoint b, double t) {
    final interpolatedOpacity = lerpDouble(a.opacity, b.opacity, t)!;
    return ControlPoint(
      position: lerpDouble(a.position, b.position, t)!.clamp(0.0, 1.0),
      type: interpolatedOpacity >= 0.5
          ? ControlPointType.visible
          : ControlPointType.transparent,
      opacity: interpolatedOpacity.clamp(0.0, 1.0),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ControlPoint &&
        other.position == position &&
        other.opacity == opacity;
  }

  @override
  int get hashCode => Object.hash(position, opacity);

  @override
  String toString() => 'ControlPoint(position: $position, opacity: $opacity)';
}
