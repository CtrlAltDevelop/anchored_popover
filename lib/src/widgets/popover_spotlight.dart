import 'package:material_ui/material_ui.dart';

/// Clips its child to everything but [hole], so a barrier leaves it uncovered
/// and lets pointers through to it.
class PopoverSpotlightClipper extends CustomClipper<Path> {
  /// Creates a clipper that cuts [hole], rounded by [borderRadius].
  const PopoverSpotlightClipper({
    required this.hole,
    required this.borderRadius,
  });

  /// The part left uncovered, in the child's coordinates.
  final Rect hole;

  /// Corner radii of [hole].
  final BorderRadius borderRadius;

  @override
  Path getClip(Size size) => Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addRRect(borderRadius.toRRect(hole));

  @override
  bool shouldReclip(PopoverSpotlightClipper oldClipper) =>
      hole != oldClipper.hole || borderRadius != oldClipper.borderRadius;
}
