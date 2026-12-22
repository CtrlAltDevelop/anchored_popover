import 'package:material_ui/material_ui.dart';

/// One way of placing a popover against its anchor.
///
/// Used as a fallback, tried when the preferred placement does not fit; see
/// `PopoverLayoutDelegate.fallbackPlacements`.
@immutable
class PopoverPlacement {
  /// Puts [followerAnchor] of the popover on [targetAnchor] of the anchor,
  /// shifted by [offset].
  const PopoverPlacement({
    required this.targetAnchor,
    required this.followerAnchor,
    this.offset = Offset.zero,
  });

  /// The point of the anchor the popover is placed against.
  final AlignmentGeometry targetAnchor;

  /// The point of the popover put onto the [targetAnchor] point.
  final AlignmentGeometry followerAnchor;

  /// Shifted by this much after the anchors line up. Not mirrored in RTL.
  final Offset offset;

  /// This placement with its alignments resolved for [direction].
  PopoverPlacement resolve(TextDirection direction) => PopoverPlacement(
    targetAnchor: targetAnchor.resolve(direction),
    followerAnchor: followerAnchor.resolve(direction),
    offset: offset,
  );

  @override
  bool operator ==(Object other) =>
      other is PopoverPlacement &&
      other.targetAnchor == targetAnchor &&
      other.followerAnchor == followerAnchor &&
      other.offset == offset;

  @override
  int get hashCode => Object.hash(targetAnchor, followerAnchor, offset);
}
