import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_pour/features/gameplay/gameplay_screen.dart';
import 'package:prism_pour/features/home/home_screen.dart';
import 'package:prism_pour/features/privacy/privacy_screen.dart';
import 'package:prism_pour/features/settings/settings_screen.dart';
import 'package:prism_pour/features/victory/victory_overlay.dart';
import 'package:prism_pour/storage/local_storage.dart';

import 'app_harness.dart';

void main() {
  testWidgets('Home screen shows logo, level and Play', (t) async {
    await pumpApp(t);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('PRISM'), findsOneWidget);
    expect(find.text('LEVEL 1'), findsOneWidget);
    expect(find.text('PLAY'), findsOneWidget);
    expect(find.text('No ads · No tracking · Plays offline'), findsOneWidget);
  });

  testWidgets('Play opens gameplay with boosters', (t) async {
    await pumpApp(t);
    await t.tap(find.text('PLAY'));
    await frames(t, const Duration(milliseconds: 600));
    expect(find.byType(GameplayScreen), findsOneWidget);
    for (final label in ['Undo', 'Restart', 'Hint', 'Bottle']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('MOVES 0'), findsOneWidget);
  });

  testWidgets('Bottle taps pour, undo reverts', (t) async {
    await pumpApp(t);
    await t.tap(find.text('PLAY'));
    await frames(t, const Duration(milliseconds: 600));
    await tapBottle(t, 1, 0);
    await frames(t, const Duration(milliseconds: 200));
    await tapBottle(t, 1, 2);
    await frames(t, const Duration(milliseconds: 1500));
    expect(find.text('MOVES 1'), findsOneWidget);
    await t.tap(find.text('Undo'));
    await frames(t, const Duration(milliseconds: 300));
    expect(find.text('MOVES 0'), findsOneWidget);
  });

  testWidgets('Invalid pour gives feedback and changes nothing', (t) async {
    await pumpApp(t);
    await t.tap(find.text('PLAY'));
    await frames(t, const Duration(milliseconds: 600));
    // Level 1: bottle 0 top is "b", bottle 1 top is "a" and both are full.
    await tapBottle(t, 1, 0);
    await frames(t, const Duration(milliseconds: 100));
    await tapBottle(t, 1, 1);
    await frames(t, const Duration(milliseconds: 300));
    expect(find.text('MOVES 0'), findsOneWidget);
    expect(find.text('That bottle is full'), findsOneWidget);
    await frames(t, const Duration(seconds: 2));
  });

  testWidgets('Solving level 1 shows victory, saves progress, Next opens level 2', (t) async {
    final s = await pumpApp(t);
    await t.tap(find.text('PLAY'));
    await frames(t, const Duration(milliseconds: 600));
    for (final m in s.levels.level(1).solution) {
      await tapBottle(t, 1, m.from);
      await frames(t, const Duration(milliseconds: 100));
      await tapBottle(t, 1, m.to);
      await frames(t, const Duration(milliseconds: 1300));
    }
    await frames(t, const Duration(milliseconds: 2500));
    expect(find.byType(VictoryOverlay), findsOneWidget);
    expect(find.text('LEVEL 1 COMPLETE'), findsOneWidget);
    expect(s.progress.unlocked, 2);
    expect(s.progress.starsFor(1), greaterThan(0));
    await t.tap(find.text('NEXT LEVEL'));
    await frames(t, const Duration(milliseconds: 800));
    expect(find.text('LEVEL 2'), findsOneWidget);
    await frames(t, const Duration(seconds: 6));
  });

  testWidgets('Extra bottle booster adds a bottle once', (t) async {
    await pumpApp(t);
    await t.tap(find.text('PLAY'));
    await frames(t, const Duration(milliseconds: 600));
    expect(find.bySemanticsLabel('Game board with 3 bottles'), findsOneWidget);
    await t.tap(find.text('Bottle'));
    await frames(t, const Duration(milliseconds: 800));
    expect(find.bySemanticsLabel('Game board with 4 bottles'), findsOneWidget);
    await t.tap(find.text('Bottle'));
    await frames(t, const Duration(milliseconds: 300));
    expect(find.bySemanticsLabel('Game board with 4 bottles'), findsOneWidget);
    await frames(t, const Duration(seconds: 3));
  });

  testWidgets('Pause menu resumes and goes home', (t) async {
    await pumpApp(t);
    await t.tap(find.text('PLAY'));
    await frames(t, const Duration(milliseconds: 600));
    await t.tap(find.bySemanticsLabel('Pause'));
    await frames(t, const Duration(milliseconds: 400));
    expect(find.text('Paused'), findsOneWidget);
    expect(find.text('Sound effects'), findsOneWidget);
    await t.tap(find.text('RESUME'));
    await frames(t, const Duration(milliseconds: 400));
    expect(find.text('Paused'), findsNothing);
    await t.tap(find.bySemanticsLabel('Pause'));
    await frames(t, const Duration(milliseconds: 400));
    await t.tap(find.text('Home'));
    await frames(t, const Duration(milliseconds: 800));
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('Hidden level shows its rules banner', (t) async {
    final s = testServices();
    final hidden = s.levels.levels.firstWhere((l) => l.isHidden);
    await pumpApp(t, services: s);
    final nav = t.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute(builder: (_) => GameplayScreen(levelId: hidden.id)));
    await frames(t, const Duration(milliseconds: 600));
    expect(find.textContaining('Hidden colours'), findsOneWidget);
    expect(find.text('Assist'), findsOneWidget);
    await frames(t, const Duration(seconds: 6));
  });

  testWidgets('Settings toggles persist and reset asks for confirmation', (t) async {
    final store = MemoryStore();
    final s = testServices(store: store);
    await s.progress.completeLevel(1, moves: 3, par: 3);
    await pumpApp(t, services: s);
    await t.tap(find.bySemanticsLabel('Settings'));
    await frames(t, const Duration(milliseconds: 600));
    expect(find.byType(SettingsScreen), findsOneWidget);
    await t.tap(find.text('Reduced motion'));
    await t.pump();
    expect(s.settings.reducedMotion, isTrue);
    expect(store.data['settings.reducedMotion'], isTrue);

    await t.ensureVisible(find.text('Reset progress'));
    await frames(t, const Duration(milliseconds: 300));
    await t.tap(find.text('Reset progress'));
    await frames(t, const Duration(milliseconds: 400));
    expect(find.text('Reset all progress?'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await frames(t, const Duration(milliseconds: 400));
    expect(s.progress.unlocked, 2);
    await t.tap(find.text('Reset progress'));
    await frames(t, const Duration(milliseconds: 400));
    await t.tap(find.text('Reset'));
    await frames(t, const Duration(milliseconds: 400));
    expect(s.progress.unlocked, 1);
  });

  testWidgets('Privacy screen explains the data policy', (t) async {
    await pumpApp(t);
    await t.tap(find.text('No ads · No tracking · Plays offline'));
    await frames(t, const Duration(milliseconds: 600));
    expect(find.byType(PrivacyScreen), findsOneWidget);
    for (final title in ['No account required', 'No personal information', 'No advertisements']) {
      expect(find.text(title), findsOneWidget);
    }
    await t.scrollUntilVisible(find.text('Progress saved on this device'), 200);
    expect(find.text('Progress saved on this device'), findsOneWidget);
  });

  testWidgets('Level select shows locked and unlocked levels', (t) async {
    final s = testServices();
    await s.progress.completeLevel(1, moves: 3, par: 3);
    await pumpApp(t, services: s);
    await t.tap(find.bySemanticsLabel('Levels'));
    await frames(t, const Duration(milliseconds: 600));
    expect(find.text('BEGINNER'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Level 1, 3 stars')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Level 3, locked')), findsOneWidget);
  });

  for (final size in const [Size(320, 568), Size(430, 932), Size(1024, 1366)]) {
    testWidgets('No overflow on ${size.width.toInt()}x${size.height.toInt()}', (t) async {
      await pumpApp(t, size: size);
      expect(t.takeException(), isNull);
      await t.tap(find.text('PLAY'));
      await frames(t, const Duration(milliseconds: 600));
      expect(t.takeException(), isNull);
      final master = bundledLevels.levels.last;
      final nav = t.state<NavigatorState>(find.byType(Navigator));
      nav.push(MaterialPageRoute(builder: (_) => GameplayScreen(levelId: master.id)));
      await frames(t, const Duration(milliseconds: 600));
      expect(t.takeException(), isNull);
      await frames(t, const Duration(seconds: 6));
    });
  }
}
