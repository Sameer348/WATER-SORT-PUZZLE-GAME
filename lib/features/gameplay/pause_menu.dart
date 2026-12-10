import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/glass_card.dart';

enum PauseAction { resume, restart, home }

/// Pause menu: resume, restart, home and sound settings.
Future<PauseAction?> showPauseMenu(BuildContext context, AppServices s) {
  return showGeneralDialog<PauseAction>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close pause menu',
    barrierColor: Colors.black.withValues(alpha: 0.55),
    transitionDuration: Duration(milliseconds: s.settings.reducedMotion ? 80 : 260),
    pageBuilder: (_, _, _) => _PauseMenu(s),
    transitionBuilder: (_, a, _, child) {
      final c = CurvedAnimation(parent: a, curve: Curves.easeOutBack);
      return FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 0.9, end: 1.0).animate(c), child: child),
      );
    },
  );
}

class _PauseMenu extends StatelessWidget {
  const _PauseMenu(this.s);
  final AppServices s;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Material(
            type: MaterialType.transparency,
            child: GlassCard(
              solid: true,
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
              child: ListenableBuilder(
                listenable: s.settings,
                builder: (context, _) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Paused', style: AppText.title),
                    const SizedBox(height: 20),
                    PrimaryButton(
                      label: 'RESUME',
                      icon: Icons.play_arrow_rounded,
                      height: 58,
                      onTap: () => Navigator.of(context).pop(PauseAction.resume),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _MenuButton(
                            icon: Icons.refresh_rounded,
                            label: 'Restart',
                            onTap: () => Navigator.of(context).pop(PauseAction.restart),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _MenuButton(
                            icon: Icons.home_rounded,
                            label: 'Home',
                            onTap: () => Navigator.of(context).pop(PauseAction.home),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _Toggle(
                      icon: Icons.graphic_eq_rounded,
                      label: 'Sound effects',
                      value: s.settings.sound,
                      onChanged: s.settings.setSound,
                    ),
                    _Toggle(
                      icon: Icons.music_note_rounded,
                      label: 'Music',
                      value: s.settings.music,
                      onChanged: s.settings.setMusic,
                    ),
                    _Toggle(
                      icon: Icons.vibration_rounded,
                      label: 'Haptics',
                      value: s.settings.haptics,
                      onChanged: s.settings.setHaptics,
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

class _MenuButton extends StatelessWidget {
  const _MenuButton({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          color: Colors.white.withValues(alpha: 0.12),
          border: Border.all(color: AppColors.stroke),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 8),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, style: AppText.heading.copyWith(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.icon, required this.label, required this.value, required this.onChanged});
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, color: AppColors.textDim, size: 22),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: AppText.heading.copyWith(fontSize: 16))),
          Switch.adaptive(value: value, onChanged: onChanged, activeTrackColor: AppColors.accent),
        ],
      ),
    );
  }
}
