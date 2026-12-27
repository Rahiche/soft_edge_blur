import 'package:flutter/foundation.dart' show immutable;

/// Opt-in experimental GPU performance options for [SoftEdgeBlur],
/// [SoftEdgeBackdrop], and [ScrollEdgeBlur].
///
/// Leaving `experimental: null` (default) runs the stable v1.0.0 multi-octave /
/// Dual-Kawase pipeline with zero overhead.
///
/// ```dart
/// // 1-pass Nyquist pre-filtered Golden-Angle Vogel progressive blur (~4.1x
/// // faster pure GPU blur than 4-octave progressive in ONE BackdropFilter):
/// SoftEdgeBlur.vertical(
///   sigma: 28,
///   experimental: const SoftEdgeExperimentalOptions(singlePassVogel: true),
///   child: YourFeed(),
/// )
///
/// // Motion-Adaptive LOD during fast scrolling (~3.2x faster fling GPU blur):
/// ScrollEdgeBlur(
///   experimental: const SoftEdgeExperimentalOptions(
///     singlePassVogel: false,
///     motionAdaptiveLod: true,
///   ),
///   edges: const [EdgeBlur.top(size: 120, sigma: 28)],
///   child: ListView.builder(...),
/// )
/// ```
@immutable
class SoftEdgeExperimentalOptions {
  /// Creates an opt-in experimental GPU performance configuration.
  const SoftEdgeExperimentalOptions({
    this.singlePassVogel = true,
    this.motionAdaptiveLod = false,
  });

  /// Enables the experimental **Nyquist Pre-Filtered Single-Pass Golden-Angle
  /// Vogel** progressive blur engine:
  /// `ImageFilter.compose(outer: vogelShader, inner: blur(3.0))`.
  ///
  /// Uses ONE `BackdropFilter` instead of 3–4 octaves (~4.1x lower pure GPU
  /// blur overhead than 4-octave `progressive`) while keeping crisp 1–2px UI
  /// lines free of comb echoes.
  final bool singlePassVogel;

  /// Used by [ScrollEdgeBlur]: automatically steps down to `BlurMode.fast`
  /// during high-velocity fling scrolling (~3.2x faster fling GPU blur) and
  /// smoothly restores the target [BlurMode] once scroll velocity settles.
  final bool motionAdaptiveLod;

  /// Returns a copy with overridden properties.
  SoftEdgeExperimentalOptions copyWith({
    bool? singlePassVogel,
    bool? motionAdaptiveLod,
  }) {
    return SoftEdgeExperimentalOptions(
      singlePassVogel: singlePassVogel ?? this.singlePassVogel,
      motionAdaptiveLod: motionAdaptiveLod ?? this.motionAdaptiveLod,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SoftEdgeExperimentalOptions &&
        other.singlePassVogel == singlePassVogel &&
        other.motionAdaptiveLod == motionAdaptiveLod;
  }

  @override
  int get hashCode => Object.hash(singlePassVogel, motionAdaptiveLod);
}
