import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/game_bloc.dart';
import '../core/rules.dart';
import '../data/progress_repository.dart';
import '../data/review_service.dart';

/// Asks for a rating once, after a perfect level.
class RatingListener extends StatelessWidget {
  const RatingListener({required this.review, required this.child, super.key});

  final ReviewService review;
  final Widget child;

  /// Lets the stars land first.
  static const _delay = Duration(seconds: 2);

  @override
  Widget build(BuildContext context) => BlocListener<GameBloc, GameState>(
    listenWhen: (before, after) =>
        before.status != after.status &&
        after.status == GameStatus.levelComplete,
    listener: (context, state) => unawaited(_maybeAsk(context, state)),
    child: child,
  );

  Future<void> _maybeAsk(BuildContext context, GameState completed) async {
    final repository = context.read<ProgressRepository>();
    if (repository.ratingAsked ||
        !isRatingMoment(
          stars: completed.stars,
          completedLevels: repository.progress.completedLevels,
        )) {
      return;
    }
    await Future<void>.delayed(_delay);
    // The player may have moved on in the meantime.
    if (!context.mounted || context.read<GameBloc>().state != completed) return;
    if (await review.request()) await repository.markRatingAsked();
  }
}
