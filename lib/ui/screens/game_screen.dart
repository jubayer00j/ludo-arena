import 'dart:async';

import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart';
import '../../game/ludo_flame_game.dart';
import '../../services/haptics_service.dart';
import '../../services/settings_service.dart';
import '../../services/sound_service.dart';
import '../../theme/arena_theme.dart';
import '../widgets/dice_history_sheet.dart';
import '../widgets/dice_widget.dart';
import '../widgets/pause_dialog.dart';
import '../widgets/player_hud_card.dart';
import '../widgets/win_celebration_dialog.dart';
import 'home_screen.dart';

/// Complete interactive Ludo match screen uniting the Flame board, animated
/// dice, AI turn automation, Fairness History panel, pause, and victory podium.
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

  bool _isRolling = false;
  bool _isAnimating = false;
  bool _isPaused = false;
  int _matchGeneration = 0;
  String? _statusToast;
  Color? _statusToastColor;

  @override
  void initState() {
    super.initState();
    _engine = LudoEngine(rng: FairDiceRng());
    _ai = LudoAi();
    _initMatch();
  }

  void _initMatch() {
    _matchGeneration++;
    _isRolling = false;
    _isAnimating = false;
    _isPaused = false;
    _statusToast = null;
    _statusToastColor = null;
    _state = _engine.createInitialState(widget.matchConfig);
    _flameGame = LudoFlameGame(
      initialState: _state,
      onTokenTapped: _handleHumanTokenTap,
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

  Future<void> _performDiceRoll() async {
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
      _statusToast = null;
    });
    widget.haptics.roll();
    unawaited(widget.sound.playDiceRoll());

    await Future<void>.delayed(const Duration(milliseconds: 390));
    if (!mounted || gen != _matchGeneration) return;

    final nextState = _engine.rollDice(_state);
    setState(() {
      _isRolling = false;
      _state = nextState;
    });

    final events = nextState.lastEvents;
    final tripleSix = events.any((e) => e is TurnCancelledThreeSixesEvent);
    final skipped = events.any((e) => e is TurnSkippedNoMovesEvent);

    if (tripleSix) {
      widget.haptics.capture();
      unawaited(widget.sound.playTripleSixBuzz());
      _setBanner(s.tripleSixCancelled(rollerName), color: ArenaColors.danger);
      _flameGame.syncState(nextState);
      await Future<void>.delayed(const Duration(milliseconds: 950));
      if (!mounted || gen != _matchGeneration) return;
      _scheduleBotTurnIfNeeded();
      return;
    }

    if (skipped) {
      _setBanner(s.noLegalMoves(rollerName), color: ArenaColors.textMuted);
      _flameGame.syncState(nextState);
      await Future<void>.delayed(const Duration(milliseconds: 700));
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

      // Snappy UX: auto-move after a brief beat when only one distinct choice exists.
      if (_isSingleEffectiveChoice(legalMoves)) {
        await Future<void>.delayed(const Duration(milliseconds: 280));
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
    // If every legal move is deploying from the yard (all start on the same cell),
    // picking the first yard token saves a redundant tap.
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
    unawaited(_executeMove(legalMoves[idx]));
  }

  Future<void> _executeMove(GameMove move) async {
    final gen = _matchGeneration;
    final moverName = _state.players[move.playerIndex].name;
    final s = widget.settings.strings;

    setState(() {
      _isAnimating = true;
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

    String? banner;
    Color? bannerColor;
    for (final e in nextState.lastEvents) {
      if (e is ExtraTurnGrantedEvent) {
        banner = switch (e.reason) {
          ExtraTurnReason.capture => s.extraTurnCapture(moverName),
          ExtraTurnReason.tokenFinished => s.extraTurnHome(moverName),
          ExtraTurnReason.rolledSix => s.extraTurnSix(moverName),
        };
        bannerColor = ArenaColors.gold;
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
      await Future<void>.delayed(const Duration(milliseconds: 850));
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
    Future<void>.delayed(const Duration(milliseconds: 460), () {
      if (!mounted || gen != _matchGeneration || _isPaused) return;
      if (_state.activePlayer.isBot &&
          _state.phase == TurnPhase.waitingForRoll &&
          !_isRolling &&
          !_isAnimating) {
        unawaited(_performDiceRoll());
      }
    });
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

  Widget _hudForSlot(int slotIndex) {
    final s = widget.settings.strings;
    final pIdx = _state.players.indexWhere((p) => p.slotIndex == slotIndex);
    if (pIdx == -1) {
      return const Expanded(child: SizedBox(height: 54));
    }
    final player = _state.players[pIdx];
    return Expanded(
      child: PlayerHudCard(
        player: player,
        isActive: !_state.isGameOver && _state.activePlayerIndex == pIdx,
        finishedTokens: _state.finishedCountForPlayer(pIdx),
        tokensToWin: _state.modeConfig.tokensToWin,
        captures: _state.statsByPlayer[pIdx].capturesMade,
        typeBadge: player.type.label(s),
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

        final turnPrompt = _statusToast ??
            (activePlayer.isBot
                ? s.botThinking(activePlayer.name)
                : (_state.phase == TurnPhase.waitingForMove
                    ? s.turnPromptMove(activePlayer.name)
                    : s.turnPromptRoll(activePlayer.name)));

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              unawaited(_openPauseDialog());
            }
          },
          child: Scaffold(
            backgroundColor: ArenaColors.navyBg,
            body: SafeArea(
              child: Column(
                children: [
                  // Top Bar: Pause, Mode Badge, Fairness Dice History.
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: _openPauseDialog,
                          style: IconButton.styleFrom(
                            backgroundColor: ArenaColors.navySurface,
                            side: BorderSide(
                              color: ArenaColors.gold.withValues(alpha: 0.3),
                            ),
                          ),
                          icon: const Icon(
                            Icons.pause_rounded,
                            color: ArenaColors.gold,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: ArenaColors.navySurface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color:
                                        ArenaColors.gold.withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Text(
                                  _state.modeConfig.isQuick
                                      ? s.quickBadge
                                      : s.classicBadge,
                                  style: const TextStyle(
                                    color: ArenaColors.gold,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                turnPrompt,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _statusToastColor ??
                                      ArenaColors.textPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        // Fairness / Dice History button with live roll count badge.
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _openFairnessSheet,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: ArenaColors.navySurface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: ArenaColors.gold.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.verified_user_rounded,
                                  color: ArenaColors.gold,
                                  size: 18,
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

                  // Top Corner Player HUDs: Slot 0 (Red, Top-Left) & Slot 1 (Green, Top-Right).
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        _hudForSlot(0),
                        const SizedBox(width: 10),
                        _hudForSlot(1),
                      ],
                    ),
                  ),

                  // Center Flame 15x15 Ludo Board.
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

                  // Bottom Corner Player HUDs: Slot 3 (Blue, Bottom-Left) & Slot 2 (Yellow, Bottom-Right).
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        _hudForSlot(3),
                        const SizedBox(width: 10),
                        _hudForSlot(2),
                      ],
                    ),
                  ),

                  // Bottom Dice Control Dock.
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: ArenaColors.navySurface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: activeColor.withValues(alpha: 0.55),
                          width: 1.4,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 12,
                            height: 44,
                            decoration: BoxDecoration(
                              color: activeColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  activePlayer.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: ArenaColors.goldLight,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  activePlayer.isBot
                                      ? s.botThinking(activePlayer.name)
                                      : (_state.phase ==
                                              TurnPhase.waitingForMove
                                          ? s.turnPromptMove(activePlayer.name)
                                          : s.turnPromptRoll(
                                              activePlayer.name,
                                            )),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: ArenaColors.textMuted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          ArenaDiceWidget(
                            value: _state.lastDiceValue ?? 6,
                            accentColor: activeColor,
                            canRoll: _canHumanRoll,
                            isRolling: _isRolling,
                            consecutiveSixes: _state.consecutiveSixes,
                            rollLabel: s.roll,
                            onRoll: _performDiceRoll,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
