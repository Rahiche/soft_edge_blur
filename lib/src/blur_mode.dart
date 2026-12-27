/// Controls the optical quality and GPU pass count of the progressive blur.
enum BlurMode {
  /// True Apple-grade continuous progressive blur using a 4-octave geometric
  /// hardware-downsampled blur pyramid inside a shared `BackdropGroup`.
  ///
  /// Because each octave transitions cleanly across its own band, sharp pixels
  /// only ever blend with the lowest-sigma octave — eliminating ghosting halos
  /// while staying faster than full-screen snapshotting. This is the default.
  progressive,

  /// Single-stage hardware-downsampled blur masked by a 1-tap shader.
  ///
  /// Fastest mode — ideal for grids containing many blurred cards (`cache: true`)
  /// or subtle low-sigma frosted edges.
  fast,

  /// High-precision 5-octave geometric optical pyramid for very tall
  /// (`180px+`) hero blur transitions.
  ultra,
}
