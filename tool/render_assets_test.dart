// Renders the launch-screen artwork (and the original icon, superseded by
// tool/render_brand_test.dart) with the game's own
// CustomPainter bottle renderer. Run with:
//   flutter test tool/render_assets_test.dart
// then `python3 tool/install_ios_assets.py` to resize into the Xcode catalog.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_pour/game/models/bottle.dart';
import 'package:prism_pour/rendering/bottle_geometry.dart';
import 'package:prism_pour/rendering/bottle_painter.dart';
import 'package:prism_pour/rendering/bottle_visual.dart';

Future<void> _save(ui.Image img, String path) async {
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

void _bottle(Canvas c, Offset origin, double w, List<LiquidSegment> segs, {double angle = 0}) {
  final size = Size(w, w * BottleGeometry.aspect(BottleShape.classic));
  BottleRenderer.paint(
    c,
    BottleVisual(
      shape: BottleShape.classic,
      size: size,
      origin: origin,
      capacity: 4,
      segments: segs,
      angle: angle,
      homeBase: angle == 0 ? origin + Offset(w / 2, size.height) : null,
    ),
  );
}

void main() {
  test('render icon + launch artwork', () async {
    // ---- App icon 1024×1024, opaque -------------------------------------
    const s = 1024.0;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    final rect = const Offset(0, 0) & const Size(s, s);
    c.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B1446), Color(0xFF3A2A7A), Color(0xFF145060)],
        ).createShader(rect),
    );
    // Soft glow behind the bottle.
    c.drawCircle(
      const Offset(s * 0.5, s * 0.56),
      s * 0.42,
      Paint()
        ..shader = RadialGradient(
          colors: [const Color(0xFF7DF9FF).withValues(alpha: 0.35), const Color(0x007DF9FF)],
        ).createShader(Rect.fromCircle(center: const Offset(s * 0.5, s * 0.56), radius: s * 0.42)),
    );
    const w = s * 0.27;
    final h = w * BottleGeometry.aspect(BottleShape.classic);
    _bottle(c, Offset(s / 2 - w / 2, s * 0.53 - h / 2), w, const [
      LiquidSegment(6, 1),
      LiquidSegment(8, 1),
      LiquidSegment(2, 1),
      LiquidSegment(5, 0.92),
    ]);
    // Sparkles.
    final sp = Paint()..color = Colors.white.withValues(alpha: 0.85);
    for (final (x, y, r) in [(0.72, 0.24, 26.0), (0.26, 0.3, 16.0), (0.78, 0.7, 12.0)]) {
      final p = Path();
      final o = Offset(s * x, s * y);
      for (var i = 0; i < 4; i++) {
        final a = i * math.pi / 2;
        p.moveTo(o.dx, o.dy);
        p.lineTo(o.dx + math.cos(a - 0.25) * r * 0.25, o.dy + math.sin(a - 0.25) * r * 0.25);
        p.lineTo(o.dx + math.cos(a) * r, o.dy + math.sin(a) * r);
        p.lineTo(o.dx + math.cos(a + 0.25) * r * 0.25, o.dy + math.sin(a + 0.25) * r * 0.25);
        p.close();
      }
      c.drawPath(p, sp);
    }
    await _save(await rec.endRecording().toImage(s.toInt(), s.toInt()), 'build/assets/icon_1024.png');

    // ---- Launch artwork (transparent), 3 bottles ---------------------------
    const lw = 600.0, lh = 600.0;
    final rec2 = ui.PictureRecorder();
    final c2 = Canvas(rec2);
    const bw = 120.0;
    final bh = bw * BottleGeometry.aspect(BottleShape.classic);
    _bottle(c2, Offset(90, lh - bh - 40), bw, const [LiquidSegment(6, 1), LiquidSegment(5, 2)]);
    _bottle(c2, Offset(lw / 2 - bw / 2, lh - bh - 80), bw, const [
      LiquidSegment(0, 1),
      LiquidSegment(8, 1),
      LiquidSegment(7, 1),
      LiquidSegment(2, 1),
    ]);
    _bottle(c2, Offset(lw - 90 - bw, lh - bh - 40), bw, const [LiquidSegment(4, 2), LiquidSegment(1, 1)]);
    await _save(await rec2.endRecording().toImage(lw.toInt(), lh.toInt()), 'build/assets/launch.png');
  });
}
