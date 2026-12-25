import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../core/board.dart';
import '../core/direction.dart';
import '../core/level.dart';
import '../core/levels.dart';
import '../core/rules.dart';
import '../data/progress_repository.dart';

part 'game_event.dart';
part 'game_state.dart';

/// Runs a level from start to finish and saves the result.
class GameBloc extends Bloc<GameEvent, GameState> {
  GameBloc(this._repository)
    : super(GameState(levelIndex: 0, board: Board.fromLevel(levels.first))) {
    on<LevelStarted>(
      (event, emit) => _start(emit, index: event.index, levelsStarted: 1),
    );
    on<NextLevelStarted>((_, emit) {
      if (state.status != GameStatus.levelComplete) return;
      _start(
        emit,
        index: state.levelIndex + 1,
        levelsStarted: state.levelsStarted + 1,
      );
    });
    on<LevelRetried>((_, emit) {
      if (!_isPlaying && state.status != GameStatus.levelComplete) return;
      _start(emit, index: state.levelIndex, levelsStarted: state.levelsStarted);
    });
    on<JumpRequested>(_onJumpRequested);
    on<JumpLanded>(_onJumpLanded);
    on<JumpUndone>(_onJumpUndone);
    on<GamePaused>((_, emit) {
      if (_isPlaying) emit(state.copyWith(status: GameStatus.paused));
    });
    on<GameResumed>((_, emit) {
      if (state.status == GameStatus.paused) {
        emit(state.copyWith(status: GameStatus.playing));
      }
    });
    on<GameExited>((_, emit) => emit(state.copyWith(status: GameStatus.idle)));
  }

  final ProgressRepository _repository;

  bool get _isPlaying => state.status == GameStatus.playing;

  /// Undos start from zero here, so nothing can carry over from an earlier
  /// attempt or level.
  void _start(
    Emitter<GameState> emit, {
    required int index,
    required int levelsStarted,
  }) => emit(
    GameState(
      levelIndex: index,
      board: Board.fromLevel(levels[index]),
      status: GameStatus.playing,
      attempt: state.attempt + 1,
      levelsStarted: levelsStarted,
    ),
  );

  void _onJumpRequested(JumpRequested event, Emitter<GameState> emit) {
    if (!_isPlaying || state.isJumping) return;
    final next = state.board.jump(event.direction);
    if (next == null) return;
    emit(
      state.copyWith(
        board: next,
        history: [...state.history, state.board],
        isJumping: true,
      ),
    );
  }

  Future<void> _onJumpLanded(JumpLanded event, Emitter<GameState> emit) async {
    if (!state.isJumping || state.status == GameStatus.idle) return;
    if (!state.board.isCleared) {
      emit(state.copyWith(isJumping: false));
      return;
    }

    final stars = rate(undos: state.undos);
    emit(
      state.copyWith(
        isJumping: false,
        stars: stars,
        status: state.isLastLevel
            ? GameStatus.gameComplete
            : GameStatus.levelComplete,
      ),
    );
    await _repository.save(
      _repository.progress.withStars(state.levelIndex, stars),
    );
  }

  void _onJumpUndone(JumpUndone event, Emitter<GameState> emit) {
    if (!_isPlaying || state.history.isEmpty) return;
    emit(
      state.copyWith(
        board: state.history.last,
        history: state.history.sublist(0, state.history.length - 1),
        isJumping: false,
        undos: state.undos + 1,
      ),
    );
  }
}
