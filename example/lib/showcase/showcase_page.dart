import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:soft_edge_blur/soft_edge_blur.dart';

import 'stage_artwork.dart';

class _ChapterSpec {
  const _ChapterSpec({
    required this.indexLabel,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.stageWidth,
    required this.stageHeight,
    required this.stageRadius,
  });

  final String indexLabel;
  final String title;
  final String subtitle;
  final Color accent;
  final double stageWidth;
  final double stageHeight;
  final double stageRadius;
}

const _chapters = <_ChapterSpec>[
  _ChapterSpec(
    indexLabel: '01',
    title: 'Progressive blur.',
    subtitle: 'Optical edges that dissolve without a seam.',
    accent: Color(0xFFE05246),
    stageWidth: 320,
    stageHeight: 560,
    stageRadius: 42,
  ),
  _ChapterSpec(
    indexLabel: '02',
    title: 'Zero ghosting.',
    subtitle: 'Four-octave optical falloff vs. single-sigma mask.',
    accent: Color(0xFF8B5CF6),
    stageWidth: 360,
    stageHeight: 520,
    stageRadius: 34,
  ),
  _ChapterSpec(
    indexLabel: '03',
    title: 'Blur behind.',
    subtitle: 'Drop SoftEdgeBackdrop into any AppBar or dock.',
    accent: Color(0xFF06B6D4),
    stageWidth: 320,
    stageHeight: 560,
    stageRadius: 42,
  ),
  _ChapterSpec(
    indexLabel: '04',
    title: 'Editorial cards.',
    subtitle: 'Fractional depth, tint color, and vibrancy.',
    accent: Color(0xFFD97706),
    stageWidth: 340,
    stageHeight: 440,
    stageRadius: 28,
  ),
  _ChapterSpec(
    indexLabel: '05',
    title: 'Every edge.',
    subtitle: 'Four edges unified with seamless corners.',
    accent: Color(0xFF10B981),
    stageWidth: 400,
    stageHeight: 400,
    stageRadius: 32,
  ),
  _ChapterSpec(
    indexLabel: '06',
    title: 'Shape it.',
    subtitle: 'Tune sigma, depth, and falloff in real time.',
    accent: Color(0xFF6366F1),
    stageWidth: 360,
    stageHeight: 480,
    stageRadius: 30,
  ),
];

/// Minimal, Apple-style morphing scrollytelling showcase for `soft_edge_blur`.
class SoftEdgeShowcasePage extends StatefulWidget {
  const SoftEdgeShowcasePage({super.key});

  @override
  State<SoftEdgeShowcasePage> createState() => _SoftEdgeShowcasePageState();
}

class _SoftEdgeShowcasePageState extends State<SoftEdgeShowcasePage>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  late final AnimationController _ambientTicker;

  double _progress = 0.0;

  // Chapter 1: interactive split comparison
  double _splitFraction = 0.5;
  bool _userDraggedSplit = false;

  // Chapter 3: editorial card mood (0=Sand, 1=Nocturne, 2=Frost)
  int _cardMood = 0;

  // Chapter 4: toggleable four edges
  final Set<EdgeType> _activeMapEdges = <EdgeType>{
    EdgeType.topEdge,
    EdgeType.bottomEdge,
    EdgeType.leftEdge,
    EdgeType.rightEdge,
  };

  // Chapter 5: minimal playground state
  double _playSigma = 26.0;
  double _playDepth = 150.0;
  int _playCurveIndex = 1; // 0=Linear, 1=EaseOut, 2=EaseInOut
  bool _copiedInstall = false;

  @override
  void initState() {
    super.initState();
    _ambientTicker = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();

    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!mounted || !_scrollController.hasClients) return;
    final viewport = MediaQuery.sizeOf(context).height;
    if (viewport <= 0) return;
    final next = (_scrollController.offset / viewport).clamp(
      0.0,
      (_chapters.length - 1).toDouble(),
    );
    if ((next - _progress).abs() > 0.0005) {
      setState(() => _progress = next);
    }
  }

  void _jumpToChapter(int index) {
    final viewport = MediaQuery.sizeOf(context).height;
    final clamped = index.clamp(0, _chapters.length - 1);
    _scrollController.animateTo(
      clamped * viewport,
      duration: const Duration(milliseconds: 680),
      curve: Curves.easeInOutCubic,
    );
  }

  void _handlePointerSignal(PointerSignalEvent event) {
    if (event is PointerScrollEvent && _scrollController.hasClients) {
      final maxExt = _scrollController.position.maxScrollExtent;
      final target = (_scrollController.offset + event.scrollDelta.dy).clamp(
        0.0,
        maxExt,
      );
      _scrollController.jumpTo(target);
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final current = _progress.round();
    if (event.logicalKey == LogicalKeyboardKey.arrowDown ||
        event.logicalKey == LogicalKeyboardKey.pageDown ||
        event.logicalKey == LogicalKeyboardKey.space) {
      _jumpToChapter(current + 1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowUp ||
        event.logicalKey == LogicalKeyboardKey.pageUp) {
      _jumpToChapter(current - 1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _copyInstallCommand() async {
    await Clipboard.setData(
      const ClipboardData(text: 'flutter pub add soft_edge_blur'),
    );
    if (!mounted) return;
    setState(() => _copiedInstall = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copiedInstall = false);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _ambientTicker.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final isWide = screen.width >= 880;
    final int baseIndex = _progress.floor().clamp(0, _chapters.length - 1);
    final int nextIndex = (baseIndex + 1).clamp(0, _chapters.length - 1);
    final double rawT = (_progress - baseIndex).clamp(0.0, 1.0);
    final double t = Curves.easeInOutCubic.transform(rawT);
    final int activeIndex = _progress.round().clamp(0, _chapters.length - 1);

    final specA = _chapters[baseIndex];
    final specB = _chapters[nextIndex];

    // Continuously morph stage geometry & ambient glow between chapters.
    final double maxStageW = isWide
        ? math.min(screen.width * 0.44, 460)
        : math.min(screen.width - 48, 360);
    final double maxStageH = isWide
        ? math.min(screen.height - 150, 600)
        : math.min(screen.height * 0.56, 480);

    final double rawW = ui.lerpDouble(specA.stageWidth, specB.stageWidth, t)!;
    final double rawH = ui.lerpDouble(specA.stageHeight, specB.stageHeight, t)!;
    final double scaleFit = math.min(
      1.0,
      math.min(maxStageW / rawW, maxStageH / rawH),
    );
    final double stageW = rawW * scaleFit;
    final double stageH = rawH * scaleFit;
    final double stageRadius =
        ui.lerpDouble(specA.stageRadius, specB.stageRadius, t)! * scaleFit;
    final Color ambientAccent = Color.lerp(specA.accent, specB.accent, t)!;

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Listener(
        onPointerSignal: _handlePointerSignal,
        child: Scaffold(
          backgroundColor: const Color(0xFF09090B),
          body: Stack(
            children: [
              // 1. Underlying full-height scroll track (enables native trackpad
              //    & touch vertical scrolling anywhere on the canvas).
              ScrollConfiguration(
                behavior: ScrollConfiguration.of(
                  context,
                ).copyWith(scrollbars: false),
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  child: SizedBox(
                    width: screen.width,
                    height: screen.height * _chapters.length,
                  ),
                ),
              ),

              // 2. Serene ambient glow that shifts hue with scroll.
              IgnorePointer(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: isWide
                          ? const Alignment(0.32, 0.0)
                          : const Alignment(0.0, 0.25),
                      radius: 0.95,
                      colors: [
                        ambientAccent.withValues(alpha: 0.16),
                        const Color(0xFF09090B).withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),

              // 3. Persistent minimal header.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isWide ? 44 : 20,
                      vertical: 18,
                    ),
                    child: Row(
                      children: [
                        const Text(
                          'soft_edge_blur',
                          style: TextStyle(
                            color: Color(0xFFFAFAFA),
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.1),
                            ),
                          ),
                          child: const Text(
                            '1.0',
                            style: TextStyle(
                              color: Color(0xFFA1A1AA),
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const Spacer(),
                        _HeaderAction(
                          label: _copiedInstall ? 'Copied' : 'Install',
                          accent: _copiedInstall ? ambientAccent : null,
                          onTap: _copyInstallCommand,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // 4. Centerpiece: ONE focused chapter + ONE morphing live stage.
              Positioned.fill(
                child: SafeArea(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isWide ? 64 : 20,
                      vertical: isWide ? 56 : 52,
                    ),
                    child: isWide
                        ? Row(
                            children: [
                              Expanded(
                                flex: 5,
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 420,
                                    ),
                                    child: _buildNarrativeColumn(
                                      baseIndex: baseIndex,
                                      nextIndex: nextIndex,
                                      t: t,
                                      activeIndex: activeIndex,
                                      ambientAccent: ambientAccent,
                                      centered: false,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 40),
                              Expanded(
                                flex: 6,
                                child: Center(
                                  child: _buildMorphingStage(
                                    width: stageW,
                                    height: stageH,
                                    radius: stageRadius,
                                    baseIndex: baseIndex,
                                    nextIndex: nextIndex,
                                    t: t,
                                    accent: ambientAccent,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildNarrativeColumn(
                                baseIndex: baseIndex,
                                nextIndex: nextIndex,
                                t: t,
                                activeIndex: activeIndex,
                                ambientAccent: ambientAccent,
                                centered: true,
                              ),
                              const SizedBox(height: 22),
                              _buildMorphingStage(
                                width: stageW,
                                height: stageH,
                                radius: stageRadius,
                                baseIndex: baseIndex,
                                nextIndex: nextIndex,
                                t: t,
                                accent: ambientAccent,
                              ),
                            ],
                          ),
                  ),
                ),
              ),

              // 5. Minimal right-side chapter dots.
              Positioned(
                right: isWide ? 24 : 10,
                top: 0,
                bottom: 0,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int i = 0; i < _chapters.length; i++)
                        _ChapterDot(
                          active: i == activeIndex,
                          accent: _chapters[i].accent,
                          onTap: () => _jumpToChapter(i),
                        ),
                    ],
                  ),
                ),
              ),

              // 6. Quiet scroll cue on Chapter 0 that dissolves as you scroll.
              Positioned(
                left: 0,
                right: 0,
                bottom: 20,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: (1.0 - _progress * 3.0).clamp(0.0, 1.0),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Scroll',
                          style: TextStyle(
                            color: Color(0xFF71717A),
                            fontSize: 12,
                            letterSpacing: 0.8,
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: Color(0xFF71717A),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNarrativeColumn({
    required int baseIndex,
    required int nextIndex,
    required double t,
    required int activeIndex,
    required Color ambientAccent,
    required bool centered,
  }) {
    final specA = _chapters[baseIndex];
    final specB = _chapters[nextIndex];
    final crossAlign = centered
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;
    final textAlign = centered ? TextAlign.center : TextAlign.left;

    Widget chapterText(_ChapterSpec spec, double opacity, double dy) {
      if (opacity <= 0.01) return const SizedBox.shrink();
      return Opacity(
        opacity: opacity,
        child: Transform.translate(
          offset: Offset(0, dy),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: crossAlign,
            children: [
              Text(
                '${spec.indexLabel} / 0${_chapters.length}',
                style: TextStyle(
                  color: spec.accent.withValues(alpha: 0.9),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                spec.title,
                textAlign: textAlign,
                style: TextStyle(
                  color: const Color(0xFFFAFAFA),
                  fontSize: centered ? 28 : 42,
                  fontWeight: FontWeight.w700,
                  height: 1.08,
                  letterSpacing: -1.1,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                spec.subtitle,
                textAlign: textAlign,
                style: TextStyle(
                  color: const Color(0xFFA1A1AA),
                  fontSize: centered ? 14 : 16.5,
                  height: 1.45,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: crossAlign,
      children: [
        Stack(
          alignment: centered ? Alignment.center : Alignment.centerLeft,
          children: [
            chapterText(specA, (1.0 - t * 1.45).clamp(0.0, 1.0), -18 * t),
            if (baseIndex != nextIndex)
              chapterText(
                specB,
                ((t - 0.35) / 0.65).clamp(0.0, 1.0),
                18 * (1.0 - t),
              ),
          ],
        ),
        const SizedBox(height: 20),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: KeyedSubtree(
            key: ValueKey<int>(activeIndex),
            child: _buildMinimalControl(activeIndex, ambientAccent, centered),
          ),
        ),
      ],
    );
  }

  Widget _buildMinimalControl(int index, Color accent, bool centered) {
    switch (index) {
      case 0:
        return Text(
          'SoftEdgeBlur.vertical()',
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 12.5,
            color: Colors.white.withValues(alpha: 0.42),
          ),
        );

      case 1:
        return Text(
          'Drag the divider to compare',
          style: TextStyle(
            fontSize: 12.5,
            color: Colors.white.withValues(alpha: 0.45),
          ),
        );

      case 2:
        return Text(
          'SoftEdgeBackdrop.top()',
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 12.5,
            color: Colors.white.withValues(alpha: 0.42),
          ),
        );

      case 3:
        const moods = <(String, Color)>[
          ('Sand', Color(0xFFE1B369)),
          ('Nocturne', Color(0xFF6366F1)),
          ('Frost', Color(0xFFE2E8F0)),
        ];
        return Wrap(
          alignment: centered ? WrapAlignment.center : WrapAlignment.start,
          spacing: 8,
          children: [
            for (int i = 0; i < moods.length; i++)
              _MinimalPill(
                label: moods[i].$1,
                dotColor: moods[i].$2,
                selected: _cardMood == i,
                onTap: () => setState(() => _cardMood = i),
              ),
          ],
        );

      case 4:
        const labels = <(EdgeType, String)>[
          (EdgeType.topEdge, 'Top'),
          (EdgeType.bottomEdge, 'Bottom'),
          (EdgeType.leftEdge, 'Left'),
          (EdgeType.rightEdge, 'Right'),
        ];
        return Wrap(
          alignment: centered ? WrapAlignment.center : WrapAlignment.start,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (type, label) in labels)
              _MinimalPill(
                label: label,
                selected: _activeMapEdges.contains(type),
                accent: accent,
                onTap: () {
                  setState(() {
                    if (_activeMapEdges.contains(type)) {
                      _activeMapEdges.remove(type);
                    } else {
                      _activeMapEdges.add(type);
                    }
                  });
                },
              ),
          ],
        );

      case 5:
        const curveNames = ['Linear', 'Ease Out', 'Ease In-Out'];
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: centered
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Column(
                children: [
                  _QuietSlider(
                    label: 'Sigma',
                    valueLabel: _playSigma.toStringAsFixed(0),
                    value: _playSigma,
                    min: 0,
                    max: 48,
                    accent: accent,
                    onChanged: (v) => setState(() => _playSigma = v),
                  ),
                  const SizedBox(height: 6),
                  _QuietSlider(
                    label: 'Depth',
                    valueLabel: '${_playDepth.toStringAsFixed(0)}px',
                    value: _playDepth,
                    min: 40,
                    max: 240,
                    accent: accent,
                    onChanged: (v) => setState(() => _playDepth = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: centered ? WrapAlignment.center : WrapAlignment.start,
              spacing: 8,
              children: [
                for (int i = 0; i < curveNames.length; i++)
                  _MinimalPill(
                    label: curveNames[i],
                    selected: _playCurveIndex == i,
                    accent: accent,
                    onTap: () => setState(() => _playCurveIndex = i),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _InstallCopyChip(
              copied: _copiedInstall,
              onTap: _copyInstallCommand,
            ),
          ],
        );

      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildMorphingStage({
    required double width,
    required double height,
    required double radius,
    required int baseIndex,
    required int nextIndex,
    required double t,
    required Color accent,
  }) {
    final double opacityA = (1.0 - t).clamp(0.0, 1.0);
    final double opacityB = t.clamp(0.0, 1.0);
    final double scaleA = ui.lerpDouble(1.0, 0.96, t)!;
    final double scaleB = ui.lerpDouble(1.04, 1.0, t)!;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.14),
            blurRadius: 64,
            spreadRadius: -12,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.65),
            blurRadius: 36,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (opacityA > 0.01)
              Opacity(
                opacity: opacityA,
                child: Transform.scale(
                  scale: scaleA,
                  child: _buildChapterStage(baseIndex),
                ),
              ),
            if (baseIndex != nextIndex && opacityB > 0.01)
              Opacity(
                opacity: opacityB,
                child: Transform.scale(
                  scale: scaleB,
                  child: _buildChapterStage(nextIndex),
                ),
              ),
            // Crisp hairline glass border around the morphing stage frame.
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                    width: 1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChapterStage(int index) {
    return AnimatedBuilder(
      animation: _ambientTicker,
      builder: (context, _) {
        final phase = _ambientTicker.value;
        switch (index) {
          case 0:
            return _buildHeroDemo(phase);
          case 1:
            return _buildComparisonDemo(phase);
          case 2:
            return _buildBackdropDemo(phase);
          case 3:
            return _buildEditorialCardDemo(phase);
          case 4:
            return _buildFourEdgesMapDemo(phase);
          case 5:
            return _buildPlaygroundDemo(phase);
          default:
            return const SizedBox.shrink();
        }
      },
    );
  }

  /// Chapter 0: Hero vertical progressive blur on drifting editorial feed.
  Widget _buildHeroDemo(double phase) {
    return SoftEdgeBlur.vertical(
      topSize: 135,
      bottomSize: 135,
      sigma: 28,
      mode: BlurMode.progressive,
      vibrancy: 0.2,
      child: DriftingFeedContent(phase: phase),
    );
  }

  /// Chapter 1: Interactive split comparing `BlurMode.fast` vs `BlurMode.progressive`.
  Widget _buildComparisonDemo(double phase) {
    final autoSplit = 0.5 + 0.24 * math.sin(phase * math.pi * 4);
    final split = _userDraggedSplit ? _splitFraction : autoSplit;

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final dividerX = (split * w).clamp(28.0, w - 28.0);
        final feed = DriftingFeedContent(phase: phase * 0.65, compact: true);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (details) {
            setState(() {
              _userDraggedSplit = true;
              _splitFraction = (details.localPosition.dx / w).clamp(0.12, 0.88);
            });
          },
          onTapDown: (details) {
            setState(() {
              _userDraggedSplit = true;
              _splitFraction = (details.localPosition.dx / w).clamp(0.12, 0.88);
            });
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Right side: 4-octave Apple-style optical progressive blur
              SoftEdgeBlur.vertical(
                topSize: 175,
                bottomSize: 150,
                sigma: 30,
                mode: BlurMode.progressive,
                child: feed,
              ),
              // Left side clipped: single-sigma fast blur
              ClipRect(
                clipper: _LeftSplitClipper(dividerX),
                child: SoftEdgeBlur.vertical(
                  topSize: 175,
                  bottomSize: 150,
                  sigma: 30,
                  mode: BlurMode.fast,
                  child: feed,
                ),
              ),
              // Hairline divider
              Positioned(
                left: dividerX - 0.75,
                top: 0,
                bottom: 0,
                width: 1.5,
                child: ColoredBox(color: Colors.white.withValues(alpha: 0.78)),
              ),
              // Minimal drag handle
              Positioned(
                left: dividerX - 16,
                top: constraints.maxHeight * 0.5 - 16,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFF18181B).withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Transform.rotate(
                    angle: math.pi / 2,
                    child: const Icon(
                      Icons.unfold_more_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              // Subtle labels
              const Positioned(top: 16, left: 14, child: _MicroTag('Fast')),
              const Positioned(
                top: 16,
                right: 14,
                child: _MicroTag('Progressive'),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Chapter 2: `SoftEdgeBackdrop` floating AppBar + bottom dock over live gallery.
  Widget _buildBackdropDemo(double phase) {
    return Stack(
      fit: StackFit.expand,
      children: [
        DriftingGalleryContent(phase: phase),
        // Top floating header
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 112,
          child: SoftEdgeBackdrop.top(
            sigma: 26,
            vibrancy: 0.25,
            tintColor: const Color(0xFF09090B).withValues(alpha: 0.25),
            child: const Padding(
              padding: EdgeInsets.fromLTRB(20, 22, 20, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Moments',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                    ),
                  ),
                  Spacer(),
                  Icon(Icons.search_rounded, color: Colors.white, size: 22),
                ],
              ),
            ),
          ),
        ),
        // Bottom floating dock
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          height: 108,
          child: SoftEdgeBackdrop.bottom(
            sigma: 26,
            vibrancy: 0.25,
            tintColor: const Color(0xFF09090B).withValues(alpha: 0.28),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 22),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    const Icon(
                      Icons.photo_library_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                    Icon(
                      Icons.explore_outlined,
                      color: Colors.white.withValues(alpha: 0.55),
                      size: 22,
                    ),
                    Icon(
                      Icons.favorite_border_rounded,
                      color: Colors.white.withValues(alpha: 0.55),
                      size: 22,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Chapter 3: Editorial card with `AnimatedSoftEdgeBlur`, `sizeFraction`, tint, vibrancy.
  Widget _buildEditorialCardDemo(double phase) {
    final (tint, title, subtitle, textColor) = switch (_cardMood) {
      1 => (
        const Color(0xFF1E1B4B).withValues(alpha: 0.55),
        'Nordic Glasshouse',
        'Tromsø · \$310 / night',
        Colors.white,
      ),
      2 => (
        Colors.white.withValues(alpha: 0.45),
        'Alpine Pavilion',
        'Zermatt · \$420 / night',
        const Color(0xFF0F172A),
      ),
      _ => (
        const Color(0xFFE1B369).withValues(alpha: 0.48),
        'Desert Retreat',
        'Kyoto · \$240 / night',
        Colors.white,
      ),
    };

    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSoftEdgeBlur(
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          edges: [
            EdgeBlur.bottom(
              sizeFraction: 0.48,
              sigma: 26,
              tintColor: tint,
              vibrancy: 0.28,
            ),
          ],
          child: EditorialCardArtwork(moodIndex: _cardMood, phase: phase),
        ),
        Positioned(
          left: 22,
          right: 22,
          bottom: 22,
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 350),
            style: TextStyle(color: textColor),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: textColor.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Chapter 4: Unified 4-edge frame blur on a live drifting vector map.
  Widget _buildFourEdgesMapDemo(double phase) {
    return AnimatedSoftEdgeBlur(
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      edges: [
        for (final type in _activeMapEdges)
          EdgeBlur(
            type: type,
            size: 86,
            sigma: 22,
            tintColor: const Color(0xFF09090B).withValues(alpha: 0.22),
          ),
      ],
      child: DriftingVectorMap(phase: phase),
    );
  }

  /// Chapter 5: Interactive falloff playground.
  Widget _buildPlaygroundDemo(double phase) {
    final Curve? curve = switch (_playCurveIndex) {
      1 => Curves.easeOut,
      2 => Curves.easeInOut,
      _ => null,
    };

    return SoftEdgeBlur(
      edges: [
        EdgeBlur.top(size: _playDepth, sigma: _playSigma, curve: curve),
        EdgeBlur.bottom(size: _playDepth, sigma: _playSigma, curve: curve),
      ],
      child: PlaygroundCanvas(phase: phase),
    );
  }
}

class _LeftSplitClipper extends CustomClipper<Rect> {
  const _LeftSplitClipper(this.width);
  final double width;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, width, size.height);

  @override
  bool shouldReclip(covariant _LeftSplitClipper old) => old.width != width;
}

class _MicroTag extends StatelessWidget {
  const _MicroTag(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({required this.label, required this.onTap, this.accent});

  final String label;
  final VoidCallback onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: (accent ?? Colors.white).withValues(
              alpha: accent != null ? 0.18 : 0.08,
            ),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: (accent ?? Colors.white).withValues(
                alpha: accent != null ? 0.5 : 0.12,
              ),
            ),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Color(0xFFFAFAFA),
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _ChapterDot extends StatelessWidget {
  const _ChapterDot({
    required this.active,
    required this.accent,
    required this.onTap,
  });

  final bool active;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            width: 5,
            height: active ? 22 : 5,
            decoration: BoxDecoration(
              color: active ? accent : Colors.white.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ),
      ),
    );
  }
}

class _MinimalPill extends StatelessWidget {
  const _MinimalPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.dotColor,
    this.accent,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? dotColor;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final activeColor = dotColor ?? accent ?? Colors.white;
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected
                ? activeColor.withValues(alpha: 0.16)
                : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? activeColor.withValues(alpha: 0.65)
                  : Colors.white.withValues(alpha: 0.1),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dotColor != null) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
              ],
              Text(
                label,
                style: TextStyle(
                  color: selected ? Colors.white : const Color(0xFFA1A1AA),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuietSlider extends StatelessWidget {
  const _QuietSlider({
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.accent,
    required this.onChanged,
  });

  final String label;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final Color accent;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 46,
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFFA1A1AA), fontSize: 12.5),
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderThemeData(
              trackHeight: 2.5,
              activeTrackColor: accent,
              inactiveTrackColor: Colors.white.withValues(alpha: 0.12),
              thumbColor: Colors.white,
              overlayColor: accent.withValues(alpha: 0.14),
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            ),
            child: Slider(
              value: value,
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ),
        SizedBox(
          width: 42,
          child: Text(
            valueLabel,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: Color(0xFFFAFAFA),
              fontSize: 12,
              fontFamily: 'monospace',
            ),
          ),
        ),
      ],
    );
  }
}

class _InstallCopyChip extends StatelessWidget {
  const _InstallCopyChip({required this.copied, required this.onTap});

  final bool copied;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withValues(alpha: copied ? 0.45 : 0.12),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'flutter pub add soft_edge_blur',
                style: TextStyle(
                  color: Color(0xFFFAFAFA),
                  fontSize: 12.5,
                  fontFamily: 'monospace',
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                copied ? Icons.check_rounded : Icons.copy_rounded,
                size: 15,
                color: copied
                    ? const Color(0xFF34D399)
                    : const Color(0xFFA1A1AA),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
