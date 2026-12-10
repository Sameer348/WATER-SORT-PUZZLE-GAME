import 'package:flutter/material.dart';

import '../../game/models/bottle.dart';
import '../../rendering/bottle_geometry.dart';
import '../../rendering/bottle_painter.dart';
import '../../rendering/bottle_visual.dart';

/// A static, decorative glass bottle (home screen, splash, previews).
class DecorBottle extends StatelessWidget {
  const DecorBottle({
    super.key,
    required this.width,
    required this.segments,
    this.shape = BottleShape.classic,
    this.capacity = 4,
    this.angle = 0,
    this.complete = false,
  });

  final double width;
  final List<LiquidSegment> segments;
  final BottleShape shape;
  final int capacity;
  final double angle;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    final size = Size(width, width * BottleGeometry.aspect(shape));
    return SizedBox(
      width: size.width,
      height: size.height + width * 0.2,
      child: CustomPaint(
        painter: BottlePainter(
          BottleVisual(
            shape: shape,
            size: size,
            origin: Offset.zero,
            capacity: capacity,
            segments: segments,
            angle: angle,
            complete: complete,
            cork: complete ? 1 : 0,
            homeBase: Offset(size.width / 2, size.height),
          ),
        ),
      ),
    );
  }
}
