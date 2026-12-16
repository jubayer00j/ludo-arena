import 'board_config.dart';
import 'player.dart';

/// Supported Ludo ruleset variants.
enum GameModeType { classic, quick, team2v2 }

/// Rule toggles defining how a Ludo match behaves.
class GameModeConfig {
  const GameModeConfig({
    required this.modeType,
    required this.tokensToWin,
    required this.initialDeployedTokens,
    this.isTeamMode = false,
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
        initialDeployedTokens = 0,
        isTeamMode = false;

  /// Quick Ludo: 1 token starts already on the start square, first to get
  /// 2 tokens home wins.
  const GameModeConfig.quick({
    this.bonusTurnOnCapture = true,
    this.bonusTurnOnFinish = true,
    this.cancelTurnOnThreeSixes = true,
    this.endOnFirstWinner = true,
  })  : modeType = GameModeType.quick,
        tokensToWin = 2,
        initialDeployedTokens = 1,
        isTeamMode = false;

  /// 2v2 Team Mode (Ludo King style): opposite corners partner (Red+Yellow vs
  /// Green+Blue), teammates cannot capture each other, and once a player
  /// finishes all 4 tokens they continue playing with their partner's tokens
  /// until the entire team finishes.
  const GameModeConfig.team2v2({
    this.tokensToWin = 4,
    this.initialDeployedTokens = 0,
    this.bonusTurnOnCapture = true,
    this.bonusTurnOnFinish = true,
    this.cancelTurnOnThreeSixes = true,
  })  : modeType = GameModeType.team2v2,
        isTeamMode = true,
        endOnFirstWinner = true;

  final GameModeType modeType;
  final int tokensToWin;
  final int initialDeployedTokens;
  final bool isTeamMode;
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

  /// Standard 4-player match vs strongest AI bots (1 human + 3 bots).
  factory MatchConfig.vsBots({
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
          type: i == 0 ? PlayerType.human : PlayerType.bot,
          color: color,
          avatar: ArenaAvatars.forSeat(i, isBot: i != 0),
          teamId: modeConfig.isTeamMode ? (slotIdx % 2) : null,
        ),
      );
    }
    return MatchConfig(
      boardConfig: board,
      modeConfig: modeConfig,
      players: players,
    );
  }

  /// Local pass-and-play (2..maxPlayers humans).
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
          teamId: modeConfig.isTeamMode ? (slotIdx % 2) : null,
        ),
      );
    }
    return MatchConfig(
      boardConfig: board,
      modeConfig: modeConfig,
      players: players,
    );
  }

  /// 2v2 Team Mode factory: Red (slot 0) + Yellow (slot 2) = Team 0 vs
  /// Green (slot 1) + Blue (slot 3) = Team 1.
  factory MatchConfig.team2v2({
    List<PlayerType>? seatTypes,
    List<String>? playerNames,
    List<String>? avatars,
    int tokensToWin = 4,
    int initialDeployedTokens = 0,
  }) {
    final board = BoardConfig.standard4Player;
    const defaultTypes = [
      PlayerType.human,
      PlayerType.bot,
      PlayerType.bot,
      PlayerType.bot,
    ];
    const defaultNames = ['You', 'Athena', 'Ares', 'Leonidas'];
    final players = <PlayerConfig>[];

    for (var i = 0; i < 4; i++) {
      final type = (seatTypes != null && i < seatTypes.length)
          ? seatTypes[i]
          : defaultTypes[i];
      final name = (playerNames != null && i < playerNames.length)
          ? playerNames[i]
          : defaultNames[i];
      final avatar = (avatars != null && i < avatars.length)
          ? avatars[i]
          : ArenaAvatars.forSeat(i, isBot: type.isBot);

      players.add(
        PlayerConfig(
          id: 'player_$i',
          slotIndex: i,
          name: name,
          type: type,
          color: board.slot(i).color,
          avatar: avatar,
          // Opposite corners pair up: slots 0 & 2 -> Team 0, slots 1 & 3 -> Team 1.
          teamId: i % 2,
        ),
      );
    }

    return MatchConfig(
      boardConfig: board,
      modeConfig: GameModeConfig.team2v2(
        tokensToWin: tokensToWin,
        initialDeployedTokens: initialDeployedTokens,
      ),
      players: players,
    );
  }
}
