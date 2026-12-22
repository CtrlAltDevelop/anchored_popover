import 'package:material_ui/material_ui.dart';

/// Lets the popover be dragged away, and calls [onSwipe] when it was dragged
/// or flung far enough.
class PopoverSwipeDismiss extends StatefulWidget {
  /// Creates a swipeable wrapper around [child].
  const PopoverSwipeDismiss({
    required this.onSwipe,
    required this.child,
    super.key,
  });

  /// Asks for the popover to close. It may refuse; the drag springs back
  /// either way.
  final VoidCallback onSwipe;

  /// The popover.
  final Widget child;

  @override
  State<PopoverSwipeDismiss> createState() => _PopoverSwipeDismissState();
}

class _PopoverSwipeDismissState extends State<PopoverSwipeDismiss> {
  static const double _distance = 48;
  static const double _velocity = 700;

  Offset _drag = Offset.zero;

  void _end(DragEndDetails details) {
    final bool far =
        _drag.distance > _distance ||
        details.velocity.pixelsPerSecond.distance > _velocity;
    if (far) {
      widget.onSwipe();
    }
    if (mounted) {
      setState(() => _drag = Offset.zero);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      onDismiss: widget.onSwipe,
      child: GestureDetector(
        // The gaps in the content drag too.
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onPanUpdate: (DragUpdateDetails details) =>
            setState(() => _drag += details.delta),
        onPanEnd: _end,
        onPanCancel: () => setState(() => _drag = Offset.zero),
        child: Transform.translate(offset: _drag, child: widget.child),
      ),
    );
  }
}
