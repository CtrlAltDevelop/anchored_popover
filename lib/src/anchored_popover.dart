import 'dart:async';
import 'dart:ui' show FlutterView, ImageFilter;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'anchored_popover_controller.dart';
import 'anchored_popover_theme.dart';
import 'popover_close_cause.dart';
import 'popover_dismiss_reason.dart';
import 'popover_layout_delegate.dart';
import 'popover_placement.dart';
import 'popover_transition_style.dart';
import 'popover_trigger.dart';
import 'widgets/popover_arrow.dart';
import 'widgets/popover_spotlight.dart';
import 'widgets/popover_surface.dart';
import 'widgets/popover_swipe_dismiss.dart';

/// Builds the content of a popover.
///
/// [dismiss] closes the popover that is being built, which is what an action
/// inside it usually wants to do once it has run.
typedef PopoverBuilder =
    Widget Function(BuildContext context, VoidCallback dismiss);

/// Wraps the popover's content in its own entrance and exit transition.
///
/// [animation] runs from 0 to 1 as the popover opens and back to 0 as it
/// closes, through the popover's curves; [child] is the content, on its surface.
/// The popover is removed once [animation] has reached 0 again.
typedef PopoverTransitionBuilder =
    Widget Function(
      BuildContext context,
      Animation<double> animation,
      Widget child,
    );

/// Shows a popover anchored to [child] rather than to the screen.
///
/// Wrap the widget the popover belongs to. On the [trigger] gesture the popover
/// is rendered into the ambient [Overlay] — above dialogs, sheets and anything
/// that clips — but positioned against [child], and it keeps following [child]
/// while the list it is in scrolls.
///
/// ```dart
/// AnchoredPopover(
///   popoverBuilder: (context, dismiss) => GestureDetector(
///     onTap: () {
///       toggleFavorite();
///       dismiss();
///     },
///     child: const Text('Favourite'),
///   ),
///   child: MarketRow(symbol: 'BTC'),
/// );
/// ```
///
/// That is the whole of the common case: long-press the row, a small card opens
/// just above it, and three seconds later it fades away.
///
/// The popover stays inside the [Overlay]: if there is no room on the preferred
/// side it flips to the other one, and whatever still overflows is clamped
/// inside the safe area plus [screenPadding]. See [PopoverLayoutDelegate].
///
/// Because it renders through an [OverlayPortal], the content is built in this
/// widget's own place in the tree — so [Theme], [Directionality],
/// [MediaQuery] and your localisations resolve exactly as they do for [child],
/// and there is no [OverlayEntry] left to leak if the anchor is disposed while
/// the popover is up.
class AnchoredPopover extends StatefulWidget {
  /// Creates a popover anchored to [child].
  const AnchoredPopover({
    required this.child,
    required this.popoverBuilder,
    this.trigger = PopoverTrigger.longPress,
    this.controller,
    this.targetAnchor = Alignment.topCenter,
    this.followerAnchor = Alignment.bottomCenter,
    this.offset = const Offset(0, -8),
    this.autoDismiss = true,
    this.showDuration,
    this.dismissOnTapOutside = true,
    this.dismissOnScroll = false,
    this.followAnchorOnScroll = true,
    this.followAnchorEveryFrame = false,
    this.flip = true,
    this.flipHorizontal = false,
    this.matchAnchorWidth = false,
    this.maxWidth,
    this.maxHeight,
    this.barrierColor,
    this.barrierBlur,
    this.barrierSemanticLabel,
    this.decorate = true,
    this.showArrow = false,
    this.screenPadding,
    this.transitionDuration,
    this.reverseTransitionDuration,
    this.curve,
    this.reverseCurve,
    this.transitionBuilder,
    this.transitionStyle = PopoverTransitionStyle.fadeScale,
    this.dismissOnEscape = true,
    this.dismissOnBackButton = true,
    this.autofocus = false,
    this.restoreFocus = true,
    this.dismissOnFocusLost = false,
    this.arrowKeyNavigation = false,
    this.closeNestedWithParent = true,
    this.enableFeedback = true,
    this.pauseAutoDismissOnHover = true,
    this.hoverEnterDuration,
    this.hoverExitDuration,
    this.semanticLabel,
    this.dismissAnnouncement,
    this.onShow,
    this.onDismiss,
    this.openAtPointer = false,
    this.arrowOnSides = false,
    this.group,
    this.spotlightAnchor = false,
    this.spotlightBorderRadius = BorderRadius.zero,
    this.constrainToAvailableSpace = false,
    this.fallbackPlacements = const <PopoverPlacement>[],
    this.passThroughTapOutside = false,
    this.canDismiss,
    this.onOpened,
    this.onClosed,
    this.swipeToDismiss = false,
    this.placement,
    this.style,
    this.anchorBuilder,
    this.onDismissedBecause,
    this.useRootOverlay = false,
    this.longPressDuration,
    this.hoverLongPress = false,
    this.openOnContextMenuKey = false,
    this.dismissOnTapInside = false,
    super.key,
  });

  /// The state of the nearest [AnchoredPopover] above [context], or null.
  ///
  /// Works from the popover's content as well as from the anchor, so a widget
  /// deep inside either can [AnchoredPopoverState.hide] it without being handed
  /// a callback.
  static AnchoredPopoverState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<AnchoredPopoverState>();

  /// Closes every open popover, or only those in [group] when one is given.
  ///
  /// [canDismiss] is not asked: this is code closing them.
  static void hideAll({Object? group}) => AnchoredPopoverState._hideAll(group);

  /// The anchor. Laid out and hit-tested exactly as if this widget were not
  /// here, apart from the one recogniser [trigger] adds.
  final Widget child;

  /// Builds the popover's content, without the surface around it.
  final PopoverBuilder popoverBuilder;

  /// The gesture on [child] that opens the popover.
  final PopoverTrigger trigger;

  /// Opens and closes the popover from elsewhere.
  ///
  /// When null, one is created and disposed internally.
  final AnchoredPopoverController? controller;

  /// The point of [child] the popover is placed against.
  ///
  /// Pass an [AlignmentDirectional] for a side that should mirror in RTL.
  final AlignmentGeometry targetAnchor;

  /// The point of the popover put onto the [targetAnchor] point.
  ///
  /// Also the origin the entrance transition scales out of, so the popover
  /// appears to grow from the anchor.
  final AlignmentGeometry followerAnchor;

  /// Shifted by this much once the anchors line up. Not mirrored in RTL.
  final Offset offset;

  /// Whether the popover closes itself after [showDuration].
  ///
  /// Set false for a popover the user has to dismiss — one holding something
  /// they need time to read or copy.
  final bool autoDismiss;

  /// How long the popover stays up when [autoDismiss] is set.
  ///
  /// Defaults to [AnchoredPopoverTheme.showDuration], then to 3 seconds.
  final Duration? showDuration;

  /// Whether a tap anywhere outside the popover closes it.
  ///
  /// The tap is absorbed rather than passed through, so the widget under it does
  /// not also fire. Ignored under [PopoverTrigger.hover], where a full-screen
  /// barrier would swallow the pointer the popover is following.
  final bool dismissOnTapOutside;

  /// Whether scrolling the enclosing scrollable closes the popover, instead of
  /// the popover following it.
  final bool dismissOnScroll;

  /// Whether the popover re-anchors itself as the anchor moves.
  ///
  /// Covers every scrollable the anchor sits inside — not just the innermost
  /// one — along with window resizes and the software keyboard opening under
  /// it. Ignored when [dismissOnScroll] is set. Only the popover's position is
  /// recomputed, not its content.
  ///
  /// What it does not cover is an anchor that moves without any of those
  /// happening: one being animated, or a row being dragged in a
  /// [ReorderableListView]. See [followAnchorEveryFrame].
  final bool followAnchorOnScroll;

  /// Whether the popover checks its anchor every frame rather than only when
  /// something known to move it happens.
  ///
  /// Set it for an anchor that animates, or one the user can drag. It schedules
  /// no frames of its own — it looks at the anchor on frames that were going to
  /// happen anyway, which is all an animation or a drag needs — and relayout
  /// happens only when the anchor has actually moved. It is off by default
  /// because most anchors only ever move for a reason
  /// [followAnchorOnScroll] already covers.
  ///
  /// Ignored when [followAnchorOnScroll] is not set, or when [dismissOnScroll]
  /// is.
  final bool followAnchorEveryFrame;

  /// Whether the popover may flip to the anchor's other side when the preferred
  /// side does not fit.
  final bool flip;

  /// Whether the popover may also flip to the anchor's other side horizontally
  /// when the preferred side does not fit — for a popover placed beside the
  /// anchor, against the left or right edge of the screen.
  ///
  /// Like [flip], it only mirrors when the other side actually fits. Off by
  /// default.
  final bool flipHorizontal;

  /// Whether the popover is as wide as the anchor — for a dropdown's menu.
  ///
  /// Off by default, so the popover is as wide as its content. Capped to the
  /// room on screen, and the content is laid out with that width as a tight
  /// constraint.
  final bool matchAnchorWidth;

  /// Largest width the content may take, before the surface's padding.
  ///
  /// Null leaves the width to the content.
  final double? maxWidth;

  /// Largest height the content may take.
  ///
  /// Content taller than this scrolls inside the popover instead of growing it.
  /// Null leaves the height to the content, with no scroll view.
  final double? maxHeight;

  /// Colour of the full-screen scrim behind the popover.
  ///
  /// Null draws no scrim. A scrim fades with the popover, and — like
  /// [dismissOnTapOutside] — absorbs taps.
  final Color? barrierColor;

  /// Gaussian blur sigma applied to everything behind the popover.
  ///
  /// Null or zero draws no blur. Like [barrierColor] it fades in with the
  /// popover and absorbs taps, and it may be combined with a colour.
  final double? barrierBlur;

  /// Read out for the scrim, and the label of the dismiss action a screen
  /// reader offers on it.
  ///
  /// Only used when the scrim is there to be dismissed — that is, when
  /// [dismissOnTapOutside] is set. Defaults to
  /// [MaterialLocalizations.modalBarrierDismissLabel].
  final String? barrierSemanticLabel;

  /// Whether to wrap the content in a [PopoverSurface].
  ///
  /// Set false to paint everything yourself; the content is still put in a
  /// transparent [Material] so text styles and ink respond normally.
  final bool decorate;

  /// Whether the surface grows an arrow pointing at the anchor.
  ///
  /// Drawn on the edge of the popover that faces the anchor, at the point of
  /// [targetAnchor] and kept clear of the corners. It is the surface's colour
  /// and border, sized by [AnchoredPopoverTheme.arrowSize], and there is none
  /// when the popover sits beside the anchor rather than above or below it.
  ///
  /// Needs [decorate], and room: the arrow lies in the gap [offset] leaves
  /// between the two, so [offset] should be at least the arrow's height — the
  /// default is.
  final bool showArrow;

  /// How close to the edge of the [Overlay] the popover may be placed, on top of
  /// the safe-area insets and the software keyboard.
  ///
  /// Defaults to [AnchoredPopoverTheme.screenPadding], then to 8 on all sides.
  final EdgeInsetsGeometry? screenPadding;

  /// How long the popover takes to fade and scale in.
  final Duration? transitionDuration;

  /// How long the popover takes to fade and scale back out.
  final Duration? reverseTransitionDuration;

  /// Curve of the entrance transition.
  final Curve? curve;

  /// Curve of the exit transition.
  final Curve? reverseCurve;

  /// Replaces the default fade and scale with a transition of your own.
  ///
  /// The default grows the popover out of [followerAnchor] while it fades in.
  /// Durations and curves still apply, through the animation the builder is
  /// given.
  final PopoverTransitionBuilder? transitionBuilder;

  /// Which built-in transition the popover enters and leaves with.
  ///
  /// Durations and curves apply to every style but [PopoverTransitionStyle.none].
  /// Ignored when [transitionBuilder] is set.
  final PopoverTransitionStyle transitionStyle;

  /// Whether pressing escape closes the popover.
  ///
  /// Works whether or not anything inside the popover has focus, so a popover
  /// opened by a pointer is still dismissible from the keyboard.
  ///
  /// Content that wants escape for itself keeps it: while focus is inside the
  /// popover the key travels the ordinary [Actions] path, and only reaches the
  /// popover as a [DismissIntent] nothing else took. Nested popovers close one
  /// at a time, innermost first.
  final bool dismissOnEscape;

  /// Whether the system back gesture or button closes the popover instead of
  /// popping the route under it.
  ///
  /// Only intercepts while the popover is open. Not applied on iOS and macOS:
  /// there is no back button to intercept, and a route with a pop in the way
  /// loses its swipe-back gesture while the popover is up.
  final bool dismissOnBackButton;

  /// Whether opening the popover moves focus into it.
  ///
  /// Off by default, because a popover that opens beside a text field should
  /// not take the caret out of it. Set it for a popover holding the controls
  /// the user is meant to move to next — a menu, a confirmation.
  final bool autofocus;

  /// Whether closing the popover puts focus back where it was.
  ///
  /// Only applies to a popover that took focus in the first place; see
  /// [autofocus].
  final bool restoreFocus;

  /// Whether the popover closes when focus leaves it.
  ///
  /// Only once focus has been inside it, so pair it with [autofocus] — or with
  /// content that takes focus — for a menu that closes when the user tabs or
  /// clicks away. Off by default.
  final bool dismissOnFocusLost;

  /// Whether the up and down arrow keys step through the popover's focusable
  /// items in order, wrapping at the ends, and home and end jump to the first
  /// and last — for a menu.
  ///
  /// Off by default, so content that handles those keys itself is left alone.
  /// Pair it with [autofocus] so the keys have somewhere to start.
  final bool arrowKeyNavigation;

  /// Whether closing the popover also closes any popover opened from inside it.
  ///
  /// Without it, a popover nested in this one's content stays up until its own
  /// exit, for as long as this one's transition takes to leave.
  final bool closeNestedWithParent;

  /// Whether opening the popover on a long press plays the platform's
  /// long-press feedback.
  ///
  /// Ignored by every other [trigger] — no platform has a haptic for a tap or a
  /// hover.
  final bool enableFeedback;

  /// Whether the auto-dismiss timer stops while the pointer is over the
  /// popover.
  ///
  /// Keeps a popover up while it is being read, and restarts the timer when the
  /// pointer leaves. Ignored when [autoDismiss] is not set.
  final bool pauseAutoDismissOnHover;

  /// How long the pointer must rest on the anchor before a
  /// [PopoverTrigger.hover] popover opens.
  ///
  /// Defaults to [AnchoredPopoverTheme.hoverEnterDuration], then to 300ms.
  final Duration? hoverEnterDuration;

  /// How long after the pointer leaves both the anchor and the popover a
  /// [PopoverTrigger.hover] popover closes.
  ///
  /// The delay is what lets the pointer travel across the gap between the two
  /// without the popover closing underneath it. Defaults to
  /// [AnchoredPopoverTheme.hoverExitDuration], then to 100ms.
  final Duration? hoverExitDuration;

  /// Announced by screen readers when the popover opens.
  ///
  /// Leave null when the content is already readable on its own.
  final String? semanticLabel;

  /// Announced by screen readers when the popover closes.
  ///
  /// Where [semanticLabel] says what appeared, this says that it went — useful
  /// when focus is not handed back to anything that would speak. Leave null for
  /// no announcement.
  final String? dismissAnnouncement;

  /// Called when the popover opens. Not called when an open popover is reopened.
  final VoidCallback? onShow;

  /// Called when the popover starts closing, however it was closed.
  ///
  /// Not called when the anchor itself is disposed while the popover is up:
  /// there is no dismissal to report, and half of the tree it would call back
  /// into is already on its way out.
  final VoidCallback? onDismiss;

  /// Whether a popover opened by a pointer is placed against the point that
  /// was pressed rather than against [child] — a context menu.
  ///
  /// [targetAnchor], [followerAnchor] and [offset] apply to that point, so
  /// `followerAnchor: Alignment.topLeft, offset: Offset.zero` hangs the menu
  /// from the pointer. The point follows [child] as it moves. Opening through
  /// the [controller], by hover or by focus still anchors to [child], and
  /// [matchAnchorWidth] is ignored for a pointer.
  final bool openAtPointer;

  /// Whether [showArrow] also draws an arrow on the left or right edge of a
  /// popover placed beside its anchor. Off by default.
  final bool arrowOnSides;

  /// Popovers with an equal, non-null group are exclusive: opening one closes
  /// the others. A popover's own parents are left open.
  final Object? group;

  /// Whether [barrierColor], [barrierBlur] and the tap-outside barrier leave
  /// [child] uncovered. Taps on it reach it, and so do not dismiss.
  final bool spotlightAnchor;

  /// Corner radii of the hole [spotlightAnchor] leaves.
  final BorderRadius spotlightBorderRadius;

  /// Whether the content is capped to the room beside the anchor and scrolls
  /// when taller. See [PopoverLayoutDelegate.constrainToAvailableSpace].
  final bool constrainToAvailableSpace;

  /// Placements tried in order when the preferred one does not fit, even
  /// flipped. See [PopoverLayoutDelegate.fallbackPlacements].
  final List<PopoverPlacement> fallbackPlacements;

  /// Whether a tap outside dismisses without being absorbed, so what was
  /// tapped responds too. Needs [dismissOnTapOutside], and the [TapRegionSurface]
  /// that every [WidgetsApp] has. A scrim is drawn but blocks nothing.
  ///
  /// Dismisses on pointer down, so starting a scroll outside closes it too.
  /// [child] counts as inside.
  final bool passThroughTapOutside;

  /// Asked before the user closes the popover; return false to keep it open.
  ///
  /// Not asked when code closes it, nor on auto-dismiss, scroll, focus loss or
  /// hover exit.
  final bool Function(PopoverDismissReason reason)? canDismiss;

  /// Called once the entrance transition has finished.
  final VoidCallback? onOpened;

  /// Called once the exit transition has finished and the popover is gone.
  ///
  /// Not called if it is reopened first, or if the anchor is disposed.
  final VoidCallback? onClosed;

  /// Whether the popover can be swiped away, in any direction.
  ///
  /// Content that scrolls keeps its own drags.
  final bool swipeToDismiss;

  /// Where the popover goes, in one value: `PopoverPlacement.below()` and the
  /// like. When set it replaces [targetAnchor], [followerAnchor] and [offset].
  final PopoverPlacement? placement;

  /// Look and timing for this popover alone.
  ///
  /// Each field set here wins over the registered [AnchoredPopoverTheme];
  /// the rest still come from it. The widget's own arguments, such as
  /// [showDuration], win over both. A [AnchoredPopoverTheme.shape] registered
  /// app-wide still overrides a `borderRadius` or `borderSide` given here.
  final AnchoredPopoverTheme? style;

  /// Wraps [child] and is rebuilt as the popover opens and starts closing, to
  /// highlight the anchor of an open popover.
  final Widget Function(BuildContext context, bool isOpen, Widget child)?
  anchorBuilder;

  /// Called with why the popover started closing, right after [onDismiss].
  final void Function(PopoverCloseCause cause)? onDismissedBecause;

  /// Whether the popover is shown in the app's root [Overlay] rather than the
  /// closest one, so a nested navigator or a panel with its own overlay does
  /// not confine it.
  final bool useRootOverlay;

  /// How long a press must be held to open the popover, under
  /// [PopoverTrigger.longPress] and [hoverLongPress]. Null is the platform's
  /// long-press timeout.
  final Duration? longPressDuration;

  /// Whether a [PopoverTrigger.hover] popover also opens on a touch or stylus
  /// long press, for devices with no pointer to hover with.
  ///
  /// Opened that way it honours [dismissOnTapOutside].
  final bool hoverLongPress;

  /// Whether shift+F10 or the context-menu key opens the popover while focus is
  /// on the anchor: the keyboard's way to a long-press or right-click menu.
  ///
  /// [child] needs a focusable widget inside it.
  final bool openOnContextMenuKey;

  /// Whether a tap on the popover's content closes it. Buttons and other
  /// controls in the content keep their taps.
  ///
  /// [canDismiss] is not asked.
  final bool dismissOnTapInside;

  @override
  State<AnchoredPopover> createState() => AnchoredPopoverState();
}

/// State of an [AnchoredPopover].
///
/// Reachable with a [GlobalKey] for code that would rather not hold an
/// [AnchoredPopoverController].
class AnchoredPopoverState extends State<AnchoredPopover>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final OverlayPortalController _portal = OverlayPortalController();

  /// Bumped to relayout the popover against a moved anchor, without rebuilding
  /// its content.
  final ValueNotifier<int> _anchorRevision = ValueNotifier<int>(0);

  late AnimationController _transition;
  late CurvedAnimation _entrance;

  /// Every popover currently open, oldest first.
  ///
  /// Escape belongs to the last one — the one the user opened most recently —
  /// so nested popovers close one at a time rather than all at once.
  static final List<AnchoredPopoverState> _openPopovers =
      <AnchoredPopoverState>[];

  /// Whether the popover is open and not on its way out. Drives
  /// [AnchoredPopover.anchorBuilder] and the [PopScope] that puts the popover
  /// in the way of a route pop.
  ///
  /// Separate from [_visible] because the overlay child has to rebuild when it
  /// changes: a popover on its way out should stop intercepting back.
  final ValueNotifier<bool> _intercepting = ValueNotifier<bool>(false);

  /// Focus for the popover's content, so it can be tabbed through and put back
  /// where it came from.
  final FocusScopeNode _focusScope = FocusScopeNode(
    debugLabel: 'AnchoredPopover',
  );

  /// Where on the anchor the last pointer went down, until a trigger uses it.
  Offset? _lastPointerDown;

  /// The point, in the anchor's coordinates, waiting for the next open.
  Offset? _pendingPointer;

  /// The point the open popover is placed against, or null for the anchor.
  Offset? _pointer;

  AnchoredPopoverController? _internalController;
  Timer? _dismissTimer;
  Timer? _hoverTimer;

  /// Every scrollable the anchor sits inside, innermost first — not just the
  /// nearest one, because an outer scrollable moves the anchor just as surely
  /// as the inner one does.
  final List<ScrollPosition> _scrollPositions = <ScrollPosition>[];

  /// The same scrollables' render boxes, gathered once when the listeners are
  /// attached so the per-frame out-of-view check does not walk the tree again.
  final List<RenderObject?> _scrollClips = <RenderObject?>[];

  /// The anchor's bounds as of the last check, so a frame in which it has not
  /// moved costs no layout.
  Rect? _lastAnchorRect;

  /// What the popover was last laid out against; see [_layoutKey].
  Object? _lastLayoutKey;

  /// Whether the library's per-frame check has been registered yet.
  ///
  /// One callback serves every popover: a persistent frame callback cannot be
  /// removed once added, and a package cannot leave one behind per anchor.
  static bool _watchingFrames = false;

  /// Looks at the anchor of every open popover that asked to be followed
  /// closely, on frames that are happening regardless.
  ///
  /// Deliberately not a [Ticker]: a ticker would ask for a frame every 16ms for
  /// as long as a popover was open, which burns battery and stops
  /// `pumpAndSettle` from ever settling. An anchor that is animating or being
  /// dragged is already producing frames, and an anchor that is producing no
  /// frames is not moving.
  /// The callback cannot be removed once added, so it stays registered for the
  /// life of the app. With nothing open there is nothing to look at, and the
  /// early return keeps that case from copying a list on every frame forever.
  static void _checkAnchors(Duration timeStamp) {
    if (_openPopovers.isEmpty) {
      return;
    }
    // Newest first and by index: a check may close its own popover, which
    // removes it from the list — and only ever at or after the index in hand.
    for (int i = _openPopovers.length - 1; i >= 0; i--) {
      if (i < _openPopovers.length) {
        _openPopovers[i]._checkAnchor();
      }
    }
  }

  FocusNode? _focusToRestore;
  AnchoredPopoverState? _parentPopover;

  /// Why the next close is happening, or null when code asked for it.
  PopoverCloseCause? _cause;

  /// Whether the next open, and the current one, came from a touch long press
  /// on a hover popover, which needs a barrier to be dismissible.
  bool _pendingTouch = false;
  bool _openedByTouch = false;
  bool _focusWasInside = false;
  bool _anchorRefreshQueued = false;
  bool _escapeHandlerAttached = false;
  bool _pointerOnPopover = false;

  /// Mirrors the controller, so a reopen can be told from a first open and the
  /// exit transition knows whether it is still on its way out.
  bool _visible = false;

  AnchoredPopoverController get _controller =>
      widget.controller ?? _internalController!;

  /// How many times the popover has been laid out against a moved anchor.
  @visibleForTesting
  int get debugAnchorRevision => _anchorRevision.value;

  /// Whether the popover is showing. See [AnchoredPopoverController.isOpen].
  bool get isOpen => _controller.isOpen;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _transition = AnimationController(vsync: this)
      ..addStatusListener(_handleTransitionStatus);
    _entrance = CurvedAnimation(parent: _transition, curve: Curves.linear);
    if (widget.controller == null) {
      _internalController = AnchoredPopoverController();
    }
    _controller.addListener(_handleControllerChanged);
    _focusScope.addListener(_handleFocusChanged);
    if (_controller.isOpen) {
      // The anchor has no size until the first layout, so an initially open
      // popover has nothing to anchor to yet.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _controller.isOpen && !_visible) {
          _open();
        }
      });
    }
  }

  @override
  void didUpdateWidget(AnchoredPopover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _controllerOf(oldWidget).removeListener(_handleControllerChanged);
      if (widget.controller != null) {
        _internalController?.dispose();
        _internalController = null;
      } else {
        _internalController = _visible
            ? AnchoredPopoverController.open()
            : AnchoredPopoverController();
      }
      _controller.addListener(_handleControllerChanged);
      if (_controller.isOpen != _visible) {
        // After the frame: opening and closing call back into the app and show
        // or hide the portal, none of which is allowed during a build.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _controller.isOpen != _visible) {
            _handleControllerChanged();
          }
        });
      }
    }
    if (!widget.followAnchorOnScroll && !widget.dismissOnScroll) {
      _detachAnchorListeners();
    } else if (_visible && _scrollPositions.isEmpty) {
      _attachAnchorListeners();
    }
    if (_visible &&
        widget.followAnchorEveryFrame != oldWidget.followAnchorEveryFrame) {
      _attachAnchorListeners();
    }
    if (widget.trigger != oldWidget.trigger &&
        widget.trigger != PopoverTrigger.hover) {
      // A pending open-on-hover belongs to a trigger that is no longer there.
      _hoverTimer?.cancel();
      _hoverTimer = null;
    }
    if (!_visible) {
      return;
    }
    if (widget.dismissOnEscape != oldWidget.dismissOnEscape) {
      if (widget.dismissOnEscape) {
        _attachEscapeHandler();
      } else {
        _detachEscapeHandler();
      }
    }
    if (widget.autoDismiss != oldWidget.autoDismiss ||
        widget.showDuration != oldWidget.showDuration) {
      // Restarts against the new duration, or cancels outright — see
      // _startDismissTimer.
      _startDismissTimer();
    }
  }

  AnchoredPopoverController _controllerOf(AnchoredPopover widget) =>
      widget.controller ?? _internalController!;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dismissTimer?.cancel();
    _hoverTimer?.cancel();
    _detachEscapeHandler();
    _detachAnchorListeners();
    _controller.removeListener(_handleControllerChanged);
    if (widget.controller != null) {
      // The popover is gone with its anchor, so the controller must not go on
      // saying it is open — a new anchor given this controller would otherwise
      // open straight away.
      closeWithoutNotifying(widget.controller!);
    }
    _openPopovers.remove(this);
    _intercepting.dispose();
    _focusScope
      ..removeListener(_handleFocusChanged)
      ..dispose();
    _internalController?.dispose();
    _entrance.dispose();
    _transition.dispose();
    _anchorRevision.dispose();
    super.dispose();
  }

  /// Opens the popover. Reopening restarts the auto-dismiss timer.
  void show() => _controller.show();

  /// Closes the popover.
  void hide() => _controller.hide();

  /// [hide] when open, [show] when not.
  void toggle() => _controller.toggle();

  void _handleControllerChanged() {
    if (_controller.isOpen) {
      if (_visible) {
        _startDismissTimer();
      } else {
        _open();
      }
    } else if (_visible) {
      _close();
    }
  }

  static void _hideAll(Object? group) {
    for (final AnchoredPopoverState popover in _openPopovers.toList()) {
      if (group == null || popover.widget.group == group) {
        popover._controller.hide();
      }
    }
  }

  void _hideBecause(PopoverCloseCause cause) {
    _cause = cause;
    _controller.hide();
  }

  /// The ambient theme with [AnchoredPopover.style] laid over it.
  AnchoredPopoverTheme _themeOf(BuildContext context) {
    final AnchoredPopoverTheme? style = widget.style;
    if (style == null) {
      return AnchoredPopoverTheme.resolve(context);
    }
    return (AnchoredPopoverTheme.maybeOf(context) ??
            const AnchoredPopoverTheme())
        .copyWith(
          backgroundColor: style.backgroundColor,
          borderRadius: style.borderRadius,
          shape: style.shape,
          borderSide: style.borderSide,
          padding: style.padding,
          shadows: style.shadows,
          textStyle: style.textStyle,
          screenPadding: style.screenPadding,
          arrowSize: style.arrowSize,
          showDuration: style.showDuration,
          transitionDuration: style.transitionDuration,
          reverseTransitionDuration: style.reverseTransitionDuration,
          curve: style.curve,
          reverseCurve: style.reverseCurve,
          hoverEnterDuration: style.hoverEnterDuration,
          hoverExitDuration: style.hoverExitDuration,
        )
        .withDefaults(Theme.of(context).colorScheme);
  }

  OverlayState? get _overlay =>
      Overlay.maybeOf(context, rootOverlay: widget.useRootOverlay);

  /// Whether no navigator above the anchor has anything on top of it. A dialog
  /// on the root navigator leaves a nested navigator's route current.
  bool get _onCurrentRoute {
    ModalRoute<Object?>? route = ModalRoute.of(context);
    while (route != null) {
      if (!route.isCurrent) {
        return false;
      }
      final NavigatorState? navigator = route.navigator;
      route = navigator == null ? null : ModalRoute.of(navigator.context);
    }
    return true;
  }

  void _open() {
    final AnchoredPopoverTheme theme = _themeOf(context);
    _visible = true;
    _cause = null;
    _openedByTouch = _pendingTouch;
    _pendingTouch = false;
    _pointer = _pendingPointer;
    _pendingPointer = null;
    _focusWasInside = false;
    _parentPopover = context.findAncestorStateOfType<AnchoredPopoverState>();
    _transition
      ..duration = widget.transitionDuration ?? theme.transitionDuration
      ..reverseDuration =
          widget.reverseTransitionDuration ?? theme.reverseTransitionDuration;
    _entrance
      ..curve = widget.curve ?? theme.curve!
      ..reverseCurve = widget.reverseCurve ?? theme.reverseCurve;
    _attachAnchorListeners();
    _attachEscapeHandler();
    _closeGroup();
    _openPopovers
      ..remove(this)
      ..add(this);
    _intercepting.value = true;
    if (widget.autofocus) {
      _focusToRestore = FocusManager.instance.primaryFocus;
      // The scope has no children to focus until the overlay child is built.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _visible) {
          _focusScope.requestFocus();
        }
      });
    }
    if (!_portal.isShowing) {
      _portal.show();
    }
    _startDismissTimer();
    widget.onShow?.call();
    // After onShow, so that a transition with no duration reports onOpened
    // second. onShow may also have closed the popover again.
    if (_visible) {
      _transition.forward();
    }
  }

  void _closeGroup() {
    final Object? group = widget.group;
    if (group == null) {
      return;
    }
    final Set<AnchoredPopoverState> parents = <AnchoredPopoverState>{};
    for (
      AnchoredPopoverState? p = _parentPopover;
      p != null;
      p = p._parentPopover
    ) {
      parents.add(p);
    }
    final List<AnchoredPopoverState> others = _openPopovers
        .where(
          (AnchoredPopoverState p) =>
              p != this && p.widget.group == group && !parents.contains(p),
        )
        .toList();
    for (final AnchoredPopoverState other in others) {
      other._hideBecause(PopoverCloseCause.groupOpened);
    }
  }

  void _close() {
    final PopoverCloseCause cause = _cause ?? PopoverCloseCause.code;
    _cause = null;
    _visible = false;
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _hoverTimer?.cancel();
    _hoverTimer = null;
    _pointerOnPopover = false;
    _openPopovers.remove(this);
    _intercepting.value = false;
    _detachEscapeHandler();
    _detachAnchorListeners();
    _restoreFocus();
    if (widget.closeNestedWithParent) {
      _closeNested();
    }
    _announceDismissal();
    widget.onDismiss?.call();
    widget.onDismissedBecause?.call(cause);
    // Last, so that a transition with no duration reports onClosed second.
    if (mounted && !_visible) {
      _transition.reverse();
      // Closed before the entrance began, from onShow: the status never
      // changed, so no listener will take the portal down.
      if (_transition.isDismissed) {
        _handleTransitionStatus(AnimationStatus.dismissed);
      }
    }
  }

  /// Closes the popover on the user's say, unless [AnchoredPopover.canDismiss]
  /// refuses.
  void _requestDismiss(PopoverDismissReason reason) {
    if (_visible && (widget.canDismiss?.call(reason) ?? true)) {
      _hideBecause(switch (reason) {
        PopoverDismissReason.tapOutside => PopoverCloseCause.tapOutside,
        PopoverDismissReason.escape => PopoverCloseCause.escape,
        PopoverDismissReason.back => PopoverCloseCause.back,
        PopoverDismissReason.swipe => PopoverCloseCause.swipe,
      });
    }
  }

  /// Closes every open popover that was opened from inside this one.
  void _closeNested() {
    final List<AnchoredPopoverState> nested = _openPopovers
        .where((AnchoredPopoverState p) => p._parentPopover == this)
        .toList();
    for (final AnchoredPopoverState popover in nested) {
      popover._hideBecause(PopoverCloseCause.parentClosed);
    }
  }

  void _announceDismissal() {
    final String? message = widget.dismissAnnouncement;
    final FlutterView? view = View.maybeOf(context);
    if (message == null || view == null) {
      return;
    }
    SemanticsService.sendAnnouncement(
      view,
      message,
      Directionality.of(context),
    );
  }

  void _handleFocusChanged() {
    if (!_visible) {
      return;
    }
    if (_focusScope.hasFocus) {
      _focusWasInside = true;
    } else if (_focusWasInside && widget.dismissOnFocusLost) {
      _hideBecause(PopoverCloseCause.focusLost);
    }
  }

  void _startDismissTimer() {
    _dismissTimer?.cancel();
    if (!widget.autoDismiss ||
        (_pointerOnPopover && widget.pauseAutoDismissOnHover)) {
      _dismissTimer = null;
      return;
    }
    final Duration duration =
        widget.showDuration ?? _themeOf(context).showDuration!;
    _dismissTimer = Timer(
      duration,
      () => _hideBecause(PopoverCloseCause.timeout),
    );
  }

  void _attachEscapeHandler() {
    if (!widget.dismissOnEscape || _escapeHandlerAttached) {
      return;
    }
    // Handled at the keyboard rather than through Shortcuts: a popover opened
    // by a long press has taken no focus, so there is no node for a key event
    // to travel up from.
    HardwareKeyboard.instance.addHandler(_handleKeyEvent);
    _escapeHandlerAttached = true;
  }

  void _detachEscapeHandler() {
    if (!_escapeHandlerAttached) {
      return;
    }
    HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    _escapeHandlerAttached = false;
  }

  bool _handleKeyEvent(KeyEvent event) {
    if (!_visible ||
        event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape) {
      return false;
    }
    // Escape is the innermost popover's to take. Without this, opening a
    // popover from inside another would close both on one press. A popover
    // that has opted out of escape does not count as innermost, or it would
    // swallow the key for the one it was opened from.
    final AnchoredPopoverState innermost = _openPopovers.lastWhere(
      (AnchoredPopoverState popover) =>
          popover.widget.dismissOnEscape && popover._onCurrentRoute,
      orElse: () => this,
    );
    // Under a dialog or a newer page, escape belongs to that route.
    if (innermost != this || !_onCurrentRoute) {
      return false;
    }
    // Focus is inside the popover, so the key has somewhere ordinary to go: a
    // text field's own escape handling, an Autocomplete's, a nested
    // Shortcuts'. Whatever none of them takes arrives back here as a
    // DismissIntent — see _buildPopover.
    if (_focusScope.hasFocus) {
      return false;
    }
    _requestDismiss(PopoverDismissReason.escape);
    return true;
  }

  void _restoreFocus() {
    final FocusNode? node = _focusToRestore;
    _focusToRestore = null;
    final FocusNode? primary = FocusManager.instance.primaryFocus;
    // Focus the user has since put somewhere else stays there.
    final bool movedOn =
        !_focusScope.hasFocus && primary != null && primary is! FocusScopeNode;
    if (!widget.restoreFocus ||
        movedOn ||
        node == null ||
        node.context == null ||
        !node.canRequestFocus) {
      return;
    }
    node.requestFocus();
  }

  /// The pointer arriving on the anchor or on the popover itself.
  void _handlePointerEnter() {
    _hoverTimer?.cancel();
    _hoverTimer = null;
    if (_visible) {
      return;
    }
    _hoverTimer = Timer(
      widget.hoverEnterDuration ?? _themeOf(context).hoverEnterDuration!,
      _controller.show,
    );
  }

  /// The pointer arriving on the popover's own content.
  void _handlePopoverEnter() {
    _pointerOnPopover = true;
    if (widget.trigger == PopoverTrigger.hover) {
      _hoverTimer?.cancel();
      _hoverTimer = null;
    }
    if (widget.autoDismiss && widget.pauseAutoDismissOnHover) {
      _dismissTimer?.cancel();
      _dismissTimer = null;
    }
  }

  /// The pointer leaving the popover's own content.
  void _handlePopoverExit() {
    _pointerOnPopover = false;
    if (widget.trigger == PopoverTrigger.hover) {
      _handlePointerExit();
      return;
    }
    if (widget.pauseAutoDismissOnHover) {
      _startDismissTimer();
    }
  }

  /// The pointer leaving the anchor or the popover itself.
  void _handlePointerExit() {
    _hoverTimer?.cancel();
    if (!_visible) {
      _hoverTimer = null;
      return;
    }
    _hoverTimer = Timer(
      widget.hoverExitDuration ?? _themeOf(context).hoverExitDuration!,
      () => _hideBecause(PopoverCloseCause.hoverExit),
    );
  }

  void _handleTransitionStatus(AnimationStatus status) {
    // Held open until the exit transition has actually finished — and only if
    // nothing reopened it in the meantime.
    if (status == AnimationStatus.dismissed && !_visible && _portal.isShowing) {
      _portal.hide();
      widget.onClosed?.call();
    } else if (status == AnimationStatus.completed && _visible) {
      widget.onOpened?.call();
    }
  }

  void _attachAnchorListeners() {
    if (!widget.dismissOnScroll && !widget.followAnchorOnScroll) {
      return;
    }
    _detachAnchorListeners();
    context.visitAncestorElements((Element element) {
      if (element is StatefulElement && element.state is ScrollableState) {
        // A ScrollableState has its position by the time anything below it
        // builds, which is the only way this element could have been reached.
        final ScrollPosition position =
            (element.state as ScrollableState).position;
        position.addListener(_handleAnchorMoved);
        _scrollPositions.add(position);
        _scrollClips.add(element.renderObject);
      }
      return true;
    });
    _lastLayoutKey = _layoutKey();
    if (_followsEveryFrame) {
      _lastAnchorRect = _resolveAnchorRect();
      if (!_watchingFrames) {
        _watchingFrames = true;
        SchedulerBinding.instance.addPersistentFrameCallback(_checkAnchors);
      }
    }
  }

  bool get _followsEveryFrame =>
      widget.followAnchorOnScroll &&
      widget.followAnchorEveryFrame &&
      !widget.dismissOnScroll;

  void _detachAnchorListeners() {
    for (final ScrollPosition position in _scrollPositions) {
      position.removeListener(_handleAnchorMoved);
    }
    _scrollPositions.clear();
    _scrollClips.clear();
    _lastAnchorRect = null;
    _lastLayoutKey = null;
  }

  /// Everything a relayout depends on: the anchor's bounds, the overlay's size
  /// and the insets the popover keeps clear of. Null while unmeasured.
  Object? _layoutKey() {
    final Rect? rect = _resolveAnchorRect();
    final OverlayState? state = _overlay;
    final RenderObject? overlay = state?.context.findRenderObject();
    if (rect == null || overlay is! RenderBox || !overlay.hasSize) {
      return null;
    }
    // The overlay's own, not the anchor's: a Scaffold strips the keyboard from
    // the MediaQuery its body sees.
    final MediaQueryData? media = MediaQuery.maybeOf(state!.context);
    return (rect, overlay.size, media?.padding, media?.viewInsets);
  }

  /// Looks at the anchor once, and relayouts the popover if it has moved.
  ///
  /// This is how an anchor that moves for a reason nothing notifies about — an
  /// animation, a drag — is still followed.
  void _checkAnchor() {
    if (!_visible || !mounted || !_followsEveryFrame) {
      return;
    }
    final Rect? rect = _resolveAnchorRect();
    if (rect == null || rect == _lastAnchorRect) {
      return;
    }
    _lastAnchorRect = rect;
    if (_anchorOutOfView()) {
      // After the frame: the portal cannot be hidden, nor a callback rebuild
      // anything, from inside one.
      SchedulerBinding.instance
        ..addPostFrameCallback((_) {
          if (mounted && _visible) {
            _hideBecause(PopoverCloseCause.anchorHidden);
          }
        })
        ..scheduleFrame();
      return;
    }
    _anchorRevision.value++;
    // This runs inside a frame, where marking a widget dirty asks for no other.
    SchedulerBinding.instance.scheduleFrame();
  }

  /// Whether the anchor has been scrolled, or moved, entirely out of sight: out
  /// of the overlay, or out of any scrollable it sits inside.
  ///
  /// A popover left behind would be clamped to the edge of the screen, pointing
  /// at nothing. An anchor that is only partly visible still counts as in view,
  /// and one that is not measured yet is never out of it.
  bool _anchorOutOfView() {
    final RenderObject? anchor = context.findRenderObject();
    if (anchor is! RenderBox || !anchor.attached || !anchor.hasSize) {
      return false;
    }
    final List<RenderObject?> clips = <RenderObject?>[
      _overlay?.context.findRenderObject(),
    ];
    clips.addAll(_scrollClips);
    for (final RenderObject? clip in clips) {
      if (clip is! RenderBox || !clip.attached || !clip.hasSize) {
        continue;
      }
      final Rect rect = MatrixUtils.transformRect(
        anchor.getTransformTo(clip),
        Offset.zero & anchor.size,
      );
      // Inclusive, so an anchor that is merely touching the edge, or has no
      // area, is not mistaken for one that has left.
      if (rect.left > clip.size.width ||
          rect.right < 0 ||
          rect.top > clip.size.height ||
          rect.bottom < 0) {
        return true;
      }
    }
    return false;
  }

  /// The anchor's bounds in the overlay's coordinate space, or null while
  /// either of them is unmeasured.
  Rect? _resolveAnchorRect() {
    final RenderObject? anchor = context.findRenderObject();
    final RenderObject? overlay = _overlay?.context.findRenderObject();
    if (anchor is! RenderBox ||
        overlay is! RenderBox ||
        !anchor.attached ||
        !anchor.hasSize ||
        !overlay.attached ||
        !overlay.hasSize) {
      return null;
    }
    return _boundsIn(anchor, overlay);
  }

  /// What the popover is placed against: the pointer it was opened at, or the
  /// anchor's bounds.
  Rect _targetRect(RenderBox anchor, RenderBox overlay) {
    final Offset? pointer = _pointer;
    if (pointer == null) {
      return _boundsIn(anchor, overlay);
    }
    return anchor.localToGlobal(pointer, ancestor: overlay) & Size.zero;
  }

  /// [anchor]'s bounds in [overlay]'s coordinate space.
  ///
  /// Through the whole transform between them, so an anchor that is scaled or
  /// rotated — in a [Transform], or mid-[Hero] flight — is placed against what
  /// is on screen rather than against its unscaled box.
  static Rect _boundsIn(RenderBox anchor, RenderBox overlay) =>
      MatrixUtils.transformRect(
        anchor.getTransformTo(overlay),
        Offset.zero & anchor.size,
      );

  @override
  void didChangeMetrics() {
    // The window resized, or the software keyboard opened under the anchor.
    if (_visible) {
      _queueRelayout();
    }
  }

  void _handleAnchorMoved() {
    if (widget.dismissOnScroll) {
      _hideBecause(PopoverCloseCause.scroll);
      return;
    }
    _queueRelayout();
  }

  void _queueRelayout() {
    // A ScrollPosition notification arrives before the scrollable has laid
    // out its children. Resolve the new rect after that layout, then relayout
    // the portal on the following frame. Coalescing matters for a drag, where
    // many position notifications can arrive in one frame.
    if (_anchorRefreshQueued) {
      return;
    }
    _anchorRefreshQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _anchorRefreshQueued = false;
      if (!mounted || !_visible) {
        return;
      }
      if (_anchorOutOfView()) {
        _hideBecause(PopoverCloseCause.anchorHidden);
        return;
      }
      // Position notifications, metric changes and keyboard animations fire far
      // more often than the anchor actually moves; relayout only when it has.
      final Object? key = _layoutKey();
      if (key != null && key == _lastLayoutKey) {
        return;
      }
      _lastLayoutKey = key;
      _anchorRevision.value++;
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget anchor = widget.child;
    final Widget Function(BuildContext, bool, Widget)? anchorBuilder =
        widget.anchorBuilder;
    if (anchorBuilder != null) {
      anchor = ValueListenableBuilder<bool>(
        valueListenable: _intercepting,
        child: anchor,
        builder: (BuildContext context, bool isOpen, Widget? child) =>
            anchorBuilder(context, isOpen, child!),
      );
    }
    return OverlayPortal(
      controller: _portal,
      overlayLocation: widget.useRootOverlay
          ? OverlayChildLocation.rootOverlay
          : OverlayChildLocation.nearestOverlay,
      overlayChildBuilder: _buildPopover,
      child: _withRegions(_withTrigger(anchor)),
    );
  }

  KeyEventResult _handleAnchorKey(FocusNode node, KeyEvent event) {
    final bool asksForMenu =
        event.logicalKey == LogicalKeyboardKey.contextMenu ||
        (event.logicalKey == LogicalKeyboardKey.f10 &&
            HardwareKeyboard.instance.isShiftPressed);
    if (event is! KeyDownEvent || !asksForMenu) {
      return KeyEventResult.ignored;
    }
    show();
    return KeyEventResult.handled;
  }

  /// A long-press recogniser around [child], held for
  /// [AnchoredPopover.longPressDuration] when that is set.
  Widget _longPress(
    Widget child,
    VoidCallback onLongPress, {
    Set<PointerDeviceKind>? devices,
  }) {
    final Duration? duration = widget.longPressDuration;
    if (duration == null) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        supportedDevices: devices,
        onLongPress: onLongPress,
        child: child,
      );
    }
    final DeviceGestureSettings? settings = MediaQuery.maybeGestureSettingsOf(
      context,
    );
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      // The default delegate only knows the stock recogniser types, so the
      // long press offered to screen readers is assigned here.
      semantics: _LongPressSemantics(onLongPress),
      gestures: <Type, GestureRecognizerFactory>{
        _TimedLongPressRecognizer:
            GestureRecognizerFactoryWithHandlers<_TimedLongPressRecognizer>(
              () => _TimedLongPressRecognizer(duration, devices),
              (_TimedLongPressRecognizer recognizer) => recognizer
                ..held = duration
                ..gestureSettings = settings
                ..onLongPress = onLongPress,
            ),
      },
      child: child,
    );
  }

  void _feedback() {
    if (widget.enableFeedback) {
      Feedback.forLongPress(context);
    }
  }

  Widget _withRegions(Widget child) {
    if (widget.openOnContextMenuKey) {
      child = Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onKeyEvent: _handleAnchorKey,
        child: child,
      );
    }
    if (widget.openAtPointer) {
      child = Listener(
        onPointerDown: (PointerDownEvent event) =>
            _lastPointerDown = event.localPosition,
        child: child,
      );
    }
    if (widget.passThroughTapOutside) {
      // Part of the popover's region: a tap on the anchor is the trigger's.
      child = TapRegion(
        groupId: this,
        behavior: HitTestBehavior.opaque,
        child: child,
      );
    }
    return child;
  }

  /// Takes the pointer that just triggered as where to open, moving a popover
  /// that is already open.
  void _takePointer() {
    final Offset? point = widget.openAtPointer ? _lastPointerDown : null;
    _lastPointerDown = null;
    if (_visible) {
      _pointer = point;
      _anchorRevision.value++;
    } else {
      _pendingPointer = point;
    }
  }

  void _showAtPointer() {
    _takePointer();
    show();
  }

  Widget _withTrigger(Widget child) {
    switch (widget.trigger) {
      case PopoverTrigger.manual:
        return child;
      case PopoverTrigger.longPress:
        // Not excluded from semantics: the recogniser contributes a
        // long-press action to the child's node, which is how a screen reader
        // user reaches the popover at all.
        //
        // Opaque, not deferToChild: the whole of the anchor's box should
        // respond, including the gaps between a Row's children and any part of
        // it that paints nothing. Children are still hit-tested first, so
        // gestures the child already handles keep working.
        return _longPress(child, () {
          _feedback();
          _showAtPointer();
        });
      case PopoverTrigger.tap:
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (isOpen) {
              _hideBecause(PopoverCloseCause.trigger);
            } else {
              _takePointer();
              show();
            }
          },
          child: child,
        );
      case PopoverTrigger.doubleTap:
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onDoubleTap: _showAtPointer,
          child: child,
        );
      case PopoverTrigger.focus:
        return Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onFocusChange: (bool focused) =>
              focused ? show() : _hideBecause(PopoverCloseCause.trigger),
          child: child,
        );
      case PopoverTrigger.secondaryTap:
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onSecondaryTap: _showAtPointer,
          child: child,
        );
      case PopoverTrigger.hover:
        // No gesture recogniser at all, so the anchor stays as tappable as it
        // was and a touch user is unaffected by a hover popover.
        final Widget region = MouseRegion(
          onEnter: (_) => _handlePointerEnter(),
          onExit: (_) => _handlePointerExit(),
          child: child,
        );
        if (!widget.hoverLongPress) {
          return region;
        }
        return _longPress(
          region,
          () {
            _feedback();
            _pendingTouch = !_visible;
            show();
          },
          devices: const <PointerDeviceKind>{
            PointerDeviceKind.touch,
            PointerDeviceKind.stylus,
            PointerDeviceKind.invertedStylus,
          },
        );
    }
  }

  Widget _buildPopover(BuildContext context) {
    final OverlayState overlay = Overlay.of(
      this.context,
      rootOverlay: widget.useRootOverlay,
    );
    // Checked the way _resolveAnchorRect checks it, so the two cannot disagree
    // about whether there is an anchor to place against.
    final RenderObject? anchorBox = this.context.findRenderObject();
    final RenderObject? overlayBox = overlay.context.findRenderObject();
    if (anchorBox is! RenderBox ||
        !anchorBox.hasSize ||
        overlayBox is! RenderBox ||
        !overlayBox.hasSize) {
      return const SizedBox.shrink();
    }

    final AnchoredPopoverTheme theme = _themeOf(context);
    final TextDirection direction = Directionality.of(context);
    final PopoverPlacement? placed = widget.placement?.resolve(direction);
    final Alignment targetAnchor = (placed?.targetAnchor ?? widget.targetAnchor)
        .resolve(direction);
    final Alignment followerAnchor =
        (placed?.followerAnchor ?? widget.followerAnchor).resolve(direction);
    final Offset offset = placed?.offset ?? widget.offset;
    // The keyboard is not part of MediaQuery.padding — it takes the bottom
    // inset away from it — so it is added back: a popover must not be placed
    // where the keyboard is. Whichever of the two is larger wins, as it should.
    final EdgeInsets basePadding =
        (widget.screenPadding ?? theme.screenPadding!).resolve(direction);

    Widget content = widget.popoverBuilder(context, hide);
    if (widget.maxHeight != null || widget.constrainToAvailableSpace) {
      content = SingleChildScrollView(child: content);
    }
    if (widget.maxWidth != null || widget.maxHeight != null) {
      content = ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: widget.maxWidth ?? double.infinity,
          maxHeight: widget.maxHeight ?? double.infinity,
        ),
        child: content,
      );
    }
    if (!widget.decorate) {
      // Ink and text styles still need a Material above them, even when
      // nothing is painted.
      content = Material(type: MaterialType.transparency, child: content);
    } else if (widget.style == null) {
      content = PopoverSurface(child: content);
    } else {
      content = PopoverSurface(
        backgroundColor: theme.backgroundColor,
        borderRadius: theme.borderRadius,
        shape: theme.shape,
        borderSide: theme.borderSide,
        padding: theme.padding,
        shadows: theme.shadows,
        textStyle: theme.textStyle,
        child: content,
      );
    }
    if (widget.semanticLabel != null) {
      content = Semantics(
        container: true,
        liveRegion: true,
        label: widget.semanticLabel,
        child: content,
      );
    }
    if (widget.trigger == PopoverTrigger.hover ||
        (widget.autoDismiss && widget.pauseAutoDismissOnHover)) {
      // Wrapped inside the transitions, so the region is the popover's own box
      // rather than the whole overlay.
      content = MouseRegion(
        onEnter: (_) => _handlePopoverEnter(),
        onExit: (_) => _handlePopoverExit(),
        child: content,
      );
    }
    if (widget.dismissOnTapInside) {
      // Controls in the content are deeper, so they win the tap.
      content = GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: () => _hideBecause(PopoverCloseCause.tapInside),
        child: content,
      );
    }
    if (widget.swipeToDismiss) {
      content = PopoverSwipeDismiss(
        onSwipe: () => _requestDismiss(PopoverDismissReason.swipe),
        child: content,
      );
    }
    content = FocusScope(node: _focusScope, child: content);
    if (widget.arrowKeyNavigation) {
      content = CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
              _moveFocus(forward: true),
          const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
              _moveFocus(forward: false),
          const SingleActivator(LogicalKeyboardKey.home): () =>
              _focusEnd(first: true),
          const SingleActivator(LogicalKeyboardKey.end): () =>
              _focusEnd(first: false),
        },
        child: content,
      );
    }
    if (widget.dismissOnEscape) {
      // The focused path. Registered below the content's own handlers, so it
      // only ever sees a dismiss nothing inside the popover wanted.
      content = Actions(
        actions: <Type, Action<Intent>>{
          DismissIntent: CallbackAction<DismissIntent>(
            onInvoke: (DismissIntent intent) {
              _requestDismiss(PopoverDismissReason.escape);
              return null;
            },
          ),
        },
        child: content,
      );
    }
    final bool dismissible =
        widget.dismissOnTapOutside &&
        (widget.trigger != PopoverTrigger.hover || _openedByTouch);
    final bool passThrough = dismissible && widget.passThroughTapOutside;
    if (passThrough) {
      content = TapRegion(
        groupId: this,
        behavior: HitTestBehavior.opaque,
        onTapOutside: (PointerDownEvent event) =>
            _requestDismiss(PopoverDismissReason.tapOutside),
        child: content,
      );
      // A popover nested in another is also inside that one.
      for (
        AnchoredPopoverState? p = _parentPopover;
        p != null;
        p = p._parentPopover
      ) {
        content = TapRegion(
          groupId: p,
          behavior: HitTestBehavior.opaque,
          child: content,
        );
      }
    }
    content =
        widget.transitionBuilder?.call(context, _entrance, content) ??
        _styledTransition(content, followerAnchor);
    final bool arrow = widget.showArrow && widget.decorate;

    final Widget positioned = ValueListenableBuilder<int>(
      valueListenable: _anchorRevision,
      child: content,
      builder: (BuildContext context, int revision, Widget? child) {
        // Read on every relayout: the keyboard may have opened since the
        // overlay child was built.
        final EdgeInsets screenPadding =
            basePadding +
            MediaQuery.paddingOf(overlay.context) +
            EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(overlay.context).bottom,
            );
        final PopoverLayoutDelegate placement = PopoverLayoutDelegate(
          anchorRect: _targetRect(anchorBox, overlayBox),
          targetAnchor: targetAnchor,
          followerAnchor: followerAnchor,
          offset: offset,
          screenPadding: screenPadding,
          flip: widget.flip,
          flipHorizontal: widget.flipHorizontal,
          matchAnchorWidth: widget.matchAnchorWidth && _pointer == null,
          constrainToAvailableSpace: widget.constrainToAvailableSpace,
          fallbackPlacements: <PopoverPlacement>[
            for (final PopoverPlacement p in widget.fallbackPlacements)
              p.resolve(direction),
          ],
        );
        if (!arrow) {
          return CustomSingleChildLayout(delegate: placement, child: child);
        }
        Widget arrowFor(bool pointsUp) => _arrowTransition(
          PopoverArrow(
            pointsUp: pointsUp,
            color: theme.backgroundColor!,
            borderSide: theme.borderSide!,
          ),
          followerAnchor,
        );
        return CustomMultiChildLayout(
          delegate: PopoverArrowLayoutDelegate(
            placement: placement,
            arrowSize: theme.arrowSize!,
            sides: widget.arrowOnSides,
          ),
          children: <Widget>[
            LayoutId(id: PopoverArrowSlot.content, child: child!),
            LayoutId(id: PopoverArrowSlot.up, child: arrowFor(true)),
            LayoutId(id: PopoverArrowSlot.down, child: arrowFor(false)),
            // A side arrow is the upward one, turned.
            if (widget.arrowOnSides) ...<Widget>[
              LayoutId(
                id: PopoverArrowSlot.left,
                child: RotatedBox(quarterTurns: 3, child: arrowFor(true)),
              ),
              LayoutId(
                id: PopoverArrowSlot.right,
                child: RotatedBox(quarterTurns: 1, child: arrowFor(true)),
              ),
            ],
          ],
        );
      },
    );

    final Color? barrierColor = widget.barrierColor;
    final double blur = widget.barrierBlur ?? 0;
    final bool scrim = barrierColor != null || blur > 0;
    if (!dismissible && !scrim) {
      return _withBackButton(positioned);
    }

    Widget barrier = ModalBarrier(
      color: barrierColor,
      dismissible: dismissible,
      onDismiss: () => _requestDismiss(PopoverDismissReason.tapOutside),
      semanticsLabel: dismissible
          ? widget.barrierSemanticLabel ??
                Localizations.of<MaterialLocalizations>(
                  context,
                  MaterialLocalizations,
                )?.modalBarrierDismissLabel
          : null,
    );
    if (blur > 0) {
      barrier = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: barrier,
      );
    }
    if (scrim) {
      barrier = FadeTransition(opacity: _entrance, child: barrier);
    }
    if (passThrough) {
      barrier = IgnorePointer(child: barrier);
    }
    if (widget.spotlightAnchor) {
      barrier = ValueListenableBuilder<int>(
        valueListenable: _anchorRevision,
        child: barrier,
        builder: (BuildContext context, int revision, Widget? child) =>
            ClipPath(
              clipper: PopoverSpotlightClipper(
                hole: _boundsIn(anchorBox, overlayBox),
                borderRadius: widget.spotlightBorderRadius,
              ),
              child: child,
            ),
      );
    }

    return _withBackButton(
      Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Positioned.fill(child: barrier),
          Positioned.fill(child: positioned),
        ],
      ),
    );
  }

  /// Moves focus one item along, wrapping from the last item to the first.
  void _moveFocus({required bool forward}) {
    final bool moved = forward
        ? _focusScope.nextFocus()
        : _focusScope.previousFocus();
    if (!moved) {
      _focusEnd(first: forward);
    }
  }

  void _focusEnd({required bool first}) {
    final List<FocusNode> items = _focusScope.traversalDescendants.toList();
    if (items.isNotEmpty) {
      (first ? items.first : items.last).requestFocus();
    }
  }

  /// The arrow enters the way the content does. A custom transition is not
  /// run a second time on it — it may carry keys or state — so the arrow only
  /// shows once the popover is fully open.
  Widget _arrowTransition(Widget arrow, Alignment origin) {
    if (widget.transitionBuilder == null) {
      return _styledTransition(arrow, origin);
    }
    return AnimatedBuilder(
      animation: _transition,
      child: arrow,
      builder: (BuildContext context, Widget? child) =>
          Visibility(visible: _transition.isCompleted, child: child!),
    );
  }

  Widget _styledTransition(Widget content, Alignment origin) {
    final PopoverTransitionStyle style = widget.transitionStyle;
    if (style == PopoverTransitionStyle.none) {
      return content;
    }
    Widget result = content;
    if (style != PopoverTransitionStyle.fade) {
      result = ScaleTransition(
        scale: _entrance,
        alignment: origin,
        // So each frame of the scale moves the painted content rather than
        // painting it again.
        child: RepaintBoundary(child: result),
      );
    }
    if (style != PopoverTransitionStyle.scale) {
      result = FadeTransition(opacity: _entrance, child: result);
    }
    return result;
  }

  /// Puts the popover in the way of a route pop, so back closes the popover
  /// rather than the page under it.
  Widget _withBackButton(Widget child) {
    // Not on the platforms whose routes swipe back: a route with something
    // in the way of its pop loses that gesture entirely, for as long as the
    // popover is up.
    final TargetPlatform platform = Theme.of(context).platform;
    if (!widget.dismissOnBackButton ||
        platform == TargetPlatform.iOS ||
        platform == TargetPlatform.macOS) {
      return child;
    }
    return ValueListenableBuilder<bool>(
      valueListenable: _intercepting,
      child: child,
      builder: (BuildContext context, bool intercepting, Widget? child) {
        // Stops intercepting the moment the popover starts closing, rather than
        // when it has finished: a back press during the exit transition should
        // pop the route, not fall into a dead zone.
        return PopScope(
          canPop: !intercepting,
          onPopInvokedWithResult: (bool didPop, Object? result) {
            if (!didPop) {
              _requestDismiss(PopoverDismissReason.back);
            }
          },
          child: child!,
        );
      },
    );
  }
}

/// A long press whose duration can change while the recogniser lives on.
class _TimedLongPressRecognizer extends LongPressGestureRecognizer {
  _TimedLongPressRecognizer(this.held, Set<PointerDeviceKind>? devices)
    : super(supportedDevices: devices);

  Duration held;

  @override
  Duration get deadline => held;
}

class _LongPressSemantics extends SemanticsGestureDelegate {
  const _LongPressSemantics(this.onLongPress);

  final VoidCallback onLongPress;

  @override
  void assignSemantics(RenderSemanticsGestureHandler renderObject) {
    renderObject.onLongPress = onLongPress;
  }
}
