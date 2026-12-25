// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Scogger';

  @override
  String get start => 'Start';

  @override
  String get level => 'Level';

  @override
  String get wellDone => 'Well done!';

  @override
  String get congratulations => 'Congratulations!';

  @override
  String get levelComplete => 'Level complete';

  @override
  String get pause => 'Pause';

  @override
  String get resume => 'Resume';

  @override
  String get mainMenu => 'Main Menu';

  @override
  String get credits => 'Credits';

  @override
  String get exit => 'Exit';

  @override
  String get programming => 'Coding';

  @override
  String get graphics => 'Graphics';

  @override
  String get cancel => 'Cancel';

  @override
  String get howToPlay => 'How to play';

  @override
  String get reset => 'Reset';

  @override
  String get eraseTitle => 'Reset all progress?';

  @override
  String get eraseText =>
      'All your stars will be deleted and you will start again from level 1. This cannot be undone.';

  @override
  String get instructions =>
      'Make all the leaves disappear by jumping on them. You can jump forwards, left or right, but not backwards or diagonally.\n\nComplete a level without undo to earn 3 stars. Up to 3 undos give 2 stars, and more give 1. You can retry as often as you like: the undos then start again from zero.';

  @override
  String get rateTitle => 'Rate the game!';

  @override
  String get rateText => 'If you like this game, please rate it!';

  @override
  String get neverShowAgain => 'Never show again';

  @override
  String get later => 'Later';

  @override
  String get levelSelect => 'Level select';

  @override
  String get next => 'Next';

  @override
  String get retry => 'Retry';

  @override
  String get yes => 'Yes';
}
