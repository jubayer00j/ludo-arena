import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart';
import '../../game/ludo_flame_game.dart';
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

/// Full-width competitive Ludo match screen featuring per-player corner dice
/// beside each player's avatar, patterned navy-gold backdrop, path preview
/// selection, quick chat + emoji speech bubbles, bot reactions, and podium.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.matchConfig,
    required this.settings,
    required this.sound,
    required this.haptics,
  });

  final MatchConfig matchConfig;
  final SettingsController settings;
  final SoundService sound;
  final HapticsService haptics;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final LudoEngine _engine;
  late final LudoAi _ai;
  late GameState _state;
  late LudoFlameGame _flameGame;
  final _reactRng = math.Random();

  bool _isRolling = false;
  bool _isAnimating = false;
  bool _isPaused = false;
  int _matchGeneration = 0;

  // Per-player displayed dice face & selected token preview state.
  final Map<int, int> _lastDiceByPlayer = {};
  GameMove? _selectedPreviewMove;

  // Active speech bubbles per playerIndex + auto-dismiss timers.
  final Map<int, String> _chatBubbles = {};
  final Map<int, Timer> _bubbleTimers = {};

  String? _statusToast;
  Color? _statusToastColor;

  @override
  void initState() {
    super.initState();
    _engine = LudoEngine(rng: FairDiceRng());
    _ai = LudoAi();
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
    _selectedPreviewMove = null;
    _statusToast = null;
    _statusToastColor = null;
    _lastDiceByPlayer.clear();
    for (final t in _bubbleTimers.values) {
      t.cancel();
    }
    _bubbleTimers.clear();
    _chatBubbles.clear();

    _state = _engine.createInitialState(widget.matchConfig);
    for (var i = 0; i < _state.players.length; i++) {
      _lastDiceByPlayer[i] = 6;
    }

    _flameGame = LudoFlameGame(
      initialState: _state,
      onTokenTapped: _handleHumanTokenTap,
      onPreviewTargetTapped: _confirmSelectedPreviewMove,
    );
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
      _state.phase == TurnPhase.waitingForRoll &&
      _state.activePlayer.isHuman;

  void _setBanner(String message, {Color? color}) {
    if (!mounted) return;
    setState(() {
      _statusToast = message;
      _statusToastColor = color;
    });
  }

  void _showChatBubble(int playerIndex, String message, {bool playPop = true}) {
    if (!mounted) return;
    _bubbleTimers[playerIndex]?.cancel();
    if (playPop) {
      unawaited(widget.sound.playChatPop());
    }
    setState(() {
      _chatBubbles[playerIndex] = message;
    });
    _bubbleTimers[playerIndex] = Timer(const Duration(milliseconds: 2600), () {
      if (!mounted) return;
      setState(() {
        _chatBubbles.remove(playerIndex);
      });
    });
  }

  void _maybeTriggerBotReactions(GameMove move, GameState before, GameState after) {
    final mover = after.players[move.playerIndex];

    // Capture reactions: capturer gloats & victim reacts!
    if (move.isCapture) {
      if (mover.isBot && _reactRng.nextDouble() < 0.72) {
        const gloat = ['😈', '🔥', '😎', '💥'];
        Future<void>.delayed(const Duration(milliseconds: 250), () {
          _showChatBubble(
            move.playerIndex,
            gloat[_reactRng.nextInt(gloat.length)],
          );
        });
      }
      for (final victimId in move.capturedTokenIds) {
        final victimIdx = before.tokenById(victimId).playerIndex;
        if (after.players[victimIdx].isBot && _reactRng.nextDouble() < 0.78) {
          const shocked = ['😱', '😤', '😭', '💀'];
          Future<void>.delayed(const Duration(milliseconds: 520), () {
            _showChatBubble(
              victimIdx,
              shocked[_reactRng.nextInt(shocked.length)],
            );
          });
          break;
        }
      }
    } else if (move.reachesHome && mover.isBot && _reactRng.nextDouble() < 0.65) {
      const celebrate = ['🥳', '👏', '😎', '🌟'];
      Future<void>.delayed(const Duration(milliseconds: 260), () {
        _showChatBubble(
          move.playerIndex,
          celebrate[_reactRng.nextInt(celebrate.length)],
        );
      });
    }
  }

  Future<void> _performDiceRoll(int playerIndex) async {
    if (playerIndex != _state.activePlayerIndex) return;
    if (_isPaused ||
        _isRolling ||
        _isAnimating ||
        _state.isGameOver ||
        _state.phase != TurnPhase.waitingForRoll) {
      return;
    }

    final gen = _matchGeneration;
    final rollerName = _state.activePlayer.name;
    final s = widget.settings.strings;

    setState(() {
      _isRolling = true;
      _selectedPreviewMove = null;
      _statusToast = null;
    });
    _flameGame.setSelectedPreview(null);
    widget.haptics.roll();
    unawaited(widget.sound.playDiceRoll());

    await Future<void>.delayed(const Duration(milliseconds: 390));
    if (!mounted || gen != _matchGeneration) return;

    final nextState = _engine.rollDice(_state);
    final rolledFace = nextState.lastDiceValue ?? 1;
    setState(() {
      _isRolling = false;
      _state = nextState;
      _lastDiceByPlayer[playerIndex] = rolledFace;
    });

    final events = nextState.lastEvents;
    final tripleSix = events.any((e) => e is TurnCancelledThreeSixesEvent);
    final skipped = events.any((e) => e is TurnSkippedNoMovesEvent);

    if (tripleSix) {
      widget.haptics.capture();
      unawaited(widget.sound.playTripleSixBuzz());
      _setBanner(s.tripleSixCancelled(rollerName), color: ArenaColors.danger);
      _flameGame.syncState(nextState);
      if (nextState.players[playerIndex].isBot) {
        _showChatBubble(playerIndex, '🤯');
      }
      await Future<void>.delayed(const Duration(milliseconds: 950));
      if (!mounted || gen != _matchGeneration) return;
      _scheduleBotTurnIfNeeded();
      return;
    }

    if (skipped) {
      _setBanner(s.noLegalMoves(rollerName), color: ArenaColors.textMuted);
      _flameGame.syncState(nextState);
      await Future<void>.delayed(const Duration(milliseconds: 680));
      if (!mounted || gen != _matchGeneration) return;
      _scheduleBotTurnIfNeeded();
      return;
    }

    // TurnPhase.waitingForMove:
    final legalMoves = _engine.getLegalMoves(nextState);
    if (nextState.activePlayer.isBot) {
      _flameGame.syncState(nextState);
      await Future<void>.delayed(const Duration(milliseconds: 340));
      if (!mounted || gen != _matchGeneration || _isPaused) return;
      final botMove = _ai.chooseMove(
        state: nextState,
        legalMoves: legalMoves,
        difficulty: nextState.activePlayer.type,
      );
      await _executeMove(botMove);
    } else {
      final movableIds = legalMoves.map((m) => m.tokenId).toSet();
      _flameGame.syncState(nextState, movableTokenIds: movableIds);

      if (_isSingleEffectiveChoice(legalMoves)) {
        // Briefly flash path preview dots so player sees where the auto-move lands.
        _flameGame.setSelectedPreview(legalMoves.first);
        await Future<void>.delayed(const Duration(milliseconds: 260));
        if (!mounted ||
            gen != _matchGeneration ||
            _isPaused ||
            _isAnimating ||
            _state.phase != TurnPhase.waitingForMove) {
          return;
        }
        await _executeMove(legalMoves.first);
      }
    }
  }

  bool _isSingleEffectiveChoice(List<GameMove> moves) {
    if (moves.length <= 1) return moves.length == 1;
    return moves.every((m) => m.isEntryFromYard);
  }

  void _handleHumanTokenTap(String tokenId) {
    if (_isPaused ||
        _isRolling ||
        _isAnimating ||
        _state.isGameOver ||
        _state.phase != TurnPhase.waitingForMove ||
        !_state.activePlayer.isHuman) {
      return;
    }

    final legalMoves = _engine.getLegalMoves(_state);
    final idx = legalMoves.indexWhere((m) => m.tokenId == tokenId);
    if (idx == -1) return;
    final tappedMove = legalMoves[idx];

    // If this token is already selected (showing path preview dots), confirm & move!
    if (_selectedPreviewMove != null &&
        _selectedPreviewMove!.tokenId == tappedMove.tokenId) {
      unawaited(_executeMove(tappedMove));
      return;
    }

    // Otherwise select this token and display crisp path preview dots + target ring.
    widget.haptics.tap();
    unawaited(widget.sound.playTap());
    setState(() {
      _selectedPreviewMove = tappedMove;
      _statusToast = widget.settings.strings.confirmMovePrompt;
      _statusToastColor = ArenaColors.goldLight;
    });
    _flameGame.setSelectedPreview(tappedMove);
  }

  void _confirmSelectedPreviewMove() {
    final move = _selectedPreviewMove;
    if (move == null ||
        _isPaused ||
        _isRolling ||
        _isAnimating ||
        _state.isGameOver ||
        _state.phase != TurnPhase.waitingForMove ||
        !_state.activePlayer.isHuman) {
      return;
    }
    unawaited(_executeMove(move));
  }

  Future<void> _executeMove(GameMove move) async {
    final gen = _matchGeneration;
    final beforeState = _state;
    final moverName = _state.players[move.playerIndex].name;
    final s = widget.settings.strings;

    setState(() {
      _isAnimating = true;
      _selectedPreviewMove = null;
    });

    final nextState = _engine.applyMove(_state, move.tokenId);

    await _flameGame.playMoveAnimation(
      move: move,
      nextState: nextState,
      onHop: () {
        widget.haptics.hop();
        unawaited(widget.sound.playTokenHop());
      },
      onCapture: () {
        widget.haptics.capture();
        unawaited(widget.sound.playCapture());
      },
      onHomeReached: () {
        widget.haptics.homeReached();
        unawaited(widget.sound.playHomeReached());
      },
    );

    if (!mounted || gen != _matchGeneration) return;

    _maybeTriggerBotReactions(move, beforeState, nextState);

    String? banner;
    Color? bannerColor;
    for (final e in nextState.lastEvents) {
      if (e is ExtraTurnGrantedEvent) {
        banner = switch (e.reason) {
          ExtraTurnReason.capture => s.extraTurnCapture(moverName),
          ExtraTurnReason.tokenFinished => s.extraTurnHome(moverName),
          ExtraTurnReason.rolledSix => s.extraTurnSix(moverName),
        };
        bannerColor = ArenaColors.goldLight;
      }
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
    if (_state.phase != TurnPhase.waitingForRoll) return;

    final gen = _matchGeneration;
    final botIdx = _state.activePlayerIndex;
    Future<void>.delayed(const Duration(milliseconds: 450), () {
      if (!mounted || gen != _matchGeneration || _isPaused) return;
      if (_state.activePlayerIndex == botIdx &&
          _state.activePlayer.isBot &&
          _state.phase == TurnPhase.waitingForRoll &&
          !_isRolling &&
          !_isAnimating) {
        unawaited(_performDiceRoll(botIdx));
      }
    });
  }

  Future<void> _openChatSheet() async {
    widget.haptics.tap();
    unawaited(widget.sound.playTap());

    // Determine which human seat is sending: active human if human's turn, else first human.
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
    final s = widget.settings.strings;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DiceHistorySheet(
        state: _state,
        title: s.fairnessTitle,
        fairnessSubtitle: s.fairnessSubtitle,
        distributionTitle: s.distributionTitle,
        recentRollsTitle: s.recentRollsTitle,
        noRollsYet: s.noRollsYet,
        tripleSixCancelledLabel: s.tripleSixTag,
      ),
    );
  }

  Future<void> _showWinDialog() async {
    final s = widget.settings.strings;
    final action = await showDialog<WinAction>(
      context: context,
      barrierDismissible: false,
      builder: (_) => WinCelebrationDialog(state: _state, strings: s),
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
        finishedTokens: _state.finishedCountForPlayer(pIdx),
        tokensToWin: _state.modeConfig.tokensToWin,
        chatBubbleText: _chatBubbles[pIdx],
        onRoll: () => _performDiceRoll(pIdx),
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
        final singleHumanMode =
            _state.players.where((p) => p.isHuman).length == 1;

        final turnText = _statusToast ??
            (activePlayer.isBot
                ? s.botThinking(activePlayer.name)
                : (_state.phase == TurnPhase.waitingForMove
                    ? s.turnPromptMove(activePlayer.name)
                    : (singleHumanMode
                        ? s.yourTurnBanner
                        : s.turnPromptRoll(activePlayer.name))));

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              unawaited(_openPauseDialog());
            }
          },
          child: Scaffold(
            backgroundColor: ArenaColors.navyBg,
            body: ArenaBackground(
              child: SafeArea(
                child: Column(
                  children: [
                    // Compact Top Utility Bar: Pause, Mode Badge, Chat, Fairness.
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
                                  .withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: ArenaColors.gold.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              _state.modeConfig.isQuick
                                  ? s.quickBadge
                                  : s.classicBadge,
                              style: const TextStyle(
                                color: ArenaColors.gold,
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
                                    .withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color:
                                      ArenaColors.gold.withValues(alpha: 0.35),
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

                    // Prominent Turn Indicator Banner.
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
                          color: ArenaColors.navySurface.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: (_statusToastColor ?? activeColor)
                                .withValues(alpha: 0.72),
                            width: 1.3,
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

                    // Top Corner Player + Dice Docks: Red (Top-Left) & Green (Top-Right).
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

                    // Full-Width 15x15 Flame Board (expands cleanly without overflowing).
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

                    // Bottom Corner Player + Dice Docks: Blue (Bottom-Left) & Yellow (Bottom-Right).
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
          color: ArenaColors.navySurface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: ArenaColors.gold.withValues(alpha: 0.35),
          ),
        ),
        child: Icon(icon, color: ArenaColors.gold, size: 20),
      ),
    );
  }
}
