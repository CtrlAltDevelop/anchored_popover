/// The built-in entrance and exit transition of a popover.
///
/// Ignored when [AnchoredPopover.transitionBuilder] is set.
enum PopoverTransitionStyle {
  /// Fades in while growing out of the follower anchor. The default.
  fadeScale,

  /// Fades in at full size.
  fade,

  /// Grows out of the follower anchor without fading.
  scale,

  /// Appears and disappears at once, with no transition widgets at all.
  none,
}
