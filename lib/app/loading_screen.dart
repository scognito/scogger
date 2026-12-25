import 'dart:async';

import 'package:flutter/widgets.dart';

import '../game/layout.dart';

/// Continues the launch screen of the system until the game is ready: the same
/// logo, at the same size and place.
class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});

  static const _logo = AssetImage('assets/images/title_logo.png');

  /// Also used by `LaunchScreen.storyboard` and the Android splash icon.
  static const _logoWidth = 176.0;

  /// Decodes the logo, so that the first frame already shows it.
  static Future<void> precache() {
    final done = Completer<void>();
    final stream = _logo.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    void finish() {
      stream.removeListener(listener);
      done.complete();
    }

    listener = ImageStreamListener(
      (info, _) {
        info.dispose();
        finish();
      },
      onError: (_, _) => finish(), // The app also starts without the logo.
    );
    stream.addListener(listener);
    return done.future;
  }

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: waterColor,
    child: Center(
      child: Image(
        image: _logo,
        width: _logoWidth,
        filterQuality: FilterQuality.medium,
      ),
    ),
  );
}
