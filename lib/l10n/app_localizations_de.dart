// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appName => 'Scogger';

  @override
  String get start => 'Start';

  @override
  String get level => 'Level';

  @override
  String get wellDone => 'Sehr gut!';

  @override
  String get congratulations => 'Glückwunsch!';

  @override
  String get levelComplete => 'Level abgeschlossen!';

  @override
  String get pause => 'Pause';

  @override
  String get resume => 'Fortsetzen';

  @override
  String get mainMenu => 'Hauptmenü';

  @override
  String get credits => 'Mitwirkende';

  @override
  String get exit => 'Verlassen';

  @override
  String get programming => 'Code';

  @override
  String get graphics => 'Grafik';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get howToPlay => 'Anleitung';

  @override
  String get reset => 'Zurücksetzen';

  @override
  String get eraseTitle => 'Gesamten Fortschritt zurücksetzen?';

  @override
  String get eraseText =>
      'Alle deine Sterne werden gelöscht und du beginnst wieder bei Level 1. Das kann nicht rückgängig gemacht werden.';

  @override
  String get instructions =>
      'Springe auf alle Blätter, damit sie verschwinden. Du kannst nach vorne, links oder rechts springen, aber nicht zurück oder diagonal.\n\nSchaffst du ein Level, ohne Sprünge zurückzunehmen, bekommst du 3 Sterne. Bis zu 3 Rücknahmen geben 2 Sterne, mehr geben 1. Ein Neustart kostet nichts und zählt wieder ab null.';

  @override
  String get rateTitle => 'Bewerte das Spiel!';

  @override
  String get rateText =>
      'Wenn dir dieses Spiel gefällt, gib bitte eine Bewertung ab!';

  @override
  String get neverShowAgain => 'Nicht mehr anzeigen';

  @override
  String get later => 'Später';

  @override
  String get levelSelect => 'Level auswählen';

  @override
  String get next => 'Weiter';

  @override
  String get retry => 'Wiederholen';

  @override
  String get yes => 'Ja';
}
