import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/glass_card.dart';
import '../../game/engine/game_session.dart';

/// Shown when a challenge level's move limit is reached.
class OutOfMovesOverlay extends StatelessWidget {
  const OutOfMovesOverlay({
    super.key,
    required this.canAssist,
    required this.onRetry,
    required this.onUndo,
    required this.onAssist,
  });

  final bool canAssist;
  final VoidCallback onRetry, onUndo, onAssist;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.5),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: GlassCard(
                solid: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.hourglass_bottom_rounded, color: AppColors.gold, size: 48),
                    const SizedBox(height: 8),
                    Text('Out of moves', style: AppText.title),
                    const SizedBox(height: 8),
                    Text(
                      'This challenge has a move limit. Try again, undo, or take free extra moves.',
                      style: AppText.body,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    if (canAssist) ...[
                      PrimaryButton(
                        label: '+${GameSession.assistMoveBonus} MOVES',
                        icon: Icons.more_time_rounded,
                        gradient: AppColors.goldButton,
                        height: 56,
                        onTap: onAssist,
                      ),
                      const SizedBox(height: 12),
                    ],
                    PrimaryButton(label: 'TRY AGAIN', icon: Icons.refresh_rounded, height: 56, onTap: onRetry),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: onUndo,
                      icon: const Icon(Icons.undo_rounded, color: Colors.white),
                      label: Text('Undo last move', style: AppText.heading.copyWith(fontSize: 15)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
