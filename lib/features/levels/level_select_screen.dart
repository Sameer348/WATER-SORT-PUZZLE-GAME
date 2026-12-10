import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../audio/audio_manager.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/background.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/glass_card.dart';
import '../../game/models/level.dart';
import '../gameplay/gameplay_screen.dart';

/// Scrollable grid of all levels, grouped by difficulty tier.
class LevelSelectScreen extends StatefulWidget {
  const LevelSelectScreen({super.key});

  @override
  State<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends State<LevelSelectScreen> {
  ScrollController? _scroll;
  static const _columns = 5;
  static const _headerH = 64.0;

  double _offsetFor(int levelId, double tileExtent, Map<Difficulty, int> starts) {
    var y = 0.0;
    for (final d in Difficulty.values) {
      final start = starts[d];
      if (start == null) continue;
      final end = d.index + 1 < Difficulty.values.length
          ? (starts[Difficulty.values[d.index + 1]] ?? 1 << 30)
          : 1 << 30;
      y += _headerH;
      if (levelId < end) {
        return y + ((levelId - start) ~/ _columns) * tileExtent;
      }
      final count = end - start;
      y += (count / _columns).ceil() * tileExtent;
    }
    return 0;
  }

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final levels = s.levels;
    final starts = levels.tierStarts;
    return Scaffold(
      body: GradientBackground(
        colors: Backgrounds.menu,
        animate: !s.settings.reducedMotion,
        seed: 3,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: [
                    RoundIconButton(
                      icon: Icons.arrow_back_rounded,
                      label: 'Back',
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 14),
                    Text('Levels', style: AppText.title),
                    const Spacer(),
                    ListenableBuilder(
                      listenable: s.progress,
                      builder: (_, _) => Text(
                        '${s.progress.completedCount} / ${levels.count}',
                        style: AppText.heading.copyWith(color: AppColors.textDim),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final width = c.maxWidth.clamp(0.0, 640.0);
                    final tile = (width - 32) / _columns;
                    _scroll ??= ScrollController(
                      initialScrollOffset: (_offsetFor(s.progress.current, tile, starts) - c.maxHeight * 0.35).clamp(
                        0.0,
                        double.infinity,
                      ),
                    );
                    return Center(
                      child: SizedBox(
                        width: width,
                        child: ListenableBuilder(
                          listenable: s.progress,
                          builder: (context, _) => CustomScrollView(
                            controller: _scroll,
                            slivers: [
                              for (final d in Difficulty.values)
                                if (starts[d] != null) ...[
                                  SliverToBoxAdapter(child: _TierHeader(d, starts, levels.count)),
                                  SliverPadding(
                                    padding: const EdgeInsets.symmetric(horizontal: 16),
                                    sliver: SliverGrid(
                                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: _columns,
                                        mainAxisExtent: tile,
                                      ),
                                      delegate: SliverChildBuilderDelegate(
                                        (context, i) => _LevelTile(id: starts[d]! + i),
                                        childCount: _tierCount(d, starts, levels.count),
                                      ),
                                    ),
                                  ),
                                ],
                              const SliverToBoxAdapter(child: SizedBox(height: 40)),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static int _tierCount(Difficulty d, Map<Difficulty, int> starts, int total) {
    final start = starts[d]!;
    for (var i = d.index + 1; i < Difficulty.values.length; i++) {
      final n = starts[Difficulty.values[i]];
      if (n != null) return n - start;
    }
    return total - start + 1;
  }
}

class _TierHeader extends StatelessWidget {
  const _TierHeader(this.d, this.starts, this.total);
  final Difficulty d;
  final Map<Difficulty, int> starts;
  final int total;

  @override
  Widget build(BuildContext context) {
    final start = starts[d]!;
    final end = start + _LevelSelectScreenState._tierCount(d, starts, total) - 1;
    final colors = Backgrounds.forDifficulty(d);
    return SizedBox(
      height: _LevelSelectScreenState._headerH,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
        child: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [colors[1], colors[2]]),
              ),
            ),
            const SizedBox(width: 10),
            Text(d.label.toUpperCase(), style: AppText.heading.copyWith(letterSpacing: 1.6)),
            const Spacer(),
            Text('$start – $end', style: AppText.label),
          ],
        ),
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({required this.id});
  final int id;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final p = s.progress;
    final unlocked = p.isUnlocked(id);
    final stars = p.starsFor(id);
    final current = id == p.unlocked;
    final level = s.levels.level(id);
    return Padding(
      padding: const EdgeInsets.all(5),
      child: Pressable(
        onTap: unlocked
            ? () {
                s.audio.play(Sfx.tap);
                s.haptics.selection();
                Navigator.of(context).push(FadeRoute(GameplayScreen(levelId: id), reduced: s.settings.reducedMotion));
              }
            : null,
        enabled: unlocked,
        semanticLabel: unlocked ? 'Level $id, $stars stars' : 'Level $id, locked',
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: current
                ? AppColors.primaryButton
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: unlocked
                        ? [Colors.white.withValues(alpha: 0.24), Colors.white.withValues(alpha: 0.08)]
                        : [Colors.black.withValues(alpha: 0.25), Colors.black.withValues(alpha: 0.15)],
                  ),
            border: Border.all(color: current ? Colors.white : AppColors.stroke, width: current ? 2 : 1),
            boxShadow: current ? [BoxShadow(color: AppColors.accent2.withValues(alpha: 0.6), blurRadius: 14)] : null,
          ),
          child: Stack(
            children: [
              Center(
                child: unlocked
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('$id', style: AppText.heading.copyWith(fontSize: 20)),
                      )
                    : Icon(Icons.lock_rounded, color: Colors.white.withValues(alpha: 0.35), size: 20),
              ),
              if (stars > 0)
                Positioned(
                  bottom: 4,
                  left: 0,
                  right: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 3; i++)
                        Icon(Icons.star_rounded, size: 11, color: i < stars ? AppColors.gold : Colors.white24),
                    ],
                  ),
                ),
              if (unlocked && level.modes.any((m) => m != LevelMode.classic))
                Positioned(
                  top: 4,
                  right: 5,
                  child: Icon(_modeIcon(level), size: 11, color: Colors.white.withValues(alpha: 0.8)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static IconData _modeIcon(LevelConfig l) {
    if (l.isChallenge) return Icons.bolt_rounded;
    if (l.isHidden) return Icons.visibility_off_rounded;
    return Icons.science_rounded;
  }
}
