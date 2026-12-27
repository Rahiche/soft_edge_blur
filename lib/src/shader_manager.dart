import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ChangeNotifier;

/// Manages loading and global caching of the `soft_edge_blur` fragment shader.
class SoftEdgeShaderManager extends ChangeNotifier {
  SoftEdgeShaderManager._();

  /// Singleton instance shared across all [SoftEdgeBlur] and [SoftEdgeBackdrop]
  /// widgets in the application.
  static final SoftEdgeShaderManager instance = SoftEdgeShaderManager._();

  static const String _assetPath =
      'packages/soft_edge_blur/shaders/soft_edge_mask.frag';

  ui.FragmentProgram? _program;
  Future<ui.FragmentProgram?>? _loadingFuture;
  bool _failed = false;

  /// The compiled fragment program, or `null` if not yet loaded or unsupported.
  ui.FragmentProgram? get program => _program;

  /// Whether shader loading failed (e.g., running in a test environment without
  /// compiled shader assets).
  bool get hasFailed => _failed;

  /// Whether the Impeller `ImageFilter.shader` path can be used right now.
  bool get isReady =>
      ui.ImageFilter.isShaderFilterSupported && _program != null && !_failed;

  /// Preloads the progressive blur fragment shader so the very first frame
  /// renders immediately with zero async warmup delay.
  Future<ui.FragmentProgram?> precache() {
    if (!ui.ImageFilter.isShaderFilterSupported || _failed) {
      return Future<ui.FragmentProgram?>.value(null);
    }
    if (_program != null) {
      return Future<ui.FragmentProgram?>.value(_program);
    }
    _loadingFuture ??= _load();
    return _loadingFuture!;
  }

  Future<ui.FragmentProgram?> _load() async {
    try {
      final loaded = await ui.FragmentProgram.fromAsset(_assetPath);
      _program = loaded;
      notifyListeners();
      return loaded;
    } catch (_) {
      _failed = true;
      notifyListeners();
      return null;
    }
  }
}
