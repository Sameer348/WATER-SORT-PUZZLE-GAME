import 'package:flutter/foundation.dart';

import 'local_storage.dart';

/// Player preferences, stored locally.
class SettingsRepository extends ChangeNotifier {
  SettingsRepository(this._store) {
    music = _store.getBool(_kMusic) ?? true;
    sound = _store.getBool(_kSound) ?? true;
    haptics = _store.getBool(_kHaptics) ?? true;
    reducedMotion = _store.getBool(_kReduced) ?? false;
    symbols = _store.getBool(_kSymbols) ?? false;
  }

  static const _kMusic = 'settings.music';
  static const _kSound = 'settings.sound';
  static const _kHaptics = 'settings.haptics';
  static const _kReduced = 'settings.reducedMotion';
  static const _kSymbols = 'settings.symbols';

  final KeyValueStore _store;

  late bool music;
  late bool sound;
  late bool haptics;
  late bool reducedMotion;
  late bool symbols;

  Future<void> setMusic(bool v) => _set(_kMusic, v, () => music = v);
  Future<void> setSound(bool v) => _set(_kSound, v, () => sound = v);
  Future<void> setHaptics(bool v) => _set(_kHaptics, v, () => haptics = v);
  Future<void> setReducedMotion(bool v) => _set(_kReduced, v, () => reducedMotion = v);
  Future<void> setSymbols(bool v) => _set(_kSymbols, v, () => symbols = v);

  Future<void> _set(String key, bool v, VoidCallback apply) async {
    apply();
    notifyListeners();
    await _store.setBool(key, v);
  }
}
