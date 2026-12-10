// End-to-end test on a simulator or device:
//   flutter test integration_test -d <device>
// Plays level 1 by tapping bottles on the real board, checks the victory
// screen and that progress survives a restart of the services.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:prism_pour/app.dart';
import 'package:prism_pour/app_services.dart';
import 'package:prism_pour/audio/audio_manager.dart';
import 'package:prism_pour/features/victory/victory_overlay.dart';
import 'package:prism_pour/game/levels/level_repository.dart';
import 'package:prism_pour/rendering/board_layout.dart';
import 'package:prism_pour/storage/local_storage.dart';
import 'package:prism_pour/storage/progress_repository.dart';
import 'package:prism_pour/storage/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppServices> _services() async {
  final store = await SharedPrefsStore.open();
  final levels = LevelRepository.fromJsonString(await rootBundle.loadString('assets/levels/levels.json'));
  final settings = SettingsRepository(store);
  return AppServices(
    levels: levels,
    progress: ProgressRepository(store, levelCount: levels.count),
    settings: settings,
    audio: AudioManager(settings),
  );
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('play level 1 to victory on device, progress persists', (t) async {
    (await SharedPreferences.getInstance()).clear();
    final s = await _services();
    await s.audio.init();
    await t.pumpWidget(PrismPourApp(services: s, showSplash: false));
    await t.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5))
        .catchError((_) => 0);
    await t.tap(find.text('PLAY'));
    await t.pump(const Duration(seconds: 1));

    final board = find.bySemanticsLabel(RegExp(r'^Game board'));
    final box = t.renderObject<RenderBox>(board);
    final origin = box.localToGlobal(Offset.zero);
    final layout = BoardLayout.compute(box.size, s.levels.level(1).board.bottles);

    await binding.traceAction(() async {
      for (final m in s.levels.level(1).solution) {
        await t.tapAt(origin + layout.rects[m.from].center);
        await t.pump(const Duration(milliseconds: 250));
        await t.tapAt(origin + layout.rects[m.to].center);
        for (var i = 0; i < 90; i++) {
          await t.pump(const Duration(milliseconds: 16));
        }
      }
      for (var i = 0; i < 180; i++) {
        await t.pump(const Duration(milliseconds: 16));
      }
    }, reportKey: 'level1_timeline');

    expect(find.byType(VictoryOverlay), findsOneWidget);
    expect(s.progress.unlocked, 2);

    // Simulate an app restart: new repositories on the same device storage.
    final again = await _services();
    expect(again.progress.unlocked, 2);
    expect(again.progress.starsFor(1), greaterThan(0));
  });
}
