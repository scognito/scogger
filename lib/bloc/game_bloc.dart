import 'dart:math';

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
  GameBloc(this._repository, {Random? random})
    : _random = random ?? Random(),
      super(
        GameState(
          mode: GameMode.hundred,
          levelIndex: 0,
          number: 1,
          board: Board.fromLevel(levels.first),
        ),
      ) {
    on<TenRunStarted>((_, emit) => _startTen(emit, levelsStarted: 1));
    on<HundredLevelStarted>(
      (event, emit) => _startHundred(emit, event.index, levelsStarted: 1),
    );
    on<NextLevelStarted>(_onNextLevel);
    on<LevelReplayed>((_, emit) {
      if (state.status == GameStatus.levelComplete) _restart(emit, retries: 0);
    });
    on<LevelRetried>((_, emit) {
      if (_isPlaying) _restart(emit, retries: state.retries + 1);
    });
    on<JumpRequested>(_onJumpRequested);
    on<JumpLanded>(_onJumpLanded);
    on<JumpUndone>(_onJumpUndone);
    on<SecondElapsed>((_, emit) {
      if (_isPlaying) emit(state.copyWith(seconds: state.seconds + 1));
    });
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
  final Random _random;

  bool get _isPlaying => state.status == GameStatus.playing;

  Future<void> _startTen(
    Emitter<GameState> emit, {
    required int levelsStarted,
  }) async {
    var progress = _repository.progress;
    if (progress.openTenStep == -1) {
      // The previous run was completed: begin a new one.
      progress = progress.erased(GameMode.ten);
    }
    final number = progress.openTenStep + 1;
    final (first, last) = tenRunRange(number);
    final candidates = [
      for (var i = first; i <= last; i++)
        if (!progress.ten.contains(i)) i,
    ];
    _start(
      emit,
      mode: GameMode.ten,
      index: candidates[_random.nextInt(candidates.length)],
      number: number,
      levelsStarted: levelsStarted,
    );
    await _repository.save(progress);
  }

  void _startHundred(
    Emitter<GameState> emit,
    int index, {
    required int levelsStarted,
  }) => _start(
    emit,
    mode: GameMode.hundred,
    index: index,
    number: index + 1,
    levelsStarted: levelsStarted,
  );

  Future<void> _onNextLevel(
    NextLevelStarted event,
    Emitter<GameState> emit,
  ) async {
    if (state.status != GameStatus.levelComplete) return;
    final levelsStarted = state.levelsStarted + 1;
    switch (state.mode) {
      case GameMode.ten:
        await _startTen(emit, levelsStarted: levelsStarted);
      case GameMode.hundred:
        _startHundred(emit, state.levelIndex + 1, levelsStarted: levelsStarted);
    }
  }

  void _restart(Emitter<GameState> emit, {required int retries}) => _start(
    emit,
    mode: state.mode,
    index: state.levelIndex,
    number: state.number,
    levelsStarted: state.levelsStarted,
    retries: retries,
  );

  /// Every counter starts from zero here unless given explicitly, so nothing
  /// can carry over from an earlier level.
  void _start(
    Emitter<GameState> emit, {
    required GameMode mode,
    required int index,
    required int number,
    required int levelsStarted,
    int retries = 0,
  }) => emit(
    GameState(
      mode: mode,
      levelIndex: index,
      number: number,
      board: Board.fromLevel(levels[index]),
      status: GameStatus.playing,
      retries: retries,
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

    final stars = rate(
      index: state.levelIndex,
      undos: state.undos,
      retries: state.retries,
      seconds: state.seconds,
    );
    final progress = _repository.progress;
    final updated = switch (state.mode) {
      GameMode.ten => progress.withTen(state.number - 1, state.levelIndex),
      GameMode.hundred => progress.withHundred(state.levelIndex, stars),
    };
    emit(
      state.copyWith(
        isJumping: false,
        stars: stars,
        status: state.isLastLevel
            ? GameStatus.gameComplete
            : GameStatus.levelComplete,
      ),
    );
    await _repository.save(updated);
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
