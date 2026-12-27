/// Controls the GPU rendering pipeline, optical quality, and pass count of the
/// progressive blur.
///
/// Choose the path that best fits your screen's performance budget and visual
/// target:
///
/// - [BlurMode.hybrid]: Fastest true progressive blur — replaces the expensive
///   full-resolution Octave 0 C++ blur with a single-pass Nyquist-safe 9-tap
///   isotropic Dual-Kawase micro-blur shader fused with masking, tint,
///   vibrancy, and dithering, backed by just 2 heavily-downsampled native
///   macro octaves. Zero comb echoes and zero grain on crisp UI & typography.
/// - [BlurMode.progressive]: Apple-grade 4-octave geometric hardware-downsampled
///   blur pyramid inside a shared `BackdropGroup` with automatic sub-pixel
///   octave pruning at low/medium sigmas. Default.
/// - [BlurMode.balanced]: 3-octave tuned native optical pyramid (~25%–45%
///   faster pure GPU blur than [BlurMode.progressive]).
/// - [BlurMode.fast]: Single-stage hardware-downsampled blur + 1-tap shader.
///   Best for large scrolling card grids (`cache: true`) or low-end devices.
/// - [BlurMode.ultra]: 5-octave geometric optical pyramid for tall (`180px+`)
///   flagship hero blur transitions.
enum BlurMode {
  /// Apple-grade 4-octave geometric hardware-downsampled blur pyramid inside
  /// a shared `BackdropGroup` (automatically prunes invisible sub-pixel octaves
  /// at low/medium sigmas).
  ///
  /// Eliminates ghosting halos with zero shader noise even at very high sigma
  /// values. This is the default mode.
  progressive,

  /// Hybrid Dual-Kawase micro-shader + 2 heavily-downsampled native macro
  /// octaves — the fastest Nyquist-safe true progressive blur path.
  ///
  /// Eliminates the full-resolution Octave 0 C++ Gaussian blur pass by fusing a
  /// 9-tap isotropic Dual-Kawase micro-blur with masking, tint, vibrancy, and
  /// dithering in one GPU pass, then stacking only 2 downsampled macro octaves.
  /// Ideal for 120Hz scrolling feeds, live camera/video overlays, and mid/low-
  /// end mobile GPUs.
  hybrid,

  /// Tuned 3-octave native optical pyramid — faster than [BlurMode.progressive]
  /// with smooth pure-Gaussian progressive bokeh.
  balanced,

  /// Single-stage hardware-downsampled blur masked by a 1-tap shader.
  ///
  /// Ideal for grids containing many blurred cards (`cache: true`) or subtle
  /// frosted edges.
  fast,

  /// High-precision 5-octave geometric optical pyramid for very tall
  /// (`180px+`) hero blur transitions.
  ultra,
}
