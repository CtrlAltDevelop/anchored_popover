import 'dart:ui';

import 'package:anchored_popover/anchored_popover.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const Widget card = SizedBox(key: popoverKey, width: 80, height: 40);

AnchoredPopoverController make() {
  final AnchoredPopoverController c = AnchoredPopoverController();
  addTearDown(c.dispose);
  return c;
}

void main() {
  testWidgets('closing from onShow leaves no barrier behind', (tester) async {
    final controller = make();
    int taps = 0;
    int closed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              TextButton(onPressed: () => taps++, child: const Text('under')),
              AnchoredPopover(
                controller: controller,
                onShow: controller.hide,
                onClosed: () => closed++,
                popoverBuilder: (_, _) => card,
                child: const SizedBox(width: 100, height: 40),
              ),
            ],
          ),
        ),
      ),
    );
    controller.show();
    await tester.pumpAndSettle();
    expect(find.byKey(popoverKey), findsNothing);
    expect(closed, 1);
    await tester.tap(find.text('under'));
    expect(taps, 1);
  });

  testWidgets('swapping controllers opens and closes outside build', (
    tester,
  ) async {
    final closedOne = make();
    final openOne = AnchoredPopoverController.open();
    addTearDown(openOne.dispose);
    int shows = 0;
    Widget build(AnchoredPopoverController c) => host(
      StatefulBuilder(
        builder: (context, setState) => AnchoredPopover(
          controller: c,
          autoDismiss: false,
          // Rebuilding the parent from these is what people do.
          onShow: () => setState(() => shows++),
          onDismiss: () => setState(() {}),
          popoverBuilder: (_, _) => card,
          child: const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpWidget(build(closedOne));
    await tester.pumpWidget(build(openOne));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(popoverKey), findsOneWidget);
    expect(shows, 1);
    await tester.pumpWidget(build(closedOne));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(popoverKey), findsNothing);
  });

  testWidgets('an anchor animated out of view closes with no transition', (
    tester,
  ) async {
    final controller = make();
    Widget build(double left) => MaterialApp(
      home: Stack(
        children: <Widget>[
          Positioned(
            left: left,
            top: 100,
            child: AnchoredPopover(
              controller: controller,
              autoDismiss: false,
              followAnchorEveryFrame: true,
              transitionDuration: Duration.zero,
              reverseTransitionDuration: Duration.zero,
              popoverBuilder: (_, _) => card,
              child: const SizedBox(width: 100, height: 40),
            ),
          ),
        ],
      ),
    );
    await tester.pumpWidget(build(100));
    controller.show();
    await tester.pumpAndSettle();
    await tester.pumpWidget(build(-500));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(controller.isOpen, isFalse);
    expect(find.byKey(popoverKey), findsNothing);
  });

  testWidgets('focus that moved elsewhere is not pulled back', (tester) async {
    final controller = make();
    final before = FocusNode();
    final other = FocusNode();
    addTearDown(before.dispose);
    addTearDown(other.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              TextField(focusNode: before),
              TextField(focusNode: other),
              AnchoredPopover(
                controller: controller,
                autoDismiss: false,
                autofocus: true,
                dismissOnFocusLost: true,
                dismissOnTapOutside: false,
                popoverBuilder: (_, _) =>
                    TextButton(onPressed: () {}, child: const Text('in')),
                child: const SizedBox(width: 100, height: 40),
              ),
            ],
          ),
        ),
      ),
    );
    before.requestFocus();
    await tester.pump();
    controller.show();
    await tester.pumpAndSettle();
    other.requestFocus();
    await tester.pumpAndSettle();
    expect(controller.isOpen, isFalse);
    expect(other.hasFocus, isTrue);
  });

  testWidgets('pauseAutoDismissOnHover false holds under the hover trigger', (
    tester,
  ) async {
    final controller = make();
    await tester.pumpWidget(
      host(
        AnchoredPopover(
          controller: controller,
          trigger: PopoverTrigger.hover,
          pauseAutoDismissOnHover: false,
          popoverBuilder: (_, _) => card,
          child: const SizedBox.expand(),
        ),
      ),
    );
    controller.show();
    await tester.pumpAndSettle();
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.byKey(popoverKey)));
    await tester.pump();
    controller.show();
    await tester.pump(const Duration(seconds: 4));
    expect(controller.isOpen, isFalse);
  });

  testWidgets('escape leaves a popover under a dialog alone', (tester) async {
    final controller = make();
    await tester.pumpWidget(
      host(
        AnchoredPopover(
          controller: controller,
          autoDismiss: false,
          dismissOnTapOutside: false,
          popoverBuilder: (_, _) => card,
          child: const SizedBox.expand(),
        ),
      ),
    );
    controller.show();
    await tester.pumpAndSettle();
    showDialog<void>(
      context: tester.element(find.byKey(anchorKey)),
      builder: (_) => const AlertDialog(title: Text('dialog')),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('dialog'), findsNothing);
    expect(controller.isOpen, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(controller.isOpen, isFalse);
  });

  testWidgets('escape under a root dialog, from a nested navigator', (
    tester,
  ) async {
    final controller = make();
    await tester.pumpWidget(
      MaterialApp(
        home: Navigator(
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              body: AnchoredPopover(
                controller: controller,
                autoDismiss: false,
                dismissOnTapOutside: false,
                popoverBuilder: (_, _) => card,
                child: const Text('row'),
              ),
            ),
          ),
        ),
      ),
    );
    controller.show();
    await tester.pumpAndSettle();
    showDialog<void>(
      context: tester.element(find.text('row')),
      builder: (_) => const AlertDialog(title: Text('dialog')),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('dialog'), findsNothing);
    expect(controller.isOpen, isTrue);
  });

  testWidgets('dismissOnScroll survives the keyboard opening', (tester) async {
    final controller = make();
    await tester.pumpWidget(
      host(
        AnchoredPopover(
          controller: controller,
          autoDismiss: false,
          dismissOnScroll: true,
          popoverBuilder: (_, _) => card,
          child: const SizedBox.expand(),
        ),
      ),
    );
    controller.show();
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.reset);
    await tester.pumpAndSettle();
    expect(controller.isOpen, isTrue);
  });

  testWidgets('the arrow follows a horizontal flip', (tester) async {
    final controller = make();
    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          children: <Widget>[
            // Hugging the right edge: bottomRight + topLeft cannot fit.
            Positioned(
              key: anchorKey,
              left: 600,
              top: 100,
              child: AnchoredPopover(
                controller: controller,
                autoDismiss: false,
                showArrow: true,
                flipHorizontal: true,
                targetAnchor: Alignment.bottomRight,
                followerAnchor: Alignment.topLeft,
                offset: const Offset(0, 8),
                popoverBuilder: (_, _) =>
                    const SizedBox(key: popoverKey, width: 150, height: 40),
                child: const SizedBox(width: 160, height: 40),
              ),
            ),
          ],
        ),
      ),
    );
    controller.show();
    await tester.pumpAndSettle();
    final Finder arrow = find.byWidgetPredicate(
      (w) => w.runtimeType.toString() == 'PopoverArrow',
    );
    final Rect up = tester.getRect(arrow.first);
    // Flipped to end at the anchor's left edge, so the arrow is at that end.
    expect(up.center.dx, lessThan(640));
  });
}
