import 'package:flutter/widgets.dart';

import 'audio/audio_manager.dart';
import 'core/utilities/haptics.dart';
import 'game/levels/level_repository.dart';
import 'storage/progress_repository.dart';
import 'storage/settings_repository.dart';

/// Everything screens need, created once at startup. No singletons, so
/// tests can build the app with in-memory storage and silent audio.
class AppServices {
  AppServices({required this.levels, required this.progress, required this.settings, required this.audio})
    : haptics = Haptics(settings);

  final LevelRepository levels;
  final ProgressRepository progress;
  final SettingsRepository settings;
  final AudioManager audio;
  final Haptics haptics;
}

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.services;

  @override
  bool updateShouldNotify(AppScope oldWidget) => oldWidget.services != services;
}
