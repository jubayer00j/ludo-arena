import 'dart:math' as math;

/// 2D coordinate on the board grid.
///
/// For the standard 15x15 Ludo board, values are 0..14 cell indices.
/// Fractional coordinates are supported for yard centers, home finish pockets,
/// and non-rectangular layouts (such as 5-6 player hexagonal boards).
class GridCoord {
  const GridCoord(this.x, this.y);

  final double x;
  final double y;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GridCoord && x == other.x && y == other.y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'GridCoord($x, $y)';
}

/// Data-driven player color palette (ARGB hex integers, no Flutter dependency).
///
/// Decoupled from fixed 4-player enums so 5-6 player boards work without rewrites.
class PlayerColorPalette {
  const PlayerColorPalette({
    required this.id,
    required this.nameEn,
    required this.nameBn,
    required this.primaryHex,
    required this.lightHex,
    required this.darkHex,
  });

  final String id;
  final String nameEn;
  final String nameBn;
  final int primaryHex;
  final int lightHex;
  final int darkHex;

  static const red = PlayerColorPalette(
    id: 'red',
    nameEn: 'Red',
    nameBn: 'লাল',
    primaryHex: 0xFFE11513,
    lightHex: 0xFFFF524F,
    darkHex: 0xFF990B0A,
  );

  static const green = PlayerColorPalette(
    id: 'green',
    nameEn: 'Green',
    nameBn: 'সবুজ',
    primaryHex: 0xFF25A536,
    lightHex: 0xFF52D163,
    darkHex: 0xFF166E22,
  );

  static const yellow = PlayerColorPalette(
    id: 'yellow',
    nameEn: 'Yellow',
    nameBn: 'হলুদ',
    primaryHex: 0xFFFDCC04,
    lightHex: 0xFFFFE566,
    darkHex: 0xFFB89200,
  );

  static const blue = PlayerColorPalette(
    id: 'blue',
    nameEn: 'Blue',
    nameBn: 'নীল',
    primaryHex: 0xFF0170BA,
    lightHex: 0xFF34A2EB,
    darkHex: 0xFF01497A,
  );

  /// Additional palettes ready for 5-6 player hexagonal boards.
  static const purple = PlayerColorPalette(
    id: 'purple',
    nameEn: 'Purple',
    nameBn: 'বেগুনি',
    primaryHex: 0xFF8E44AD,
    lightHex: 0xFFB56BD6,
    darkHex: 0xFF5D2A73,
  );

  static const orange = PlayerColorPalette(
    id: 'orange',
    nameEn: 'Orange',
    nameBn: 'কমলা',
    primaryHex: 0xFFF37021,
    lightHex: 0xFFFF9B5C,
    darkHex: 0xFFA8480E,
  );

  static const List<PlayerColorPalette> standardFour = [
    red,
    green,
    yellow,
    blue,
  ];

  static const List<PlayerColorPalette> standardSix = [
    red,
    green,
    yellow,
    blue,
    purple,
    orange,
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is PlayerColorPalette && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

/// Configuration of a single player seat/slot on a board.
class BoardSlotConfig {
  const BoardSlotConfig({
    required this.slotIndex,
    required this.color,
    required this.startTrackIndex,
    required this.stepsBeforeHomeColumn,
    required this.homeColumnCoords,
    required this.yardSlotCoords,
    required this.finishCoord,
    this.yardOrigin,
  });

  /// 0-based seat index on this board.
  final int slotIndex;

  /// Visual color identity for this seat.
  final PlayerColorPalette color;

  /// Index on `BoardConfig.mainTrackCoords` where a token enters from the yard.
  final int startTrackIndex;

  /// Last main-track progress index before entering the private home column.
  ///
  /// For a standard 52-cell 4-player board, a token enters at progress 0 and
  /// walks 50 steps along the perimeter (progress 0..50), then enters its
  /// 5-cell home column (progress 51..55) and finishes at progress 56.
  final int stepsBeforeHomeColumn;

  /// Ordered grid coordinates of this player's private home column cells.
  final List<GridCoord> homeColumnCoords;

  /// Resting coordinates for each token in this player's home yard.
  final List<GridCoord> yardSlotCoords;

  /// Resting coordinate in the center finish zone once the token reaches home.
  final GridCoord finishCoord;

  /// Optional top-left grid coordinate of the 6x6 yard (used by 15x15 renderer).
  final GridCoord? yardOrigin;

  /// Progress index representing a finished token in the home center.
  int get finishProgress => stepsBeforeHomeColumn + homeColumnCoords.length + 1;
}

/// Complete data-driven Ludo board definition.
///
/// All paths, safe squares, colors, home columns, and player counts are driven
/// by this configuration so 5-6 player modes work without rewriting game logic.
class BoardConfig {
  const BoardConfig({
    required this.id,
    required this.gridSize,
    required this.tokensPerPlayer,
    required this.mainTrackCoords,
    required this.safeTrackIndices,
    required this.slots,
  });

  final String id;
  final int gridSize;
  final int tokensPerPlayer;
  final List<GridCoord> mainTrackCoords;
  final Set<int> safeTrackIndices;
  final List<BoardSlotConfig> slots;

  int get maxPlayers => slots.length;
  int get mainTrackLength => mainTrackCoords.length;

  BoardSlotConfig slot(int slotIndex) => slots[slotIndex];

  bool isSafeTrackIndex(int trackIndex) => safeTrackIndices.contains(trackIndex);

  /// Maps a slot's relative progress to a global main-track index, or null if
  /// the token is in the yard, home column, or finished.
  int? trackIndexFor(int slotIndex, int progress) {
    final s = slots[slotIndex];
    if (progress < 0 || progress > s.stepsBeforeHomeColumn) {
      return null;
    }
    return (s.startTrackIndex + progress) % mainTrackLength;
  }

  /// Resolves the board coordinate of a token given its slot, local index, and progress.
  GridCoord coordFor(int slotIndex, int tokenLocalIndex, int progress) {
    final s = slots[slotIndex];
    if (progress < 0) {
      return s.yardSlotCoords[tokenLocalIndex % s.yardSlotCoords.length];
    }
    if (progress <= s.stepsBeforeHomeColumn) {
      final trackIdx = (s.startTrackIndex + progress) % mainTrackLength;
      return mainTrackCoords[trackIdx];
    }
    final homeOffset = progress - s.stepsBeforeHomeColumn - 1;
    if (homeOffset < s.homeColumnCoords.length) {
      return s.homeColumnCoords[homeOffset];
    }
    return s.finishCoord;
  }

  /// Picks balanced starting slots for a given player count.
  ///
  /// For 2 players on a 4-player board, selects opposite corners (Red & Yellow).
  List<int> defaultSlotIndicesForPlayerCount(int playerCount) {
    if (playerCount < 2 || playerCount > maxPlayers) {
      throw RangeError.range(playerCount, 2, maxPlayers, 'playerCount');
    }
    if (maxPlayers == 4 && playerCount == 2) {
      return const [0, 2];
    }
    if (maxPlayers == 6 && playerCount == 2) {
      return const [0, 3];
    }
    if (maxPlayers == 6 && playerCount == 3) {
      return const [0, 2, 4];
    }
    return List<int>.generate(playerCount, (i) => i);
  }

  /// Classic 15x15 4-player Ludo board with 52 main-track cells, 8 safe cells
  /// (4 colored start squares + 4 star squares), and 5-cell home columns.
  static final BoardConfig standard4Player = BoardConfig(
    id: 'standard_4p',
    gridSize: 15,
    tokensPerPlayer: 4,
    mainTrackCoords: const [
      // 0..4: Red arm top row (left -> right), starting at Red start (1,6)
      GridCoord(1, 6), // 0 - Red START (safe)
      GridCoord(2, 6), // 1
      GridCoord(3, 6), // 2
      GridCoord(4, 6), // 3
      GridCoord(5, 6), // 4
      // 5..10: Top arm left column (bottom -> top)
      GridCoord(6, 5), // 5
      GridCoord(6, 4), // 6
      GridCoord(6, 3), // 7
      GridCoord(6, 2), // 8 - STAR (safe)
      GridCoord(6, 1), // 9
      GridCoord(6, 0), // 10
      // 11..12: Top edge turn
      GridCoord(7, 0), // 11 - Green home-column turn
      GridCoord(8, 0), // 12
      // 13..17: Top arm right column (top -> bottom)
      GridCoord(8, 1), // 13 - Green START (safe)
      GridCoord(8, 2), // 14
      GridCoord(8, 3), // 15
      GridCoord(8, 4), // 16
      GridCoord(8, 5), // 17
      // 18..23: Right arm top row (left -> right)
      GridCoord(9, 6), // 18
      GridCoord(10, 6), // 19
      GridCoord(11, 6), // 20
      GridCoord(12, 6), // 21 - STAR (safe)
      GridCoord(13, 6), // 22
      GridCoord(14, 6), // 23
      // 24..25: Right edge turn
      GridCoord(14, 7), // 24 - Yellow home-column turn
      GridCoord(14, 8), // 25
      // 26..30: Right arm bottom row (right -> left)
      GridCoord(13, 8), // 26 - Yellow START (safe)
      GridCoord(12, 8), // 27
      GridCoord(11, 8), // 28
      GridCoord(10, 8), // 29
      GridCoord(9, 8), // 30
      // 31..36: Bottom arm right column (top -> bottom)
      GridCoord(8, 9), // 31
      GridCoord(8, 10), // 32
      GridCoord(8, 11), // 33
      GridCoord(8, 12), // 34 - STAR (safe)
      GridCoord(8, 13), // 35
      GridCoord(8, 14), // 36
      // 37..38: Bottom edge turn
      GridCoord(7, 14), // 37 - Blue home-column turn
      GridCoord(6, 14), // 38
      // 39..43: Bottom arm left column (bottom -> top)
      GridCoord(6, 13), // 39 - Blue START (safe)
      GridCoord(6, 12), // 40
      GridCoord(6, 11), // 41
      GridCoord(6, 10), // 42
      GridCoord(6, 9), // 43
      // 44..49: Left arm bottom row (right -> left)
      GridCoord(5, 8), // 44
      GridCoord(4, 8), // 45
      GridCoord(3, 8), // 46
      GridCoord(2, 8), // 47 - STAR (safe)
      GridCoord(1, 8), // 48
      GridCoord(0, 8), // 49
      // 50..51: Left edge turn
      GridCoord(0, 7), // 50 - Red home-column turn
      GridCoord(0, 6), // 51
    ],
    safeTrackIndices: const {0, 8, 13, 21, 26, 34, 39, 47},
    slots: const [
      // Slot 0: Red (Top-Left)
      BoardSlotConfig(
        slotIndex: 0,
        color: PlayerColorPalette.red,
        startTrackIndex: 0,
        stepsBeforeHomeColumn: 50,
        yardOrigin: GridCoord(0, 0),
        yardSlotCoords: [
          GridCoord(1.75, 1.75),
          GridCoord(3.25, 1.75),
          GridCoord(1.75, 3.25),
          GridCoord(3.25, 3.25),
        ],
        homeColumnCoords: [
          GridCoord(1, 7),
          GridCoord(2, 7),
          GridCoord(3, 7),
          GridCoord(4, 7),
          GridCoord(5, 7),
        ],
        finishCoord: GridCoord(6.25, 7.0),
      ),
      // Slot 1: Green (Top-Right)
      BoardSlotConfig(
        slotIndex: 1,
        color: PlayerColorPalette.green,
        startTrackIndex: 13,
        stepsBeforeHomeColumn: 50,
        yardOrigin: GridCoord(9, 0),
        yardSlotCoords: [
          GridCoord(10.75, 1.75),
          GridCoord(12.25, 1.75),
          GridCoord(10.75, 3.25),
          GridCoord(12.25, 3.25),
        ],
        homeColumnCoords: [
          GridCoord(7, 1),
          GridCoord(7, 2),
          GridCoord(7, 3),
          GridCoord(7, 4),
          GridCoord(7, 5),
        ],
        finishCoord: GridCoord(7.0, 6.25),
      ),
      // Slot 2: Yellow (Bottom-Right)
      BoardSlotConfig(
        slotIndex: 2,
        color: PlayerColorPalette.yellow,
        startTrackIndex: 26,
        stepsBeforeHomeColumn: 50,
        yardOrigin: GridCoord(9, 9),
        yardSlotCoords: [
          GridCoord(10.75, 10.75),
          GridCoord(12.25, 10.75),
          GridCoord(10.75, 12.25),
          GridCoord(12.25, 12.25),
        ],
        homeColumnCoords: [
          GridCoord(13, 7),
          GridCoord(12, 7),
          GridCoord(11, 7),
          GridCoord(10, 7),
          GridCoord(9, 7),
        ],
        finishCoord: GridCoord(7.75, 7.0),
      ),
      // Slot 3: Blue (Bottom-Left)
      BoardSlotConfig(
        slotIndex: 3,
        color: PlayerColorPalette.blue,
        startTrackIndex: 39,
        stepsBeforeHomeColumn: 50,
        yardOrigin: GridCoord(0, 9),
        yardSlotCoords: [
          GridCoord(1.75, 10.75),
          GridCoord(3.25, 10.75),
          GridCoord(1.75, 12.25),
          GridCoord(3.25, 12.25),
        ],
        homeColumnCoords: [
          GridCoord(7, 13),
          GridCoord(7, 12),
          GridCoord(7, 11),
          GridCoord(7, 10),
          GridCoord(7, 9),
        ],
        finishCoord: GridCoord(7.0, 7.75),
      ),
    ],
  );

  /// Data-driven 6-player hexagonal board preset (78 main-track cells, 12 safe
  /// cells, 6 slots) demonstrating zero-rewrite extensibility for 5-6 players.
  static BoardConfig hexagonal6Player() {
    const trackLen = 78;
    const perSector = 13;
    const center = 7.5;
    const outerRadius = 6.5;

    final track = List<GridCoord>.generate(trackLen, (i) {
      final angle = (2 * math.pi * i / trackLen) - math.pi / 2;
      return GridCoord(
        center + outerRadius * math.cos(angle),
        center + outerRadius * math.sin(angle),
      );
    });

    final safe = <int>{};
    final slots = <BoardSlotConfig>[];

    for (var s = 0; s < 6; s++) {
      final startIdx = s * perSector;
      safe.add(startIdx);
      safe.add((startIdx + 8) % trackLen);

      final sectorAngle = (2 * math.pi * startIdx / trackLen) - math.pi / 2;
      final cosA = math.cos(sectorAngle);
      final sinA = math.sin(sectorAngle);

      final homeColumn = List<GridCoord>.generate(5, (step) {
        final r = 5.4 - step * 0.85;
        return GridCoord(center + r * cosA, center + r * sinA);
      });

      final yardCenterX = center + 5.8 * math.cos(sectorAngle + 0.25);
      final yardCenterY = center + 5.8 * math.sin(sectorAngle + 0.25);
      final yardSlots = [
        GridCoord(yardCenterX - 0.5, yardCenterY - 0.5),
        GridCoord(yardCenterX + 0.5, yardCenterY - 0.5),
        GridCoord(yardCenterX - 0.5, yardCenterY + 0.5),
        GridCoord(yardCenterX + 0.5, yardCenterY + 0.5),
      ];

      slots.add(
        BoardSlotConfig(
          slotIndex: s,
          color: PlayerColorPalette.standardSix[s],
          startTrackIndex: startIdx,
          stepsBeforeHomeColumn: trackLen - 2,
          homeColumnCoords: homeColumn,
          yardSlotCoords: yardSlots,
          finishCoord: GridCoord(center + 0.9 * cosA, center + 0.9 * sinA),
        ),
      );
    }

    return BoardConfig(
      id: 'hexagonal_6p',
      gridSize: 16,
      tokensPerPlayer: 4,
      mainTrackCoords: track,
      safeTrackIndices: safe,
      slots: slots,
    );
  }
}
