import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/background.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/glass_card.dart';

/// Plain-language privacy information. Every statement here was checked
/// against the code and dependencies (see PRIVACY_AUDIT.md).
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  static const items = <(IconData, String, String)>[
    (
      Icons.person_off_rounded,
      'No account required',
      'There is no sign-up, login or registration. The game starts right away.',
    ),
    (
      Icons.badge_rounded,
      'No personal information',
      'We never ask for your name, email, phone number, location, contacts or photos.',
    ),
    (Icons.block_rounded, 'No advertisements', 'There are no ads of any kind, and no ad SDKs inside the app.'),
    (
      Icons.visibility_off_rounded,
      'No tracking or analytics',
      'No analytics, tracking, crash-reporting or advertising identifiers. Nothing about how you play leaves your device.',
    ),
    (
      Icons.wifi_off_rounded,
      'Fully offline',
      'All levels, sounds and graphics are inside the app. It never needs an internet connection.',
    ),
    (
      Icons.phone_iphone_rounded,
      'Progress saved on this device',
      'Your unlocked levels, stars, unfinished game and settings are stored locally on this device only. Deleting the app or using "Reset progress" removes them.',
    ),
    (
      Icons.lock_rounded,
      'No permissions',
      'The app does not request camera, microphone, location, contacts, photos or tracking permission.',
    ),
    (
      Icons.volunteer_activism_rounded,
      'Free boosters',
      'Hints, undo, extra bottles and assists are free. No purchases or subscriptions.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      body: GradientBackground(
        colors: Backgrounds.menu,
        animate: !s.settings.reducedMotion,
        seed: 9,
        child: SafeArea(
          child: Center(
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
                      Expanded(child: Text('Your privacy', style: AppText.title)),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Prism Pour is a calm puzzle game, nothing more. It collects no data at all.',
                    style: AppText.body.copyWith(fontSize: 16, color: Colors.white),
                  ),
                  const SizedBox(height: 18),
                  for (final (icon, title, body) in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GlassCard(
                        radius: 20,
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(icon, color: AppColors.success, size: 28),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(title, style: AppText.heading.copyWith(fontSize: 16)),
                                  const SizedBox(height: 4),
                                  Text(body, style: AppText.body.copyWith(fontSize: 14)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
