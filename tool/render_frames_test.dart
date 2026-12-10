// Renders gameplay frames to PNG for visual review (not part of CI tests).
//   flutter test tool/render_frames_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_pour/core/theme/app_theme.dart';
import 'package:prism_pour/features/gameplay/board_controller.dart';
import 'package:prism_pour/game/engine/game_session.dart';
import 'package:prism_pour/game/levels/level_repository.dart';

class _Host extends StatefulWidget {
  const _Host({required this.session, required this.onReady});
  final GameSession session;
  final void Function(BoardController) onReady;
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> with TickerProviderStateMixin {
  late final BoardController c = BoardController(session: widget.session, vsync: this);
  late final painter = c.painter();
  @override
  void initState() {
    super.initState();
    widget.onReady(c);
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: Backgrounds.tiers[1]),
    ),
    child: LayoutBuilder(
      builder: (context, cons) {
        c.setSize(cons.biggest);
        return CustomPaint(painter: painter, size: cons.biggest);
      },
    ),
  );
}

Future<void> _snap(WidgetTester t, GlobalKey key, String name) async {
  await t.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await boundary.toImage(pixelRatio: 2);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory('build/frames')..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

void main() {
  final repo = LevelRepository.fromJsonString(File('assets/levels/levels.json').readAsStringSync());

  Future<void> run(WidgetTester t, int levelId, int from, int to, String tag) async {
    t.view.physicalSize = const Size(402 * 2, 640 * 2);
    t.view.devicePixelRatio = 2;
    final key = GlobalKey();
    late BoardController c;
    final session = GameSession(repo.level(levelId));
    await t.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: key,
          child: _Host(session: session, onReady: (x) => c = x),
        ),
      ),
    );
    await t.pump();
    await _snap(t, key, '${tag}_0_start');
    c.tapBottle(from);
    await t.pump(const Duration(milliseconds: 300));
    await _snap(t, key, '${tag}_1_selected');
    c.tapBottle(to);
    var frame = 0;
    for (final ms in [200, 160, 160, 160, 160, 200]) {
      for (var k = 0; k < ms ~/ 16; k++) {
        await t.pump(const Duration(milliseconds: 16));
      }
      await _snap(t, key, '${tag}_2_pour_${frame++}');
    }
    for (var k = 0; k < 120; k++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    await _snap(t, key, '${tag}_3_end');
  }

  testWidgets('render level 1 pour', (t) async {
    await run(t, 1, 0, 2, 'l1');
  });

  testWidgets('render hidden/special level', (t) async {
    final l = repo.levels.firstWhere((l) => l.isHidden && l.isSpecial);
    final s = GameSession(l);
    final m = s.rules
        .legalMoves(s.board)
        .firstWhere((m) => !s.board[m.to].isEmpty, orElse: () => s.rules.legalMoves(s.board).first);
    debugPrint('level ${l.id} move $m ${jsonEncode(l.board.toJson()).length}');
    await run(t, l.id, m.from, m.to, 'hidden${l.id}');
  });
}
