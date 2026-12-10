import 'package:flutter/services.dart';

import '../../storage/settings_repository.dart';

/// Haptic feedback through Flutter's built-in API (no package needed),
/// gated by the player's setting.
class Haptics {
  Haptics(this.settings);
  final SettingsRepository settings;

  void selection() {
    if (settings.haptics) HapticFeedback.selectionClick();
  }

  void light() {
    if (settings.haptics) HapticFeedback.lightImpact();
  }

  void medium() {
    if (settings.haptics) HapticFeedback.mediumImpact();
  }

  void heavy() {
    if (settings.haptics) HapticFeedback.heavyImpact();
  }

  void error() {
    if (settings.haptics) HapticFeedback.heavyImpact();
  }
}
