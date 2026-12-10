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
        builder: (context, child) => TabletScale(child: child!),
      ),
    );
  }
}

/// On tablets the phone-sized UI looks tiny, so the whole app is laid out at
/// a smaller logical size and scaled up uniformly. Phones are untouched.
class TabletScale extends StatelessWidget {
  const TabletScale({super.key, required this.child});

  final Widget child;

  static double factorFor(Size size) {
    final shortest = size.shortestSide;
    if (shortest < 700) return 1;
    return (shortest / 600).clamp(1.0, 1.4);
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final f = factorFor(mq.size);
    if (f == 1) return child;
    final logical = mq.size / f;
    return FittedBox(
      fit: BoxFit.fill,
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: logical.width,
        height: logical.height,
        child: MediaQuery(
          data: mq.copyWith(
            size: logical,
            padding: mq.padding / f,
            viewPadding: mq.viewPadding / f,
            viewInsets: mq.viewInsets / f,
            devicePixelRatio: mq.devicePixelRatio * f,
          ),
          child: child,
        ),
      ),
    );
  }
}
