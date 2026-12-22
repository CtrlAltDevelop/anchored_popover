/// What asked a popover to close, as told to [AnchoredPopover.canDismiss].
///
/// @docImport 'anchored_popover.dart';
library;

/// A way the user can close a popover, and so one it can refuse.
enum PopoverDismissReason {
  /// A tap outside the popover, or the scrim's screen reader dismiss action.
  tapOutside,

  /// The escape key, or a [DismissIntent] nothing inside the popover took.
  escape,

  /// The system back button or gesture.
  back,

  /// A swipe on the popover, under [AnchoredPopover.swipeToDismiss].
  swipe,
}
