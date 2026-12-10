import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../audio/audio_manager.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/background.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/decor_bottle.dart';
import '../../core/widgets/glass_card.dart';
import '../../game/models/bottle.dart';
import '../../rendering/bottle_visual.dart';
import '../gameplay/gameplay_screen.dart';
import '../levels/level_select_screen.dart';
import '../privacy/privacy_screen.dart';
import '../settings/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(vsync: this, duration: const Duration(seconds: 4));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = AppScope.of(context).settings.reducedMotion;
    if (reduced) {
      _bob.stop();
    } else if (!_bob.isAnimating) {
      _bob.repeat();
    }
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  void _open(Widget page) {
    final s = AppScope.of(context);
    s.audio.play(Sfx.tap);
    s.haptics.selection();
    Navigator.of(context).push(FadeRoute(page, reduced: s.settings.reducedMotion));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([s.progress, s.settings]),
      builder: (context, _) {
        final p = s.progress;
        final level = s.levels.level(p.current);
        final hasSave = p.hasSessionFor(level.id);
        final frac = p.completedCount / s.levels.count;
        return Scaffold(
          body: GradientBackground(
            colors: Backgrounds.menu,
            animate: !s.settings.reducedMotion,
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, c) {
                  final compact = c.maxHeight < 640;
                  // Tablets get a wider column so the showcase fills the screen.
                  final tablet = c.maxWidth >= 700 && c.maxHeight >= 900;
                  return Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: tablet ? 680 : 520),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        child: Column(
                          children: [
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                RoundIconButton(
                                  icon: Icons.grid_view_rounded,
                                  label: 'Levels',
                                  onTap: () => _open(const LevelSelectScreen()),
                                ),
                                const Spacer(),
                                _StarsPill(stars: p.totalStars),
                                const Spacer(),
                                RoundIconButton(
                                  icon: Icons.settings_rounded,
                                  label: 'Settings',
                                  onTap: () => _open(const SettingsScreen()),
                                ),
                              ],
                            ),
                            SizedBox(height: compact ? 8 : 24),
                            LogoText(size: compact ? 40 : (tablet ? 72 : 54)),
                            Expanded(child: _BottleShowcase(anim: _bob)),
                            GlassCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Row(
                                            children: [
                                              Text('LEVEL ${level.id}', style: AppText.title),
                                              const SizedBox(width: 10),
                                              _Chip(level.difficulty.label),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text('${p.completedCount}/${s.levels.count}', style: AppText.label),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Stack(
                                      children: [
                                        Container(height: 10, color: Colors.white.withValues(alpha: 0.12)),
                                        FractionallySizedBox(
                                          widthFactor: frac.clamp(0.0, 1.0),
                                          child: Container(
                                            height: 10,
                                            decoration: const BoxDecoration(gradient: AppColors.primaryButton),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: compact ? 12 : 20),
                            PrimaryButton(
                              label: hasSave ? 'CONTINUE' : 'PLAY',
                              subtitle: 'Level ${level.id}',
                              icon: hasSave ? Icons.play_circle_fill_rounded : Icons.play_arrow_rounded,
                              height: compact ? 60 : 70,
                              onTap: () => _open(GameplayScreen(levelId: level.id)),
                            ),
                            const SizedBox(height: 14),
                            Pressable(
                              onTap: () => _open(const PrivacyScreen()),
                              semanticLabel: 'Privacy information',
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.shield_moon_rounded, size: 16, color: AppColors.textDim),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          'No ads · No tracking · Plays offline',
                                          style: AppText.label.copyWith(letterSpacing: 0.3),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(height: compact ? 4 : 12),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StarsPill extends StatelessWidget {
  const _StarsPill({required this.stars});
  final int stars;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, color: AppColors.gold, size: 20),
          const SizedBox(width: 4),
          Text('$stars', style: AppText.heading.copyWith(fontSize: 16)),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      color: AppColors.accent2.withValues(alpha: 0.3),
      border: Border.all(color: AppColors.accent2.withValues(alpha: 0.6)),
    ),
    child: Text(text.toUpperCase(), style: AppText.label.copyWith(color: Colors.white, fontSize: 11)),
  );
}

/// Three premium decorative bottles gently floating.
class _BottleShowcase extends StatelessWidget {
  const _BottleShowcase({required this.anim});
  final Animation<double> anim;

  static const _sets = [
    [LiquidSegment(6, 1), LiquidSegment(5, 1), LiquidSegment(11, 2)],
    [LiquidSegment(0, 1), LiquidSegment(8, 1), LiquidSegment(7, 1), LiquidSegment(2, 1)],
    [LiquidSegment(4, 2), LiquidSegment(1, 1.4)],
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = math.min(c.maxWidth * (c.maxWidth > 600 ? 0.2 : 0.17), c.maxHeight / 4.2);
        if (w < 16) return const SizedBox.shrink();
        return AnimatedBuilder(
          animation: anim,
          builder: (context, _) {
            final t = anim.value * 2 * math.pi;
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 3; i++)
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: w * 0.28),
                    child: Transform.translate(
                      offset: Offset(0, math.sin(t + i * 2.1) * w * 0.12 - (i == 1 ? w * 0.35 : 0)),
                      child: Transform.rotate(
                        angle: math.sin(t + i) * 0.04,
                        child: DecorBottle(
                          width: i == 1 ? w * 1.15 : w,
                          shape: i == 2 ? BottleShape.flask : BottleShape.classic,
                          segments: _sets[i],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
