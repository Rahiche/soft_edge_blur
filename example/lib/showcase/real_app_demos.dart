import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:soft_edge_blur/soft_edge_blur.dart';

/// Shared asset paths bundled with the example app (zero external network deps).
abstract final class ShowcasePhotos {
  static const kyoto = 'assets/images/kyoto_stay.jpg';
  static const tromso = 'assets/images/tromso_stay.jpg';
  static const zermatt = 'assets/images/zermatt_stay.jpg';
  static const street = 'assets/images/camera_street.jpg';
  static const coastal = 'assets/images/coastal_photo.jpg';

  static const all = <String>[kyoto, coastal, tromso, street, zermatt];
}

/// Realistic minimal iOS status bar + Dynamic Island pill for phone app demos.
class PhoneStatusBar extends StatelessWidget {
  const PhoneStatusBar({
    super.key,
    this.lightContent = true,
    this.showIsland = true,
  });

  final bool lightContent;
  final bool showIsland;

  @override
  Widget build(BuildContext context) {
    final fg = lightContent ? Colors.white : const Color(0xFF0F172A);
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 12, 20, 4),
      child: Row(
        children: [
          Text(
            '9:41',
            style: TextStyle(
              color: fg,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          const Spacer(),
          if (showIsland)
            Container(
              width: 72,
              height: 20,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 0.8,
                ),
              ),
            ),
          const Spacer(),
          Icon(Icons.signal_cellular_alt_rounded, size: 13.5, color: fg),
          const SizedBox(width: 4),
          Icon(Icons.wifi_rounded, size: 13.5, color: fg),
          const SizedBox(width: 4),
          Icon(Icons.battery_full_rounded, size: 15, color: fg),
        ],
      ),
    );
  }
}

class _HomeIndicator extends StatelessWidget {
  const _HomeIndicator();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 108,
      height: 4,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.38),
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}

// =============================================================================
// 01. MUSIC & STREAMING APP (Playlist + Floating Header + Mini-Player + Tabs)
// =============================================================================

class MusicAppDemo extends StatelessWidget {
  const MusicAppDemo({
    super.key,
    required this.phase,
    required this.blurEnabled,
  });

  final double phase;
  final bool blurEnabled;

  static const _tracks = <(String, String, String, String, bool, bool)>[
    (
      'Arashiyama Dusk',
      'Nujabes · Modal Soul',
      '4:12',
      ShowcasePhotos.kyoto,
      true,
      true,
    ),
    (
      'Amalfi Sunlight',
      'Tycho · Coastal Tape',
      '3:48',
      ShowcasePhotos.coastal,
      false,
      false,
    ),
    (
      'Aurora Over Fjord',
      'Ólafur Arnalds · Re:member',
      '5:04',
      ShowcasePhotos.tromso,
      true,
      false,
    ),
    (
      'Shibuya Rain (35mm)',
      'Ryuichi Sakamoto',
      '3:29',
      ShowcasePhotos.street,
      true,
      false,
    ),
    (
      'Morning on Matterhorn',
      'Nils Frahm · All Melody',
      '4:51',
      ShowcasePhotos.zermatt,
      false,
      false,
    ),
    (
      'Warm Cedar Echo',
      'Four Tet · Sixteen Oceans',
      '3:15',
      ShowcasePhotos.kyoto,
      true,
      false,
    ),
    (
      'Mediterranean Drift',
      'Khruangbin · Mordechai',
      '4:33',
      ShowcasePhotos.coastal,
      false,
      false,
    ),
    (
      'Midnight Crossing',
      'Bonobo · Fragments',
      '3:57',
      ShowcasePhotos.street,
      true,
      false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    const rowH = 62.0;
    final cycleH = _tracks.length * rowH;
    final shift = -((phase * cycleH) % cycleH);

    return ColoredBox(
      color: const Color(0xFF0B0B0F),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Scrolling tracklist wrapped with SoftEdgeBlur.vertical
          SoftEdgeBlur.vertical(
            enabled: blurEnabled,
            topSize: 136,
            bottomSize: 176,
            sigma: 32,
            mode: BlurMode.progressive,
            vibrancy: 0.22,
            controlPoints: const [
              ControlPoint.visible(0.32),
              ControlPoint.transparent(1.0),
            ],
            tintColor: const Color(0xFF09090D).withValues(alpha: 0.62),
            child: ClipRect(
              child: OverflowBox(
                alignment: Alignment.topCenter,
                maxHeight: double.infinity,
                child: Transform.translate(
                  offset: Offset(0, shift),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int rep = 0; rep < 3; rep++)
                        for (int i = 0; i < _tracks.length; i++)
                          _TrackRow(
                            title: _tracks[i].$1,
                            artist: _tracks[i].$2,
                            duration: _tracks[i].$3,
                            artwork: _tracks[i].$4,
                            lossless: _tracks[i].$5,
                            playing: _tracks[i].$6 && rep == 0,
                          ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Top floating app chrome (readable ONLY because of soft edge blur!)
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PhoneStatusBar(),
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 6, 16, 0),
                  child: Row(
                    children: [
                      _CircleGlassIcon(Icons.chevron_left_rounded),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Late Night Drive',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.3,
                              ),
                            ),
                            Text(
                              'Spatial Audio · 24 tracks',
                              style: TextStyle(
                                color: Color(0xFFD4D4D8),
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _CircleGlassIcon(Icons.search_rounded),
                      SizedBox(width: 8),
                      _CircleGlassIcon(Icons.more_horiz_rounded),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Bottom floating Now Playing mini-player + iOS tab bar
          Positioned(
            left: 12,
            right: 12,
            bottom: 10,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1C1C22).withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.45),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.asset(
                          ShowcasePhotos.kyoto,
                          width: 38,
                          height: 38,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Arashiyama Dusk',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 1),
                            Text(
                              'Nujabes · Lossless',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(0xFFA1A1AA),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.pause_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.fast_forward_rounded,
                        color: Colors.white.withValues(alpha: 0.8),
                        size: 20,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _MiniTabItem(
                      icon: Icons.home_filled,
                      label: 'Home',
                      active: false,
                    ),
                    _MiniTabItem(
                      icon: Icons.grid_view_rounded,
                      label: 'New',
                      active: false,
                    ),
                    _MiniTabItem(
                      icon: Icons.library_music_rounded,
                      label: 'Library',
                      active: true,
                      accent: Color(0xFFFA4D56),
                    ),
                    _MiniTabItem(
                      icon: Icons.search_rounded,
                      label: 'Search',
                      active: false,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const _HomeIndicator(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackRow extends StatelessWidget {
  const _TrackRow({
    required this.title,
    required this.artist,
    required this.duration,
    required this.artwork,
    required this.lossless,
    required this.playing,
  });

  final String title;
  final String artist;
  final String duration;
  final String artwork;
  final bool lossless;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.06),
            width: 0.7,
          ),
        ),
      ),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Image.asset(
                  artwork,
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                ),
              ),
              if (playing)
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.graphic_eq_rounded,
                    color: Color(0xFFFA4D56),
                    size: 20,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: playing ? const Color(0xFFFA4D56) : Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (lossless) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: const Text(
                          'ALAC',
                          style: TextStyle(
                            color: Color(0xFFD4D4D8),
                            fontSize: 8.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                    ],
                    Expanded(
                      child: Text(
                        artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF9CA3AF),
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            duration,
            style: const TextStyle(
              color: Color(0xFF71717A),
              fontSize: 11,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleGlassIcon extends StatelessWidget {
  const _CircleGlassIcon(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Icon(icon, size: 17, color: Colors.white),
    );
  }
}

class _MiniTabItem extends StatelessWidget {
  const _MiniTabItem({
    required this.icon,
    required this.label,
    required this.active,
    this.accent = Colors.white,
  });

  final IconData icon;
  final String label;
  final bool active;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final c = active ? accent : Colors.white.withValues(alpha: 0.58);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 19, color: c),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: c,
            fontSize: 9.5,
            fontWeight: active ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// 02. LIVE NAVIGATION MAP (Turn-by-Turn HUD + Floating Controls + ETA Sheet)
// =============================================================================

class NavigationMapDemo extends StatelessWidget {
  const NavigationMapDemo({
    super.key,
    required this.phase,
    required this.activeEdges,
  });

  final double phase;
  final Set<EdgeType> activeEdges;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSoftEdgeBlur(
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
          edges: [
            for (final type in activeEdges)
              EdgeBlur(
                type: type,
                size: type == EdgeType.topEdge
                    ? 136
                    : type == EdgeType.bottomEdge
                    ? 136
                    : 54,
                sigma: 22,
                tintColor: const Color(0xFF0A0F18).withValues(alpha: 0.30),
              ),
          ],
          child: CustomPaint(
            painter: _DetailedCityMapPainter(phase),
            child: const SizedBox.expand(),
          ),
        ),

        // Top floating status bar + Turn-by-Turn banner
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const PhoneStatusBar(),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E1B1A).withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFF34D399).withValues(alpha: 0.32),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.turn_right_rounded,
                          color: Color(0xFF34D399),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 11),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '240 m',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            Text(
                              'Rue de Rivoli · Louvre',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(0xFFA7F3D0),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Text(
                        '30',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Floating right-side map controls
        const Positioned(
          right: 14,
          top: 146,
          child: Column(
            children: [
              _CircleGlassIcon(Icons.explore_outlined),
              SizedBox(height: 8),
              _CircleGlassIcon(Icons.volume_up_rounded),
              SizedBox(height: 8),
              _CircleGlassIcon(Icons.my_location_rounded),
            ],
          ),
        ),

        // Bottom floating ETA & route bar
        Positioned(
          left: 14,
          right: 14,
          bottom: 12,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF121721).withValues(alpha: 0.90),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                '12 min',
                                style: TextStyle(
                                  color: Color(0xFF34D399),
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                '4.2 km',
                                style: TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 2),
                          Text(
                            '09:53 arrival · Light traffic',
                            style: TextStyle(
                              color: Color(0xFFCBD5E1),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'End',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const _HomeIndicator(),
            ],
          ),
        ),
      ],
    );
  }
}

class _DetailedCityMapPainter extends CustomPainter {
  const _DetailedCityMapPainter(this.phase);
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF0E141D),
    );

    final dx = math.sin(phase * math.pi * 2) * 28;
    final dy = ((phase * 220) % 110) - 55;

    canvas.save();
    canvas.translate(dx, dy);

    // Urban building blocks (gives dense real-map texture so blur effect shines!)
    final blockPaint = Paint()..color = const Color(0xFF151E2C);
    for (int row = -2; row < 15; row++) {
      for (int col = -1; col < 8; col++) {
        final bx = col * 58.0 + ((row % 2) * 14);
        final by = row * 52.0;
        final bw = 34.0 + ((row * 7 + col * 13) % 14);
        final bh = 28.0 + ((row * 11 + col * 5) % 14);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(bx, by, bw, bh),
            const Radius.circular(5),
          ),
          blockPaint,
        );
      }
    }

    // Parks
    final parkPaint = Paint()..color = const Color(0xFF132D26);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.04, size.height * 0.16, 128, 92),
        const Radius.circular(18),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.58, size.height * 0.56, 146, 118),
        const Radius.circular(22),
      ),
      parkPaint,
    );

    // River Seine ribbon
    final riverPath = Path()
      ..moveTo(-60, size.height * 0.68)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.54,
        size.width * 0.62,
        size.height * 0.38,
        size.width + 60,
        size.height * 0.22,
      );
    canvas.drawPath(
      riverPath,
      Paint()
        ..color = const Color(0xFF12324F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 42
        ..strokeCap = StrokeCap.round,
    );

    // City streets
    final minorRoad = Paint()
      ..color = const Color(0xFF233044)
      ..strokeWidth = 2.0;
    for (double x = -80; x < size.width + 120; x += 42) {
      canvas.drawLine(
        Offset(x, -120),
        Offset(x + 22, size.height + 120),
        minorRoad,
      );
    }
    for (double y = -120; y < size.height + 120; y += 42) {
      canvas.drawLine(
        Offset(-80, y),
        Offset(size.width + 80, y - 16),
        minorRoad,
      );
    }

    // Major boulevards
    final majorRoad = Paint()
      ..color = const Color(0xFF33445C)
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(-60, size.height * 0.34),
      Offset(size.width + 60, size.height * 0.42),
      majorRoad,
    );
    canvas.drawLine(
      Offset(size.width * 0.46, -100),
      Offset(size.width * 0.52, size.height + 120),
      majorRoad,
    );

    // Glowing emerald navigation route
    final routePath = Path()
      ..moveTo(size.width * 0.48, size.height + 60)
      ..lineTo(size.width * 0.49, size.height * 0.50)
      ..quadraticBezierTo(
        size.width * 0.49,
        size.height * 0.37,
        size.width * 0.68,
        size.height * 0.39,
      )
      ..lineTo(size.width + 40, size.height * 0.41);

    canvas.drawPath(
      routePath,
      Paint()
        ..color = const Color(0xFF10B981).withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      routePath,
      Paint()
        ..color = const Color(0xFF34D399)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.5
        ..strokeCap = StrokeCap.round,
    );

    // Crisp street/POI labels on the map (demonstrating legibility separation!)
    void drawLabel(String text, Offset pos, {Color? badgeColor}) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            color: Color(0xFFCBD5E1),
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final bgRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          pos.dx - 6,
          pos.dy - 3,
          tp.width + (badgeColor != null ? 20 : 12),
          tp.height + 6,
        ),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        bgRect,
        Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.85),
      );
      if (badgeColor != null) {
        canvas.drawCircle(
          Offset(pos.dx + 1, pos.dy + tp.height * 0.5),
          3.2,
          Paint()..color = badgeColor,
        );
        tp.paint(canvas, Offset(pos.dx + 8, pos.dy));
      } else {
        tp.paint(canvas, pos);
      }
    }

    drawLabel(
      'Jardin des Tuileries',
      Offset(size.width * 0.08, size.height * 0.22),
      badgeColor: const Color(0xFF34D399),
    );
    drawLabel(
      'Pont Neuf',
      Offset(size.width * 0.56, size.height * 0.44),
      badgeColor: const Color(0xFF38BDF8),
    );
    drawLabel(
      'Café de Flore',
      Offset(size.width * 0.14, size.height * 0.72),
      badgeColor: const Color(0xFFF59E0B),
    );
    drawLabel('Rue de Rivoli', Offset(size.width * 0.60, size.height * 0.28));

    canvas.restore();

    // Navigation puck at center
    final center = Offset(size.width * 0.5, size.height * 0.52);
    final pulse = 0.5 + 0.5 * math.sin(phase * math.pi * 6);
    canvas.drawCircle(
      center,
      16 + pulse * 14,
      Paint()
        ..color = const Color(
          0xFF34D399,
        ).withValues(alpha: 0.24 * (1 - pulse * 0.6)),
    );
    canvas.drawCircle(center, 10, Paint()..color = Colors.white);
    canvas.drawCircle(center, 6.5, Paint()..color = const Color(0xFF10B981));
  }

  @override
  bool shouldRepaint(covariant _DetailedCityMapPainter old) =>
      old.phase != phase;
}

// =============================================================================
// 03. EDITORIAL TRAVEL & STAY CARD (Airbnb / Apple App Store Today Card)
// =============================================================================

class TravelStayCardDemo extends StatelessWidget {
  const TravelStayCardDemo({
    super.key,
    required this.stayIndex,
    required this.phase,
    required this.liked,
    required this.onToggleLike,
  });

  final int stayIndex;
  final double phase;
  final bool liked;
  final VoidCallback onToggleLike;

  @override
  Widget build(BuildContext context) {
    final (
      photo,
      tint,
      location,
      title,
      rating,
      meta,
      price,
      lightText,
      ctaBg,
      ctaFg,
    ) = switch (stayIndex) {
      1 => (
        ShowcasePhotos.tromso,
        const Color(0xFF0B132B).withValues(alpha: 0.56),
        'TROMSØ, NORWAY',
        'Aurora Fjord Glasshouse',
        '4.98 (142)',
        '2 guests · Heated floor · Fjord view',
        '\$340',
        true,
        Colors.white,
        const Color(0xFF0F172A),
      ),
      2 => (
        ShowcasePhotos.zermatt,
        Colors.white.withValues(alpha: 0.62),
        'ZERMATT, SWITZERLAND',
        'Matterhorn Stone Chalet',
        '4.96 (98)',
        '4 guests · Ski-in · Fireplace',
        '\$460',
        false,
        const Color(0xFF0F172A),
        Colors.white,
      ),
      _ => (
        ShowcasePhotos.kyoto,
        const Color(0xFF2A140B).withValues(alpha: 0.54),
        'KYOTO, JAPAN',
        'Higashiyama Cedar Pavilion',
        '4.97 (184)',
        '2 guests · Private onsen · Tea garden',
        '\$285',
        true,
        const Color(0xFFF5E6D3),
        const Color(0xFF23120B),
      ),
    };

    final textColor = lightText ? Colors.white : const Color(0xFF0F172A);
    final subColor = textColor.withValues(alpha: 0.78);
    final kenBurns = 1.04 + 0.04 * math.sin(phase * math.pi * 2);

    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSoftEdgeBlur(
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          edges: [
            EdgeBlur.bottom(
              sizeFraction: 0.52,
              sigma: 26,
              tintColor: tint,
              vibrancy: 0.25,
            ),
          ],
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 420),
            child: Transform.scale(
              key: ValueKey<String>(photo),
              scale: kenBurns,
              child: Image.asset(
                photo,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
              ),
            ),
          ),
        ),

        // Top floating badges (Guest favorite + Like)
        Positioned(
          top: 16,
          left: 16,
          right: 16,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.42),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 12,
                      color: Color(0xFFFDE68A),
                    ),
                    SizedBox(width: 5),
                    Text(
                      'Guest favorite',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: onToggleLike,
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.4),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Icon(
                      liked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      size: 17,
                      color: liked ? const Color(0xFFFB7185) : Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Bottom crisp listing metadata over progressive blur
        Positioned(
          left: 20,
          right: 20,
          bottom: 20,
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 350),
            style: TextStyle(color: textColor),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      location,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: subColor,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.star_rounded, size: 14, color: textColor),
                    const SizedBox(width: 3),
                    Text(
                      rating,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    height: 1.12,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 5),
                Text(meta, style: TextStyle(fontSize: 12, color: subColor)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: price,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          TextSpan(
                            text: ' / night',
                            style: TextStyle(color: subColor, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 320),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: ctaBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Reserve',
                        style: TextStyle(
                          color: ctaFg,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// 04. REAL-TIME MESSAGING APP (SoftEdgeBackdrop Top Header + Bottom Composer)
// =============================================================================

class MessagingAppDemo extends StatelessWidget {
  const MessagingAppDemo({
    super.key,
    required this.phase,
    required this.blurEnabled,
  });

  final double phase;
  final bool blurEnabled;

  @override
  Widget build(BuildContext context) {
    const cycleH = 560.0;
    final shift = -((phase * cycleH) % cycleH);

    return ColoredBox(
      color: const Color(0xFF0A0B10),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Subtle ambient chat wallpaper
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF0D111C),
                  Color(0xFF0B0C12),
                  Color(0xFF141122),
                ],
              ),
            ),
          ),

          // Continuously scrolling realistic chat messages
          ClipRect(
            child: OverflowBox(
              alignment: Alignment.topCenter,
              maxHeight: double.infinity,
              child: Transform.translate(
                offset: Offset(0, shift),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int rep = 0; rep < 3; rep++) ...[
                        const _ChatTimeDivider('Today · 9:34 AM'),
                        const _ChatBubble(
                          text: 'Just checked into the Kyoto ryokan!',
                          isMe: false,
                        ),
                        const _ChatPhotoBubble(
                          photo: ShowcasePhotos.kyoto,
                          caption: 'Golden hour right outside the deck',
                          isMe: false,
                        ),
                        const _ChatBubble(
                          text: 'Whoa, that reflection looks unreal 😍',
                          isMe: true,
                          reaction: '❤️',
                        ),
                        const _ChatVoiceBubble(duration: '0:18', isMe: false),
                        const _ChatBubble(
                          text:
                              'Save me a spot for tea — landing in Osaka at 4pm.',
                          isMe: true,
                        ),
                        const _ChatPhotoBubble(
                          photo: ShowcasePhotos.coastal,
                          caption: 'Still dreaming of Amalfi last month',
                          isMe: true,
                        ),
                        const _ChatBubble(
                          text: 'Already booked the private onsen for 7pm ✨',
                          isMe: false,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Top floating contact header powered by SoftEdgeBackdrop.top
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 112,
            child: SoftEdgeBackdrop.top(
              enabled: blurEnabled,
              sigma: 24,
              vibrancy: 0.24,
              tintColor: const Color(0xFF0A0B10).withValues(alpha: 0.34),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const PhoneStatusBar(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 0),
                    child: Row(
                      children: [
                        const _CircleGlassIcon(Icons.chevron_left_rounded),
                        const SizedBox(width: 8),
                        Stack(
                          children: [
                            ClipOval(
                              child: Image.asset(
                                ShowcasePhotos.street,
                                width: 34,
                                height: 34,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF22C55E),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFF0A0B10),
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 9),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Maya Lin',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Active now',
                                style: TextStyle(
                                  color: Color(0xFF86EFAC),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const _CircleGlassIcon(Icons.videocam_rounded),
                        const SizedBox(width: 6),
                        const _CircleGlassIcon(Icons.call_rounded),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom floating composer powered by SoftEdgeBackdrop.bottom
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: 102,
            child: SoftEdgeBackdrop.bottom(
              enabled: blurEnabled,
              sigma: 24,
              vibrancy: 0.24,
              tintColor: const Color(0xFF0A0B10).withValues(alpha: 0.36),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          const _CircleGlassIcon(Icons.add_rounded),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              height: 36,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF181922,
                                ).withValues(alpha: 0.88),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.14),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    'Message Maya...',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.45,
                                      ),
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  const Spacer(),
                                  Icon(
                                    Icons.mic_none_rounded,
                                    size: 17,
                                    color: Colors.white.withValues(alpha: 0.65),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 32,
                            height: 32,
                            decoration: const BoxDecoration(
                              color: Color(0xFF3B82F6),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.arrow_upward_rounded,
                              size: 17,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const _HomeIndicator(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatTimeDivider extends StatelessWidget {
  const _ChatTimeDivider(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Text(
        label,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.4),
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.text, required this.isMe, this.reaction});

  final String text;
  final bool isMe;
  final String? reaction;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              constraints: const BoxConstraints(maxWidth: 215),
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
              decoration: BoxDecoration(
                color: isMe ? const Color(0xFF2563EB) : const Color(0xFF1F222E),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isMe ? 18 : 5),
                  bottomRight: Radius.circular(isMe ? 5 : 18),
                ),
              ),
              child: Text(
                text,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  height: 1.32,
                ),
              ),
            ),
            if (reaction != null)
              Positioned(
                left: -8,
                top: -8,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF18181B),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Text(reaction!, style: const TextStyle(fontSize: 10)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ChatPhotoBubble extends StatelessWidget {
  const _ChatPhotoBubble({
    required this.photo,
    required this.caption,
    required this.isMe,
  });

  final String photo;
  final String caption;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        width: 196,
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFF1D4ED8) : const Color(0xFF1F222E),
          borderRadius: BorderRadius.circular(18),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.asset(photo, width: 196, height: 112, fit: BoxFit.cover),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
              child: Text(
                caption,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatVoiceBubble extends StatelessWidget {
  const _ChatVoiceBubble({required this.duration, required this.isMe});
  final String duration;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    const bars = [
      6.0,
      12.0,
      18.0,
      10.0,
      16.0,
      20.0,
      11.0,
      15.0,
      8.0,
      13.0,
      7.0,
    ];
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1F222E),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 6),
            for (final h in bars)
              Container(
                width: 2.5,
                height: h,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            const SizedBox(width: 8),
            Text(
              duration,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.65),
                fontSize: 10.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 05. REAL iOS PHOTOS GALLERY (Used by Split Comparison & Playground)
// =============================================================================

class RealPhotosGalleryContent extends StatelessWidget {
  const RealPhotosGalleryContent({super.key, required this.phase});
  final double phase;

  static const _tiles = <(String, String, String?)>[
    (ShowcasePhotos.kyoto, 'Kyoto', '0:14'),
    (ShowcasePhotos.coastal, 'Amalfi', null),
    (ShowcasePhotos.tromso, 'Tromsø', 'LIVE'),
    (ShowcasePhotos.street, 'Shibuya', '0:28'),
    (ShowcasePhotos.zermatt, 'Zermatt', null),
    (ShowcasePhotos.coastal, 'Positano', 'LIVE'),
  ];

  @override
  Widget build(BuildContext context) {
    const rowH = 144.0;
    const rows = 3;
    const cycleH = rows * (rowH + 8) + 34;
    final shift = -((phase * cycleH) % cycleH);

    return ColoredBox(
      color: const Color(0xFF0A0A0E),
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: double.infinity,
          child: Transform.translate(
            offset: Offset(0, shift),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (int rep = 0; rep < 3; rep++) ...[
                    const Padding(
                      padding: EdgeInsets.fromLTRB(4, 8, 4, 8),
                      child: Row(
                        children: [
                          Text(
                            'December 2026',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                          ),
                          Spacer(),
                          Text(
                            'Kyoto & Alps',
                            style: TextStyle(
                              color: Color(0xFF9CA3AF),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (int r = 0; r < rows; r++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(
                              flex: r.isEven ? 6 : 5,
                              child: _PhotoGridCard(
                                photo: _tiles[r * 2].$1,
                                label: _tiles[r * 2].$2,
                                badge: _tiles[r * 2].$3,
                                height: rowH,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: r.isEven ? 5 : 6,
                              child: _PhotoGridCard(
                                photo: _tiles[r * 2 + 1].$1,
                                label: _tiles[r * 2 + 1].$2,
                                badge: _tiles[r * 2 + 1].$3,
                                height: rowH,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoGridCard extends StatelessWidget {
  const _PhotoGridCard({
    required this.photo,
    required this.label,
    required this.badge,
    required this.height,
  });

  final String photo;
  final String label;
  final String? badge;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(photo, fit: BoxFit.cover),
            Positioned(
              left: 8,
              bottom: 7,
              child: Text(
                label,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  shadows: [
                    Shadow(
                      color: Colors.black.withValues(alpha: 0.7),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
            ),
            if (badge != null)
              Positioned(
                top: 7,
                right: 7,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.52),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 06. PRO CAMERA / LIVE VIDEO VIEWFINDER HUD (SoftEdgeBackdrop over Live Media)
// =============================================================================

class ProCameraHudDemo extends StatelessWidget {
  const ProCameraHudDemo({
    super.key,
    required this.phase,
    required this.blurEnabled,
  });

  final double phase;
  final bool blurEnabled;

  @override
  Widget build(BuildContext context) {
    // Gentle handheld pan/zoom simulating live CameraPreview / VideoPlayer.
    final panX = math.sin(phase * math.pi * 2) * 16;
    final panY = math.cos(phase * math.pi * 2) * 10;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Live panning viewfinder scene
        Transform.translate(
          offset: Offset(panX, panY),
          child: Transform.scale(
            scale: 1.14,
            child: Image.asset(ShowcasePhotos.street, fit: BoxFit.cover),
          ),
        ),

        // Subtle rule-of-thirds viewfinder grid + focus reticle
        IgnorePointer(child: CustomPaint(painter: _CameraGridPainter(phase))),

        // Top pro telemetry HUD backed by SoftEdgeBackdrop.top
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 116,
          child: SoftEdgeBackdrop.top(
            enabled: blurEnabled,
            sigma: 22,
            vibrancy: 0.18,
            tintColor: Colors.black.withValues(alpha: 0.28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const PhoneStatusBar(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(
                    children: [
                      const _HudSpecChip('RAW'),
                      const SizedBox(width: 6),
                      const _HudSpecChip('4K 60'),
                      const Spacer(),
                      Text(
                        'f/1.8 · 1/250s · ISO 100',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.92),
                          fontSize: 10.5,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Bottom camera controls backed by SoftEdgeBackdrop.bottom
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          height: 162,
          child: SoftEdgeBackdrop.bottom(
            enabled: blurEnabled,
            sigma: 24,
            vibrancy: 0.2,
            tintColor: Colors.black.withValues(alpha: 0.34),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Zoom lens pills
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (final (label, active) in const [
                          ('.5', false),
                          ('1×', true),
                          ('2', false),
                          ('5', false),
                        ])
                          Container(
                            width: 28,
                            height: 28,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: active
                                  ? const Color(
                                      0xFFFACC15,
                                    ).withValues(alpha: 0.24)
                                  : Colors.black.withValues(alpha: 0.38),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: active
                                    ? const Color(0xFFFACC15)
                                    : Colors.white.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                label,
                                style: TextStyle(
                                  color: active
                                      ? const Color(0xFFFDE047)
                                      : Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Camera mode strip
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'CINEMATIC',
                          style: TextStyle(
                            color: Colors.white60,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                          ),
                        ),
                        SizedBox(width: 14),
                        Text(
                          'PHOTO',
                          style: TextStyle(
                            color: Color(0xFFFDE047),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                          ),
                        ),
                        SizedBox(width: 14),
                        Text(
                          'PORTRAIT',
                          style: TextStyle(
                            color: Colors.white60,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Shutter row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            ShowcasePhotos.coastal,
                            width: 40,
                            height: 40,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Container(
                          width: 58,
                          height: 58,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        const _CircleGlassIcon(Icons.cameraswitch_rounded),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const _HomeIndicator(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HudSpecChip extends StatelessWidget {
  const _HudSpecChip(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _CameraGridPainter extends CustomPainter {
  const _CameraGridPainter(this.phase);
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..strokeWidth = 0.8;
    canvas.drawLine(
      Offset(size.width / 3, 0),
      Offset(size.width / 3, size.height),
      p,
    );
    canvas.drawLine(
      Offset(size.width * 2 / 3, 0),
      Offset(size.width * 2 / 3, size.height),
      p,
    );
    canvas.drawLine(
      Offset(0, size.height / 3),
      Offset(size.width, size.height / 3),
      p,
    );
    canvas.drawLine(
      Offset(0, size.height * 2 / 3),
      Offset(size.width, size.height * 2 / 3),
      p,
    );

    // Subtle animated yellow AF focus box
    final pulse = 0.85 + 0.15 * math.sin(phase * math.pi * 4);
    final box = Rect.fromCenter(
      center: Offset(size.width * 0.54, size.height * 0.46),
      width: 58 * pulse,
      height: 58 * pulse,
    );
    canvas.drawRect(
      box,
      Paint()
        ..color = const Color(0xFFFACC15).withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _CameraGridPainter old) => old.phase != phase;
}
