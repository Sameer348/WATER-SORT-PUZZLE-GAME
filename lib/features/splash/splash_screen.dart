import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../core/constants/app_info.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/background.dart';
import '../../core/widgets/decor_bottle.dart';
import '../../core/widgets/glass_card.dart';
import '../../rendering/bottle_visual.dart';
import '../home/home_screen.dart';

/// Animated splash: a bottle fills with layered colour while the logo
/// fades in, then a smooth transition to the home screen.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _navigated = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_navigatedInit) return;
    _navigatedInit = true;
    final reduced = AppScope.of(context).settings.reducedMotion;
    _c =
        AnimationController(
            vsync: this,
            duration: Duration(milliseconds: reduced ? 700 : 2100),
          )
          ..addStatusListener((s) {
            if (s == AnimationStatus.completed) _go();
          })
          ..forward();
  }

  bool _navigatedInit = false;

  void _go() {
    if (_navigated || !mounted) return;
    _navigated = true;
    final services = AppScope.of(context);
    services.audio.startMusic();
    Navigator.of(context).pushReplacement(FadeRoute(const HomeScreen(), reduced: services.settings.reducedMotion));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        colors: Backgrounds.menu,
        child: GestureDetector(
          onTap: _go,
          child: Center(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final t = _c.value;
                final fill = Curves.easeInOut.transform((t / 0.7).clamp(0.0, 1.0)) * 4;
                final segs = <LiquidSegment>[];
                const colors = [5, 7, 8, 2];
                var left = fill;
                for (final c in colors) {
                  if (left <= 0) break;
                  segs.add(LiquidSegment(c, left.clamp(0.0, 1.0)));
                  left -= 1;
                }
                final logoT = Curves.easeOut.transform(((t - 0.35) / 0.4).clamp(0.0, 1.0));
                final w = MediaQuery.sizeOf(context).shortestSide * 0.2;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DecorBottle(width: w, segments: segs, complete: t > 0.75),
                    const SizedBox(height: 28),
                    Opacity(
                      opacity: logoT,
                      child: Transform.translate(offset: Offset(0, 16 * (1 - logoT)), child: const LogoText(size: 52)),
                    ),
                    const SizedBox(height: 14),
                    Opacity(
                      opacity: logoT,
                      child: Text(AppInfo.tagline, style: AppText.body),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
