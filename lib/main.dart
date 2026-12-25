import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app/app.dart';
import 'data/audio_service.dart';
import 'data/progress_repository.dart';
import 'data/review_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  final repository = await ProgressRepository.load();
  final audio = await FlameAudioService.load();
  runApp(
    ScoggerApp(
      repository: repository,
      audio: audio,
      review: const StoreReviewService(),
    ),
  );
}
