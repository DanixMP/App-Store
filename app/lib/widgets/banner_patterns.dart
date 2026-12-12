import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Banner pattern families available in the banner studio.
enum BannerPattern {
  waves,
  dots,
  grid,
  stripes,
  arches,
  checkers,
  confetti,
  rings,
}

/// A fixed palette used to paint a banner. Palettes are absolute colors rather
/// than theme colors because banners are rendered to an image once and shared
/// with classmates.
@immutable
class BannerPalette {
  const BannerPalette({
    required this.id,
    required this.background,
    required this.primary,
    required this.secondary,
    required this.accent,
  });

  final String id;
  final Color background;
  final Color primary;
  final Color secondary;
  final Color accent;

  static const meadow = BannerPalette(
    id: 'meadow',
    background: Color(0xFFEAF0E6),
    primary: Color(0xFF46664B),
    secondary: Color(0xFF9FB99B),
    accent: Color(0xFFD9B65A),
  );
  static const tide = BannerPalette(
    id: 'tide',
    background: Color(0xFFE6EEF5),
    primary: Color(0xFF2E5E8A),
    secondary: Color(0xFF90B7D6),
    accent: Color(0xFFE2B15E),
  );
  static const dusk = BannerPalette(
    id: 'dusk',
    background: Color(0xFFEDE8F5),
    primary: Color(0xFF55407C),
    secondary: Color(0xFFA994C9),
    accent: Color(0xFFE2AFA6),
  );
  static const clay = BannerPalette(
    id: 'clay',
    background: Color(0xFFF4E9E1),
    primary: Color(0xFF8A5138),
    secondary: Color(0xFFC99B82),
    accent: Color(0xFFE3B56F),
  );
  static const moss = BannerPalette(
    id: 'moss',
    background: Color(0xFFECEFE3),
    primary: Color(0xFF4C5A31),
    secondary: Color(0xFFA3AF7C),
    accent: Color(0xFFD9C27A),
  );
  static const ink = BannerPalette(
    id: 'ink',
    background: Color(0xFF212529),
    primary: Color(0xFFF1F3F5),
    secondary: Color(0xFFADB5BD),
    accent: Color(0xFF8FB8DE),
  );
  static const rose = BannerPalette(
    id: 'rose',
    background: Color(0xFFF7E9EC),
    primary: Color(0xFF8B425B),
    secondary: Color(0xFFD4A0B0),
    accent: Color(0xFFE8C08A),
  );
  static const citrus = BannerPalette(
    id: 'citrus',
    background: Color(0xFFFAF1DD),
    primary: Color(0xFF7B5B16),
    secondary: Color(0xFFD5B44F),
    accent: Color(0xFFE58C5A),
  );

  static const values = <BannerPalette>[
    meadow,
    tide,
    dusk,
    clay,
    moss,
    ink,
    rose,
    citrus,
  ];

  @override
  bool operator ==(Object other) => other is BannerPalette && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// One complete banner recipe: a pattern, a palette, and a variation seed.
@immutable
class BannerDesign {
  const BannerDesign({
    required this.pattern,
    required this.palette,
    this.seed = 0,
  });

  final BannerPattern pattern;
  final BannerPalette palette;
  final int seed;

  BannerDesign copyWith({
    BannerPattern? pattern,
    BannerPalette? palette,
    int? seed,
  }) => BannerDesign(
    pattern: pattern ?? this.pattern,
    palette: palette ?? this.palette,
    seed: seed ?? this.seed,
  );

  /// A pleasant starting point for a profile that has no banner yet.
  factory BannerDesign.suggested(int memberId) {
    final seed = memberId.abs();
    final patterns = BannerPattern.values;
    final palettes = BannerPalette.values;
    return BannerDesign(
      pattern: patterns[seed % patterns.length],
      palette: palettes[(seed * 3 + 5) % palettes.length],
      seed: seed,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is BannerDesign &&
      other.pattern == pattern &&
      other.palette == palette &&
      other.seed == seed;

  @override
  int get hashCode => Object.hash(pattern, palette, seed);
}

const bannerPresets = <BannerDesign>[
  BannerDesign(
    pattern: BannerPattern.waves,
    palette: BannerPalette.tide,
    seed: 11,
  ),
  BannerDesign(
    pattern: BannerPattern.dots,
    palette: BannerPalette.meadow,
    seed: 4,
  ),
  BannerDesign(
    pattern: BannerPattern.grid,
    palette: BannerPalette.ink,
    seed: 7,
  ),
  BannerDesign(
    pattern: BannerPattern.stripes,
    palette: BannerPalette.clay,
    seed: 3,
  ),
  BannerDesign(
    pattern: BannerPattern.arches,
    palette: BannerPalette.dusk,
    seed: 5,
  ),
  BannerDesign(
    pattern: BannerPattern.checkers,
    palette: BannerPalette.moss,
    seed: 2,
  ),
  BannerDesign(
    pattern: BannerPattern.confetti,
    palette: BannerPalette.rose,
    seed: 9,
  ),
  BannerDesign(
    pattern: BannerPattern.rings,
    palette: BannerPalette.citrus,
    seed: 6,
  ),
];

/// Paints [design] using the full canvas. Shared by the live preview and the
/// PNG export, so what the person approves is what gets uploaded.
class BannerPatternPainter extends CustomPainter {
  const BannerPatternPainter(this.design);

  final BannerDesign design;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final palette = design.palette;
    canvas.drawRect(Offset.zero & size, _fill(palette.background));

    switch (design.pattern) {
      case BannerPattern.waves:
        _waves(canvas, size, palette);
      case BannerPattern.dots:
        _dots(canvas, size, palette);
      case BannerPattern.grid:
        _grid(canvas, size, palette);
      case BannerPattern.stripes:
        _stripes(canvas, size, palette);
      case BannerPattern.arches:
        _arches(canvas, size, palette);
      case BannerPattern.checkers:
        _checkers(canvas, size, palette);
      case BannerPattern.confetti:
        _confetti(canvas, size, palette);
      case BannerPattern.rings:
        _rings(canvas, size, palette);
    }
    canvas.restore();
  }

  void _waves(Canvas canvas, Size size, BannerPalette palette) {
    final w = size.width;
    final h = size.height;
    canvas.drawCircle(
      Offset(w * 0.84, h * 0.22),
      h * 0.18,
      _fill(palette.accent, 0.38),
    );

    Path band(double baseline, double amplitude, double phase) {
      final path = Path()..moveTo(0, baseline);
      for (var x = 0.0; x <= w; x += math.max(1.0, w / 64)) {
        final y =
            baseline +
            math.sin((x / w) * math.pi * 2 * 1.35 + phase) * amplitude;
        path.lineTo(x, y);
      }
      path
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      return path;
    }

    canvas.drawPath(
      band(h * 0.72, h * 0.09, design.seed * 0.15),
      _fill(palette.secondary, 0.55),
    );
    canvas.drawPath(
      band(h * 0.86, h * 0.07, design.seed * 0.15 + 1.2),
      _fill(palette.primary, 0.28),
    );

    for (var bandIndex = 0; bandIndex < 3; bandIndex++) {
      final baseline = h * (0.3 + 0.14 * bandIndex);
      final path = Path()..moveTo(0, baseline);
      for (var x = 0.0; x <= w; x += math.max(1.0, w / 64)) {
        final y =
            baseline +
            math.sin(
                  (x / w) * math.pi * 2 * 1.35 +
                      design.seed * 0.15 +
                      bandIndex * 0.9,
                ) *
                h *
                0.035;
        path.lineTo(x, y);
      }
      canvas.drawPath(
        path,
        _stroke(
          bandIndex.isEven ? palette.primary : palette.accent,
          math.max(1.5, h * 0.012),
          bandIndex.isEven ? 0.55 : 0.45,
        ),
      );
    }
  }

  void _dots(Canvas canvas, Size size, BannerPalette palette) {
    final w = size.width;
    final h = size.height;
    canvas.drawCircle(
      Offset(w * 0.86, h * 0.2),
      h * 0.42,
      _fill(palette.accent, 0.2),
    );
    canvas.drawCircle(
      Offset(w * 0.08, h * 0.92),
      h * 0.3,
      _fill(palette.secondary, 0.28),
    );

    final gap = h / 4.2;
    final baseRadius = h * 0.026;
    var index = 0;
    for (var y = gap * 0.4; y < h; y += gap) {
      for (var x = gap * 0.4; x < w; x += gap) {
        final jitter = math.sin((index + design.seed) * 1.7) * h * 0.012;
        final radius = (baseRadius + jitter).clamp(1.0, baseRadius * 2.4);
        final color = [
          palette.primary,
          palette.secondary,
          palette.accent,
        ][(index + design.seed) % 3];
        canvas.drawCircle(Offset(x + jitter, y), radius, _fill(color, 0.62));
        index++;
      }
    }
  }

  void _grid(Canvas canvas, Size size, BannerPalette palette) {
    final w = size.width;
    final h = size.height;
    final line = math.max(1.0, h * 0.004);
    for (var x = 0.0; x <= w; x += w / 14) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, h),
        _stroke(palette.primary, line, 0.2),
      );
    }
    for (var y = 0.0; y <= h; y += h / 6) {
      canvas.drawLine(
        Offset(0, y),
        Offset(w, y),
        _stroke(palette.primary, line, 0.2),
      );
    }

    canvas.save();
    canvas.translate(w * 0.72, h * 0.3);
    canvas.rotate(-0.42);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: w * 0.46, height: h * 0.16),
        Radius.circular(h * 0.08),
      ),
      _fill(palette.accent, 0.55),
    );
    canvas.restore();

    canvas.drawCircle(
      Offset(w * 0.14, h * 0.8),
      h * 0.1,
      _fill(palette.secondary, 0.72),
    );
  }

  void _stripes(Canvas canvas, Size size, BannerPalette palette) {
    final w = size.width;
    final h = size.height;
    final stripe = h * 0.16;
    final gap = h * 0.14;
    final extent = math.sqrt(w * w + h * h);

    canvas.save();
    canvas.translate(w / 2, h / 2);
    canvas.rotate(-0.5);
    var index = 0;
    for (var x = -extent; x < extent; x += stripe + gap) {
      final accent = index % 4 == 0;
      final color = accent
          ? palette.accent
          : (index.isEven ? palette.primary : palette.secondary);
      canvas.drawRect(
        Rect.fromLTWH(x, -extent / 2, stripe, extent),
        _fill(color, accent ? 0.55 : 0.26),
      );
      index++;
    }
    canvas.restore();

    canvas.drawCircle(
      Offset(w * 0.86, h * 0.18),
      h * 0.2,
      _fill(palette.background, 0.35),
    );
  }

  void _arches(Canvas canvas, Size size, BannerPalette palette) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.95, h * 1.06);
    for (var index = 0; index < 7; index++) {
      final radius = h * (0.22 + index * 0.16);
      final color = [
        palette.primary,
        palette.secondary,
        palette.accent,
      ][index % 3];
      canvas.drawCircle(
        center,
        radius,
        _stroke(color, math.max(2.0, h * 0.035), index.isEven ? 0.55 : 0.35),
      );
    }
    canvas.drawCircle(
      Offset(w * 0.15, h * 0.22),
      h * 0.09,
      _fill(palette.accent, 0.5),
    );
    canvas.drawCircle(
      Offset(w * 0.28, h * 0.34),
      h * 0.04,
      _fill(palette.primary, 0.5),
    );
  }

  void _checkers(Canvas canvas, Size size, BannerPalette palette) {
    final w = size.width;
    final h = size.height;
    final cell = h / 4;
    var row = 0;
    for (var y = 0.0; y < h; y += cell) {
      var column = 0;
      for (var x = 0.0; x < w; x += cell) {
        if ((row + column).isEven) {
          canvas.drawRect(
            Rect.fromLTWH(x, y, cell, cell),
            _fill(palette.primary, 0.12),
          );
        }
        column++;
      }
      row++;
    }
    canvas.drawCircle(
      Offset(w * 0.18, h * 0.76),
      h * 0.16,
      _fill(palette.accent, 0.55),
    );
    canvas.drawCircle(
      Offset(w * 0.84, h * 0.2),
      h * 0.22,
      _fill(palette.secondary, 0.45),
    );
  }

  void _confetti(Canvas canvas, Size size, BannerPalette palette) {
    final w = size.width;
    final h = size.height;
    canvas.drawCircle(
      Offset(w * 0.72, h * 0.3),
      h * 0.34,
      _fill(palette.accent, 0.18),
    );
    final random = math.Random(design.seed * 7919 + 13);
    for (var index = 0; index < 44; index++) {
      final x = random.nextDouble() * w;
      final y = random.nextDouble() * h;
      final color = [
        palette.primary,
        palette.secondary,
        palette.accent,
      ][index % 3];
      final length = h * (0.018 + random.nextDouble() * 0.03);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(random.nextDouble() * math.pi);
      if (index % 3 == 0) {
        canvas.drawCircle(Offset.zero, length * 0.5, _fill(color, 0.65));
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: length,
              height: length * 0.45,
            ),
            Radius.circular(length * 0.2),
          ),
          _fill(color, 0.65),
        );
      }
      canvas.restore();
    }
  }

  void _rings(Canvas canvas, Size size, BannerPalette palette) {
    final w = size.width;
    final h = size.height;
    final radius = h * 0.13;
    var row = 0;
    for (var y = radius * 1.4; y < h + radius; y += radius * 1.9) {
      var x = row.isEven ? radius * 1.2 : 0.0;
      for (; x < w + radius; x += radius * 2.2) {
        canvas.drawCircle(
          Offset(x, y),
          radius,
          _stroke(palette.primary, math.max(1.5, h * 0.012), 0.38),
        );
      }
      row++;
    }
    canvas.drawCircle(
      Offset(w * 0.8, h * 0.25),
      h * 0.2,
      _fill(palette.accent, 0.45),
    );
    canvas.drawCircle(
      Offset(w * 0.15, h * 0.8),
      h * 0.09,
      _fill(palette.secondary, 0.75),
    );
  }

  Paint _fill(Color color, [double opacity = 1]) => Paint()
    ..isAntiAlias = true
    ..color = color.withValues(alpha: opacity);

  Paint _stroke(Color color, double width, [double opacity = 1]) => Paint()
    ..isAntiAlias = true
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = color.withValues(alpha: opacity);

  @override
  bool shouldRepaint(covariant BannerPatternPainter oldDelegate) =>
      oldDelegate.design != design;
}

class BannerPatternView extends StatelessWidget {
  const BannerPatternView(
    this.design, {
    super.key,
    this.borderRadius = BorderRadius.zero,
  });

  final BannerDesign design;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: borderRadius,
    child: CustomPaint(
      painter: BannerPatternPainter(design),
      child: const SizedBox.expand(),
    ),
  );
}

/// Renders the same painter at print-friendly profile-banner proportions so the
/// existing upload pipeline can store and share the selected design.
Future<Uint8List> encodeBannerPng(
  BannerDesign design, {
  int width = 1200,
}) async {
  final height = (width / 3).round();
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  BannerPatternPainter(
    design,
  ).paint(canvas, Size(width.toDouble(), height.toDouble()));
  final picture = recorder.endRecording();
  try {
    final image = await picture.toImage(width, height);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) {
        throw StateError('Banner export produced no bytes');
      }
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  } finally {
    picture.dispose();
  }
}
