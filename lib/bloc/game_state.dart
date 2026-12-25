part of 'game_bloc.dart';

enum GameStatus { idle, playing, paused, levelComplete, gameComplete }

final class GameState extends Equatable {
  const GameState({
    required this.levelIndex,
    required this.board,
    this.status = GameStatus.idle,
    this.history = const [],
    this.isJumping = false,
    this.undos = 0,
    this.stars = 0,
    this.attempt = 0,
    this.levelsStarted = 0,
  });

  /// Index in the list of levels.
  final int levelIndex;

  final Board board;
  final GameStatus status;

  /// Earlier boards, oldest first.
  final List<Board> history;

  final bool isJumping;

  /// Undos in this attempt. A retry sets them back to zero.
  final int undos;
  final int stars;

  /// Increases every time a level starts, including retries.
  final int attempt;

  /// Levels started since the player entered the game, not counting retries.
  final int levelsStarted;

  Level get level => levels[levelIndex];

  /// Level number shown to the player, from 1.
  int get number => levelIndex + 1;

  /// Whether the only ways on are undo and retry.
  bool get isStuck =>
      status == GameStatus.playing && !isJumping && board.isStuck;

  bool get isLastLevel => number == levelCount;

  GameState copyWith({
    Board? board,
    GameStatus? status,
    List<Board>? history,
    bool? isJumping,
    int? undos,
    int? stars,
  }) => GameState(
    levelIndex: levelIndex,
    board: board ?? this.board,
    status: status ?? this.status,
    history: history ?? this.history,
    isJumping: isJumping ?? this.isJumping,
    undos: undos ?? this.undos,
    stars: stars ?? this.stars,
    attempt: attempt,
    levelsStarted: levelsStarted,
  );

  @override
  List<Object?> get props => [
    levelIndex,
    board,
    status,
    history,
    isJumping,
    undos,
    stars,
    attempt,
    levelsStarted,
  ];
}
