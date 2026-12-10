import 'package:flutter_test/flutter_test.dart';
import 'package:prism_pour/storage/local_storage.dart';
import 'package:prism_pour/storage/progress_repository.dart';
import 'package:prism_pour/storage/settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ProgressRepository', () {
    test('starts at level 1 with nothing completed', () {
      final p = ProgressRepository(MemoryStore(), levelCount: 1000);
      expect(p.unlocked, 1);
      expect(p.current, 1);
      expect(p.completedCount, 0);
      expect(p.isUnlocked(2), isFalse);
    });

    test('completing a level saves stars and unlocks the next', () async {
      final store = MemoryStore();
      final p = ProgressRepository(store, levelCount: 1000);
      final stars = await p.completeLevel(1, moves: 3, par: 3);
      expect(stars, 3);
      expect(p.unlocked, 2);
      expect(p.current, 2);
      expect(p.starsFor(1), 3);

      // Restored by a new repository on the same store (= app restart).
      final again = ProgressRepository(store, levelCount: 1000);
      expect(again.unlocked, 2);
      expect(again.starsFor(1), 3);
      expect(again.completedCount, 1);
    });

    test('best star rating is kept on replay', () async {
      final p = ProgressRepository(MemoryStore(), levelCount: 10);
      await p.completeLevel(1, moves: 3, par: 3);
      await p.completeLevel(1, moves: 30, par: 3);
      expect(p.starsFor(1), 3);
    });

    test('star thresholds', () {
      expect(ProgressRepository.starsForMoves(10, 10), 3);
      expect(ProgressRepository.starsForMoves(14, 10), 2);
      expect(ProgressRepository.starsForMoves(15, 10), 1);
    });

    test('in-progress session is saved, restored and cleared', () async {
      final store = MemoryStore();
      final p = ProgressRepository(store, levelCount: 10);
      await p.saveSession({'level': 4, 'moves': 2});
      expect(ProgressRepository(store, levelCount: 10).hasSessionFor(4), isTrue);
      await p.completeLevel(4, moves: 5, par: 5);
      expect(p.savedSession, isNull);
    });

    test('reset erases progress but not settings', () async {
      final store = MemoryStore();
      final p = ProgressRepository(store, levelCount: 10);
      final s = SettingsRepository(store);
      await s.setMusic(false);
      await p.completeLevel(1, moves: 1, par: 1);
      await p.saveSession({'level': 2});
      await p.reset();
      expect(p.unlocked, 1);
      expect(p.completedCount, 0);
      expect(p.savedSession, isNull);
      expect(SettingsRepository(store).music, isFalse);
      expect(ProgressRepository(store, levelCount: 10).unlocked, 1);
    });

    test('corrupt stored values are tolerated', () {
      final store = MemoryStore()
        ..data['progress.stars'] = '3x9'
        ..data['progress.unlocked'] = 99999
        ..data['progress.session'] = '{not json';
      final p = ProgressRepository(store, levelCount: 10);
      expect(p.unlocked, 10);
      expect(p.starsFor(1), 3);
      expect(p.starsFor(2), 0);
      expect(p.starsFor(3), 3);
      expect(p.savedSession, isNull);
    });
  });

  group('SettingsRepository', () {
    test('defaults', () {
      final s = SettingsRepository(MemoryStore());
      expect(s.music, isTrue);
      expect(s.sound, isTrue);
      expect(s.haptics, isTrue);
      expect(s.reducedMotion, isFalse);
      expect(s.symbols, isFalse);
    });

    test('every setting persists', () async {
      final store = MemoryStore();
      final s = SettingsRepository(store);
      await s.setMusic(false);
      await s.setSound(false);
      await s.setHaptics(false);
      await s.setReducedMotion(true);
      await s.setSymbols(true);
      final r = SettingsRepository(store);
      expect([r.music, r.sound, r.haptics, r.reducedMotion, r.symbols], [false, false, false, true, true]);
    });
  });

  group('SharedPrefsStore', () {
    test('round-trips through shared_preferences', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await SharedPrefsStore.open();
      await store.setInt('a', 7);
      await store.setBool('b', true);
      await store.setString('c', 'x');
      final again = await SharedPrefsStore.open();
      expect(again.getInt('a'), 7);
      expect(again.getBool('b'), isTrue);
      expect(again.getString('c'), 'x');
      await again.remove('a');
      expect(again.getInt('a'), isNull);
    });
  });
}
