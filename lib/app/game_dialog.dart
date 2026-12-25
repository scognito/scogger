import 'package:flame/flame.dart';
import 'package:material_ui/material_ui.dart';

import '../game/layout.dart';

/// A choice in a [GameDialog]. Every choice closes the dialog.
typedef DialogChoice = ({
  String text,
  bool isSuggested,
  void Function()? onChosen,
});

/// Dialog drawn with the game's panel, font and buttons, in canvas units.
class GameDialog extends StatelessWidget {
  const GameDialog({
    required this.title,
    required this.text,
    required this.choices,
    super.key,
  });

  final String title;
  final String text;
  final List<DialogChoice> choices;

  static const _panel = Rect.fromLTWH(85, 40, 630, 400);
  static const _content = Rect.fromLTRB(148, 164, 662, 412);

  @override
  Widget build(BuildContext context) => Semantics(
    scopesRoute: true,
    namesRoute: true,
    explicitChildNodes: true,
    label: title,
    child: FittedBox(
      child: SizedBox(
        width: canvasWidth,
        height: canvasHeight,
        // The canvas is scaled to the screen, and so is the text.
        child: MediaQuery.withNoTextScaling(
          child: Stack(
            children: [
              Positioned.fromRect(
                rect: _panel,
                // Taps on the panel must not close the dialog.
                child: GestureDetector(
                  excludeFromSemantics: true,
                  onTap: () {},
                  child: RawImage(
                    image: Flame.images.fromCache('splash_message.png'),
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
              Positioned.fromRect(
                rect: _content,
                child: Material(
                  type: MaterialType.transparency,
                  child: _column(context),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _column(BuildContext context) => Column(
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(title, style: _style(38, orangeTextColor)),
      ),
      Expanded(
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: _content.width,
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: _style(24, hudTextColor),
              ),
            ),
          ),
        ),
      ),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final choice in choices)
            _OvalButton(
              choice.text,
              isGreen: choice.isSuggested,
              onPressed: () {
                Navigator.pop(context);
                choice.onChosen?.call();
              },
            ),
        ],
      ),
    ],
  );
}

TextStyle _style(double size, Color color) =>
    TextStyle(fontFamily: 'Timoteo', fontSize: size, color: color);

/// The menu button of the game, without its shadow.
class _OvalButton extends StatelessWidget {
  const _OvalButton(
    this.text, {
    required this.isGreen,
    required this.onPressed,
  });

  static const _size = Size(150, 69);

  /// Height of the sheet, which holds an orange button above a green one.
  static const _sheetHeight = 268.0;

  final String text;
  final bool isGreen;
  final void Function() onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      fixedSize: _size,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      shape: const OvalBorder(),
      foregroundColor: isGreen ? const Color(0xFF00552B) : buttonTextColor,
      textStyle: _style(24, buttonTextColor),
      backgroundBuilder: (_, states, child) {
        final showsGreen = isGreen != states.contains(WidgetState.pressed);
        return Stack(
          fit: StackFit.expand,
          children: [
            RawImage(
              image: Flame.images.fromCache('button_option.png'),
              fit: BoxFit.fitWidth,
              alignment: Alignment(
                0,
                showsGreen
                    ? _sheetHeight / (_sheetHeight - _size.height) - 1
                    : -1,
              ),
              filterQuality: FilterQuality.medium,
            ),
            ?child,
          ],
        );
      },
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: ConstrainedBox(
        // Long texts take two lines, but a single word is never split.
        constraints: BoxConstraints(
          maxWidth: text.contains(' ') ? 160 : double.infinity,
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(height: 1),
        ),
      ),
    ),
  );
}
