import 'board_config.dart';

/// Controls whether a seat is played by a human or an AI bot at a difficulty tier.
enum PlayerType {
  human,
  botEasy,
  botMedium,
  botHard;

  bool get isBot => this != PlayerType.human;
  bool get isHuman => this == PlayerType.human;
}

/// Curated offline avatar character/emoji palette selectable in Match Setup.
class ArenaAvatars {
  const ArenaAvatars._();

  static const List<String> all = [
    '👑',
    '🦁',
    '🐯',
    '🦅',
    '🐉',
    '🦊',
    '🐺',
    '⚔️',
    '🛡️',
    '🎯',
    '🔥',
    '⚡',
    '🌟',
    '💎',
    '🤖',
    '🎭',
  ];

  static const List<String> defaultBySeat = ['👑', '🤖', '🦁', '🦊'];
  static const List<String> botDefaults = ['🤖', '⚔️', '🦅', '🐉'];

  static String forSeat(int index, {bool isBot = false}) {
    final list = isBot ? botDefaults : defaultBySeat;
    return list[index % list.length];
  }
}

/// Configuration of a participant in a match.
class PlayerConfig {
  const PlayerConfig({
    required this.id,
    required this.slotIndex,
    required this.name,
    required this.type,
    required this.color,
    this.avatar = '👑',
  });

  final String id;
  final int slotIndex;
  final String name;
  final PlayerType type;
  final PlayerColorPalette color;
  final String avatar;

  bool get isBot => type.isBot;
  bool get isHuman => type.isHuman;

  PlayerConfig copyWith({
    String? id,
    int? slotIndex,
    String? name,
    PlayerType? type,
    PlayerColorPalette? color,
    String? avatar,
  }) {
    return PlayerConfig(
      id: id ?? this.id,
      slotIndex: slotIndex ?? this.slotIndex,
      name: name ?? this.name,
      type: type ?? this.type,
      color: color ?? this.color,
      avatar: avatar ?? this.avatar,
    );
  }
}

/// Per-player match statistics for post-game podium & fairness review.
class PlayerStats {
  const PlayerStats({
    this.totalRolls = 0,
    this.sixesRolled = 0,
    this.capturesMade = 0,
    this.timesCaptured = 0,
    this.tokensFinished = 0,
  });

  final int totalRolls;
  final int sixesRolled;
  final int capturesMade;
  final int timesCaptured;
  final int tokensFinished;

  PlayerStats copyWith({
    int? totalRolls,
    int? sixesRolled,
    int? capturesMade,
    int? timesCaptured,
    int? tokensFinished,
  }) {
    return PlayerStats(
      totalRolls: totalRolls ?? this.totalRolls,
      sixesRolled: sixesRolled ?? this.sixesRolled,
      capturesMade: capturesMade ?? this.capturesMade,
      timesCaptured: timesCaptured ?? this.timesCaptured,
      tokensFinished: tokensFinished ?? this.tokensFinished,
    );
  }
}
