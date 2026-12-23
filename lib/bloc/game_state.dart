part of 'game_bloc.dart';

enum GameStatus { idle, playing, paused, levelComplete, gameComplete }

final class GameState extends Equatable {
  const GameState({
    required this.mode,
    required this.levelIndex,
    required this.number,
    required this.board,
    this.status = GameStatus.idle,
    this.history = const [],
    this.isJumping = false,
    this.undos = 0,
    this.retries = 0,
    this.seconds = 0,
    this.stars = 0,
    this.attempt = 0,
    this.levelsStarted = 0,
  });

  final GameMode mode;

  /// Index in the list of levels.
  final int levelIndex;

  /// Level number shown to the player, from 1.
  final int number;

  final Board board;
  final GameStatus status;

  /// Earlier boards, oldest first.
  final List<Board> history;

  final bool isJumping;
  final int undos;
  final int retries;
  final int seconds;
  final int stars;

  /// Increases every time a level starts, including retries.
  final int attempt;

  /// Levels started since the player entered the game, not counting retries.
  final int levelsStarted;

  Level get level => levels[levelIndex];
  int get total => mode == GameMode.ten ? tenRunLength : hundredLength;
  bool get isLastLevel => number == total;

  GameState copyWith({
    Board? board,
    GameStatus? status,
    List<Board>? history,
    bool? isJumping,
    int? undos,
    int? seconds,
    int? stars,
  }) => GameState(
    mode: mode,
    levelIndex: levelIndex,
    number: number,
    board: board ?? this.board,
    status: status ?? this.status,
    history: history ?? this.history,
    isJumping: isJumping ?? this.isJumping,
    undos: undos ?? this.undos,
    retries: retries,
    seconds: seconds ?? this.seconds,
    stars: stars ?? this.stars,
    attempt: attempt,
    levelsStarted: levelsStarted,
  );

  @override
  List<Object?> get props => [
    mode,
    levelIndex,
    number,
    board,
    status,
    history,
    isJumping,
    undos,
    retries,
    seconds,
    stars,
    attempt,
    levelsStarted,
  ];
}
