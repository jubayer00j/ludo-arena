import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart';
import '../../game/snakes_ladders_game.dart';
import '../../services/haptics_service.dart';
import '../../services/settings_service.dart';
import '../../services/sound_service.dart';
import '../../theme/arena_theme.dart';
import '../widgets/arena_background.dart';
import '../widgets/chat_sheet.dart';
import '../widgets/dice_history_sheet.dart';
import '../widgets/pause_dialog.dart';
import '../widgets/player_corner_dock.dart';
import '../widgets/win_celebration_dialog.dart';

/// Complete Snakes & Ladders match screen with 10x10 Flame board, map-pin
/// tokens, per-player corner dice, names/avatars, quick chat + bot emoji
/// reactions, live CSPRNG fairness stats, pause menu, and winner podium.
class SnakesGameScreen extends StatefulWidget {
  const SnakesGameScreen({
    super.key,
    required this.players,
    required this.settings,
    required this.sound,
    required this.haptics,
  });

  final List<PlayerConfig> players;
  final SettingsController settings;
  final SoundService sound;
  final HapticsService haptics;

  @override
  State<SnakesGameScreen> createState() => _SnakesGameScreenState();
}

class _SnakesGameScreenState extends State<SnakesGameScreen> {
  late final SnakesLaddersEngine _engine;
  late SnakesLaddersState _state;
  late SnakesLaddersFlameGame _flameGame;
  final _reactRng = math.Random();

  bool _isRolling = false;
  bool _isAnimating = false;
  bool _isPaused = false;
  int _matchGeneration = 0;

  final Map<int, int> _lastDiceByPlayer = {};
  final Map<int, String> _chatBubbles = {};
  final Map<int, Timer> _bubbleTimers = {};

  String? _statusToast;
  Color? _statusToastColor;

  @override
  void initState() {
    super.initState();
    _engine = SnakesLaddersEngine(rng: FairDiceRng());
    _initMatch();
  }

  @override
  void dispose() {
    for (final t in _bubbleTimers.values) {
      t.cancel();
    }
    _bubbleTimers.clear();
    super.dispose();
  }

  void _initMatch() {
    _matchGeneration++;
    _isRolling = false;
    _isAnimating = false;
    _isPaused = false;
    _statusToast = null;
    _statusToastColor = null;
    _lastDiceByPlayer.clear();
    for (final t in _bubbleTimers.values) {
      t.cancel();
    }
    _bubbleTimers.clear();
    _chatBubbles.clear();

    _state = _engine.createInitialState(players: widget.players);
    for (var i = 0; i < _state.players.length; i++) {
      _lastDiceByPlayer[i] = 6;
    }

    _flameGame = SnakesLaddersFlameGame(initialState: _state);
    _scheduleBotTurnIfNeeded();
  }

  void _restartMatch() {
    setState(_initMatch);
  }

  bool get _canHumanRoll =>
      !_isPaused &&
      !_isRolling &&
      !_isAnimating &&
      !_state.isGameOver &&
      _state.activePlayer.isHuman;

  void _showChatBubble(int playerIndex, String message) {
    if (!mounted) return;
    _bubbleTimers[playerIndex]?.cancel();
    unawaited(widget.sound.playChatPop());
    setState(() => _chatBubbles[playerIndex] = message);
    _bubbleTimers[playerIndex] = Timer(const Duration(milliseconds: 2600), () {
      if (!mounted) return;
      setState(() => _chatBubbles.remove(playerIndex));
    });
  }

  Future<void> _performRoll(int playerIndex) async {
    if (playerIndex != _state.activePlayerIndex) return;
    if (_isPaused || _isRolling || _isAnimating || _state.isGameOver) return;

    final gen = _matchGeneration;
    final roller = _state.activePlayer;
    final s = widget.settings.strings;

    setState(() {
      _isRolling = true;
      _statusToast = null;
    });
    widget.haptics.roll();
    unawaited(widget.sound.playDiceRoll());

    await Future<void>.delayed(const Duration(milliseconds: 380));
    if (!mounted || gen != _matchGeneration) return;

    final nextState = _engine.rollAndMove(_state);
    final outcome = nextState.lastOutcome!;

    setState(() {
      _isRolling = false;
      _isAnimating = true;
      _lastDiceByPlayer[playerIndex] = outcome.diceValue;
    });

    if (outcome.tripleSixCancelled) {
      widget.haptics.capture();
      unawaited(widget.sound.playTripleSixBuzz());
      if (roller.isBot) _showChatBubble(playerIndex, '🤯');
      setState(() {
        _isAnimating = false;
        _state = nextState;
        _statusToast = s.tripleSixCancelled(roller.name);
        _statusToastColor = ArenaColors.danger;
      });
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!mounted || gen != _matchGeneration) return;
      _scheduleBotTurnIfNeeded();
      return;
    }

    if (outcome.overshotHundred) {
      final need = nextState.board.winningSquare - outcome.fromSquare;
      setState(() {
        _isAnimating = false;
        _state = nextState;
        _statusToast = s.overshotHundred(roller.name, need);
        _statusToastColor = ArenaColors.textMuted;
      });
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!mounted || gen != _matchGeneration) return;
      _scheduleBotTurnIfNeeded();
      return;
    }

    await _flameGame.playOutcomeAnimation(
      outcome: outcome,
      nextState: nextState,
      onHop: () {
        widget.haptics.hop();
        unawaited(widget.sound.playTokenHop());
      },
      onLadderClimb: () {
        widget.haptics.homeReached();
        unawaited(widget.sound.playHomeReached());
      },
      onSnakeBite: () {
        widget.haptics.capture();
        unawaited(widget.sound.playCapture());
      },
    );

    if (!mounted || gen != _matchGeneration) return;

    String? banner;
    Color? bannerColor;
    if (outcome.climbedLadder) {
      banner = s.climbedLadder(
        roller.name,
        outcome.landedSquare,
        outcome.finalSquare,
      );
      bannerColor = ArenaColors.success;
      if (roller.isBot && _reactRng.nextDouble() < 0.75) {
        const cheer = ['🥳', '🔥', '😎', '👏'];
        _showChatBubble(playerIndex, cheer[_reactRng.nextInt(cheer.length)]);
      }
    } else if (outcome.bittenBySnake) {
      banner = s.bittenBySnake(
        roller.name,
        outcome.landedSquare,
        outcome.finalSquare,
      );
      bannerColor = ArenaColors.danger;
      if (roller.isBot && _reactRng.nextDouble() < 0.80) {
        const pain = ['😱', '😭', '😤', '💀'];
        _showChatBubble(playerIndex, pain[_reactRng.nextInt(pain.length)]);
      }
    } else if (outcome.extraTurnGranted) {
      banner = s.extraTurnSix(roller.name);
      bannerColor = ArenaColors.goldLight;
    }

    setState(() {
      _isAnimating = false;
      _state = nextState;
      _statusToast = banner;
      _statusToastColor = bannerColor;
    });

    if (nextState.isGameOver) {
      _flameGame.playWinCelebration();
      widget.haptics.homeReached();
      unawaited(widget.sound.playVictory());
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!mounted || gen != _matchGeneration) return;
      await _showWinDialog();
      return;
    }

    _scheduleBotTurnIfNeeded();
  }

  void _scheduleBotTurnIfNeeded() {
    if (_isPaused || _state.isGameOver) return;
    if (!_state.activePlayer.isBot) return;

    final gen = _matchGeneration;
    final botIdx = _state.activePlayerIndex;
    Future<void>.delayed(const Duration(milliseconds: 460), () {
      if (!mounted || gen != _matchGeneration || _isPaused) return;
      if (_state.activePlayerIndex == botIdx &&
          _state.activePlayer.isBot &&
          !_isRolling &&
          !_isAnimating) {
        unawaited(_performRoll(botIdx));
      }
    });
  }

  Future<void> _openChatSheet() async {
    widget.haptics.tap();
    unawaited(widget.sound.playTap());

    var senderIdx = _state.activePlayer.isHuman
        ? _state.activePlayerIndex
        : _state.players.indexWhere((p) => p.isHuman);
    if (senderIdx == -1) senderIdx = 0;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuickChatSheet(
        sender: _state.players[senderIdx],
        strings: widget.settings.strings,
        onSelected: (msg) => _showChatBubble(senderIdx, msg),
      ),
    );
  }

  Future<void> _openPauseDialog() async {
    widget.haptics.tap();
    unawaited(widget.sound.playTap());
    setState(() => _isPaused = true);

    final action = await showDialog<PauseAction>(
      context: context,
      barrierDismissible: true,
      builder: (_) => PauseDialog(settings: widget.settings),
    );

    if (!mounted) return;
    setState(() => _isPaused = false);

    switch (action) {
      case PauseAction.restart:
        _restartMatch();
      case PauseAction.quit:
        Navigator.of(context).popUntil((route) => route.isFirst);
      case PauseAction.resume:
      case null:
        _scheduleBotTurnIfNeeded();
    }
  }

  Future<void> _openFairnessSheet() async {
    widget.haptics.tap();
    unawaited(widget.sound.playTap());

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DiceHistorySheet.fromSnakes(
        state: _state,
        strings: widget.settings.strings,
      ),
    );
  }

  Future<void> _showWinDialog() async {
    final s = widget.settings.strings;
    final action = await showDialog<WinAction>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          WinCelebrationDialog.fromSnakes(state: _state, strings: s),
    );

    if (!mounted) return;
    switch (action) {
      case WinAction.playAgain:
        _restartMatch();
      case WinAction.home:
        Navigator.of(context).popUntil((route) => route.isFirst);
      case WinAction.inspectFairness:
        await _openFairnessSheet();
        if (mounted) await _showWinDialog();
      case null:
        break;
    }
  }

  Widget _cornerDockForSlot(
    int slotIndex, {
    required bool alignRight,
    required bool isTopRow,
  }) {
    final pIdx = _state.players.indexWhere((p) => p.slotIndex == slotIndex);
    if (pIdx == -1) {
      return const Expanded(child: SizedBox(height: 62));
    }
    final player = _state.players[pIdx];
    final isActive = !_state.isGameOver && _state.activePlayerIndex == pIdx;
    final sq = _state.positions[pIdx];

    return Expanded(
      child: PlayerCornerDock(
        player: player,
        alignRight: alignRight,
        isTopRow: isTopRow,
        isActive: isActive,
        canRoll: isActive && _canHumanRoll,
        isRolling: isActive && _isRolling,
        diceValue: _lastDiceByPlayer[pIdx] ?? 6,
        consecutiveSixes: isActive ? _state.consecutiveSixes : 0,
        finishedTokens: 0,
        tokensToWin: 1,
        customSubtitle: '${widget.settings.strings.squareLabel(sq)} / 100',
        chatBubbleText: _chatBubbles[pIdx],
        onRoll: () => _performRoll(pIdx),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.settings,
      builder: (context, _) {
        final s = widget.settings.strings;
        final activePlayer = _state.activePlayer;
        final activeColor = Color(activePlayer.color.primaryHex);
        final singleHuman =
            _state.players.where((p) => p.isHuman).length == 1;

        final turnText = _statusToast ??
            (activePlayer.isBot
                ? s.botThinking(activePlayer.name)
                : (singleHuman
                    ? s.yourTurnBanner
                    : s.turnPromptRoll(activePlayer.name)));

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) unawaited(_openPauseDialog());
          },
          child: Scaffold(
            backgroundColor: ArenaColors.navyBg,
            body: ArenaBackground(
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
                      child: Row(
                        children: [
                          _TopIconButton(
                            icon: Icons.pause_rounded,
                            onTap: _openPauseDialog,
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: ArenaColors.navySurface
                                  .withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: ArenaColors.gold.withValues(alpha: 0.40),
                              ),
                            ),
                            child: Text(
                              s.snakesBadge,
                              style: const TextStyle(
                                color: ArenaColors.goldLight,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.9,
                              ),
                            ),
                          ),
                          const Spacer(),
                          _TopIconButton(
                            icon: Icons.chat_bubble_rounded,
                            onTap: _openChatSheet,
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: _openFairnessSheet,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: ArenaColors.navySurface
                                    .withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color:
                                      ArenaColors.gold.withValues(alpha: 0.42),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.verified_user_rounded,
                                    color: ArenaColors.gold,
                                    size: 17,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${_state.diceHistory.length}',
                                    style: const TextStyle(
                                      color: ArenaColors.goldLight,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              ArenaColors.navyElevated.withValues(alpha: 0.94),
                              ArenaColors.navySurface.withValues(alpha: 0.94),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: (_statusToastColor ?? activeColor)
                                .withValues(alpha: 0.78),
                            width: 1.4,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              activePlayer.avatar,
                              style: const TextStyle(fontSize: 15),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                turnText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: _statusToastColor ??
                                      ArenaColors.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 4),

                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
                      child: Row(
                        children: [
                          _cornerDockForSlot(
                            0,
                            alignRight: false,
                            isTopRow: true,
                          ),
                          const SizedBox(width: 10),
                          _cornerDockForSlot(
                            1,
                            alignRight: true,
                            isTopRow: true,
                          ),
                        ],
                      ),
                    ),

                    Expanded(
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: 1.0,
                          child: GameWidget(
                            key: ValueKey(_matchGeneration),
                            game: _flameGame,
                          ),
                        ),
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                      child: Row(
                        children: [
                          _cornerDockForSlot(
                            3,
                            alignRight: false,
                            isTopRow: false,
                          ),
                          const SizedBox(width: 10),
                          _cornerDockForSlot(
                            2,
                            alignRight: true,
                            isTopRow: false,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TopIconButton extends StatelessWidget {
  const _TopIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        width: 38,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: ArenaColors.navySurface.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: ArenaColors.gold.withValues(alpha: 0.40),
          ),
        ),
        child: Icon(icon, color: ArenaColors.gold, size: 20),
      ),
    );
  }
}
