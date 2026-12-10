import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'local_storage.dart';

/// Locally stored progress: unlocked level, per-level stars and the
/// in-progress game (for "Continue"). Nothing else is stored.
class ProgressRepository extends ChangeNotifier {
  ProgressRepository(this._store, {required this.levelCount}) {
    _load();
  }

  static const _kUnlocked = 'progress.unlocked';
  static const _kStars = 'progress.stars';
  static const _kSession = 'progress.session';
  static const _kCurrent = 'progress.current';

  final KeyValueStore _store;
  final int levelCount;

  int _unlocked = 1;
  int _current = 1;
  late List<int> _stars;

  /// Highest level the player may play.
  int get unlocked => _unlocked;

  /// The level shown by Play/Continue.
  int get current => _current;
  int starsFor(int id) => id >= 1 && id <= levelCount ? _stars[id - 1] : 0;
  bool isCompleted(int id) => starsFor(id) > 0;
  bool isUnlocked(int id) => id <= _unlocked;
  int get completedCount => _stars.where((s) => s > 0).length;
  int get totalStars => _stars.fold(0, (a, b) => a + b);

  void _load() {
    _unlocked = (_store.getInt(_kUnlocked) ?? 1).clamp(1, levelCount);
    _current = (_store.getInt(_kCurrent) ?? _unlocked).clamp(1, levelCount);
    final s = _store.getString(_kStars) ?? '';
    _stars = List.generate(levelCount, (i) => i < s.length ? (int.tryParse(s[i]) ?? 0).clamp(0, 3) : 0);
  }

  /// Stars: 3 at or under par, 2 within 40 % over par, otherwise 1.
  static int starsForMoves(int moves, int par) {
    if (moves <= par) return 3;
    if (moves <= (par * 1.4).ceil()) return 2;
    return 1;
  }

  Future<int> completeLevel(int id, {required int moves, required int par}) async {
    final stars = starsForMoves(moves, par);
    if (stars > _stars[id - 1]) _stars[id - 1] = stars;
    if (id >= _unlocked && id < levelCount) _unlocked = id + 1;
    _current = id < levelCount ? id + 1 : id;
    await _store.setInt(_kUnlocked, _unlocked);
    await _store.setInt(_kCurrent, _current);
    await _store.setString(_kStars, _stars.join());
    await clearSession();
    notifyListeners();
    return stars;
  }

  Future<void> setCurrent(int id) async {
    _current = id.clamp(1, _unlocked);
    await _store.setInt(_kCurrent, _current);
    notifyListeners();
  }

  // ---- in-progress session -------------------------------------------------

  Map<String, Object?>? get savedSession {
    final s = _store.getString(_kSession);
    if (s == null) return null;
    try {
      return (jsonDecode(s) as Map).cast<String, Object?>();
    } catch (_) {
      return null;
    }
  }

  bool hasSessionFor(int id) => savedSession?['level'] == id;

  Future<void> saveSession(Map<String, Object?> json) => _store.setString(_kSession, jsonEncode(json));

  Future<void> clearSession() => _store.remove(_kSession);

  /// Erases all progress (settings are kept).
  Future<void> reset() async {
    _unlocked = 1;
    _current = 1;
    _stars = List.filled(levelCount, 0);
    await _store.remove(_kUnlocked);
    await _store.remove(_kCurrent);
    await _store.remove(_kStars);
    await _store.remove(_kSession);
    notifyListeners();
  }
}
