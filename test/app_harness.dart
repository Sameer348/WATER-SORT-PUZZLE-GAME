import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_pour/app.dart';
import 'package:prism_pour/app_services.dart';
import 'package:prism_pour/audio/audio_manager.dart';
import 'package:prism_pour/game/levels/level_repository.dart';
import 'package:prism_pour/rendering/board_layout.dart';
import 'package:prism_pour/storage/local_storage.dart';
import 'package:prism_pour/storage/progress_repository.dart';
import 'package:prism_pour/storage/settings_repository.dart';

final LevelRepository bundledLevels = LevelRepository.fromJsonString(
  File('assets/levels/levels.json').readAsStringSync(),
);

AppServices testServices({MemoryStore? store}) {
  final s = store ?? MemoryStore();
  final settings = SettingsRepository(s);
  return AppServices(
    levels: bundledLevels,
    progress: ProgressRepository(s, levelCount: bundledLevels.count),
    settings: settings,
    audio: AudioManager.silent(settings),
  );
}

Future<AppServices> pumpApp(WidgetTester t, {AppServices? services, Size size = const Size(390, 844)}) async {
  t.view.physicalSize = size * 3;
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  final s = services ?? testServices();
  await t.pumpWidget(PrismPourApp(services: s, showSplash: false));
  await t.pump();
  return s;
}

/// Pumps frames for [d] in 16 ms steps (ticker-driven animations need frames).
Future<void> frames(WidgetTester t, Duration d) async {
  for (var e = Duration.zero; e < d; e += const Duration(milliseconds: 16)) {
    await t.pump(const Duration(milliseconds: 16));
  }
}

/// Taps bottle [i] on the gameplay board, using the same responsive layout
/// the game uses.
Future<void> tapBottle(WidgetTester t, int levelId, int i, {int extra = 0}) async {
  final board = find.bySemanticsLabel(RegExp(r'^Game board'));
  final box = t.renderObject<RenderBox>(board);
  final origin = box.localToGlobal(Offset.zero);
  var bottles = bundledLevels.level(levelId).board.bottles;
  if (extra > 0) bottles = [...bottles, for (var k = 0; k < extra; k++) bottles.first];
  final layout = BoardLayout.compute(box.size, bottles);
  await t.tapAt(origin + layout.rects[i].center);
}
