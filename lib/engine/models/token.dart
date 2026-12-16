import 'board_config.dart';

/// Logical zone of a token on the Ludo board.
enum TokenZone { inYard, onTrack, inHomeColumn, finished }

/// Immutable state of a single Ludo token.
///
/// Progress encoding (data-driven relative to `BoardSlotConfig`):
/// - `-1`: resting in the player's home yard.
/// - `0 .. slot.stepsBeforeHomeColumn`: on the shared perimeter main track.
/// - `slot.stepsBeforeHomeColumn + 1 .. slot.finishProgress - 1`: in private home column.
/// - `slot.finishProgress`: finished inside the center home triangle.
class LudoToken {
  const LudoToken({
    required this.id,
    required this.playerIndex,
    required this.slotIndex,
    required this.localIndex,
    required this.progress,
  });

  final String id;
  final int playerIndex;
  final int slotIndex;
  final int localIndex;
  final int progress;

  bool get isInYard => progress < 0;

  TokenZone zone(BoardConfig board) {
    if (progress < 0) return TokenZone.inYard;
    final slot = board.slot(slotIndex);
    if (progress <= slot.stepsBeforeHomeColumn) return TokenZone.onTrack;
    if (progress < slot.finishProgress) return TokenZone.inHomeColumn;
    return TokenZone.finished;
  }

  bool isFinished(BoardConfig board) => zone(board) == TokenZone.finished;
  bool isOnMainTrack(BoardConfig board) => zone(board) == TokenZone.onTrack;
  bool isInHomeColumn(BoardConfig board) =>
      zone(board) == TokenZone.inHomeColumn;

  int? trackIndex(BoardConfig board) => board.trackIndexFor(slotIndex, progress);

  bool isSafe(BoardConfig board) {
    final z = zone(board);
    if (z == TokenZone.inYard ||
        z == TokenZone.inHomeColumn ||
        z == TokenZone.finished) {
      return true;
    }
    final idx = trackIndex(board);
    return idx != null && board.isSafeTrackIndex(idx);
  }

  GridCoord coord(BoardConfig board) =>
      board.coordFor(slotIndex, localIndex, progress);

  LudoToken copyWith({int? progress}) {
    return LudoToken(
      id: id,
      playerIndex: playerIndex,
      slotIndex: slotIndex,
      localIndex: localIndex,
      progress: progress ?? this.progress,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LudoToken &&
          id == other.id &&
          playerIndex == other.playerIndex &&
          slotIndex == other.slotIndex &&
          localIndex == other.localIndex &&
          progress == other.progress;

  @override
  int get hashCode =>
      Object.hash(id, playerIndex, slotIndex, localIndex, progress);

  @override
  String toString() =>
      'LudoToken($id, p=$playerIndex, slot=$slotIndex, progress=$progress)';
}
