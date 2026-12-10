// Renders brand artwork with the game's own bottle renderer:
//   build/brand/icon_1024.png       opaque app icon
//   build/brand/feature_bg.png      1024×500 feature graphic artwork (no text)
//   build/brand/deco_*.png          transparent bottles for store screenshots
// Run: flutter test tool/render_brand_test.dart
// Text is added afterwards by tool/compose_store_assets.py (tests have no real fonts).
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_pour/core/theme/palette.dart';
import 'package:prism_pour/game/models/bottle.dart';
import 'package:prism_pour/rendering/bottle_geometry.dart';
import 'package:prism_pour/rendering/bottle_painter.dart';
import 'package:prism_pour/rendering/bottle_visual.dart';

Future<void> _save(ui.PictureRecorder rec, int w, int h, String path) async {
  final img = await rec.endRecording().toImage(w, h);
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

Size _size(double w) => Size(w, w * BottleGeometry.aspect(BottleShape.classic));

/// Upright bottle whose bottom-centre sits at [base].
void _upright(Canvas c, Offset base, double w, List<LiquidSegment> segs, {double time = 0.3}) {
  final s = _size(w);
  final origin = Offset(base.dx - w / 2, base.dy - s.height);
  BottleRenderer.paint(
    c,
    BottleVisual(
      shape: BottleShape.classic,
      size: s,
      origin: origin,
      capacity: 4,
      segments: segs,
      homeBase: base,
      time: time,
      bubbles: [Bubble(0.35, 0.55, w * 0.025, 0), Bubble(0.62, 0.75, w * 0.018, 0), Bubble(0.5, 0.35, w * 0.014, 0)],
    ),
  );
}

/// Tilted bottle whose lip (pour point) lands on [lip]. Returns nothing; the
/// caller draws the stream from [lip].
void _tilted(Canvas c, Offset lip, double w, double angle, List<LiquidSegment> segs) {
  final s = _size(w);
  final g = BottleGeometry.of(BottleShape.classic, s);
  final pivot = Offset(s.width / 2, s.height / 2);
  final d = g.pourPointRight - pivot;
  final rot = Offset(d.dx * math.cos(angle) - d.dy * math.sin(angle), d.dx * math.sin(angle) + d.dy * math.cos(angle));
  final origin = lip - pivot - rot;
  BottleRenderer.paint(
    c,
    BottleVisual(shape: BottleShape.classic, size: s, origin: origin, capacity: 4, segments: segs, angle: angle, time: 0.6),
  );
}

void _stream(Canvas c, Offset from, Offset to, int color, double width) {
  final col = LiquidPalette.of(color);
  final path = Path()
    ..moveTo(from.dx, from.dy)
    ..quadraticBezierTo(from.dx + (to.dx - from.dx) * 0.55, from.dy + (to.dy - from.dy) * 0.05, to.dx, to.dy);
  c.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width
      ..color = col,
  );
  c.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width * 0.3
      ..color = Colors.white.withValues(alpha: 0.45),
  );
  // Splash droplets around the landing point.
  final rnd = math.Random(7);
  for (var i = 0; i < 7; i++) {
    final a = -math.pi * (0.15 + 0.7 * rnd.nextDouble());
    final r = width * (1.2 + 2.2 * rnd.nextDouble());
    c.drawCircle(
      to + Offset(math.cos(a) * r, math.sin(a) * r * 0.8),
      width * (0.12 + 0.18 * rnd.nextDouble()),
      Paint()..color = col.withValues(alpha: 0.9),
    );
  }
}

void _sparkle(Canvas c, Offset o, double r, {double alpha = 0.9}) {
  final p = Path();
  for (var i = 0; i < 4; i++) {
    final a = i * math.pi / 2;
    p.moveTo(o.dx, o.dy);
    p.lineTo(o.dx + math.cos(a - 0.3) * r * 0.22, o.dy + math.sin(a - 0.3) * r * 0.22);
    p.lineTo(o.dx + math.cos(a) * r, o.dy + math.sin(a) * r);
    p.lineTo(o.dx + math.cos(a + 0.3) * r * 0.22, o.dy + math.sin(a + 0.3) * r * 0.22);
    p.close();
  }
  c.drawCircle(o, r * 0.5, Paint()..color = Colors.white.withValues(alpha: alpha * 0.25)
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.4));
  c.drawPath(p, Paint()..color = Colors.white.withValues(alpha: alpha));
}

/// Rainbow "prism" light fan from [o] toward the lower right.
void _prismBeam(Canvas c, Offset o, double len, double start, double spread, double alpha) {
  for (var i = 0; i < 6; i++) {
    final col = LiquidPalette.of(const [0, 1, 2, 3, 5, 7][i]);
    final a0 = start + spread * i / 6, a1 = start + spread * (i + 1) / 6;
    final p = Path()
      ..moveTo(o.dx, o.dy)
      ..lineTo(o.dx + math.cos(a0) * len, o.dy + math.sin(a0) * len)
      ..lineTo(o.dx + math.cos(a1) * len, o.dy + math.sin(a1) * len)
      ..close();
    c.drawPath(
      p,
      Paint()
        ..shader = RadialGradient(
          colors: [col.withValues(alpha: alpha), col.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: o, radius: len)),
    );
  }
}

void _background(Canvas c, Rect r, {Offset? glow, double glowR = 0}) {
  c.drawRect(
    r,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF7A2CF0), Color(0xFF4B23C8), Color(0xFF1C2A8C), Color(0xFF0E7C9C)],
        stops: [0, 0.35, 0.7, 1],
      ).createShader(r),
  );
  if (glow != null) {
    c.drawCircle(
      glow,
      glowR,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white.withValues(alpha: 0.32), Colors.white.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: glow, radius: glowR)),
    );
  }
}

/// The pouring scene: a tilted bottle pours orchid into an upright rainbow bottle.
void _pourScene(Canvas c, Offset base, double w, {double tilt = 2.2}) {
  final h = _size(w).height;
  // Receiving bottle.
  _upright(c, base, w, const [
    LiquidSegment(4, 1),
    LiquidSegment(5, 1),
    LiquidSegment(2, 1),
    LiquidSegment(8, 0.55),
  ]);
  // Liquid surface of the receiving bottle (approximate, inside the neck area).
  final surface = Offset(base.dx, base.dy - h * 0.70);
  final lip = Offset(base.dx - w * 0.30, base.dy - h * 1.12);
  _stream(c, lip, surface, 8, w * 0.1);
  _tilted(c, lip, w * 0.86, tilt, const [LiquidSegment(8, 1.3)]);
}

void main() {
  test('render brand artwork', () async {
    // ---- App icon ---------------------------------------------------------
    {
      const s = 1024.0;
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      final r = Offset.zero & const Size(s, s);
      _background(c, r, glow: const Offset(s * 0.56, s * 0.55), glowR: s * 0.5);
      _prismBeam(c, const Offset(s * 0.12, s * 0.02), s * 1.2, 0.55, 0.42, 0.22);
      _pourScene(c, const Offset(s * 0.6, s * 0.955), s * 0.215, tilt: 2.3);
      _sparkle(c, const Offset(s * 0.84, s * 0.2), 46);
      _sparkle(c, const Offset(s * 0.16, s * 0.72), 26, alpha: 0.8);
      _sparkle(c, const Offset(s * 0.88, s * 0.62), 18, alpha: 0.7);
      await _save(rec, 1024, 1024, 'build/brand/icon_1024.png');
    }

    // ---- Feature graphic artwork 1024×500 ---------------------------------
    {
      const w = 1024.0, h = 500.0;
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      final r = Offset.zero & const Size(w, h);
      _background(c, r, glow: const Offset(w * 0.74, h * 0.5), glowR: 360);
      _prismBeam(c, const Offset(w * 0.5, -40), 700, 0.6, 0.5, 0.16);
      const bw = 78.0;
      _upright(c, const Offset(w * 0.56, h - 34), bw, const [LiquidSegment(0, 2), LiquidSegment(1, 2)]);
      _upright(c, const Offset(w * 0.93, h - 34), bw, const [
        LiquidSegment(6, 1),
        LiquidSegment(5, 1),
        LiquidSegment(3, 1),
        LiquidSegment(2, 1),
      ]);
      _pourScene(c, const Offset(w * 0.76, h - 26), 104);
      _sparkle(c, const Offset(w * 0.6, h * 0.16), 22);
      _sparkle(c, const Offset(w * 0.95, h * 0.12), 16, alpha: 0.8);
      _sparkle(c, const Offset(w * 0.45, h * 0.82), 12, alpha: 0.6);
      await _save(rec, 1024, 500, 'build/brand/feature_bg.png');
    }

    // ---- Decorative transparent bottles for screenshots ---------------------
    final decos = <String, List<LiquidSegment>>{
      'deco_a': const [LiquidSegment(0, 1), LiquidSegment(2, 1), LiquidSegment(5, 1), LiquidSegment(8, 1)],
      'deco_b': const [LiquidSegment(4, 2), LiquidSegment(1, 2)],
      'deco_c': const [LiquidSegment(7, 1), LiquidSegment(6, 1), LiquidSegment(3, 2)],
    };
    for (final e in decos.entries) {
      const w = 300.0;
      final h = _size(w).height;
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      _upright(c, Offset(w / 2 + 20, h + 20), w, e.value);
      await _save(rec, (w + 40).toInt(), (h + 50).toInt(), 'build/brand/${e.key}.png');
    }
    {
      // A pouring pair, transparent.
      const w = 700.0, h = 900.0;
      final rec = ui.PictureRecorder();
      final c = Canvas(rec);
      _pourScene(c, const Offset(w * 0.6, h - 20), 230);
      await _save(rec, 700, 900, 'build/brand/deco_pour.png');
    }
  });
}
