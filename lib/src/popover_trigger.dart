/// The gesture on an [AnchoredPopover]'s child that opens its popover.
///
/// A popover only ever adds the one recogniser it needs, so gestures the child
/// already handles keep working: a row that is an `InkWell` with an `onTap`
/// stays tappable under [PopoverTrigger.longPress].
enum PopoverTrigger {
  /// A long press. What a row in a list usually wants.
  longPress,

  /// A single tap.
  tap,

  /// A double tap.
  doubleTap,

  /// A secondary tap — a right click, or a two-finger trackpad tap.
  secondaryTap,

  /// The pointer resting on the child, for a popover that behaves like a rich
  /// tooltip.
  ///
  /// Adds no gesture recogniser, so the child stays exactly as tappable as it
  /// was and a touch user — who never hovers — is unaffected. The popover stays
  /// up while the pointer is on it, so it can hold something to click.
  hover,

  /// The child taking keyboard focus; the popover closes when it loses it.
  ///
  /// Wraps the child in a [Focus] that does not take focus itself, so the child
  /// needs a focusable widget inside it. Moving focus into the popover also
  /// closes it, so leave [AnchoredPopover.autofocus] off.
  focus,

  /// Nothing. The popover opens only through its
  /// [AnchoredPopoverController].
  manual,
}
