import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ChangeNotifier;

/// Manages loading and global caching of the `soft_edge_blur` fragment shaders.
class SoftEdgeShaderManager extends ChangeNotifier {
  SoftEdgeShaderManager._();

  /// Singleton instance shared across all [SoftEdgeBlur] and [SoftEdgeBackdrop]
  /// widgets in the application.
  static final SoftEdgeShaderManager instance = SoftEdgeShaderManager._();

  static const String _maskAssetPath =
      'packages/soft_edge_blur/shaders/soft_edge_mask.frag';
  static const String _kawaseAssetPath =
      'packages/soft_edge_blur/shaders/soft_edge_kawase.frag';
  static const String _vogelAssetPath =
      'packages/soft_edge_blur/shaders/soft_edge_vogel.frag';

  ui.FragmentProgram? _maskProgram;
  ui.FragmentProgram? _kawaseProgram;
  ui.FragmentProgram? _vogelProgram;
  Future<void>? _loadingFuture;
  bool _failed = false;

  /// The compiled 1-tap mask shader used by pyramid & fast modes.
  ui.FragmentProgram? get program => _maskProgram;

  /// The compiled 9-tap Dual-Kawase micro-blur shader used by
  /// `BlurMode.hybrid`.
  ui.FragmentProgram? get kawaseProgram => _kawaseProgram;

  /// The compiled experimental Nyquist pre-filtered Golden-Angle Vogel shader
  /// used when `SoftEdgeExperimentalOptions.singlePassVogel` is enabled.
  ui.FragmentProgram? get vogelProgram => _vogelProgram;

  /// Whether shader loading failed (e.g., running in a test environment without
  /// compiled shader assets).
  bool get hasFailed => _failed;

  /// Whether the Impeller `ImageFilter.shader` path can be used right now.
  bool get isReady =>
      ui.ImageFilter.isShaderFilterSupported &&
      _maskProgram != null &&
      !_failed;

  /// Preloads the progressive blur fragment shaders so the very first frame
  /// renders immediately with zero async warmup delay.
  Future<void> precache() {
    if (!ui.ImageFilter.isShaderFilterSupported || _failed) {
      return Future<void>.value();
    }
    if (_maskProgram != null &&
        _kawaseProgram != null &&
        _vogelProgram != null) {
      return Future<void>.value();
    }
    _loadingFuture ??= _load();
    return _loadingFuture!;
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait<ui.FragmentProgram>([
        ui.FragmentProgram.fromAsset(_maskAssetPath),
        ui.FragmentProgram.fromAsset(_kawaseAssetPath),
        ui.FragmentProgram.fromAsset(_vogelAssetPath),
      ]);
      _maskProgram = results[0];
      _kawaseProgram = results[1];
      _vogelProgram = results[2];
      notifyListeners();
    } catch (_) {
      _failed = true;
      notifyListeners();
    }
  }
}
