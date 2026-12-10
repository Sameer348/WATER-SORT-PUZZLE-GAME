import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Frosted-glass style panel. Deliberately *no* BackdropFilter blur: a
/// translucent gradient reads as glass and costs nothing to composite.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 26,
    this.solid = false,
  });

  /// Dialog style: a nearly opaque dark panel so the board behind does not
  /// compete with the text.

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: solid
              ? const [Color(0xF2302A66), Color(0xF21A1840)]
              : [Colors.white.withValues(alpha: 0.16), Colors.white.withValues(alpha: 0.05)],
        ),
        border: Border.all(color: AppColors.stroke),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 24, offset: const Offset(0, 10)),
        ],
      ),
      child: child,
    );
  }
}

/// Logo word-mark with a gradient fill.
class LogoText extends StatelessWidget {
  const LogoText({super.key, this.size = 48});
  final double size;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (r) => AppColors.logo.createShader(r),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'PRISM',
            style: AppText.display.copyWith(fontSize: size, letterSpacing: size * 0.12),
          ),
          Text(
            'POUR',
            style: AppText.display.copyWith(fontSize: size * 0.62, letterSpacing: size * 0.34, height: 1.1),
          ),
        ],
      ),
    );
  }
}

/// Fade + slight upward slide page route used across the app.
class FadeRoute<T> extends PageRouteBuilder<T> {
  FadeRoute(Widget page, {bool reduced = false})
    : super(
        transitionDuration: Duration(milliseconds: reduced ? 120 : 380),
        reverseTransitionDuration: Duration(milliseconds: reduced ? 100 : 280),
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (_, a, _, child) {
          final curved = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: reduced
                ? child
                : SlideTransition(
                    position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved),
                    child: child,
                  ),
          );
        },
      );
}
