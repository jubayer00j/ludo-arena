import 'board_config.dart';
import 'player.dart';

/// Supported ruleset variants.
enum GameModeType { classic, quick }

/// Rule toggles defining how a Ludo match behaves.
class GameModeConfig {
  const GameModeConfig({
    required this.modeType,
    required this.tokensToWin,
    required this.initialDeployedTokens,
    this.bonusTurnOnCapture = true,
    this.bonusTurnOnFinish = true,
    this.cancelTurnOnThreeSixes = true,
    this.endOnFirstWinner = true,
  });

  /// Classic Ludo: all 4 tokens start in yard, all 4 must reach home to win.
  const GameModeConfig.classic({
    this.bonusTurnOnCapture = true,
    this.bonusTurnOnFinish = true,
    this.cancelTurnOnThreeSixes = true,
    this.endOnFirstWinner = true,
  })  : modeType = GameModeType.classic,
        tokensToWin = 4,
        initialDeployedTokens = 0;

  /// Quick Ludo: 1 token starts already on the start square, first to get
  /// 2 tokens home wins.
  const GameModeConfig.quick({
    this.bonusTurnOnCapture = true,
    this.bonusTurnOnFinish = true,
    this.cancelTurnOnThreeSixes = true,
    this.endOnFirstWinner = true,
  })  : modeType = GameModeType.quick,
        tokensToWin = 2,
        initialDeployedTokens = 1;

  final GameModeType modeType;
  final int tokensToWin;
  final int initialDeployedTokens;
  final bool bonusTurnOnCapture;
  final bool bonusTurnOnFinish;
  final bool cancelTurnOnThreeSixes;
  final bool endOnFirstWinner;

  bool get isQuick => modeType == GameModeType.quick;
}

/// Complete specification needed to start a match.
class MatchConfig {
  const MatchConfig({
    required this.boardConfig,
    required this.modeConfig,
    required this.players,
  });

  final BoardConfig boardConfig;
  final GameModeConfig modeConfig;
  final List<PlayerConfig> players;

  /// Convenience factory for a standard 4-player match vs AI bots (1 human + 3 bots).
  factory MatchConfig.vsBots({
    required PlayerType botDifficulty,
    GameModeConfig modeConfig = const GameModeConfig.classic(),
    String humanName = 'You',
    int totalPlayers = 4,
    BoardConfig? boardConfig,
  }) {
    final board = boardConfig ?? BoardConfig.standard4Player;
    final slotIndices = board.defaultSlotIndicesForPlayerCount(totalPlayers);
    const botNames = ['Ares', 'Athena', 'Leonidas', 'Valkyrie', 'Orion'];
    final players = <PlayerConfig>[];
    for (var i = 0; i < slotIndices.length; i++) {
      final slotIdx = slotIndices[i];
      final color = board.slot(slotIdx).color;
      players.add(
        PlayerConfig(
          id: 'player_$i',
          slotIndex: slotIdx,
          name: i == 0 ? humanName : botNames[(i - 1) % botNames.length],
          type: i == 0 ? PlayerType.human : botDifficulty,
          color: color,
          avatar: ArenaAvatars.forSeat(i, isBot: i != 0),
        ),
      );
    }
    return MatchConfig(
      boardConfig: board,
      modeConfig: modeConfig,
      players: players,
    );
  }

  /// Convenience factory for local pass-and-play (2..maxPlayers humans).
  factory MatchConfig.localMultiplayer({
    required int playerCount,
    GameModeConfig modeConfig = const GameModeConfig.classic(),
    List<String>? playerNames,
    BoardConfig? boardConfig,
  }) {
    final board = boardConfig ?? BoardConfig.standard4Player;
    final slotIndices = board.defaultSlotIndicesForPlayerCount(playerCount);
    final players = <PlayerConfig>[];
    for (var i = 0; i < slotIndices.length; i++) {
      final slotIdx = slotIndices[i];
      final color = board.slot(slotIdx).color;
      final name = (playerNames != null && i < playerNames.length)
          ? playerNames[i]
          : 'Player ${i + 1}';
      players.add(
        PlayerConfig(
          id: 'player_$i',
          slotIndex: slotIdx,
          name: name,
          type: PlayerType.human,
          color: color,
          avatar: ArenaAvatars.forSeat(i),
        ),
      );
    }
    return MatchConfig(
      boardConfig: board,
      modeConfig: modeConfig,
      players: players,
    );
  }
}
