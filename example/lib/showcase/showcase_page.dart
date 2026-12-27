import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:soft_edge_blur/soft_edge_blur.dart';

import 'real_app_demos.dart';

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
    title: 'Readable feeds.',
    subtitle: 'Scroll tracklists cleanly under headers and mini-players.',
    accent: Color(0xFFFA4D56),
    stageWidth: 324,
    stageHeight: 576,
    stageRadius: 44,
  ),
  _ChapterSpec(
    indexLabel: '02',
    title: 'Clear map HUDs.',
    subtitle: 'Frame live routes so turn banners never clash with streets.',
    accent: Color(0xFF10B981),
    stageWidth: 332,
    stageHeight: 576,
    stageRadius: 44,
  ),
  _ChapterSpec(
    indexLabel: '03',
    title: 'Editorial cards.',
    subtitle:
        'Keep pricing and titles legible over sunlit or dark photography.',
    accent: Color(0xFFD97706),
    stageWidth: 348,
    stageHeight: 468,
    stageRadius: 30,
  ),
  _ChapterSpec(
    indexLabel: '04',
    title: 'Borderless bars.',
    subtitle: 'Replace rigid AppBars with SoftEdgeBackdrop in chats.',
    accent: Color(0xFF3B82F6),
    stageWidth: 324,
    stageHeight: 576,
    stageRadius: 44,
  ),
  _ChapterSpec(
    indexLabel: '05',
    title: 'Zero ghosting.',
    subtitle: 'Compare 4-octave progressive falloff against a single blur.',
    accent: Color(0xFF8B5CF6),
    stageWidth: 360,
    stageHeight: 536,
    stageRadius: 34,
  ),
  _ChapterSpec(
    indexLabel: '06',
    title: 'Live viewfinders.',
    subtitle: 'Float camera & video controls over bright real-time footage.',
    accent: Color(0xFFEAB308),
    stageWidth: 324,
    stageHeight: 576,
    stageRadius: 44,
  ),
  _ChapterSpec(
    indexLabel: '07',
    title: 'Shape every edge.',
    subtitle: 'Dial sigma, depth, curve, and GPU mode in real time.',
    accent: Color(0xFF6366F1),
    stageWidth: 348,
    stageHeight: 540,
    stageRadius: 36,
  ),
];

/// Minimal, Apple-style morphing scrollytelling showcase of real-life apps
/// powered by `soft_edge_blur`.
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

  // Chapter 0: Music blur toggle
  bool _musicBlurOn = true;

  // Chapter 1: Navigation map active edges
  final Set<EdgeType> _activeMapEdges = <EdgeType>{
    EdgeType.topEdge,
    EdgeType.bottomEdge,
    EdgeType.leftEdge,
    EdgeType.rightEdge,
  };

  // Chapter 2: Editorial stay card (0=Kyoto, 1=Tromsø, 2=Zermatt)
  int _stayIndex = 0;
  bool _stayLiked = true;

  // Chapter 3: Messaging backdrop blur toggle
  bool _chatBlurOn = true;

  // Chapter 4: Interactive split comparison
  double _splitFraction = 0.5;
  bool _userDraggedSplit = false;

  // Chapter 5: Pro Camera HUD blur toggle
  bool _cameraBlurOn = true;

  // Chapter 6: Studio playground state
  double _playSigma = 26.0;
  double _playDepth = 140.0;
  int _playCurveIndex = 1; // 0=Linear, 1=Ease Out, 2=Ease In-Out
  int _playModeIndex = 0; // 0=Progressive, 1=Hybrid, 2=Fast
  bool _copiedInstall = false;

  @override
  void initState() {
    super.initState();
    _ambientTicker = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 22),
    )..repeat();

    _scrollController.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Precache local photos so morphing between chapters is instant & flicker-free.
    for (final path in ShowcasePhotos.all) {
      precacheImage(AssetImage(path), context);
    }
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
        ? math.min(screen.width * 0.44, 440)
        : math.min(screen.width - 48, 360);
    final double maxStageH = isWide
        ? math.min(screen.height - 140, 610)
        : math.min(screen.height * 0.56, 500);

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
              // 1. Underlying full-height scroll track.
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

              // 4. Centerpiece: ONE focused chapter + ONE morphing live app stage.
              Positioned.fill(
                child: SafeArea(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: isWide ? 64 : 20,
                      vertical: isWide ? 52 : 48,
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
                              const SizedBox(height: 18),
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
                bottom: 18,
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
          duration: const Duration(milliseconds: 240),
          switchInCurve: const Interval(0.45, 1.0, curve: Curves.easeOutCubic),
          switchOutCurve: const Interval(0.45, 1.0, curve: Curves.easeInCubic),
          layoutBuilder: (currentChild, previousChildren) {
            return Stack(
              alignment: centered ? Alignment.topCenter : Alignment.topLeft,
              children: [
                ...previousChildren,
                if (currentChild != null) currentChild,
              ],
            );
          },
          child: KeyedSubtree(
            key: ValueKey<int>(activeIndex),
            child: _buildMinimalControl(activeIndex, ambientAccent, centered),
          ),
        ),
      ],
    );
  }

  Widget _buildMinimalControl(int index, Color accent, bool centered) {
    final wrapAlign = centered ? WrapAlignment.center : WrapAlignment.start;

    switch (index) {
      case 0:
        return Wrap(
          alignment: wrapAlign,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            _MinimalPill(
              label: _musicBlurOn ? 'Blur On' : 'Blur Off',
              dotColor: _musicBlurOn ? accent : const Color(0xFF52525B),
              selected: _musicBlurOn,
              accent: accent,
              onTap: () => setState(() => _musicBlurOn = !_musicBlurOn),
            ),
            Text(
              'SoftEdgeBlur.vertical()',
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.42),
              ),
            ),
          ],
        );

      case 1:
        const labels = <(EdgeType, String)>[
          (EdgeType.topEdge, 'Top'),
          (EdgeType.bottomEdge, 'Bottom'),
          (EdgeType.leftEdge, 'Left'),
          (EdgeType.rightEdge, 'Right'),
        ];
        return Wrap(
          alignment: wrapAlign,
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

      case 2:
        const stays = <(String, Color)>[
          ('Kyoto', Color(0xFFE09F5A)),
          ('Tromsø', Color(0xFF34D399)),
          ('Zermatt', Color(0xFFE2E8F0)),
        ];
        return Wrap(
          alignment: wrapAlign,
          spacing: 8,
          children: [
            for (int i = 0; i < stays.length; i++)
              _MinimalPill(
                label: stays[i].$1,
                dotColor: stays[i].$2,
                selected: _stayIndex == i,
                onTap: () => setState(() => _stayIndex = i),
              ),
          ],
        );

      case 3:
        return Wrap(
          alignment: wrapAlign,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            _MinimalPill(
              label: _chatBlurOn ? 'Blur On' : 'Blur Off',
              dotColor: _chatBlurOn ? accent : const Color(0xFF52525B),
              selected: _chatBlurOn,
              accent: accent,
              onTap: () => setState(() => _chatBlurOn = !_chatBlurOn),
            ),
            Text(
              'SoftEdgeBackdrop',
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.42),
              ),
            ),
          ],
        );

      case 4:
        return Text(
          'Drag the divider across the photos',
          style: TextStyle(
            fontSize: 12.5,
            color: Colors.white.withValues(alpha: 0.46),
          ),
        );

      case 5:
        return Wrap(
          alignment: wrapAlign,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            _MinimalPill(
              label: _cameraBlurOn ? 'Blur On' : 'Blur Off',
              dotColor: _cameraBlurOn ? accent : const Color(0xFF52525B),
              selected: _cameraBlurOn,
              accent: accent,
              onTap: () => setState(() => _cameraBlurOn = !_cameraBlurOn),
            ),
            Text(
              'SoftEdgeBackdrop.top() + .bottom()',
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.42),
              ),
            ),
          ],
        );

      case 6:
        const curveNames = ['Linear', 'Ease Out', 'Ease In-Out'];
        const modeNames = ['Progressive', 'Hybrid', 'Fast'];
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
                  const SizedBox(height: 4),
                  _QuietSlider(
                    label: 'Depth',
                    valueLabel: '${_playDepth.toStringAsFixed(0)}px',
                    value: _playDepth,
                    min: 40,
                    max: 220,
                    accent: accent,
                    onChanged: (v) => setState(() => _playDepth = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: wrapAlign,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (int i = 0; i < modeNames.length; i++)
                  _MinimalPill(
                    label: modeNames[i],
                    selected: _playModeIndex == i,
                    accent: accent,
                    onTap: () => setState(() => _playModeIndex = i),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: wrapAlign,
              spacing: 8,
              runSpacing: 8,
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
            const SizedBox(height: 14),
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
            // Crisp hairline glass bezel around the morphing device/card frame.
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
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
            return MusicAppDemo(phase: phase, blurEnabled: _musicBlurOn);
          case 1:
            return NavigationMapDemo(
              phase: phase,
              activeEdges: _activeMapEdges,
            );
          case 2:
            return TravelStayCardDemo(
              stayIndex: _stayIndex,
              phase: phase,
              liked: _stayLiked,
              onToggleLike: () => setState(() => _stayLiked = !_stayLiked),
            );
          case 3:
            return MessagingAppDemo(phase: phase, blurEnabled: _chatBlurOn);
          case 4:
            return _buildPhotosComparisonDemo(phase);
          case 5:
            return ProCameraHudDemo(phase: phase, blurEnabled: _cameraBlurOn);
          case 6:
            return _buildStudioPlaygroundDemo(phase);
          default:
            return const SizedBox.shrink();
        }
      },
    );
  }

  /// Chapter 4: Interactive split comparing `BlurMode.fast` vs `BlurMode.progressive`
  /// on a real iOS Photos gallery.
  Widget _buildPhotosComparisonDemo(double phase) {
    final autoSplit = 0.5 + 0.24 * math.sin(phase * math.pi * 4);
    final split = _userDraggedSplit ? _splitFraction : autoSplit;

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final dividerX = (split * w).clamp(28.0, w - 28.0);
        final gallery = RealPhotosGalleryContent(phase: phase * 0.7);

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
              SoftEdgeBlur.vertical(
                topSize: 175,
                bottomSize: 150,
                sigma: 30,
                mode: BlurMode.progressive,
                child: gallery,
              ),
              ClipRect(
                clipper: _LeftSplitClipper(dividerX),
                child: SoftEdgeBlur.vertical(
                  topSize: 175,
                  bottomSize: 150,
                  sigma: 30,
                  mode: BlurMode.fast,
                  child: gallery,
                ),
              ),
              Positioned(
                left: dividerX - 0.75,
                top: 0,
                bottom: 0,
                width: 1.5,
                child: ColoredBox(color: Colors.white.withValues(alpha: 0.8)),
              ),
              Positioned(
                left: dividerX - 16,
                top: constraints.maxHeight * 0.5 - 16,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: const Color(0xFF18181B).withValues(alpha: 0.92),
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

  /// Chapter 6: Interactive studio playground over a real Photos gallery + floating chrome.
  Widget _buildStudioPlaygroundDemo(double phase) {
    final Curve? curve = switch (_playCurveIndex) {
      1 => Curves.easeOut,
      2 => Curves.easeInOut,
      _ => null,
    };
    final BlurMode mode = switch (_playModeIndex) {
      1 => BlurMode.hybrid,
      2 => BlurMode.fast,
      _ => BlurMode.progressive,
    };

    return Stack(
      fit: StackFit.expand,
      children: [
        SoftEdgeBlur(
          mode: mode,
          edges: [
            EdgeBlur.top(
              size: _playDepth,
              sigma: _playSigma,
              curve: curve,
              tintColor: const Color(0xFF09090B).withValues(alpha: 0.24),
            ),
            EdgeBlur.bottom(
              size: _playDepth,
              sigma: _playSigma,
              curve: curve,
              tintColor: const Color(0xFF09090B).withValues(alpha: 0.26),
            ),
          ],
          child: RealPhotosGalleryContent(phase: phase * 0.75),
        ),
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PhoneStatusBar(showIsland: false),
              Padding(
                padding: EdgeInsets.fromLTRB(18, 4, 18, 0),
                child: Row(
                  children: [
                    Text(
                      'Library',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    Spacer(),
                    Text(
                      'Select',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned(
          bottom: 18,
          left: 24,
          right: 24,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF18181F).withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Years',
                  style: TextStyle(color: Colors.white60, fontSize: 11.5),
                ),
                Text(
                  'Months',
                  style: TextStyle(color: Colors.white60, fontSize: 11.5),
                ),
                Text(
                  'All Photos',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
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
        color: Colors.black.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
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
