import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../bloc/cubits.dart';
import '../bloc/game_bloc.dart';
import '../data/audio_service.dart';
import '../data/progress_repository.dart';
import '../data/review_service.dart';
import '../game/layout.dart';
import '../l10n/app_localizations.dart';
import 'game_page.dart';
import 'rating_listener.dart';
import 'sound_listener.dart';

class ScoggerApp extends StatelessWidget {
  const ScoggerApp({
    required this.repository,
    required this.audio,
    required this.review,
    super.key,
  });

  final ProgressRepository repository;
  final AudioService audio;
  final ReviewService review;

  @override
  Widget build(BuildContext context) => RepositoryProvider.value(
    value: repository,
    child: MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => NavigationCubit()),
        BlocProvider(create: (_) => GameBloc(repository)),
        BlocProvider(create: (_) => ProgressCubit(repository)),
        BlocProvider(create: (_) => TitleCubit()),
        BlocProvider(create: (_) => LevelSelectCubit()),
        BlocProvider(
          lazy: false,
          create: (_) => SoundCubit(audio)..playMusic(MusicTrack.title),
        ),
      ],
      child: MaterialApp(
        onGenerateTitle: (context) => AppLocalizations.of(context).appName,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: waterColor),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: RatingListener(
          review: review,
          child: const SoundListener(child: GamePage()),
        ),
      ),
    ),
  );
}
