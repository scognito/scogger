// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'Scogger';

  @override
  String get start => 'Jouer';

  @override
  String get level => 'Niveau';

  @override
  String get wellDone => 'Bravo !';

  @override
  String get congratulations => 'Félicitations !';

  @override
  String get levelComplete => 'Niveau terminé';

  @override
  String get pause => 'Pause';

  @override
  String get resume => 'Reprendre';

  @override
  String get mainMenu => 'Menu principal';

  @override
  String get credits => 'Crédits';

  @override
  String get exit => 'Quitter';

  @override
  String get programming => 'Code';

  @override
  String get graphics => 'Graphismes';

  @override
  String get cancel => 'Annuler';

  @override
  String get howToPlay => 'Comment jouer';

  @override
  String get reset => 'Réinitialiser';

  @override
  String get eraseTitle => 'Réinitialiser toute la progression ?';

  @override
  String get eraseText =>
      'Toutes tes étoiles seront effacées et tu recommenceras au niveau 1. Cette action est irréversible.';

  @override
  String get instructions =>
      'Fais disparaître toutes les feuilles en sautant dessus. Tu peux sauter en avant, à gauche ou à droite, mais pas en arrière ni en diagonale.\n\nTermine un niveau sans annuler de saut pour gagner 3 étoiles. Jusqu\'à 3 annulations donnent 2 étoiles, au-delà 1 seule. Recommencer est gratuit et remet les annulations à zéro.';

  @override
  String get rateTitle => 'Note le jeu !';

  @override
  String get rateText => 'Si tu aimes ce jeu, n\'hésite pas à le noter !';

  @override
  String get neverShowAgain => 'Ne plus demander';

  @override
  String get later => 'Plus tard';

  @override
  String get levelSelect => 'Choix du niveau';

  @override
  String get next => 'Suivant';

  @override
  String get retry => 'Réessayer';

  @override
  String get yes => 'Oui';
}
