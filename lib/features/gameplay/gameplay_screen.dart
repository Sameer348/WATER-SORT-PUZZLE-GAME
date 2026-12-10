import 'dart:async';

import 'package:flutter/material.dart';

import '../../app_services.dart';
import '../../audio/audio_manager.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/background.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/glass_card.dart';
import '../../game/engine/game_session.dart';
import '../../game/engine/rules.dart';
import '../../game/models/level.dart';
import '../../rendering/bottle_painter.dart';
import '../victory/victory_overlay.dart';
import 'board_controller.dart';
import 'out_of_moves_overlay.dart';
import 'pause_menu.dart';

class GameplayScreen extends StatefulWidget {
  const GameplayScreen({super.key, required this.levelId});
  final int levelId;

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen> with TickerProviderStateMixin {
  late AppServices _s;
  late LevelConfig _level;
  late BoardController _board;
  late BoardPainter _painter;
  bool _ready = false;
  bool _won = false;
  bool _showVictory = false;
  bool _outOfMoves = false;
  int _stars = 0;
  String? _toast;
  Timer? _toastTimer;
  bool _showIntro = false;
  Timer? _introTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    _s = AppScope.of(context);
    _level = _s.levels.level(widget.levelId);
    WidgetsBinding.instance.addPostFrameCallback((_) => _s.progress.setCurrent(_level.id));

    GameSession? session;
    final saved = _s.progress.savedSession;
    if (saved != null) session = GameSession.fromJson(_level, saved);
    session ??= GameSession(_level);

    _board = BoardController(
      session: session,
      vsync: this,
      reducedMotion: _s.settings.reducedMotion,
      symbols: _s.settings.symbols,
    );
    _painter = _board.painter();
    _wireEvents();
    _s.settings.addListener(_onSettings);
    _showIntro = _level.modes.any((m) => m != LevelMode.classic) && session.moves == 0;
    if (_showIntro) {
      _introTimer = Timer(const Duration(seconds: 5), () {
        if (mounted) setState(() => _showIntro = false);
      });
    }
  }

  void _onSettings() {
    _board.reducedMotion = _s.settings.reducedMotion;
    _board.symbols = _s.settings.symbols;
    if (mounted) setState(() {});
  }

  void _wireEvents() {
    final e = _board.events;
    e.onSelect = () {
      _s.audio.play(Sfx.select);
      _s.haptics.selection();
    };
    e.onDeselect = () => _s.haptics.selection();
    e.onPour = (amount) {
      _s.audio.play(Sfx.pour);
      _s.audio.play(Sfx.fill);
      _s.haptics.light();
      if (_showIntro) setState(() => _showIntro = false);
    };
    e.onInvalid = (reason) {
      _s.audio.play(Sfx.invalid);
      _s.haptics.medium();
      final msg = switch (reason) {
        PourCheck.colorMismatch => 'Colours must match',
        PourCheck.destinationFull => 'That bottle is full',
        PourCheck.tintMismatch => 'Tinted bottles only take their colour',
        PourCheck.sourceLocked => 'This bottle is complete',
        _ => null,
      };
      if (msg != null) _showToast(msg, short: true);
    };
    e.onBottleComplete = () {
      _s.audio.play(Sfx.complete);
      _s.haptics.medium();
    };
    e.onReveal = () => _s.audio.play(Sfx.reveal);
    e.onWin = _onWin;
    e.onOutOfMoves = () {
      _s.haptics.heavy();
      setState(() => _outOfMoves = true);
    };
    e.onStateChanged = () {
      if (!mounted) return;
      final status = _board.session.status;
      if (status == SessionStatus.playing) {
        _s.progress.saveSession(_board.session.toJson());
      }
      setState(() {});
    };
  }

  Future<void> _onWin() async {
    if (_won) return;
    _won = true;
    _s.audio.play(Sfx.win);
    _s.haptics.heavy();
    final stars = await _s.progress.completeLevel(_level.id, moves: _board.session.moves, par: _level.par);
    await Future.delayed(Duration(milliseconds: _s.settings.reducedMotion ? 250 : 1100));
    if (!mounted) return;
    setState(() {
      _stars = stars;
      _showVictory = true;
    });
  }

  void _showToast(String msg, {bool short = false}) {
    _toastTimer?.cancel();
    setState(() => _toast = msg);
    _toastTimer = Timer(Duration(milliseconds: short ? 1400 : 2600), () {
      if (mounted) setState(() => _toast = null);
    });
  }

  void _tapSfx() {
    _s.audio.play(Sfx.tap);
    _s.haptics.selection();
  }

  // ---- boosters --------------------------------------------------------------

  void _undo() {
    _tapSfx();
    if (_board.undo()) {
      setState(() => _outOfMoves = false);
    } else {
      _showToast('Nothing to undo', short: true);
    }
  }

  void _restart() {
    _tapSfx();
    _board.restart();
    setState(() {
      _outOfMoves = false;
      _won = false;
      _showVictory = false;
    });
  }

  Future<void> _hint() async {
    _tapSfx();
    setState(() {});
    final r = await _board.hint();
    if (!mounted) return;
    setState(() {});
    if (r == HintResult.noSolution) {
      _showToast('No solution from here – try Undo or an extra bottle');
    } else if (r == HintResult.shown) {
      _s.audio.play(Sfx.reveal);
    }
  }

  void _extraBottle() {
    _tapSfx();
    if (_board.addExtraBottle()) {
      _s.audio.play(Sfx.complete);
      _showToast('Extra bottle added', short: true);
    } else {
      _showToast('Extra bottle already used on this level', short: true);
    }
    setState(() {});
  }

  void _assist() {
    _tapSfx();
    final r = _board.assist();
    switch (r) {
      case AssistResult.revealedHidden:
        _s.audio.play(Sfx.reveal);
        _showToast('All hidden colours revealed');
      case AssistResult.addedMoves:
        _s.audio.play(Sfx.reveal);
        _showToast('+${GameSession.assistMoveBonus} moves');
      case AssistResult.unavailable:
        _showToast('Assist already used on this level', short: true);
    }
    setState(() => _outOfMoves = false);
  }

  Future<void> _pause() async {
    _tapSfx();
    final action = await showPauseMenu(context, _s);
    if (!mounted) return;
    switch (action) {
      case PauseAction.restart:
        _restart();
      case PauseAction.home:
        Navigator.of(context).popUntil((r) => r.isFirst);
      case PauseAction.resume:
      case null:
        break;
    }
  }

  void _next() {
    _tapSfx();
    final next = _level.id + 1;
    if (next > _s.levels.count) {
      Navigator.of(context).popUntil((r) => r.isFirst);
      return;
    }
    Navigator.of(context).pushReplacement(FadeRoute(GameplayScreen(levelId: next), reduced: _s.settings.reducedMotion));
  }

  void _replay() {
    _restart();
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    _introTimer?.cancel();
    _s.settings.removeListener(_onSettings);
    _board.dispose();
    super.dispose();
  }

  // ---- UI ----------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final session = _board.session;
    return PopScope(
      canPop: true,
      child: Scaffold(
        body: GradientBackground(
          colors: Backgrounds.forDifficulty(_level.difficulty),
          animate: !_s.settings.reducedMotion,
          seed: _level.difficulty.index + 5,
          child: Stack(
            children: [
              SafeArea(
                child: Column(
                  children: [
                    _TopBar(
                      level: _level,
                      moves: session.moves,
                      movesLeft: session.movesLeft,
                      soundOn: _s.settings.sound,
                      onPause: _pause,
                      onSound: () {
                        _s.settings.setSound(!_s.settings.sound);
                        _s.haptics.selection();
                      },
                    ),
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: LayoutBuilder(
                              builder: (context, c) {
                                _board.setSize(Size(c.maxWidth, c.maxHeight));
                                return GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTapUp: (d) {
                                    if (_showIntro) setState(() => _showIntro = false);
                                    _board.tapAt(d.localPosition);
                                  },
                                  child: Semantics(
                                    label: 'Game board with ${session.board.length} bottles',
                                    child: RepaintBoundary(
                                      child: CustomPaint(painter: _painter, size: Size.infinite),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          if (_showIntro)
                            Positioned(
                              left: 0,
                              right: 0,
                              top: 0,
                              child: _ModeIntro(level: _level, onClose: () => setState(() => _showIntro = false)),
                            ),
                        ],
                      ),
                    ),
                    _BoosterBar(
                      canUndo: session.canUndo,
                      canExtra: session.canAddExtraBottle,
                      showAssist: _level.isHidden || _level.isChallenge,
                      canAssist: session.canAssist,
                      assistIcon: _level.isChallenge && !_level.isHidden
                          ? Icons.more_time_rounded
                          : Icons.visibility_rounded,
                      hinting: _board.hinting,
                      onUndo: _undo,
                      onRestart: _restart,
                      onHint: _hint,
                      onExtra: _extraBottle,
                      onAssist: _assist,
                    ),
                  ],
                ),
              ),
              if (_toast != null)
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: MediaQuery.paddingOf(context).bottom + 110,
                  child: IgnorePointer(child: _Toast(text: _toast!)),
                ),
              if (_outOfMoves && !_showVictory)
                OutOfMovesOverlay(canAssist: session.canAssist, onRetry: _restart, onUndo: _undo, onAssist: _assist),
              if (_showVictory)
                VictoryOverlay(
                  level: _level,
                  moves: session.moves,
                  stars: _stars,
                  isLast: _level.id >= _s.levels.count,
                  reducedMotion: _s.settings.reducedMotion,
                  onNext: _next,
                  onReplay: _replay,
                  onHome: () {
                    _tapSfx();
                    Navigator.of(context).popUntil((r) => r.isFirst);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.level,
    required this.moves,
    required this.movesLeft,
    required this.soundOn,
    required this.onPause,
    required this.onSound,
  });

  final LevelConfig level;
  final int moves;
  final int? movesLeft;
  final bool soundOn;
  final VoidCallback onPause;
  final VoidCallback onSound;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
      child: Row(
        children: [
          RoundIconButton(icon: Icons.pause_rounded, onTap: onPause, label: 'Pause'),
          Expanded(
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('LEVEL ${level.id}', style: AppText.title.copyWith(letterSpacing: 1.2)),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(level.difficulty.label.toUpperCase(), style: AppText.label),
                      if (level.isHidden) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.visibility_off_rounded, size: 13, color: AppColors.textDim),
                      ],
                      if (level.isSpecial) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.science_rounded, size: 13, color: AppColors.textDim),
                      ],
                      const SizedBox(width: 10),
                      Text(
                        movesLeft != null ? 'MOVES LEFT $movesLeft' : 'MOVES $moves',
                        style: AppText.label.copyWith(
                          color: movesLeft != null && movesLeft! <= 3 ? AppColors.danger : AppColors.textDim,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          RoundIconButton(
            icon: soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
            onTap: onSound,
            label: soundOn ? 'Mute sound effects' : 'Unmute sound effects',
          ),
        ],
      ),
    );
  }
}

class _BoosterBar extends StatelessWidget {
  const _BoosterBar({
    required this.canUndo,
    required this.canExtra,
    required this.showAssist,
    required this.canAssist,
    required this.assistIcon,
    required this.hinting,
    required this.onUndo,
    required this.onRestart,
    required this.onHint,
    required this.onExtra,
    required this.onAssist,
  });

  final bool canUndo, canExtra, showAssist, canAssist, hinting;
  final IconData assistIcon;
  final VoidCallback onUndo, onRestart, onHint, onExtra, onAssist;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            BoosterButton(icon: Icons.undo_rounded, label: 'Undo', onTap: canUndo ? onUndo : null),
            const SizedBox(width: 14),
            BoosterButton(icon: Icons.refresh_rounded, label: 'Restart', onTap: onRestart),
            const SizedBox(width: 14),
            BoosterButton(
              icon: Icons.lightbulb_rounded,
              label: 'Hint',
              onTap: hinting ? null : onHint,
              highlight: true,
              busy: hinting,
            ),
            const SizedBox(width: 14),
            BoosterButton(
              icon: Icons.add_rounded,
              label: 'Bottle',
              onTap: canExtra ? onExtra : null,
              badge: canExtra ? '1' : null,
            ),
            if (showAssist) ...[
              const SizedBox(width: 14),
              BoosterButton(
                icon: assistIcon,
                label: 'Assist',
                onTap: canAssist ? onAssist : null,
                badge: canAssist ? '1' : null,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ModeIntro extends StatelessWidget {
  const _ModeIntro({required this.level, required this.onClose});
  final LevelConfig level;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final lines = <(IconData, String)>[
      if (level.isHidden)
        (Icons.visibility_off_rounded, 'Hidden colours: each "?" layer reveals itself when it reaches the top.'),
      if (level.board.bottles.any((b) => b.capacity == 2))
        (Icons.science_rounded, 'Mini vial: a small bottle that holds only 2 units.'),
      if (level.board.bottles.any((b) => b.tint != null))
        (Icons.water_drop_rounded, 'Tinted bottle: only accepts the colour of its neck band.'),
      if (level.isChallenge) (Icons.bolt_rounded, 'Challenge: solve within ${level.moveLimit} moves.'),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: Pressable(
        onTap: onClose,
        semanticLabel: 'Dismiss level tips',
        child: GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          radius: 18,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (icon, text) in lines)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Icon(icon, color: AppColors.gold, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(text, style: AppText.body.copyWith(fontSize: 13, color: Colors.white)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Toast extends StatelessWidget {
  const _Toast({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.stroke),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(color: Colors.white),
        ),
      ),
    );
  }
}
