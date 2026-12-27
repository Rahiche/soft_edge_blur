import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Continuously drifting colorful editorial list used in Chapters 0, 1, and 2.
class DriftingFeedContent extends StatelessWidget {
  const DriftingFeedContent({
    super.key,
    required this.phase,
    this.compact = false,
  });

  /// Continuous animation phase (`0.0..1.0`).
  final double phase;
  final bool compact;

  static const _items = <(String, String, Color, Color)>[
    (
      'Ambient Light',
      'Spatial Audio · 4:12',
      Color(0xFFE05246),
      Color(0xFF9F2B47),
    ),
    ('Glass Horizon', 'Chroma · 3:48', Color(0xFFD97706), Color(0xFF92400E)),
    (
      'Quiet Meadow',
      'Field Notes · 5:04',
      Color(0xFF65A30D),
      Color(0xFF166534),
    ),
    ('Deep Current', 'Oceanic · 3:29', Color(0xFF0891B2), Color(0xFF155E75)),
    ('Northern Glow', 'Aurora · 4:51', Color(0xFF4F46E5), Color(0xFF312E81)),
    ('Velvet Dusk', 'Nocturne · 3:15', Color(0xFF9333EA), Color(0xFF581C87)),
    ('Warm Cedar', 'Acoustic · 4:33', Color(0xFFDB2777), Color(0xFF831843)),
    ('Solar Drift', 'Analog · 3:57', Color(0xFFEA580C), Color(0xFF7C2D12)),
  ];

  @override
  Widget build(BuildContext context) {
    final itemH = compact ? 64.0 : 80.0;
    final cycleH = _items.length * (itemH + 10.0);
    final shift = -((phase * cycleH) % cycleH);

    return ColoredBox(
      color: const Color(0xFF0E0E12),
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: double.infinity,
          child: Transform.translate(
            offset: Offset(0, shift),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int repeat = 0; repeat < 3; repeat++)
                  for (int i = 0; i < _items.length; i++)
                    _FeedTile(
                      index: i + 1,
                      title: _items[i].$1,
                      subtitle: _items[i].$2,
                      start: _items[i].$3,
                      end: _items[i].$4,
                      height: itemH,
                      compact: compact,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedTile extends StatelessWidget {
  const _FeedTile({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.start,
    required this.end,
    required this.height,
    required this.compact,
  });

  final int index;
  final String title;
  final String subtitle;
  final Color start;
  final Color end;
  final double height;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(compact ? 14 : 18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [start, end],
        ),
      ),
      child: Row(
        children: [
          Container(
            width: compact ? 36 : 44,
            height: compact ? 36 : 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(compact ? 10 : 12),
            ),
            child: Center(
              child: Text(
                '0$index',
                style: TextStyle(
                  color: end,
                  fontWeight: FontWeight.w800,
                  fontSize: compact ? 13 : 15,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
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
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: compact ? 14 : 15.5,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: compact ? 11.5 : 12.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Drifting vivid photo-tile gallery for Chapter 2 (`SoftEdgeBackdrop`).
class DriftingGalleryContent extends StatelessWidget {
  const DriftingGalleryContent({super.key, required this.phase});
  final double phase;

  static const _palettes = <(Color, Color, Color)>[
    (Color(0xFF06B6D4), Color(0xFF2563EB), Color(0xFFE0F2FE)),
    (Color(0xFFF97316), Color(0xFFDC2626), Color(0xFFFEF3C7)),
    (Color(0xFF8B5CF6), Color(0xFFEC4899), Color(0xFFFCE7F3)),
    (Color(0xFF10B981), Color(0xFF0F766E), Color(0xFFD1FAE5)),
    (Color(0xFFEAB308), Color(0xFFEA580C), Color(0xFFFEF9C3)),
    (Color(0xFF3B82F6), Color(0xFF4F46E5), Color(0xFFDBEAFE)),
  ];

  @override
  Widget build(BuildContext context) {
    const rowH = 148.0;
    const rows = 6;
    const cycleH = rows * (rowH + 10);
    final shift = -((phase * cycleH) % cycleH);

    return ColoredBox(
      color: const Color(0xFF0B0C10),
      child: ClipRect(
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
                  for (int rep = 0; rep < 3; rep++)
                    for (int r = 0; r < rows; r++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: _ArtworkTile(
                                seed: r * 2,
                                palette: _palettes[(r * 2) % _palettes.length],
                                height: rowH,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _ArtworkTile(
                                seed: r * 2 + 1,
                                palette:
                                    _palettes[(r * 2 + 1) % _palettes.length],
                                height: rowH,
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ArtworkTile extends StatelessWidget {
  const _ArtworkTile({
    required this.seed,
    required this.palette,
    required this.height,
  });

  final int seed;
  final (Color, Color, Color) palette;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: height,
        child: CustomPaint(
          painter: _MiniAbstractPainter(seed: seed, palette: palette),
        ),
      ),
    );
  }
}

class _MiniAbstractPainter extends CustomPainter {
  const _MiniAbstractPainter({required this.seed, required this.palette});
  final int seed;
  final (Color, Color, Color) palette;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.$1, palette.$2],
        ).createShader(rect),
    );

    final sunPos = Offset(
      size.width * (0.28 + (seed % 3) * 0.22),
      size.height * (0.3 + (seed % 2) * 0.18),
    );
    canvas.drawCircle(
      sunPos,
      size.width * 0.28,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                palette.$3.withValues(alpha: 0.85),
                palette.$3.withValues(alpha: 0.0),
              ],
            ).createShader(
              Rect.fromCircle(center: sunPos, radius: size.width * 0.32),
            ),
    );

    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * (0.62 + (seed % 2) * 0.08))
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * (0.45 + (seed % 3) * 0.07),
        size.width,
        size.height * 0.68,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      path,
      Paint()..color = Colors.black.withValues(alpha: 0.26),
    );
  }

  @override
  bool shouldRepaint(covariant _MiniAbstractPainter old) =>
      old.seed != seed || old.palette != palette;
}

/// Procedural architectural dusk landscape for Chapter 3 (Editorial Card).
class EditorialCardArtwork extends StatelessWidget {
  const EditorialCardArtwork({
    super.key,
    required this.moodIndex,
    required this.phase,
  });

  final int moodIndex;
  final double phase;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _EditorialLandscapePainter(moodIndex: moodIndex, phase: phase),
      child: const SizedBox.expand(),
    );
  }
}

class _EditorialLandscapePainter extends CustomPainter {
  const _EditorialLandscapePainter({
    required this.moodIndex,
    required this.phase,
  });

  final int moodIndex;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final (
      skyTop,
      skyMid,
      skyLow,
      sunColor,
      hillA,
      hillB,
    ) = switch (moodIndex) {
      1 => (
        const Color(0xFF0F172A),
        const Color(0xFF1E3A8A),
        const Color(0xFF6366F1),
        const Color(0xFFE0E7FF),
        const Color(0xFF1E1B4B),
        const Color(0xFF0B1026),
      ),
      2 => (
        const Color(0xFFCBD5E1),
        const Color(0xFF94A3B8),
        const Color(0xFFF8FAFC),
        const Color(0xFFFFFFFF),
        const Color(0xFF475569),
        const Color(0xFF1E293B),
      ),
      _ => (
        const Color(0xFF3B1D36),
        const Color(0xFFC2593F),
        const Color(0xFFF5B971),
        const Color(0xFFFFF4D6),
        const Color(0xFF5A2B29),
        const Color(0xFF28131A),
      ),
    };

    // Sky
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [skyTop, skyMid, skyLow],
          stops: const [0.0, 0.45, 0.78],
        ).createShader(rect),
    );

    // Subtle floating sun/moon orb
    final sunY = size.height * (0.36 + 0.025 * math.sin(phase * math.pi * 2));
    final sunCenter = Offset(size.width * 0.56, sunY);
    canvas.drawCircle(
      sunCenter,
      size.width * 0.34,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                sunColor.withValues(alpha: 0.72),
                sunColor.withValues(alpha: 0.0),
              ],
            ).createShader(
              Rect.fromCircle(center: sunCenter, radius: size.width * 0.34),
            ),
    );
    canvas.drawCircle(
      sunCenter,
      size.width * 0.11,
      Paint()..color = sunColor.withValues(alpha: 0.92),
    );

    // Distant ridge
    final ridge1 = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.58)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.46,
        size.width * 0.55,
        size.height * 0.62,
        size.width,
        size.height * 0.50,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(ridge1, Paint()..color = hillA.withValues(alpha: 0.78));

    // Minimalist architectural pavilion silhouette
    final houseX = size.width * 0.26;
    final houseY = size.height * 0.56;
    canvas.drawRect(
      Rect.fromLTWH(houseX, houseY, size.width * 0.34, size.height * 0.11),
      Paint()..color = hillB,
    );
    // Warm lit window slits
    canvas.drawRect(
      Rect.fromLTWH(
        houseX + size.width * 0.05,
        houseY + size.height * 0.032,
        size.width * 0.11,
        size.height * 0.032,
      ),
      Paint()..color = sunColor.withValues(alpha: 0.85),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        houseX + size.width * 0.20,
        houseY + size.height * 0.032,
        size.width * 0.08,
        size.height * 0.032,
      ),
      Paint()..color = sunColor.withValues(alpha: 0.65),
    );

    // Foreground dune
    final ridge2 = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.67)
      ..cubicTo(
        size.width * 0.35,
        size.height * 0.60,
        size.width * 0.68,
        size.height * 0.74,
        size.width,
        size.height * 0.64,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(ridge2, Paint()..color = hillB);
  }

  @override
  bool shouldRepaint(covariant _EditorialLandscapePainter old) =>
      old.moodIndex != moodIndex || old.phase != phase;
}

/// Drifting minimalist dark-mode vector city map for Chapter 4 (Four Edges).
class DriftingVectorMap extends StatelessWidget {
  const DriftingVectorMap({super.key, required this.phase});
  final double phase;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _VectorMapPainter(phase),
      child: const SizedBox.expand(),
    );
  }
}

class _VectorMapPainter extends CustomPainter {
  const _VectorMapPainter(this.phase);
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = const Color(0xFF0E131A));

    final dx = math.sin(phase * math.pi * 2) * 34;
    final dy = math.cos(phase * math.pi * 2) * 26;

    canvas.save();
    canvas.translate(dx, dy);

    // Parks
    final parkPaint = Paint()..color = const Color(0xFF132A24);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.06, size.height * 0.12, 130, 100),
        const Radius.circular(22),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.62, size.height * 0.60, 150, 120),
        const Radius.circular(26),
      ),
      parkPaint,
    );

    // River ribbon
    final riverPath = Path()
      ..moveTo(-60, size.height * 0.72)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.56,
        size.width * 0.58,
        size.height * 0.34,
        size.width + 60,
        size.height * 0.18,
      );
    canvas.drawPath(
      riverPath,
      Paint()
        ..color = const Color(0xFF13304A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 44
        ..strokeCap = StrokeCap.round,
    );

    // Fine city grid streets
    final minorRoad = Paint()
      ..color = const Color(0xFF1E293B)
      ..strokeWidth = 2.0;
    for (double x = -80; x < size.width + 120; x += 38) {
      canvas.drawLine(
        Offset(x, -80),
        Offset(x + 28, size.height + 80),
        minorRoad,
      );
    }
    for (double y = -80; y < size.height + 120; y += 38) {
      canvas.drawLine(
        Offset(-80, y),
        Offset(size.width + 80, y - 22),
        minorRoad,
      );
    }

    // Arterial avenues
    final majorRoad = Paint()
      ..color = const Color(0xFF334155)
      ..strokeWidth = 5.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(-60, size.height * 0.35),
      Offset(size.width + 60, size.height * 0.44),
      majorRoad,
    );
    canvas.drawLine(
      Offset(size.width * 0.42, -60),
      Offset(size.width * 0.52, size.height + 60),
      majorRoad,
    );

    // Highlighted emerald route
    final routePath = Path()
      ..moveTo(size.width * 0.18, size.height * 0.78)
      ..quadraticBezierTo(
        size.width * 0.44,
        size.height * 0.46,
        size.width * 0.78,
        size.height * 0.24,
      );
    canvas.drawPath(
      routePath,
      Paint()
        ..color = const Color(0xFF34D399)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();

    // Pulsing center beacon
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final pulse = 0.5 + 0.5 * math.sin(phase * math.pi * 6);
    canvas.drawCircle(
      center,
      14 + pulse * 14,
      Paint()
        ..color = const Color(
          0xFF34D399,
        ).withValues(alpha: 0.22 * (1 - pulse * 0.6)),
    );
    canvas.drawCircle(center, 8, Paint()..color = Colors.white);
    canvas.drawCircle(center, 5.5, Paint()..color = const Color(0xFF10B981));
  }

  @override
  bool shouldRepaint(covariant _VectorMapPainter old) => old.phase != phase;
}

/// Vivid geometric editorial canvas for Chapter 5 (Interactive Playground).
class PlaygroundCanvas extends StatelessWidget {
  const PlaygroundCanvas({super.key, required this.phase});
  final double phase;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PlaygroundPainter(phase),
      child: const SizedBox.expand(),
    );
  }
}

class _PlaygroundPainter extends CustomPainter {
  const _PlaygroundPainter(this.phase);
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF0D0E14),
    );

    final orbs = [
      (0.28, 0.24, 0.42, const Color(0xFF6366F1)),
      (0.74, 0.36, 0.38, const Color(0xFFEC4899)),
      (0.45, 0.72, 0.46, const Color(0xFF06B6D4)),
    ];
    for (int i = 0; i < orbs.length; i++) {
      final (bx, by, rad, col) = orbs[i];
      final cx =
          size.width * (bx + 0.08 * math.sin(phase * math.pi * 2 + i * 2.1));
      final cy =
          size.height * (by + 0.06 * math.cos(phase * math.pi * 2 + i * 1.7));
      final r = size.width * rad;
      canvas.drawCircle(
        Offset(cx, cy),
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [col.withValues(alpha: 0.75), col.withValues(alpha: 0.0)],
          ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)),
      );
    }

    // Crisp horizontal typographic stripes so blur falloff is super legible
    final linePaint = Paint()..color = Colors.white.withValues(alpha: 0.16);
    final shift = (phase * 120) % 40;
    for (double y = -40 + shift; y < size.height + 40; y += 40) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(24, y, size.width - 48, 22),
          const Radius.circular(8),
        ),
        linePaint,
      );
      canvas.drawCircle(
        Offset(38, y + 11),
        5,
        Paint()..color = Colors.white.withValues(alpha: 0.65),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PlaygroundPainter old) => old.phase != phase;
}
