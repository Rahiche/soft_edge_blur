![banner](https://github.com/user-attachments/assets/b69f6970-4ce7-4d93-a8e7-fa7b4a06416e)

# SoftEdgeBlur

[![pub package](https://img.shields.io/pub/v/soft_edge_blur.svg)](https://pub.dev/packages/soft_edge_blur)

High-performance, customizable **progressive edge blur** and **backdrop blur** widgets for Flutter — powered by Impeller GPU shaders (`ImageFilter.shader`), `BackdropGroup`, and an edge-cropped fallback for Skia & Web/WASM.

<img width="547" alt="Map blurred" src="https://i.imgur.com/7DcixDz.png">

## What's New in 1.0.0

- **True Progressive Blur (`BlurMode.progressive`)**: Hardware-downsampled blur pyramid + 1-tap GLSL mask shader for velvety iOS/Figma-style edge transitions with zero ghosting, zero banding, and zero corner seams.
- **`SoftEdgeBackdrop`**: Works like `BackdropFilter` — drop directly into `AppBar.flexibleSpace`, `SliverAppBar`, `BottomNavigationBar`, or a `Stack` over `CameraPreview`, `VideoPlayer`, or `GoogleMap`.
- **`ScrollEdgeBlur` & `AnimatedSoftEdgeBlur`**: Scroll-reactive fading headers/footers and implicit blur animations out of the box.
- **No Material dependency**: Built strictly on `package:flutter/widgets.dart` (Flutter 3.47–3.50+ ready, WASM-ready).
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
  mode: BlurMode.progressive, // .progressive (default), .fast, or .ultra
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

## Choosing a `BlurMode`

| Mode | Passes per Edge Group | Best For |
| :--- | :--- | :--- |
| `BlurMode.progressive` *(default)* | 2-stage hardware-downsampled pyramid | Headers, lists, maps, media players — true iOS progressive look |
| `BlurMode.fast` | 1-stage hardware-downsampled blur | Large card grids (`cache: true`), subtle frosted fades, low-end devices |
| `BlurMode.ultra` | 3-stage hardware-downsampled pyramid | Very tall (`180px+`) hero blur transitions |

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
