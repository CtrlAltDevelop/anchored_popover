# Changelog

## 2.6.0 - 2026-12-30

Twelve new features, all opt-in, eight fixes and a cheaper entrance transition.

### Added

- `placement`, with `PopoverPlacement.above`, `below`, `before` and `after`.
- `PopoverMenu` and `PopoverMenuItem`. Long labels wrap, and a menu taller than
  the screen scrolls.
- `AnchoredPopover.maybeOf` and `AnchoredPopover.hideAll`.
- `anchorBuilder`, which rebuilds the anchor with whether the popover is open.
- `onDismissedBecause` and `PopoverCloseCause`.
- `style`: theme overrides for one popover.
- `useRootOverlay`.
- `longPressDuration`.
- `hoverLongPress`: touch access to hover popovers.
- `openOnContextMenuKey`: shift+F10 and the context-menu key.
- `dismissOnTapInside`.

### Fixed

- Closing from `onShow` no longer leaves an invisible barrier that blocks the screen.
- Swapping in a controller that differs in open state no longer throws during the build.
- An anchor that leaves the screen under `followAnchorEveryFrame` no longer asserts when the exit transition has no duration.
- Closing no longer pulls focus back from where the user has since moved it.
- `pauseAutoDismissOnHover: false` is now honoured by a hover popover that is reopened.
- Escape no longer closes a popover lying under a dialog or a newer page.
- `dismissOnScroll` no longer closes the popover when the keyboard opens or the window resizes.
- The arrow now moves with a popover that `flipHorizontal` mirrored.

### Performance

- The content is painted once during a scale transition instead of on every frame.

## 2.5.1

No change to the package's API or behaviour.

- Search engines: canonical URL, clearer title, description and introduction on the published web page.
- CI: updated the GitHub Actions versions used by the workflows.

## 2.5.0

Ten new options, all off by default, and three fixes.

### Added

- `openAtPointer`: context-menu mode, opening at the pressed point.
- `arrowOnSides`: arrows on the left and right edges of side popovers.
- `group`: opening a popover closes the others in its group.
- `spotlightAnchor` and `spotlightBorderRadius`: a barrier that leaves the anchor uncovered.
- `constrainToAvailableSpace`: maximum size from the space beside the anchor.
- `fallbackPlacements` and `PopoverPlacement`: ordered placements beyond flipping.
- `passThroughTapOutside`: dismiss on an outside tap without absorbing it.
- `canDismiss` and `PopoverDismissReason`: veto outside, escape, back or swipe dismissal.
- `onOpened` and `onClosed`, called after the transitions.
- `swipeToDismiss`.

### Fixed

- The popover now moves out of the way of a keyboard opening under a `Scaffold`.
- `followAnchorEveryFrame` schedules the frame that shows the new position.
- The arrow no longer fades under `PopoverTransitionStyle.none` or `scale`. Under a `transitionBuilder` it now appears once the popover is fully open instead of fading.

### Changed

- Removed the placement cache added in 2.4.0: a lookup cost over ten times the
  arithmetic it saved. The `@visibleForTesting` members `debugCacheHits`,
  `debugCacheMisses`, `debugCacheSize` and `debugResetCache` went with it.
- `onDismiss` is now called just before the exit transition starts, and `onShow`
  just before the entrance starts.

## 2.4.0

Horizontal flipping, built-in transition styles, and a few more ways for a
popover to close and be heard. Backward compatible: every new option has a
default that keeps the old behaviour, apart from `closeNestedWithParent` (below).

### Added

- `flipHorizontal` mirrors a popover placed beside its anchor to the other side
  when it would run off the left or right edge, if that side fits.
  `PopoverLayoutDelegate` takes the same flag. Off by default.
- `transitionStyle` picks a built-in transition: `fadeScale` (the default),
  `fade`, `scale` or `none`. `transitionBuilder` still overrides it.
- `dismissOnFocusLost` closes the popover once focus that was inside it leaves.
- `dismissAnnouncement` is announced to screen readers when the popover closes.
- `closeNestedWithParent` (default true) closes popovers opened from inside a
  popover when it closes, instead of leaving them up for its exit transition.
- `PopoverTrigger.doubleTap` opens the popover on a double tap.
- `PopoverTrigger.focus` opens it when the child takes focus and closes it when focus leaves.

### Changed

- The popover is only relaid out when the anchor, the overlay or the insets it
  keeps clear of have actually changed, not on every scroll or metrics event.
- `PopoverLayoutDelegate` keeps a small shared cache (16 entries, least recently used evicted) of computed constraints and positions, keyed on the anchor rect, popover size, screen size and every placement option, so layouts with identical inputs skip the work.
- Outside-tap dismissal is now covered by tests, including nested popovers and a disabled barrier: an outside tap closes the innermost popover only.

## 2.3.1

- Licensed under BSD-3-Clause. Requires a newer Dart SDK and Flutter; dependencies upgraded. No change to the public API.

## 2.3.0

A popover that can match its anchor's width, and a cheaper per-frame follow.

### Added

- `matchAnchorWidth` gives the popover exactly the anchor's width — a dropdown's
  menu — capped to the room on screen. `PopoverLayoutDelegate` takes the same
  flag. Off by default.

### Changed

- `followAnchorEveryFrame` does less on each frame: it no longer copies the
  list of open popovers, and the scrollables the anchor sits in are gathered
  once when the popover opens rather than walked again on every move.

## 2.2.0

An arrow, a replaceable transition, and a round of fixes to how a popover
behaves when its anchor goes away or moves somewhere unusual.

### Added

- `showArrow` draws an arrow from the surface to the anchor, in the surface's
  colour and border. It sits on whichever edge faces the anchor after any flip,
  is centred on `targetAnchor`, and keeps clear of the corners. There is none
  when the popover sits beside the anchor. Off by default.
- `AnchoredPopoverTheme.arrowSize` sets the arrow's width and height, 14 × 7 by
  default.
- `transitionBuilder` replaces the default fade and scale with a transition of
  your own. It is given the animation, already running through the popover's
  durations and curves.

### Fixed

- A popover no longer stays behind, pinned to the edge of the screen, when its
  anchor is scrolled out of view. It closes once the anchor is entirely outside
  the overlay or any scrollable it sits in; an anchor that is only partly
  visible keeps it open.
- Escape reaches the innermost popover that handles it. A nested popover with
  `dismissOnEscape: false` no longer swallows the key for the popover it was
  opened from.
- `AnchoredPopoverController.isOpen` reads closed once the anchor has been
  removed from the tree, as its documentation always said it would. Listeners
  are not notified: they would run in the middle of the tree being torn down.
  A new anchor given the same controller no longer opens straight away.
- A scaled or rotated anchor — in a `Transform`, or mid-`Hero` flight — is
  placed against its bounds on screen rather than against its unscaled box.
- A popover is kept clear of the software keyboard: `viewInsets.bottom` is added
  to the clamp padding, which the keyboard had been emptying out of
  `MediaQuery.padding`.
- `dismissOnBackButton` is not applied on iOS and macOS. Putting a pop in the
  way of a route also disabled its swipe-back gesture for as long as the
  popover was up. Android and the other platforms are unchanged.

## 2.1.1

- No change to the published code. CI moved to the shared reusable workflow in
  CtrlAltDevelop/ci-workflows: formatting, `analyze --fatal-infos`, the tests,
  the example, a changelog entry per version, and a pana score with no points
  lost — the same gate across every package here.
- Dependency bounds are explicit ranges rather than carets — a floor that
  resolves on the supported SDK, the next major as the ceiling — so a consumer
  already on an older version in the same major is not forced to move.
- The README carries the pub, pub points, CI and licence badges the other
  packages here carry.

## 2.1.0

- The per-frame anchor check that `followAnchorEveryFrame` arms returns straight
  away when no popover is open. The callback it installs is a persistent frame
  callback, which Flutter cannot remove again, so it outlives every popover that
  wanted it; it no longer copies a list on every frame for the rest of the app's
  run to look at nothing.
- `onDismiss` documents that it is not called when the anchor is disposed while
  the popover is up. That was always the behaviour — a disposal is not a
  dismissal, and the callback would fire into a tree already being torn down —
  but the old wording promised it for every close.
- The `material_ui` constraint is `>=1.0.0 <2.0.0` rather than `^1.1.0`. The
  floor is the oldest version the package is tested against, rather than the
  newest one it happened to be written on, so an app held on an early 1.x can
  still take it.

## 2.0.0

Keyboard, pointer and focus support, and a popover that follows its anchor
wherever the anchor goes.

Breaking only in that `PopoverTrigger` gained a value: an exhaustive `switch`
over it in your own code now needs a `hover` case. Nothing that existed behaves
differently, and no other API changed.

### Keyboard and focus

- Escape closes an open popover, focused or not (`dismissOnEscape`). Content
  that wants escape for itself keeps it: while focus is inside the popover the
  key travels the ordinary `Actions` path and only arrives as a `DismissIntent`
  nothing else took. Nested popovers close one at a time, innermost first.
- On Android the system back gesture closes the popover rather than popping the
  route under it (`dismissOnBackButton`), and stops intercepting the moment the
  popover starts closing.
- `autofocus` moves focus into the popover, and `restoreFocus` puts it back on
  the anchor when the popover closes.

### Pointer

- `PopoverTrigger.hover`, for a popover that behaves like a rich tooltip: it
  opens once the pointer has rested on the anchor, stays up while the pointer is
  on the popover itself, and adds no gesture recogniser to the anchor.
  `hoverEnterDuration` and `hoverExitDuration` tune the delays, on the widget or
  on `AnchoredPopoverTheme`.
- The auto-dismiss timer stops while the pointer is over the popover, and
  restarts when it leaves (`pauseAutoDismissOnHover`).
- A long press plays the platform's long-press feedback (`enableFeedback`).

### Following the anchor

- Every scrollable the anchor sits inside now moves the popover, not just the
  innermost one, and a window resize or the software keyboard opening
  re-anchors it too.
- `followAnchorEveryFrame` follows an anchor that moves for no reason anything
  notifies about — one being animated, or dragged in a `ReorderableListView`.
  It schedules no frames of its own and relayouts only when the anchor has
  actually moved.

### Everything else

- The scrim is now a `ModalBarrier`, so it carries the platform's localised
  dismiss action; `barrierSemanticLabel` overrides the label.
- `AnchoredPopoverTheme` has `==` and `hashCode`, so registering an equal theme
  no longer counts as a change.
- Changing `dismissOnEscape`, `autoDismiss`, `showDuration`, `trigger` or
  `followAnchorEveryFrame` while a popover is open now takes effect on that
  popover, rather than on the next one to open.
- The Flutter constraint is relaxed to `>=3.44.0`, verified against that
  version, and CI builds against both it and the latest stable.
- Every line of `lib/` is covered by tests, and CI fails if that stops being
  true. The long-press haptic is asserted at the platform channel, since no
  test can feel one.
- Verified by hand on an Android emulator (back gesture, long press, safe
  area) and in a desktop browser (hover).
- Golden tests for the surface, the scrim, flipping and the entrance
  transition. They are skipped by an ordinary `flutter test`, because rendering
  differs between Flutter versions and platforms; run them with
  `flutter test --run-skipped --tags golden`.

## 1.0.0

Initial stable release.

- `AnchoredPopover`, which opens a popover positioned against its child rather
  than against the screen, on a long press, a tap, a secondary tap, or nothing
  at all.
- `AnchoredPopoverController` and a `GlobalKey`-reachable `AnchoredPopoverState`
  for opening and closing a popover from elsewhere.
- Placement that flips to the anchor's other side when the preferred one does
  not fit and clamps into the safe area, through the public
  `PopoverLayoutDelegate`.
- Anchor following inside a scrollable, or dismissal on scroll.
- Auto-dismiss, outside-tap dismissal, and an optional scrim.
- `AnchoredPopoverTheme`, a `ThemeExtension` carrying app-wide look and timing,
  and the `PopoverSurface` it styles.
