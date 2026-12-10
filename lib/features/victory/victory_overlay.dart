import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../animations/victory_animation.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/glass_card.dart';
import '../../game/models/level.dart';

/// Level-completed screen, shown over the solved board.
class VictoryOverlay extends StatefulWidget {
  const VictoryOverlay({
    super.key,
    required this.level,
    required this.moves,
    required this.stars,
    required this.isLast,
    required this.reducedMotion,
    required this.onNext,
    required this.onReplay,
    required this.onHome,
  });

  final LevelConfig level;
  final int moves;
  final int stars;
  final bool isLast;
  final bool reducedMotion;
  final VoidCallback onNext, onReplay, onHome;

  @override
  State<VictoryOverlay> createState() => _VictoryOverlayState();
}

class _VictoryOverlayState extends State<VictoryOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.reducedMotion ? 1 : 1500),
  )..forward();

  static const _titles = ['Splendid!', 'Brilliant!', 'Perfect pour!', 'Crystal clear!', 'Beautiful!'];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isLast ? 'All levels complete!' : _titles[widget.level.id % _titles.length];
    return Positioned.fill(
      child: Stack(
        children: [
          FadeTransition(
            opacity: CurvedAnimation(parent: _c, curve: const Interval(0, 0.3)),
            child: ColoredBox(color: Colors.black.withValues(alpha: 0.5)),
          ),
          if (!widget.reducedMotion) const Positioned.fill(child: IgnorePointer(child: ConfettiRain())),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, child) {
                    final t = Curves.easeOutBack.transform(math.min(1, _c.value / 0.35));
                    return Opacity(
                      opacity: math.min(1, _c.value / 0.2),
                      child: Transform.scale(scale: 0.8 + 0.2 * t, child: child),
                    );
                  },
                  child: GlassCard(
                    solid: true,
                    padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'LEVEL ${widget.level.id} COMPLETE',
                          style: AppText.label.copyWith(color: AppColors.accent),
                        ),
                        const SizedBox(height: 8),
                        ShaderMask(
                          shaderCallback: (r) => AppColors.logo.createShader(r),
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: AppText.display.copyWith(fontSize: 34),
                          ),
                        ),
                        const SizedBox(height: 18),
                        AnimatedBuilder(
                          animation: _c,
                          builder: (context, _) => Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [for (var i = 0; i < 3; i++) _star(i)],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text('${widget.moves} moves · par ${widget.level.par}', style: AppText.body),
                        const SizedBox(height: 22),
                        PrimaryButton(
                          label: widget.isLast ? 'HOME' : 'NEXT LEVEL',
                          icon: widget.isLast ? Icons.home_rounded : Icons.arrow_forward_rounded,
                          height: 60,
                          onTap: widget.isLast ? widget.onHome : widget.onNext,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _Secondary(icon: Icons.replay_rounded, label: 'Replay', onTap: widget.onReplay),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _Secondary(icon: Icons.home_rounded, label: 'Home', onTap: widget.onHome),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _star(int i) {
    final earned = i < widget.stars;
    final start = 0.3 + i * 0.17;
    final t = ((_c.value - start) / 0.25).clamp(0.0, 1.0);
    final s = earned ? Curves.elasticOut.transform(t) : 1.0;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 4).copyWith(bottom: i == 1 ? 14 : 0),
      child: Transform.scale(
        scale: earned ? s : 1,
        child: Icon(
          Icons.star_rounded,
          size: i == 1 ? 64 : 50,
          color: earned && t > 0 ? AppColors.gold : Colors.white.withValues(alpha: 0.18),
          shadows: earned ? [const Shadow(color: Color(0xAAFFB443), blurRadius: 18)] : null,
        ),
      ),
    );
  }
}

class _Secondary extends StatelessWidget {
  const _Secondary({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: label,
    child: Container(
      height: 50,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        color: Colors.white.withValues(alpha: 0.12),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 22),
          const SizedBox(width: 8),
          Text(label, style: AppText.heading.copyWith(fontSize: 15)),
        ],
      ),
    ),
  );
}
