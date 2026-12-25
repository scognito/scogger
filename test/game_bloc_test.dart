import 'package:flutter_test/flutter_test.dart';
import 'package:scogger/bloc/game_bloc.dart';
import 'package:scogger/core/board.dart';
import 'package:scogger/data/progress.dart';
import 'package:scogger/data/progress_repository.dart';

import 'helpers.dart';

void main() {
  late ProgressRepository repository;
  late GameBloc bloc;

  setUp(() async {
    repository = await loadRepository();
    bloc = GameBloc(repository);
  });
  tearDown(() => bloc.close());

  Future<void> send(GameEvent event) {
    bloc.add(event);
    return settle();
  }

  test('completing a level saves it and unlocks the next', () async {
    await send(const LevelStarted(0));
    await playLevel(bloc);
    expect(bloc.state.status, GameStatus.levelComplete);
    expect(bloc.state.stars, 3);
    expect(repository.progress.stars.first, 3);

    await send(const NextLevelStarted());
    expect((bloc.state.levelIndex, bloc.state.number), (1, 2));
    expect(bloc.state.status, GameStatus.playing);
  });

  test('undo restores the board and is counted', () async {
    await send(const LevelStarted(0));
    final start = bloc.state.board;
    await send(JumpRequested(solve(bloc.state.level)!.first));
    expect(bloc.state.isJumping, isTrue);
    await send(const JumpUndone());
    expect(bloc.state.board, start);
    expect(bloc.state.isJumping, isFalse);
    expect(bloc.state.undos, 1);
    await send(const JumpUndone());
    expect(bloc.state.undos, 1, reason: 'nothing left to undo');
  });

  test('a second jump waits for the first to land', () async {
    await send(const LevelStarted(0));
    final path = solve(bloc.state.level)!;
    await send(JumpRequested(path[0]));
    final board = bloc.state.board;
    await send(JumpRequested(path[1]));
    expect(bloc.state.board, board);
  });

  test('level 100 gets its own stars (defect 3)', () async {
    await send(const LevelStarted(99));
    await playLevel(bloc);
    expect(bloc.state.status, GameStatus.gameComplete);
    expect(repository.progress.stars.last, 3);
  });

  Future<void> undoFirstJump({required int times}) async {
    for (var i = 0; i < times; i++) {
      await send(JumpRequested(solve(bloc.state.level)!.first));
      await send(const JumpUndone());
    }
  }

  for (final index in [0, 40, 80]) {
    test('undos cost stars on level ${index + 1}', () async {
      await send(LevelStarted(index));
      await undoFirstJump(times: 3);
      await playLevel(bloc);
      expect(bloc.state.stars, 2);

      await send(const LevelRetried());
      await undoFirstJump(times: 4);
      await playLevel(bloc);
      expect(bloc.state.stars, 1);
      expect(repository.progress.stars[index], 2, reason: 'the best is kept');
    });
  }

  test('a retry is free and forgets the undos', () async {
    await send(const LevelStarted(0));
    await undoFirstJump(times: 4);
    await send(const LevelRetried());
    expect(bloc.state.undos, 0);
    await playLevel(bloc);
    expect(bloc.state.stars, 3);
  });

  test('undos never carry over to another level (defect 4)', () async {
    await send(const LevelStarted(0));
    await undoFirstJump(times: 2);
    await playLevel(bloc);
    await send(const NextLevelStarted());
    expect(bloc.state.undos, 0);
  });

  test('pausing can be repeated and stops the game (defect 5)', () async {
    await send(const LevelStarted(0));
    final board = bloc.state.board;
    for (var i = 0; i < 2; i++) {
      await send(const GamePaused());
      expect(bloc.state.status, GameStatus.paused);
      await send(JumpRequested(solve(bloc.state.level)!.first));
      await send(const LevelRetried());
      expect(bloc.state.status, GameStatus.paused);
      expect(bloc.state.board, board);
      await send(const GameResumed());
      expect(bloc.state.status, GameStatus.playing);
    }
  });

  test('leaving during the last jump does not complete the level', () async {
    await send(const LevelStarted(0));
    final path = solve(bloc.state.level)!;
    for (final direction in path.take(path.length - 1)) {
      await send(JumpRequested(direction));
      await send(const JumpLanded());
    }
    await send(JumpRequested(path.last));
    expect(bloc.state.board.isCleared, isTrue);

    await send(const GameExited());
    await send(const JumpLanded());
    expect(bloc.state.status, GameStatus.idle);
    expect(repository.progress, Progress.empty());
  });

  test('restarting restores the starting board', () async {
    await send(const LevelStarted(4));
    await send(JumpRequested(solve(bloc.state.level)!.first));
    await send(const LevelRetried());
    expect(bloc.state.board, Board.fromLevel(bloc.state.level));
    expect(bloc.state.history, isEmpty);
  });
}
