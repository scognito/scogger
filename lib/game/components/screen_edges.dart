import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';

import '../layout.dart';
import '../scogger_game.dart';
import 'sprites.dart';

/// Background that fills the screen, whatever its shape. The image holds the
/// canvas plus [backdropMargin]; beyond that, it is mirrored.
class Backdrop extends Component with HasGameReference<ScoggerGame> {
  Backdrop(this._file, {super.priority});

  final String _file;
  final _paint = Paint();

  @override
  void onLoad() {
    final image = game.images.fromCache(_file);
    final scale = (canvasWidth + backdropMargin.dx * 2) / image.width;
    final matrix = Float64List(16)
      ..[0] = scale
      ..[5] = scale
      ..[10] = 1
      ..[12] = -backdropMargin.dx
      ..[13] = -backdropMargin.dy
      ..[15] = 1;
    _paint.shader = ImageShader(
      image,
      TileMode.mirror,
      TileMode.mirror,
      matrix,
      filterQuality: FilterQuality.medium,
    );
  }

  @override
  void render(Canvas canvas) => canvas.drawRect(game.visibleArea, _paint);
}

/// Keeps its children beside an edge or corner of the screen. They are placed
/// in canvas coordinates, as if the screen were exactly 800x480.
class EdgeGroup extends PositionComponent with HasGameReference<ScoggerGame> {
  EdgeGroup(
    this._edge, {
    this.avoidCutout = false,
    super.children,
    super.priority,
  });

  final Anchor _edge;

  /// Whether to stay clear of the camera cutout. Use it for controls and text.
  final bool avoidCutout;

  // Checked on every frame, because turning the device around moves the cutout
  // without resizing the screen.
  @override
  void update(double dt) {
    super.update(dt);
    final area = avoidCutout ? game.safeArea : game.visibleArea;
    position.setValues(
      _shift(_edge.x, area.left, area.right - canvasWidth),
      _shift(_edge.y, area.top, area.bottom - canvasHeight),
    );
  }

  static double _shift(double edge, double start, double end) => switch (edge) {
    0 => start,
    1 => end,
    _ => 0,
  };
}

/// Grass artwork, drawn at 5 times the size of the canvas.
SpriteComponent grass(
  ScoggerGame game,
  String file, {
  required Vector2 position,
  Anchor anchor = Anchor.topLeft,
}) {
  final sprite = game.sprite(file);
  return SpriteComponent(
    sprite: sprite,
    position: position,
    size: sprite.srcSize / 5,
    anchor: anchor,
  );
}

/// Tall grass in the bottom corners of the screen.
List<Component> edgeGrass(ScoggerGame game, {int priority = 0}) => [
  for (final (file, edge) in const [
    ('overlay_l.png', Anchor.bottomLeft),
    ('overlay_r.png', Anchor.bottomRight),
  ])
    EdgeGroup(
      edge,
      priority: priority,
      children: [
        grass(
          game,
          file,
          position: Vector2(edge.x * canvasWidth, canvasHeight),
          anchor: edge,
        ),
      ],
    ),
];
