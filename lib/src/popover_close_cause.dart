/// Why a popover closed, as told to [AnchoredPopover.onDismissedBecause].
///
/// Later releases may add causes, so give a `switch` over them a default.
///
/// @docImport 'anchored_popover.dart';
library;

/// What closed a popover.
enum PopoverCloseCause {
  /// Code: the controller, the builder's `dismiss` callback or
  /// [AnchoredPopover.hideAll].
  code,

  /// The auto-dismiss timer ran out.
  timeout,

  /// A tap outside the popover, or the scrim's screen reader dismiss action.
  tapOutside,

  /// A tap on the content, under [AnchoredPopover.dismissOnTapInside].
  tapInside,

  /// The escape key, or a dismiss intent nothing inside the popover took.
  escape,

  /// The system back button or gesture.
  back,

  /// A swipe on the popover.
  swipe,

  /// Scrolling, under [AnchoredPopover.dismissOnScroll].
  scroll,

  /// The anchor left the screen, or the scrollable it is in.
  anchorHidden,

  /// Focus left the popover, under [AnchoredPopover.dismissOnFocusLost].
  focusLost,

  /// The pointer left a hover popover.
  hoverExit,

  /// The anchor's own trigger: a second tap, or the child losing focus.
  trigger,

  /// Another popover of the same [AnchoredPopover.group] opened.
  groupOpened,

  /// The popover this one was opened from closed.
  parentClosed,
}
