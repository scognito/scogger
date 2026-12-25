// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class AppLocalizationsIt extends AppLocalizations {
  AppLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get appName => 'Scogger';

  @override
  String get start => 'Inizia';

  @override
  String get level => 'Livello';

  @override
  String get wellDone => 'Ottimo!';

  @override
  String get congratulations => 'Congratulazioni!';

  @override
  String get levelComplete => 'Livello completato';

  @override
  String get pause => 'Pausa';

  @override
  String get resume => 'Riprendi';

  @override
  String get mainMenu => 'Menu principale';

  @override
  String get credits => 'Riconoscimenti';

  @override
  String get exit => 'Esci';

  @override
  String get programming => 'Sviluppo';

  @override
  String get graphics => 'Grafica';

  @override
  String get cancel => 'Annulla';

  @override
  String get howToPlay => 'Come si gioca';

  @override
  String get reset => 'Azzera';

  @override
  String get eraseTitle => 'Azzerare tutti i progressi?';

  @override
  String get eraseText =>
      'Tutte le stelle verranno cancellate e ricomincerai dal livello 1. L\'operazione non può essere annullata.';

  @override
  String get instructions =>
      'Fai sparire tutte le foglie saltandoci sopra. Puoi saltare in avanti, a sinistra o a destra, ma non indietro o in diagonale.\n\nCompleta un livello senza annullare salti per ottenere 3 stelle. Fino a 3 salti annullati valgono 2 stelle, di più solo 1. Riprovare è gratis e azzera il conteggio.';

  @override
  String get rateTitle => 'Vota il gioco!';

  @override
  String get rateText => 'Se ti piace questo gioco, per favore votalo!';

  @override
  String get neverShowAgain => 'Non mostrare più';

  @override
  String get later => 'Più tardi';

  @override
  String get levelSelect => 'Scegli livello';

  @override
  String get next => 'Avanti';

  @override
  String get retry => 'Riprova';

  @override
  String get yes => 'Sì';
}
