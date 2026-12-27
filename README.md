![banner](https://github.com/user-attachments/assets/b69f6970-4ce7-4d93-a8e7-fa7b4a06416e)

# soft_edge_blur

[![pub package](https://img.shields.io/pub/v/soft_edge_blur.svg)](https://pub.dev/packages/soft_edge_blur)
[![pub points](https://img.shields.io/pub/points/soft_edge_blur)](https://pub.dev/packages/soft_edge_blur/score)
[![Live Showcase](https://img.shields.io/badge/Live%20Showcase-GitHub%20Pages-09090B?logo=github)](https://rahiche.github.io/soft_edge_blur/)
[![Flutter Tests](https://github.com/Rahiche/soft_edge_blur/actions/workflows/flutter_tests.yml/badge.svg)](https://github.com/Rahiche/soft_edge_blur/actions/workflows/flutter_tests.yml)

**Apple-grade progressive edge blur and backdrop blur for Flutter** — powered by Impeller GPU shaders (`ImageFilter.shader`), shared `BackdropGroup` compositing, and an edge-cropped fallback for Skia & Web/WASM.

> **[Explore the Live Interactive Showcase →](https://rahiche.github.io/soft_edge_blur/)**  
> 7 real-life app demos (Music, Turn-by-Turn Maps, Editorial Stays, Messaging, Photos split comparison, Pro Camera HUD, and Live Studio Playground) with instant **Blur On / Off** toggles.

---

## Why `soft_edge_blur` 1.0?

- **True Optical Progressive Blur (`BlurMode.progressive`)**: 4-octave geometric hardware-downsampled blur pyramid + 1-tap GLSL mask shader with quintic smootherstep rolloff, `TileMode.mirror`, vibrancy boost, and 1/255 IGN anti-banding — eliminating the sharp/blurred text ghosting halo of single-sigma blurs.
- **5 Nyquist-Safe GPU Paths**: Choose between `progressive` (4-octave Apple bokeh with automatic low-sigma octave pruning), `hybrid` (9-tap Dual-Kawase micro-blur + 2 macro octaves, ~40–50% faster pure blur), `balanced` (3-octave), `fast` (1-stage), and `ultra` (5-octave).
- **`SoftEdgeBackdrop`**: Drop directly into `AppBar.flexibleSpace`, `SliverAppBar`, `BottomNavigationBar`, or a `Stack` over live `CameraPreview`, `VideoPlayer`, or `GoogleMap` without wrapping the subtree.
- **`ScrollEdgeBlur` & `AnimatedSoftEdgeBlur`**: Scroll-reactive fading headers/footers (zero GPU cost at rest) and implicit animations via `EdgeBlur.lerp` / `ControlPoint.lerp`.
- **Up to 11x Faster on Real Devices**: Eliminates `AnimatedSampler` full-screen `toImageSync` stalls, unifies multi-edge frames into 1 `ClipPath` pass, and supports retained edge-strip baking (`cache: true`) + `resolutionScale`.
- **Zero Material Dependency**: Built strictly on `package:flutter/widgets.dart` — Flutter 3.35–3.50+ ready, Web/WASM ready, **160/160 pub points**.

---

## Benchmarks (`v0.1.3` → `v1.0.0`)

Measured apples-to-apples against `v0.1.3` in AOT `--profile` mode:

| Device / Scenario | `v0.1.3` Legacy | `v1.0.0` | Improvement |
| :--- | :--- | :--- | :--- |
| **iPhone 16 Pro (3x Metal) — 12 Scrolling Cards (`cache: true`)** | Raster `9.10ms` (p95 `13.22ms`) | **`0.78ms`** (p95 **`1.12ms`**) | **11.7x faster GPU raster** |
| **iPhone 16 Pro — 2-Edge Scrolling List** | Stall `0.42ms` | Stall **`0.04ms`** | **10.5x less UI stall** |
| **Pixel 10a (Impeller GLES) — 60fps Parent Rebuilds** | Total `42.82ms`, Stall `12.44ms` | Total **`19.13ms`**, Stall **`0.95ms`** | **13.1x less stall**, **2.24x faster** |
| **Pixel 10a — 4 Simultaneous Edges (Unified Pass)** | Stall `7.75ms`, p95 `54.98ms` | Stall **`0.61ms`**, p95 **`22.75ms`** | **12.7x less stall**, **2.4x faster p95** |
| **macOS (Impeller Metal) — 60fps Parent Rebuilds** | p95 `23.82ms`, Jank `34/120` | p95 **`4.12ms`**, Jank **`1/118`** | **5.8x faster p95**, **34x fewer jank frames** |

---

## Quick Start

```bash
flutter pub add soft_edge_blur
```

Optionally preload the shaders once at startup for instant first-frame rendering:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SoftEdgeBlur.precacheShader();
  runApp(const MyApp());
}
```

### 1. Progressive Edge Blur on Feeds & Lists (`SoftEdgeBlur`)

```dart
import 'package:soft_edge_blur/soft_edge_blur.dart';

SoftEdgeBlur.vertical(
  topSize: 120,
  bottomSize: 110,
  sigma: 28,
  includeSafeArea: true,
  vibrancy: 0.2,
  child: ListView.builder(...),
)
```

Or configure edges individually with `sizeFraction`, `curve`, `tintColor`, or `tintGradient`:

```dart
SoftEdgeBlur(
  mode: BlurMode.progressive, // .progressive, .hybrid, .balanced, .fast, .ultra
  edges: const [
    EdgeBlur.top(
      size: 120,
      sigma: 30,
      curve: Curves.easeOut,
      tintColor: Color(0x26000000),
      vibrancy: 0.25,
    ),
    EdgeBlur.bottom(
      sizeFraction: 0.22,
      sigma: 24,
      controlPoints: [
        ControlPoint.visible(0.32),
        ControlPoint.transparent(1.0),
      ],
    ),
  ],
  child: YourWidget(),
)
```

### 2. Borderless Frosted `AppBar`, Dock, or Camera HUD (`SoftEdgeBackdrop`)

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
      tintColor: Colors.black.withValues(alpha: 0.22),
    ),
  ),
  body: ListView.builder(...),
)
```

### 3. Scroll-Reactive Fading Edges (`ScrollEdgeBlur`)

```dart
ScrollEdgeBlur(
  scrollThreshold: 32,
  edges: const [
    EdgeBlur.top(size: 110, sigma: 24, includeSafeArea: true),
  ],
  child: ListView.builder(...),
)
```

### 4. Implicit Animations (`AnimatedSoftEdgeBlur`)

```dart
AnimatedSoftEdgeBlur(
  duration: const Duration(milliseconds: 400),
  curve: Curves.easeOutCubic,
  edges: [
    EdgeBlur.bottom(
      sizeFraction: 0.5,
      sigma: isExpanded ? 30 : 12,
      tintColor: activeTint,
    ),
  ],
  child: YourHeroCard(),
)
```

### 5. Zero-Jank Photo Card Grids (`cache: true` + `resolutionScale`)

```dart
ClipRRect(
  borderRadius: BorderRadius.circular(16),
  child: SoftEdgeBlur.bottom(
    sizeFraction: 0.45,
    sigma: 24,
    cache: true,
    resolutionScale: 0.5, // ~4x lower edge-strip VRAM on 3x Retina
    mode: BlurMode.fast,
    child: YourPhotoCard(),
  ),
)
```

---

## Choosing a `BlurMode`

| Mode | GPU Architecture | Pure Blur Overhead* | Best For |
| :--- | :--- | :--- | :--- |
| `BlurMode.hybrid` | **9-tap Dual-Kawase micro-shader** (0 full-res C++ blurs) + 2 downsampled macro octaves | **~1.6x–2x faster** (`+0.42ms`) | 120Hz `ListView`s, live `CameraPreview`/`VideoPlayer`, mid/low-end mobile GPUs |
| `BlurMode.balanced` | 3-octave native hardware-downsampled optical pyramid (`0.11x`, `0.34x`, `1.0x`) | **~1.4x–1.9x faster** (`+0.48ms`) | Everyday headers & cards with pure Gaussian bokeh |
| `BlurMode.progressive` *(default)* | 4-octave Apple-grade optical pyramid with automatic low-sigma octave pruning | Baseline (`+0.69ms`) | Flagship iOS/Apple-grade variable blur |
| `BlurMode.fast` | 1-stage single-sigma hardware blur + 1-tap shader mask | Lowest (`0.00ms` with `cache: true`) | Scrolling photo card grids (`cache: true`), subtle fades |
| `BlurMode.ultra` | 5-octave optical pyramid (`0.06x`..`1.0x`) | Highest fidelity | Tall (`180px+`) hero headers & showcase surfaces |

*\*Measured on macOS Impeller Metal (`--profile`, `sigma: 30`, `size: 180`), isolating pure GPU blur cost above an unblurred `0.52ms` baseline.*

---

## Experimental GPU Performance Flag (Opt-In)

Pass `experimental: const SoftEdgeExperimentalOptions(...)` to opt into experimental GPU performance paths (off by default, zero impact on the stable pipeline):

```dart
// 1. Nyquist Pre-Filtered 1-Pass Golden-Angle Vogel (~4.1x faster pure GPU blur!)
SoftEdgeBlur.vertical(
  sigma: 28,
  experimental: const SoftEdgeExperimentalOptions(singlePassVogel: true),
  child: YourFeed(),
)

// 2. Motion-Adaptive LOD during fast scrolling (~3.2x faster fling GPU blur)
ScrollEdgeBlur(
  experimental: const SoftEdgeExperimentalOptions(
    singlePassVogel: false,
    motionAdaptiveLod: true,
  ),
  edges: const [EdgeBlur.top(size: 120, sigma: 28)],
  child: ListView.builder(...),
)
```

---

## Migrating from `0.1.x` to `1.0.0`

- `ControlPoint` is now `@immutable` and `const`-constructible (`position` and `type` are `final`). Replace in-place mutations (`cp.position = 0.5`) with `cp.copyWith(position: 0.5)`.
- `EdgeBlur.controlPoints` is now optional (defaults to `0.0 visible → 1.0 transparent`).
- Minimum SDK is now Dart `>=3.8.0 <4.0.0` and Flutter `>=3.35.0`.

---

## Live Demos

Try all 7 real-world examples live in your browser:  
**[https://rahiche.github.io/soft_edge_blur/](https://rahiche.github.io/soft_edge_blur/)**
