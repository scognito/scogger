// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appName => 'Scogger';

  @override
  String get start => 'Empezar';

  @override
  String get level => 'Nivel';

  @override
  String get wellDone => '¡Bien hecho!';

  @override
  String get congratulations => '¡Felicidades!';

  @override
  String get levelComplete => 'Nivel completado';

  @override
  String get pause => 'Pausa';

  @override
  String get resume => 'Reanudar';

  @override
  String get mainMenu => 'Menú principal';

  @override
  String get credits => 'Créditos';

  @override
  String get exit => 'Salir';

  @override
  String get programming => 'Código';

  @override
  String get graphics => 'Gráficos';

  @override
  String get cancel => 'Cancelar';

  @override
  String get howToPlay => 'Cómo jugar';

  @override
  String get reset => 'Reiniciar';

  @override
  String get eraseTitle => '¿Reiniciar todo el progreso?';

  @override
  String get eraseText =>
      'Se borrarán todas tus estrellas y volverás a empezar desde el nivel 1. Esta acción no se puede deshacer.';

  @override
  String get instructions =>
      'Haz desaparecer todas las hojas saltando sobre ellas. Puedes saltar hacia delante, a la izquierda o a la derecha, pero no hacia atrás ni en diagonal.\n\nCompleta un nivel sin deshacer saltos para ganar 3 estrellas. Deshacer hasta 3 veces da 2 estrellas; más veces, solo 1. Reintentar es gratis y pone la cuenta a cero.';

  @override
  String get rateTitle => '¡Valora el juego!';

  @override
  String get rateText => 'Si te gusta este juego, ¡valóralo, por favor!';

  @override
  String get neverShowAgain => 'No volver a mostrar';

  @override
  String get later => 'Más tarde';

  @override
  String get levelSelect => 'Elegir nivel';

  @override
  String get next => 'Siguiente';

  @override
  String get retry => 'Reintentar';

  @override
  String get yes => 'Sí';
}
