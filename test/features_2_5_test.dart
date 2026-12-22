import 'package:anchored_popover/anchored_popover.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const Widget card = SizedBox(key: popoverKey, width: 80, height: 40);

/// An 800x600 page with a 100x40 anchor at [at].
Widget page(Widget popover, {Offset at = const Offset(300, 300)}) =>
    MaterialApp(
      home: Scaffold(
        body: Stack(
          children: <Widget>[
            Positioned(
              key: anchorKey,
              left: at.dx,
              top: at.dy,
              width: 100,
              height: 40,
              child: popover,
            ),
          ],
        ),
      ),
    );

AnchoredPopover popover({
  AnchoredPopoverController? controller,
  PopoverTrigger trigger = PopoverTrigger.manual,
  bool openAtPointer = false,
  bool spotlightAnchor = false,
  bool passThroughTapOutside = false,
  bool swipeToDismiss = false,
  bool Function(PopoverDismissReason)? canDismiss,
  VoidCallback? onShow,
  VoidCallback? onDismiss,
  VoidCallback? onOpened,
  VoidCallback? onClosed,
  Object? group,
  Color? barrierColor,
  Duration? transitionDuration,
  Widget child = const ColoredBox(color: Color(0xFF000000)),
  Widget content = card,
}) => AnchoredPopover(
  controller: controller,
  trigger: trigger,
  autoDismiss: false,
  decorate: false,
  openAtPointer: openAtPointer,
  spotlightAnchor: spotlightAnchor,
  passThroughTapOutside: passThroughTapOutside,
  swipeToDismiss: swipeToDismiss,
  canDismiss: canDismiss,
  onShow: onShow,
  onDismiss: onDismiss,
  onOpened: onOpened,
  onClosed: onClosed,
  group: group,
  barrierColor: barrierColor,
  transitionDuration: transitionDuration,
  reverseTransitionDuration: transitionDuration,
  followerAnchor: openAtPointer ? Alignment.topLeft : Alignment.bottomCenter,
  offset: openAtPointer ? Offset.zero : const Offset(0, -8),
  popoverBuilder: (_, _) => content,
  child: child,
);

AnchoredPopoverController make() {
  final AnchoredPopoverController controller = AnchoredPopoverController();
  addTearDown(controller.dispose);
  return controller;
}

Future<void> open(WidgetTester tester, AnchoredPopoverController c) async {
  c.show();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('openAtPointer hangs the popover from the pressed point', (
    WidgetTester tester,
  ) async {
    final AnchoredPopoverController controller = make();
    await tester.pumpWidget(
      page(
        popover(
          controller: controller,
          trigger: PopoverTrigger.longPress,
          openAtPointer: true,
        ),
      ),
    );
    await tester.longPressAt(const Offset(320, 310));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(popoverKey)), const Offset(320, 310));

    // Opened by code, there is no pointer: the anchor again.
    controller.hide();
    await tester.pumpAndSettle();
    await open(tester, controller);
    expect(tester.getTopLeft(find.byKey(popoverKey)).dx, 350);
  });

  testWidgets('arrowOnSides draws an arrow beside a side popover', (
    WidgetTester tester,
  ) async {
    final AnchoredPopoverController controller = make();
    Widget build({required bool sides, required bool right}) => page(
      AnchoredPopover(
        controller: controller,
        autoDismiss: false,
        showArrow: true,
        arrowOnSides: sides,
        targetAnchor: right ? Alignment.centerRight : Alignment.centerLeft,
        followerAnchor: right ? Alignment.centerLeft : Alignment.centerRight,
        offset: Offset(right ? 12 : -12, 0),
        popoverBuilder: (_, _) => card,
        child: const SizedBox.expand(),
      ),
    );
    final Finder arrows = find.byWidgetPredicate(
      (Widget w) => w.runtimeType.toString() == 'PopoverArrow',
    );
    List<Rect> shown() => <Rect>[
      for (int i = 0; i < arrows.evaluate().length; i++)
        if (!tester.getSize(arrows.at(i)).isEmpty) tester.getRect(arrows.at(i)),
    ];

    await tester.pumpWidget(build(sides: false, right: true));
    await open(tester, controller);
    expect(shown(), isEmpty);

    for (final bool right in <bool>[true, false]) {
      await tester.pumpWidget(build(sides: true, right: right));
      controller.hide();
      await tester.pumpAndSettle();
      await open(tester, controller);
      final Rect arrow = shown().single;
      if (right) {
        expect(arrow.center.dx, inInclusiveRange(400, 412));
      } else {
        expect(arrow.center.dx, inInclusiveRange(288, 300));
      }
    }
  });

  testWidgets('opening one of a group closes the others only', (
    WidgetTester tester,
  ) async {
    final AnchoredPopoverController a = make();
    final AnchoredPopoverController b = make();
    final AnchoredPopoverController c = make();
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: <Widget>[
            popover(controller: a, group: 'menu'),
            popover(controller: b, group: 'menu'),
            popover(controller: c),
          ],
        ),
      ),
    );
    await open(tester, c);
    await open(tester, a);
    await open(tester, b);
    expect(<bool>[a.isOpen, b.isOpen, c.isOpen], <bool>[false, true, true]);
  });

  testWidgets('a popover does not close its parent in the same group', (
    WidgetTester tester,
  ) async {
    final AnchoredPopoverController outer = make();
    final AnchoredPopoverController inner = make();
    await tester.pumpWidget(
      page(
        popover(
          controller: outer,
          group: 1,
          content: popover(controller: inner, group: 1, child: card),
        ),
      ),
    );
    await open(tester, outer);
    await open(tester, inner);
    expect(outer.isOpen && inner.isOpen, isTrue);
  });

  testWidgets('spotlightAnchor lets taps through to the anchor only', (
    WidgetTester tester,
  ) async {
    int taps = 0;
    final AnchoredPopoverController controller = make();
    await tester.pumpWidget(
      page(
        popover(
          controller: controller,
          spotlightAnchor: true,
          barrierColor: const Color(0x88000000),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => taps++,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    await open(tester, controller);
    await tester.tapAt(const Offset(350, 320));
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(controller.isOpen, isTrue);

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(controller.isOpen, isFalse);
  });

  test('constrainToAvailableSpace caps to the larger side when flipping', () {
    BoxConstraints room({required bool flip}) => PopoverLayoutDelegate(
      anchorRect: const Rect.fromLTWH(300, 400, 100, 40),
      targetAnchor: Alignment.bottomCenter,
      followerAnchor: Alignment.topCenter,
      offset: const Offset(0, 8),
      screenPadding: const EdgeInsets.all(8),
      flip: flip,
      constrainToAvailableSpace: true,
    ).getConstraintsForChild(BoxConstraints.tight(const Size(800, 600)));

    expect(room(flip: false).maxHeight, 600 - 8 - 448);
    expect(room(flip: true).maxHeight, 400 - 8 - 8);
  });

  testWidgets('constrainToAvailableSpace scrolls tall content', (
    WidgetTester tester,
  ) async {
    final AnchoredPopoverController controller = make();
    await tester.pumpWidget(
      page(
        AnchoredPopover(
          controller: controller,
          autoDismiss: false,
          constrainToAvailableSpace: true,
          popoverBuilder: (_, _) => const SizedBox(width: 80, height: 900),
          child: const SizedBox.expand(),
        ),
      ),
    );
    await open(tester, controller);
    // The room below (600 - 340 + 8 - 8) is less than above (300 - 8 - 8).
    expect(tester.getSize(find.byType(PopoverSurface)).height, 284);
  });

  test('fallbackPlacements are tried in order when nothing else fits', () {
    const Size screen = Size(800, 600);
    const Size child = Size(100, 80);
    Offset place(List<PopoverPlacement> fallbacks) => PopoverLayoutDelegate(
      anchorRect: const Rect.fromLTWH(300, 20, 100, 40),
      targetAnchor: Alignment.topCenter,
      followerAnchor: Alignment.bottomCenter,
      offset: Offset.zero,
      screenPadding: EdgeInsets.zero,
      flip: false,
      fallbackPlacements: fallbacks,
    ).getPositionForChild(screen, child);

    const PopoverPlacement tooFar = PopoverPlacement(
      targetAnchor: Alignment.centerLeft,
      followerAnchor: Alignment.centerRight,
      offset: Offset(-500, 0),
    );
    const PopoverPlacement right = PopoverPlacement(
      targetAnchor: Alignment.bottomRight,
      followerAnchor: Alignment.topLeft,
    );
    expect(place(<PopoverPlacement>[]), const Offset(300, 0));
    expect(place(<PopoverPlacement>[tooFar, right]), const Offset(400, 60));
    expect(place(<PopoverPlacement>[tooFar]), const Offset(300, 0));
  });

  testWidgets('passThroughTapOutside dismisses and the tap still lands', (
    WidgetTester tester,
  ) async {
    int taps = 0;
    final AnchoredPopoverController controller = make();
    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          children: <Widget>[
            Align(
              alignment: Alignment.topLeft,
              child: TextButton(
                onPressed: () => taps++,
                child: const Text('other'),
              ),
            ),
            Center(
              child: popover(
                controller: controller,
                passThroughTapOutside: true,
                barrierColor: const Color(0x22000000),
                child: const SizedBox(key: anchorKey, width: 100, height: 40),
              ),
            ),
          ],
        ),
      ),
    );
    await open(tester, controller);
    await tester.tap(find.byKey(popoverKey));
    await tester.tap(find.byKey(anchorKey), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(controller.isOpen, isTrue);

    await tester.tap(find.text('other'));
    await tester.pumpAndSettle();
    expect(controller.isOpen, isFalse);
    expect(taps, 1);
  });

  testWidgets('a tap in a nested pass-through popover keeps the parent', (
    WidgetTester tester,
  ) async {
    final AnchoredPopoverController outer = make();
    final AnchoredPopoverController inner = make();
    await tester.pumpWidget(
      page(
        popover(
          controller: outer,
          passThroughTapOutside: true,
          content: popover(
            controller: inner,
            passThroughTapOutside: true,
            content: const ColoredBox(
              key: Key('in'),
              color: Color(0xFF00FF00),
              child: SizedBox(width: 40, height: 20),
            ),
            child: card,
          ),
        ),
      ),
    );
    await open(tester, outer);
    await open(tester, inner);
    await tester.tap(find.byKey(const Key('in')));
    await tester.pumpAndSettle();
    expect(outer.isOpen && inner.isOpen, isTrue);
  });

  testWidgets('canDismiss vetoes outside, escape, back and swipe', (
    WidgetTester tester,
  ) async {
    bool allow = false;
    final List<PopoverDismissReason> asked = <PopoverDismissReason>[];
    final AnchoredPopoverController controller = make();
    await tester.pumpWidget(
      page(
        popover(
          controller: controller,
          swipeToDismiss: true,
          canDismiss: (PopoverDismissReason reason) {
            asked.add(reason);
            return allow;
          },
        ),
      ),
    );
    await open(tester, controller);
    await tester.tapAt(const Offset(5, 5));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.binding.handlePopRoute();
    await tester.drag(find.byKey(popoverKey), const Offset(0, -100));
    await tester.pumpAndSettle();
    expect(controller.isOpen, isTrue);
    expect(asked, <PopoverDismissReason>[
      PopoverDismissReason.tapOutside,
      PopoverDismissReason.escape,
      PopoverDismissReason.back,
      PopoverDismissReason.swipe,
    ]);

    allow = true;
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(controller.isOpen, isFalse);
  });

  testWidgets('swipeToDismiss springs back from a short drag', (
    WidgetTester tester,
  ) async {
    final AnchoredPopoverController controller = make();
    await tester.pumpWidget(
      page(popover(controller: controller, swipeToDismiss: true)),
    );
    await open(tester, controller);
    final Offset rest = tester.getTopLeft(find.byKey(popoverKey));
    await tester.timedDrag(
      find.byKey(popoverKey),
      const Offset(30, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(controller.isOpen, isTrue);
    expect(tester.getTopLeft(find.byKey(popoverKey)), rest);

    await tester.drag(find.byKey(popoverKey), const Offset(120, 0));
    await tester.pumpAndSettle();
    expect(controller.isOpen, isFalse);
  });

  for (final int ms in <int>[0, 100]) {
    testWidgets('onOpened and onClosed follow the ${ms}ms transitions', (
      WidgetTester tester,
    ) async {
      final List<String> log = <String>[];
      final AnchoredPopoverController controller = make();
      await tester.pumpWidget(
        page(
          popover(
            controller: controller,
            transitionDuration: Duration(milliseconds: ms),
            onShow: () => log.add('show'),
            onOpened: () => log.add('opened'),
            onDismiss: () => log.add('dismiss'),
            onClosed: () => log.add('closed'),
          ),
        ),
      );
      await open(tester, controller);
      expect(log, <String>['show', 'opened']);
      controller.hide();
      await tester.pumpAndSettle();
      expect(log, <String>['show', 'opened', 'dismiss', 'closed']);
    });
  }
}
