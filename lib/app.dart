import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_services.dart';
import 'core/constants/app_info.dart';
import 'core/theme/app_theme.dart';
import 'features/home/home_screen.dart';
import 'features/splash/splash_screen.dart';

class PrismPourApp extends StatefulWidget {
  const PrismPourApp({super.key, required this.services, this.showSplash = true});

  final AppServices services;
  final bool showSplash;

  @override
  State<PrismPourApp> createState() => _PrismPourAppState();
}

class _PrismPourAppState extends State<PrismPourApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    widget.services.audio.setAppActive(state == AppLifecycleState.resumed);
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: widget.services,
      child: MaterialApp(
        title: AppInfo.name,
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: widget.showSplash ? const SplashScreen() : const HomeScreen(),
      ),
    );
  }
}
