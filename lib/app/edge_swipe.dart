import 'package:flutter/widgets.dart';

/// Calls [onBack] when the player swipes inwards from the left edge of the
/// screen. Taps still reach [child].
class EdgeSwipe extends StatefulWidget {
  const EdgeSwipe({required this.onBack, required this.child, super.key});

  final VoidCallback onBack;
  final Widget child;

  @override
  State<EdgeSwipe> createState() => _EdgeSwipeState();
}

class _EdgeSwipeState extends State<EdgeSwipe> {
  static const _edgeWidth = 28.0;
  static const _minDistance = 60.0;
  static const _minVelocity = 300.0;

  double _distance = 0;

  void _onEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity < 0) return; // The player changed their mind.
    if (_distance > _minDistance || velocity > _minVelocity) widget.onBack();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      widget.child,
      Positioned(
        left: 0,
        top: 0,
        bottom: 0,
        width: MediaQuery.viewPaddingOf(context).left + _edgeWidth,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragStart: (_) => _distance = 0,
          onHorizontalDragUpdate: (d) => _distance += d.delta.dx,
          onHorizontalDragEnd: _onEnd,
        ),
      ),
    ],
  );
}
