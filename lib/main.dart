import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'app_services.dart';
import 'audio/audio_manager.dart';
import 'game/levels/level_repository.dart';
import 'storage/local_storage.dart';
import 'storage/progress_repository.dart';
import 'storage/settings_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

  // Everything is loaded from the app bundle / device – no network.
  final store = await SharedPrefsStore.open();
  final levels = LevelRepository.fromJsonString(await rootBundle.loadString('assets/levels/levels.json'));
  final settings = SettingsRepository(store);
  final audio = AudioManager(settings);
  final services = AppServices(
    levels: levels,
    progress: ProgressRepository(store, levelCount: levels.count),
    settings: settings,
    audio: audio,
  );
  runApp(PrismPourApp(services: services));
  // Audio preloading happens after the first frame so launch stays fast.
  audio.init();
}
