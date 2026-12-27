![banner](https://github.com/user-attachments/assets/b69f6970-4ce7-4d93-a8e7-fa7b4a06416e)

# SoftEdgeBlur

[![pub package](https://img.shields.io/pub/v/soft_edge_blur.svg)](https://pub.dev/packages/soft_edge_blur)

High-performance, customizable **progressive edge blur** and **backdrop blur** widgets for Flutter — powered by Impeller GPU shaders (`ImageFilter.shader`), `BackdropGroup`, and an edge-cropped fallback for Skia & Web/WASM.

<img width="547" alt="Map blurred" src="https://i.imgur.com/7DcixDz.png">

## What's New in 1.0.0

- **True Progressive Blur (`BlurMode.progressive`)**: 4-octave Apple-grade optical blur pyramid + 1-tap GLSL mask shader for velvety iOS/Figma-style edge transitions with zero ghosting, zero banding, and zero corner seams.
- **Hybrid Dual-Kawase GPU Engine (`BlurMode.hybrid`)**: Eliminates the expensive full-resolution Octave 0 C++ Gaussian blur pass by fusing a Nyquist-safe 9-tap isotropic Dual-Kawase micro-blur shader with quintic masking, tint, vibrancy, and dithering in one GPU draw call, backed by just 2 heavily-downsampled macro octaves (**~40%–50% faster pure GPU blur** with zero comb echoes and zero grain).
- **Tuned 3-Octave Path (`BlurMode.balanced`), Adaptive Octave Pruning, & `resolutionScale`**: Automatically skips invisible sub-pixel octaves at low/medium sigmas, and lets you tune offscreen texture resolution (`0.25..1.0`) for 4x lower VRAM on 3x Retina displays and `cache: true` card grids.
- **`SoftEdgeBackdrop`**: Works like `BackdropFilter` — drop directly into `AppBar.flexibleSpace`, `SliverAppBar`, `BottomNavigationBar`, or a `Stack` over `CameraPreview`, `VideoPlayer`, or `GoogleMap`.
- **`ScrollEdgeBlur` & `AnimatedSoftEdgeBlur`**: Scroll-reactive fading headers/footers and implicit blur animations out of the box.
- **No Material dependency**: Built strictly on `package:flutter/widgets.dart` (Flutter 3.47–3.50+ ready, WASM-ready, 160/160 pub points).
- **100% `const` & immutable models**: `ControlPoint` and `EdgeBlur` support `const`, `==`, `copyWith`, and `lerp`.
- **Static card caching (`cache: true`)**: Pre-bakes only the edge strip for zero-jank scrolling card grids.

## Quick Start

```yaml
dependencies:
  soft_edge_blur: ^1.0.0
```

Optionally preload the shader once at startup for zero first-frame warmup:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SoftEdgeBlur.precacheShader();
  runApp(const MyApp());
}
```

### 1. Blur Edges of a Child (`SoftEdgeBlur`)

```dart
import 'package:soft_edge_blur/soft_edge_blur.dart';

SoftEdgeBlur.vertical(
  topSize: 120,
  bottomSize: 100,
  sigma: 28,
  includeSafeArea: true,
  vibrancy: 0.2,
  child: ListView.builder(...),
)
```

Or configure each edge individually:

```dart
SoftEdgeBlur(
  mode: BlurMode.progressive, // .progressive (default), .hybrid, .balanced, .fast, .ultra
  edges: const [
    EdgeBlur.top(
      size: 120,
      sigma: 30,
      curve: Curves.easeOut,
      tintColor: Color(0x26000000),
      vibrancy: 0.25,
    ),
    EdgeBlur.bottom(
      sizeFraction: 0.2,
      sigma: 24,
      controlPoints: [
        ControlPoint.visible(0.35),
        ControlPoint.transparent(1.0),
      ],
    ),
  ],
  child: YourWidget(),
)
```

### 2. Frosted Progressive `AppBar` or Overlay (`SoftEdgeBackdrop`)

```dart
Scaffold(
  extendBodyBehindAppBar: true,
  appBar: AppBar(
    backgroundColor: Colors.transparent,
    elevation: 0,
    title: const Text('Progressive Header'),
    flexibleSpace: SoftEdgeBackdrop.top(
      sigma: 26,
      vibrancy: 0.25,
      tintColor: Colors.black.withValues(alpha: 0.2),
    ),
  ),
  body: ListView.builder(...),
)
```

### 3. Scroll-Reactive Edge Blur (`ScrollEdgeBlur`)

```dart
ScrollEdgeBlur(
  scrollThreshold: 32,
  edges: const [
    EdgeBlur.top(size: 110, sigma: 24, includeSafeArea: true),
  ],
  child: ListView.builder(...),
)
```

### 4. Photo Cards in a Scrolling `GridView` (`cache: true`)

```dart
ClipRRect(
  borderRadius: BorderRadius.circular(16),
  child: SoftEdgeBlur.bottom(
    sizeFraction: 0.45,
    sigma: 22,
    cache: true,
    mode: BlurMode.fast,
    child: YourPhotoCard(),
  ),
)
```

## Choosing a `BlurMode` & GPU Path

`soft_edge_blur` gives you 5 distinct, Nyquist-safe GPU rendering paths so you can pick the exact balance of Apple optical fidelity and GPU budget for every surface:

| Mode | GPU Architecture | Pure Blur Overhead* | Best For |
| :--- | :--- | :--- | :--- |
| `BlurMode.hybrid` | **9-tap Dual-Kawase micro-shader** (0 full-res C++ blurs) + 2 downsampled native macro octaves | **~1.6x–2x faster** (`+0.42ms`) | 120Hz `ListView`s, live `CameraPreview`/`VideoPlayer`, mid/low-end mobile GPUs wanting zero-grain progressive blur |
| `BlurMode.balanced` | 3-octave native hardware-downsampled optical pyramid (`0.11x`, `0.34x`, `1.0x`) | **~1.4x–1.9x faster** (`+0.48ms`) | Everyday headers & cards with pure Gaussian bokeh and fewer passes than 4-octave |
| `BlurMode.progressive` *(default)* | 4-octave Apple-grade optical pyramid (`0.08x`..`1.0x`) with automatic low-sigma octave pruning | Baseline (`+0.69ms`) | Flagship iOS/Apple-grade variable blur with pristine optical bokeh |
| `BlurMode.fast` | 1-stage single-sigma hardware blur + 1-tap shader mask | Lowest (`0.00ms` with `cache: true`) | Scrolling photo card grids (`cache: true`), subtle fades, Web/Skia |
| `BlurMode.ultra` | 5-octave optical pyramid (`0.06x`..`1.0x`) | Highest fidelity | Tall (`180px+`) hero headers & showcase surfaces |

*\*Measured on macOS Impeller Metal (`--profile`, `sigma: 30`, `size: 180`), isolating pure GPU blur cost above an unblurred `0.52ms` baseline.*

### Tuning Offscreen Resolution (`resolutionScale`)

For additional GPU memory and capture bandwidth savings on 3x Retina displays when using `cache: true` or the Skia/Web fallback, set `resolutionScale` (`0.25..1.0`) on `EdgeBlur` (or any convenience constructor):

```dart
SoftEdgeBlur.bottom(
  sizeFraction: 0.45,
  sigma: 24,
  cache: true,
  resolutionScale: 0.5, // ~4x lower edge-strip VRAM and capture time on 3x Retina
  child: YourPhotoCard(),
)
```

## Experimental GPU & Optical Features (Opt-In Flag)

Pass `experimental: SoftEdgeExperimentalOptions(...)` to opt into cutting-edge Impeller GPU & optical features (off by default, zero impact on the stable pipeline):

```dart
// 1. Nyquist Pre-Filtered 1-Pass Golden-Angle Vogel (~4.1x faster pure GPU blur!)
SoftEdgeBlur.vertical(
  sigma: 28,
  experimental: const SoftEdgeExperimentalOptions.fastVogel(),
  child: YourFeed(),
)

// 2. iOS 26 Liquid Glass refraction + chromatic dispersion + per-pixel auto-contrast
SoftEdgeBlur.top(
  sigma: 28,
  experimental: const SoftEdgeExperimentalOptions.liquidGlass(),
  child: YourHeroPhoto(),
)

// 3. Motion-Adaptive LOD + velocity-reactive anisotropic kinetic blur
ScrollEdgeBlur(
  experimental: const SoftEdgeExperimentalOptions(
    singlePassVogel: false,
    motionAdaptiveLod: true,
    kineticVelocityBlur: true,
  ),
  edges: const [EdgeBlur.top(size: 120, sigma: 28)],
  child: ListView.builder(...),
)
```

For screens with multiple scattered frosted overlays (AppBar + floating Mini-Player + bottom TabBar), `SoftEdgeUnionBackdrop` merges all regions into **one single shared GPU blur pass** (**~11.4x faster pure GPU blur** than 3 separate backdrop widgets).

## Migrating from `0.1.x` to `1.0.0`

- `ControlPoint` is now `@immutable` and `const`-constructible (`position` and `type` are `final`). Replace in-place mutations (`cp.position = 0.5`) with `cp.copyWith(position: 0.5)`.
- `EdgeBlur.controlPoints` is now optional (defaults to `0.0 visible -> 1.0 transparent`).
- Minimum SDK is now Dart `>=3.8.0 <4.0.0` and Flutter `>=3.35.0`.

## Demos

### Map - with control points
| ![](https://i.imgur.com/ZHTocas.png) | ![](https://i.imgur.com/ejYRoGu.png) |
|--------------------------------------|--------------------------------------|
| ![](https://i.imgur.com/2B4RJo2.png) | ![](https://i.imgur.com/lrVGtHU.png) |

### Airbnb Card with tint color
<img width="522" alt="Airbnb Card" src="https://github.com/user-attachments/assets/91155a1d-7552-4e22-922c-402192d46149">

### Music playlist with tint color
<img width="522" alt="Music playlist" src="https://i.imgur.com/QjmfnIL.jpeg">

### Wallpapers grid with TileMode
<img width="522" alt="Wallpapers" src="https://i.imgur.com/M0zS3hG.png">

### Try it live
https://rahiche.github.io/soft_edge_blur/
