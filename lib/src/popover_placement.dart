import 'package:material_ui/material_ui.dart';

/// One way of placing a popover against its anchor.
///
/// Passed to `AnchoredPopover.placement`, or listed in
/// `AnchoredPopover.fallbackPlacements` to be tried when the preferred
/// placement does not fit.
///
/// The named constructors cover the four sides:
///
/// ```dart
/// AnchoredPopover(
///   placement: PopoverPlacement.below(align: -1),
///   popoverBuilder: (context, dismiss) => const Text('Menu'),
///   child: const Icon(Icons.more_horiz),
/// );
/// ```
@immutable
class PopoverPlacement {
  /// Puts [followerAnchor] of the popover on [targetAnchor] of the anchor,
  /// shifted by [offset].
  const PopoverPlacement({
    required this.targetAnchor,
    required this.followerAnchor,
    this.offset = Offset.zero,
  }) : _mirrorsOffset = false;

  /// Above the anchor, [gap] away from it. [align] runs from -1, the start
  /// edges in line, through 0, centred, to 1, the end edges.
  PopoverPlacement.above({double gap = 8, double align = 0})
    : targetAnchor = AlignmentDirectional(align, -1),
      followerAnchor = AlignmentDirectional(align, 1),
      offset = Offset(0, -gap),
      _mirrorsOffset = false;

  /// Below the anchor, [gap] away from it. [align] as for
  /// [PopoverPlacement.above].
  PopoverPlacement.below({double gap = 8, double align = 0})
    : targetAnchor = AlignmentDirectional(align, 1),
      followerAnchor = AlignmentDirectional(align, -1),
      offset = Offset(0, gap),
      _mirrorsOffset = false;

  /// Beside the anchor on its start side (left, or right in a right-to-left
  /// layout), [gap] away from it. [align] runs from -1, the top edges in line,
  /// to 1, the bottom edges.
  PopoverPlacement.before({double gap = 8, double align = 0})
    : targetAnchor = AlignmentDirectional(-1, align),
      followerAnchor = AlignmentDirectional(1, align),
      offset = Offset(-gap, 0),
      _mirrorsOffset = true;

  /// Beside the anchor on its end side, [gap] away from it. [align] as for
  /// [PopoverPlacement.before].
  PopoverPlacement.after({double gap = 8, double align = 0})
    : targetAnchor = AlignmentDirectional(1, align),
      followerAnchor = AlignmentDirectional(-1, align),
      offset = Offset(gap, 0),
      _mirrorsOffset = true;

  /// The point of the anchor the popover is placed against.
  final AlignmentGeometry targetAnchor;

  /// The point of the popover put onto the [targetAnchor] point.
  final AlignmentGeometry followerAnchor;

  /// Shifted by this much after the anchors line up. Not mirrored in RTL,
  /// except by [resolve] for [PopoverPlacement.before] and
  /// [PopoverPlacement.after], whose gap follows the side they are on.
  final Offset offset;

  final bool _mirrorsOffset;

  /// This placement with its alignments resolved for [direction].
  PopoverPlacement resolve(TextDirection direction) => PopoverPlacement(
    targetAnchor: targetAnchor.resolve(direction),
    followerAnchor: followerAnchor.resolve(direction),
    offset: _mirrorsOffset && direction == TextDirection.rtl
        ? Offset(-offset.dx, offset.dy)
        : offset,
  );

  @override
  bool operator ==(Object other) =>
      other is PopoverPlacement &&
      other.targetAnchor == targetAnchor &&
      other.followerAnchor == followerAnchor &&
      other.offset == offset &&
      other._mirrorsOffset == _mirrorsOffset;

  @override
  int get hashCode =>
      Object.hash(targetAnchor, followerAnchor, offset, _mirrorsOffset);
}
