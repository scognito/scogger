import 'dart:async';
import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../bloc/cubits.dart';
import '../bloc/game_bloc.dart';
import '../core/rules.dart';
import '../data/progress_repository.dart';
import '../game/layout.dart';
import '../game/scogger_game.dart';
import '../l10n/app_localizations.dart';

const _storeUrl =
    'https://play.google.com/store/apps/details?id=it.scognito.scogger';

/// Hosts the Flame game and handles Back, the app lifecycle and dialogs.
class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> implements PlatformActions {
  late final AppLifecycleListener _lifecycle;

  @override
  EdgeInsets cutout = EdgeInsets.zero;

  NavigationCubit get _navigation => context.read();
  GameBloc get _game => context.read();
  TitleCubit get _title => context.read();
  SoundCubit get _sound => context.read();

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () {
        _game.add(const GamePaused()); // Ignored unless a level is running.
        _sound.appHidden();
      },
      onShow: () => _sound.appShown(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _onBack() {
    switch (_navigation.state) {
      case AppScreen.title:
        _title.back();
      case AppScreen.levelSelect:
        _navigation.show(AppScreen.title);
      case AppScreen.game:
        switch (_game.state.status) {
          case GameStatus.playing:
            _game.add(const GamePaused());
          case GameStatus.paused:
            _game.add(const GameResumed());
          case GameStatus.idle:
          case GameStatus.levelComplete:
          case GameStatus.gameComplete:
            _game.add(const GameExited());
            _navigation.show(AppScreen.title);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    cutout = MediaQuery.viewPaddingOf(context);
    final l10n = AppLocalizations.of(context);
    final leavesApp =
        context.watch<NavigationCubit>().state == AppScreen.title &&
        !context.watch<TitleCubit>().state.canGoBack;
    return PopScope(
      canPop: leavesApp,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: ColoredBox(
        color: waterColor,
        child: GameWidget.controlled(
          key: ValueKey(l10n.localeName),
          gameFactory: () => ScoggerGame(
            l10n: l10n,
            actions: this,
            navigation: _navigation,
            gameBloc: _game,
            progress: context.read(),
            title: _title,
            levelSelect: context.read(),
            sound: _sound,
          ),
        ),
      ),
    );
  }

  @override
  void exitApp() => unawaited(SystemNavigator.pop());

  @override
  void share() {
    final l10n = AppLocalizations.of(context);
    unawaited(
      SharePlus.instance.share(
        ShareParams(
          text: '${l10n.shareText} $_storeUrl',
          subject: l10n.appName,
        ),
      ),
    );
  }

  @override
  void openUrl(String url) => unawaited(_launch(url));

  Future<void> _launch(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } on PlatformException catch (e) {
      debugPrint('Cannot open $url: $e'); // No browser available.
    }
  }

  @override
  void confirmErase() {
    final l10n = AppLocalizations.of(context);
    final progress = context.read<ProgressCubit>();
    unawaited(
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.eraseTitle),
          content: Text(l10n.eraseText),
          actions: [
            for (final (label, mode) in [
              (l10n.lvl10, GameMode.ten),
              (l10n.lvl100, GameMode.hundred),
            ])
              TextButton(
                onPressed: () {
                  unawaited(progress.erase(mode));
                  Navigator.pop(context);
                },
                child: Text(label),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.cancel),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void maybeAskForRating() {
    final repository = context.read<ProgressRepository>();
    if (repository.ratingDismissed || Random().nextInt(4) != 0) return;
    final l10n = AppLocalizations.of(context);
    unawaited(
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.rateTitle),
          content: Text(l10n.rateText),
          actions: [
            TextButton(
              onPressed: () {
                unawaited(repository.dismissRating());
                Navigator.pop(context);
              },
              child: Text(l10n.neverShowAgain),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.later),
            ),
            TextButton(
              onPressed: () {
                unawaited(repository.dismissRating());
                Navigator.pop(context);
                openUrl(_storeUrl);
              },
              child: Text(l10n.yes),
            ),
          ],
        ),
      ),
    );
  }
}
