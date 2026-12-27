/// Controls the optical quality and GPU pass count of the progressive blur.
enum BlurMode {
  /// True multi-stage optical progressive blur using a 2-level hardware-downsampled
  /// blur pyramid inside a shared `BackdropGroup`.
  ///
  /// Eliminates ghosting/halos while keeping GPU raster cost near-constant even
  /// at high sigma values. This is the default mode.
  progressive,

  /// Single-stage hardware-downsampled blur masked by a 1-tap shader.
  ///
  /// Fastest mode — ideal for grids containing many blurred cards simultaneously
  /// or subtle low-sigma frosted edges.
  fast,

  /// High-precision 3-stage optical progressive pyramid for very large
  /// (`180px+`) hero blur transitions.
  ultra,
}
