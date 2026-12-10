import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../audio/audio_manager.dart';
import '../../core/constants/app_info.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/background.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/glass_card.dart';
import '../privacy/privacy_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmReset(BuildContext context, AppServices s) async {
    s.audio.play(Sfx.tap);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog.adaptive(
        title: const Text('Reset all progress?'),
        content: const Text(
          'This erases your unlocked levels, stars and saved game on this device. '
          'Your settings are kept. This cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reset', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await s.progress.reset();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Progress reset')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      body: GradientBackground(
        colors: Backgrounds.menu,
        animate: !s.settings.reducedMotion,
        seed: 7,
        child: SafeArea(
          child: ListenableBuilder(
            listenable: s.settings,
            builder: (context, _) {
              final st = s.settings;
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
                    children: [
                      Row(
                        children: [
                          RoundIconButton(
                            icon: Icons.arrow_back_rounded,
                            label: 'Back',
                            onTap: () => Navigator.of(context).pop(),
                          ),
                          const SizedBox(width: 14),
                          Text('Settings', style: AppText.title),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _Section('AUDIO', [
                        _SwitchRow(
                          Icons.music_note_rounded,
                          'Music',
                          'Relaxing background music',
                          st.music,
                          st.setMusic,
                        ),
                        _SwitchRow(
                          Icons.graphic_eq_rounded,
                          'Sound effects',
                          'Pouring, glass and victory sounds',
                          st.sound,
                          st.setSound,
                        ),
                      ]),
                      _Section('FEEL', [
                        _SwitchRow(
                          Icons.vibration_rounded,
                          'Haptics',
                          'Gentle vibration feedback',
                          st.haptics,
                          st.setHaptics,
                        ),
                        _SwitchRow(
                          Icons.motion_photos_off_rounded,
                          'Reduced motion',
                          'Shorter, calmer animations without tilting',
                          st.reducedMotion,
                          st.setReducedMotion,
                        ),
                        _SwitchRow(
                          Icons.category_rounded,
                          'Colour symbols',
                          'Show a shape on every colour (colour-blind friendly)',
                          st.symbols,
                          st.setSymbols,
                        ),
                      ]),
                      _Section('PRIVACY', [
                        _LinkRow(Icons.shield_moon_rounded, 'Privacy information', () {
                          s.audio.play(Sfx.tap);
                          Navigator.of(context).push(FadeRoute(const PrivacyScreen(), reduced: st.reducedMotion));
                        }),
                      ]),
                      _Section('DATA', [
                        _LinkRow(
                          Icons.restart_alt_rounded,
                          'Reset progress',
                          () => _confirmReset(context, s),
                          danger: true,
                        ),
                      ]),
                      const SizedBox(height: 10),
                      Center(child: Text('${AppInfo.name} ${AppInfo.version}', style: AppText.label)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, bottom: 8),
          child: Text(title, style: AppText.label),
        ),
        GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          radius: 22,
          child: Column(children: children),
        ),
      ],
    ),
  );
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow(this.icon, this.title, this.subtitle, this.value, this.onChanged);
  final IconData icon;
  final String title, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: AppColors.accent, size: 26),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.heading.copyWith(fontSize: 16)),
                  Text(subtitle, style: AppText.body.copyWith(fontSize: 13)),
                ],
              ),
            ),
            Switch.adaptive(value: value, onChanged: onChanged, activeTrackColor: AppColors.accent),
          ],
        ),
      ),
    ),
  );
}

class _LinkRow extends StatelessWidget {
  const _LinkRow(this.icon, this.title, this.onTap, {this.danger = false});
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: title,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Icon(icon, color: danger ? AppColors.danger : AppColors.accent, size: 26),
          const SizedBox(width: 14),
          Expanded(
            child: Text(title, style: AppText.heading.copyWith(fontSize: 16, color: danger ? AppColors.danger : null)),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textDim),
        ],
      ),
    ),
  );
}
