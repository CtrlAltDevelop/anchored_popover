import 'dart:collection';
import 'dart:math' as math;
import 'dart:ui' show clampDouble;

import 'package:material_ui/material_ui.dart';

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

  /// Most entries the shared layout cache keeps.
  static const int _cacheCapacity = 16;

  // Delegates are rebuilt with every build of the popover, so the cache lives
  // here, keyed on every input the answer depends on. Insertion order is the
  // recency order: a hit re-inserts its key, and the first key is evicted.
  static final LinkedHashMap<Object, Object> _cache =
      LinkedHashMap<Object, Object>();
  static int _hits = 0;
  static int _misses = 0;

  /// Lookups the layout cache has answered since the last reset.
  @visibleForTesting
  static int get debugCacheHits => _hits;

  /// Lookups that had to be computed since the last reset.
  @visibleForTesting
  static int get debugCacheMisses => _misses;

  /// Entries currently cached.
  @visibleForTesting
  static int get debugCacheSize => _cache.length;

  /// Empties the layout cache and zeroes its counters.
  @visibleForTesting
  static void debugResetCache() {
    _cache.clear();
    _hits = 0;
    _misses = 0;
  }

  T _cached<T extends Object>(Object key, T Function() compute) {
    final Object? found = _cache.remove(key);
    if (found != null) {
      _hits++;
      _cache[key] = found;
      return found as T;
    }
    _misses++;
    final T value = compute();
    _cache[key] = value;
    if (_cache.length > _cacheCapacity) {
      _cache.remove(_cache.keys.first);
    }
    return value;
  }

  /// Every field the placement depends on, so equal keys mean equal answers.
  Object get _options => (
    anchorRect,
    targetAnchor,
    followerAnchor,
    offset,
    screenPadding,
    flip,
    flipHorizontal,
    matchAnchorWidth,
  );

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      _cached<BoxConstraints>(('constraints', _options, constraints), () {
        return _computeConstraints(constraints);
      });

  @override
  Offset getPositionForChild(Size size, Size childSize) =>
      _cached<Offset>(('position', _options, size, childSize), () {
        return _computePosition(size, childSize);
      });

  BoxConstraints _computeConstraints(BoxConstraints constraints) {
    final BoxConstraints loose = BoxConstraints.loose(
      constraints.biggest,
    ).deflate(screenPadding);
    if (!matchAnchorWidth) {
      return loose;
    }
    final double width = math.min(anchorRect.width, loose.maxWidth);
    return loose.tighten(width: width);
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
      matchAnchorWidth != oldDelegate.matchAnchorWidth;
}
