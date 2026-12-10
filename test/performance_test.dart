import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_pour/animations/pouring_animation.dart';
import 'package:prism_pour/features/gameplay/gameplay_screen.dart';
import 'package:prism_pour/features/home/home_screen.dart';
import 'package:prism_pour/game/algorithms/solver.dart';
import 'package:prism_pour/game/engine/game_session.dart';
import 'package:prism_pour/rendering/board_layout.dart';
import 'package:prism_pour/rendering/bottle_painter.dart';
import 'package:prism_pour/rendering/bottle_visual.dart';
import 'package:prism_pour/rendering/particles.dart';

import 'app_harness.dart';

/// Host-side performance guards. They are not a substitute for profiling on
/// a real iPhone (see PROJECT_STATUS.md), but they catch algorithmic
/// regressions: thresholds are generous multiples of the measured cost.
void main() {
  final biggest = bundledLevels.levels.reduce((a, b) => a.board.length >= b.board.length ? a : b);

  test('large level: 3000 pours/undos stay fast and history is bounded', () {
    final s = GameSession(biggest, maxHistory: 200);
    final rng = Random(1);
    final sw = Stopwatch()..start();
    for (var i = 0; i < 3000; i++) {
      final moves = s.rules.legalMoves(s.board);
      if (moves.isEmpty || rng.nextInt(5) == 0) {
        s.undo();
      } else {
        final m = moves[rng.nextInt(moves.length)];
        s.pour(m.from, m.to);
      }
      if (s.status != SessionStatus.playing) s.restart();
    }
    sw.stop();
    expect(s.historyLength, lessThanOrEqualTo(200));
    expect(sw.elapsedMilliseconds, lessThan(3000), reason: 'took ${sw.elapsedMilliseconds} ms');
  });

  test('hint solver finishes quickly on master levels', () {
    final masters = bundledLevels.levels.where((l) => l.id > 980).toList();
    for (final l in masters) {
      final sw = Stopwatch()..start();
      final r = Solver(maxNodes: 120000).solve(l.board);
      sw.stop();
      expect(r, isNotNull, reason: 'level ${l.id}');
      expect(sw.elapsedMilliseconds, lessThan(4000), reason: 'level ${l.id} took ${sw.elapsedMilliseconds} ms');
    }
  });

  test('painting the largest board, including a tilted pouring bottle, is cheap', () {
    const size = Size(390, 600);
    final layout = BoardLayout.compute(size, biggest.board.bottles);
    final particles = ParticleSystem();
    final visuals = [
      for (var i = 0; i < biggest.board.length; i++)
        BottleVisual(
          shape: biggest.board[i].shape,
          size: layout.rects[i].size,
          origin: layout.rects[i].topLeft,
          capacity: biggest.board[i].capacity,
          segments: LiquidSegment.fromBottle(biggest.board[i]),
          angle: i == 0 ? 1.1 : 0,
          homeBase: layout.rects[i].bottomCenter,
          wobble: 2,
        ),
    ];
    final painter = BoardPainter(
      visuals: () => visuals,
      streams: () => const [],
      particles: particles,
      frontIndices: () => {0},
    );
    // Warm up caches.
    for (var i = 0; i < 5; i++) {
      painter.paint(ui.Canvas(ui.PictureRecorder()), size);
    }
    final sw = Stopwatch()..start();
    const frames = 120;
    for (var i = 0; i < frames; i++) {
      final rec = ui.PictureRecorder();
      painter.paint(ui.Canvas(rec), size);
      rec.endRecording().dispose();
    }
    sw.stop();
    final perFrame = sw.elapsedMicroseconds / frames / 1000;
    expect(perFrame, lessThan(12), reason: '${perFrame.toStringAsFixed(2)} ms per frame');
  });

  test('pour pose computation is cheap enough for every frame', () {
    final b = biggest.board[0];
    const size = Size(40, 144);
    final anim = PourAnimation(
      from: 0,
      to: 1,
      color: 0,
      amount: 2,
      srcBefore: LiquidSegment.fromBottle(b),
      dstBefore: const [],
      reducedMotion: false,
      revealed: false,
    );
    final sw = Stopwatch()..start();
    for (var i = 0; i < 200; i++) {
      anim.elapsed = anim.duration * i / 200;
      anim.pose(
        shape: b.shape,
        size: size,
        capacity: b.capacity,
        home: Offset.zero,
        liftedHome: Offset.zero,
        lipTarget: const Offset(100, 0),
        dir: 1,
      );
    }
    sw.stop();
    expect(sw.elapsedMicroseconds / 200 / 1000, lessThan(4));
  });

  test('particle pool never grows past its capacity', () {
    final ps = ParticleSystem(capacity: 300);
    for (var i = 0; i < 100; i++) {
      ps.burst(Offset.zero, const [Colors.white], count: 50);
      ps.update(1 / 60);
    }
    expect(ps.alive.length, lessThanOrEqualTo(300));
    for (var i = 0; i < 200; i++) {
      ps.update(1 / 30);
    }
    expect(ps.isActive, isFalse);
  });

  testWidgets('repeated screen transitions do not leak or throw', (t) async {
    await pumpApp(t);
    for (var i = 0; i < 12; i++) {
      await t.tap(find.bySemanticsLabel('Levels'));
      await frames(t, const Duration(milliseconds: 500));
      await t.tap(find.bySemanticsLabel('Back'));
      await frames(t, const Duration(milliseconds: 400));
      await t.tap(find.text('PLAY'));
      await frames(t, const Duration(milliseconds: 500));
      expect(find.byType(GameplayScreen), findsOneWidget);
      Navigator.of(t.element(find.byType(GameplayScreen))).pop();
      await frames(t, const Duration(milliseconds: 400));
      expect(find.byType(HomeScreen), findsOneWidget);
    }
    expect(t.takeException(), isNull);
  });
}
