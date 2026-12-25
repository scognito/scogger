import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app/app.dart';
import 'app/loading_screen.dart';
import 'data/audio_service.dart';
import 'data/progress_repository.dart';
import 'data/review_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final (repository, _, _) = await (
    ProgressRepository.load(),
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
    LoadingScreen.precache(),
  ).wait;
  runApp(
    ScoggerApp(
      repository: repository,
      audio: FlameAudioService.start(),
      review: const StoreReviewService(),
    ),
  );
}
