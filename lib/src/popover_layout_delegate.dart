import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'popover_placement.dart';

/// Places a popover against [anchorRect], then keeps it on screen.
///
/// Used with a [CustomSingleChildLayout] whose own box covers the [Overlay], so
/// "on screen" means inside that box, deflated by [screenPadding].
///
/// The popover is placed by putting its [followerAnchor] point on the
/// [targetAnchor] point of [anchorRect], plus [offset]. Corrections then
/// apply, in order:
///
/// 1. If it would spill past the top or bottom edge and [flip] is set, the whole
///    placement is mirrored to the anchor's other side — but only if that side
///    actually fits, so a popover never flips into a worse position.
/// 2. Likewise left and right, when [flipHorizontal] is set.
/// 3. Whatever remains is clamped into the padded bounds.
///
/// A popover larger than the space available is pinned to the top-left of the
/// padded bounds rather than being pushed off the other edge.
class PopoverLayoutDelegate extends SingleChildLayoutDelegate {
  /// Creates a delegate that places a popover against [anchorRect].
  const PopoverLayoutDelegate({
    required this.anchorRect,
    required this.targetAnchor,
    required this.followerAnchor,
    required this.offset,
    required this.screenPadding,
    this.flip = true,
    this.flipHorizontal = false,
    this.matchAnchorWidth = false,
    this.constrainToAvailableSpace = false,
    this.fallbackPlacements = const <PopoverPlacement>[],
  });

  /// The anchor's bounds, in the coordinate space of the layout's own box.
  ///
  /// Measured during the build phase, because it has to be: a render object may
  /// not read another's size or transform from inside [performLayout], so a
  /// delegate cannot resolve the anchor live however convenient that would be.
  /// Keeping a popover on a moving anchor is therefore a matter of rebuilding
  /// it whenever the anchor moves, which is what [AnchoredPopover] does.
  final Rect anchorRect;

  /// The point of [anchorRect] the popover is placed against.
  final Alignment targetAnchor;

  /// The point of the popover put onto the [targetAnchor] point.
  final Alignment followerAnchor;

  /// Shifted by this much after the anchors line up.
  final Offset offset;

  /// How close to the edge of the layout's box the popover may sit.
  final EdgeInsets screenPadding;

  /// Whether to mirror the placement to the anchor's other side when the
  /// preferred side does not fit vertically.
  final bool flip;

  /// Whether to mirror the placement to the anchor's other side when the
  /// preferred side does not fit horizontally — a popover placed beside the
  /// anchor, against the screen's left or right edge.
  ///
  /// Like [flip], it only mirrors when the other side actually fits.
  final bool flipHorizontal;

  /// Whether the popover is given exactly the anchor's width — a dropdown's
  /// menu — instead of whatever width its content asks for.
  ///
  /// Capped to the room the padded bounds leave, so it never overflows.
  final bool matchAnchorWidth;

  /// Whether the popover is capped to the room beside the anchor, rather than
  /// only to the screen: the room above or below it for a popover placed there,
  /// left or right for one beside it.
  ///
  /// With [flip] (or [flipHorizontal]) the larger of the two sides counts.
  /// Computed from the preferred placement, not from [fallbackPlacements].
  final bool constrainToAvailableSpace;

  /// Placements tried in order when neither the preferred one nor its flip
  /// fits. The first that fits wins; if none does, the preferred one is
  /// clamped into bounds as usual.
  final List<PopoverPlacement> fallbackPlacements;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      _computeConstraints(constraints);

  @override
  Offset getPositionForChild(Size size, Size childSize) =>
      _computePosition(size, childSize);

  BoxConstraints _computeConstraints(BoxConstraints constraints) {
    final BoxConstraints loose = BoxConstraints.loose(
      constraints.biggest,
    ).deflate(screenPadding);
    final BoxConstraints room = constrainToAvailableSpace
        ? _besideAnchor(constraints.biggest, loose)
        : loose;
    if (!matchAnchorWidth) {
      return room;
    }
    final double width = math.min(anchorRect.width, loose.maxWidth);
    return room.tighten(width: width);
  }

  BoxConstraints _besideAnchor(Size size, BoxConstraints loose) {
    final Offset point =
        anchorRect.topLeft + targetAnchor.alongSize(anchorRect.size);
    final Offset mirrored =
        anchorRect.topLeft +
        Alignment(-targetAnchor.x, -targetAnchor.y).alongSize(anchorRect.size);
    double width = loose.maxWidth;
    double height = loose.maxHeight;
    if (followerAnchor.y != targetAnchor.y) {
      final bool below = followerAnchor.y < targetAnchor.y;
      final double belowRoom =
          size.height -
          screenPadding.bottom -
          (below ? point.dy + offset.dy : mirrored.dy - offset.dy);
      final double aboveRoom =
          (below ? mirrored.dy - offset.dy : point.dy + offset.dy) -
          screenPadding.top;
      final double preferred = below ? belowRoom : aboveRoom;
      final double room = flip ? math.max(belowRoom, aboveRoom) : preferred;
      height = clampDouble(room, 0, height);
    } else if (followerAnchor.x != targetAnchor.x) {
      final bool after = followerAnchor.x < targetAnchor.x;
      final double rightRoom =
          size.width -
          screenPadding.right -
          (after ? point.dx + offset.dx : mirrored.dx - offset.dx);
      final double leftRoom =
          (after ? mirrored.dx - offset.dx : point.dx + offset.dx) -
          screenPadding.left;
      final double preferred = after ? rightRoom : leftRoom;
      final double room = flipHorizontal
          ? math.max(rightRoom, leftRoom)
          : preferred;
      width = clampDouble(room, 0, width);
    }
    return BoxConstraints(maxWidth: width, maxHeight: height);
  }

  Offset _computePosition(Size size, Size childSize) {
    final Rect anchorRect = this.anchorRect;
    final double minX = screenPadding.left;
    final double minY = screenPadding.top;
    final double maxX = math.max(
      minX,
      size.width - screenPadding.right - childSize.width,
    );
    final double maxY = math.max(
      minY,
      size.height - screenPadding.bottom - childSize.height,
    );

    Offset place(Alignment target, Alignment follower, Offset delta) {
      final Offset point =
          anchorRect.topLeft + target.alongSize(anchorRect.size);
      return point - follower.alongSize(childSize) + delta;
    }

    Offset position = place(targetAnchor, followerAnchor, offset);

    if (flip && (position.dy < minY || position.dy > maxY)) {
      final Offset mirrored = place(
        Alignment(targetAnchor.x, -targetAnchor.y),
        Alignment(followerAnchor.x, -followerAnchor.y),
        Offset(offset.dx, -offset.dy),
      );
      if (mirrored.dy >= minY && mirrored.dy <= maxY) {
        position = mirrored;
      }
    }

    if (flipHorizontal && (position.dx < minX || position.dx > maxX)) {
      final Offset mirrored = place(
        Alignment(-targetAnchor.x, targetAnchor.y),
        Alignment(-followerAnchor.x, followerAnchor.y),
        Offset(-offset.dx, offset.dy),
      );
      if (mirrored.dx >= minX && mirrored.dx <= maxX) {
        position = Offset(mirrored.dx, position.dy);
      }
    }

    bool fits(Offset p) =>
        p.dx >= minX && p.dx <= maxX && p.dy >= minY && p.dy <= maxY;

    if (!fits(position)) {
      for (final PopoverPlacement fallback in fallbackPlacements) {
        final Offset candidate = place(
          fallback.targetAnchor.resolve(TextDirection.ltr),
          fallback.followerAnchor.resolve(TextDirection.ltr),
          fallback.offset,
        );
        if (fits(candidate)) {
          return candidate;
        }
      }
    }

    return Offset(
      clampDouble(position.dx, minX, maxX),
      clampDouble(position.dy, minY, maxY),
    );
  }

  @override
  bool shouldRelayout(covariant PopoverLayoutDelegate oldDelegate) =>
      anchorRect != oldDelegate.anchorRect ||
      targetAnchor != oldDelegate.targetAnchor ||
      followerAnchor != oldDelegate.followerAnchor ||
      offset != oldDelegate.offset ||
      screenPadding != oldDelegate.screenPadding ||
      flip != oldDelegate.flip ||
      flipHorizontal != oldDelegate.flipHorizontal ||
      matchAnchorWidth != oldDelegate.matchAnchorWidth ||
      constrainToAvailableSpace != oldDelegate.constrainToAvailableSpace ||
      !listEquals(fallbackPlacements, oldDelegate.fallbackPlacements);
}
