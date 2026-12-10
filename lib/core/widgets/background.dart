import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Gradient background with softly glowing "bokeh" orbs. The orbs drift
/// slowly when [animate] is true; the layer sits behind a RepaintBoundary so
/// it never forces the foreground to repaint.
class GradientBackground extends StatefulWidget {
  const GradientBackground({super.key, required this.colors, this.animate = true, this.child, this.seed = 1});

  final List<Color> colors;
  final bool animate;
  final Widget? child;
  final int seed;

  @override
  State<GradientBackground> createState() => _GradientBackgroundState();
}

class _GradientBackgroundState extends State<GradientBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 24));

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat();
  }

  @override
  void didUpdateWidget(GradientBackground old) {
    super.didUpdateWidget(old);
    if (widget.animate && !_c.isAnimating) _c.repeat();
    if (!widget.animate && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 600),
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: widget.colors),
            ),
            child: CustomPaint(painter: _BokehPainter(_c, widget.seed, widget.colors.last)),
          ),
        ),
        if (widget.child != null) widget.child!,
      ],
    );
  }
}

class _BokehPainter extends CustomPainter {
  _BokehPainter(this.anim, this.seed, this.tint) : super(repaint: anim);
  final Animation<double> anim;
  final int seed;
  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(seed);
    final t = anim.value * 2 * math.pi;
    for (var i = 0; i < 9; i++) {
      final bx = r.nextDouble(), by = r.nextDouble();
      final rad = size.shortestSide * (0.12 + r.nextDouble() * 0.28);
      final ph = r.nextDouble() * math.pi * 2;
      final c = Offset(
        size.width * bx + math.sin(t + ph) * size.width * 0.04,
        size.height * by + math.cos(t * 0.7 + ph) * size.height * 0.03,
      );
      final color = Color.lerp(tint, Colors.white, r.nextDouble() * 0.5)!;
      canvas.drawCircle(
        c,
        rad,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: 0.16 + r.nextDouble() * 0.08),
              color.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: rad)),
      );
    }
    // Subtle vignette.
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: 1.1,
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.35)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _BokehPainter old) => old.seed != seed || old.tint != tint;
}
