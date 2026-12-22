import 'package:anchored_popover/anchored_popover.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const Size screen = Size(800, 600);
  const Size popover = Size(100, 40);
  const Rect anchor = Rect.fromLTWH(300, 300, 100, 40);

  PopoverLayoutDelegate delegate({
    Rect anchorRect = anchor,
    Alignment targetAnchor = Alignment.bottomCenter,
    Offset offset = const Offset(0, 8),
    bool flip = true,
    bool matchAnchorWidth = false,
  }) => PopoverLayoutDelegate(
    anchorRect: anchorRect,
    targetAnchor: targetAnchor,
    followerAnchor: Alignment.topCenter,
    offset: offset,
    screenPadding: const EdgeInsets.all(8),
    flip: flip,
    matchAnchorWidth: matchAnchorWidth,
  );

  group('a changed input changes the answer', () {
    void expectChange(
      PopoverLayoutDelegate changed, {
      Size screenSize = screen,
      Size childSize = popover,
    }) {
      final Offset before = delegate().getPositionForChild(screen, popover);

      expect(changed.getPositionForChild(screenSize, childSize), isNot(before));
    }

    test('anchor rect', () {
      expectChange(delegate(anchorRect: anchor.shift(const Offset(10, 0))));
    });
    test('popover size', () {
      expectChange(delegate(), childSize: const Size(120, 40));
    });
    test('screen size', () {
      expectChange(delegate(), screenSize: const Size(400, 340));
    });
    test('target anchor', () {
      expectChange(delegate(targetAnchor: Alignment.topCenter));
    });
    test('offset', () {
      expectChange(delegate(offset: const Offset(0, 12)));
    });
  });

  test('an input that flips differently is placed differently', () {
    // Near the bottom edge the popover flips above; near the top it does not.
    final Offset low = delegate(
      anchorRect: const Rect.fromLTWH(300, 540, 100, 40),
    ).getPositionForChild(screen, popover);
    final Offset high = delegate().getPositionForChild(screen, popover);

    expect(low.dy, lessThan(540));
    expect(high.dy, 348);
  });

  testWidgets('returning to an earlier screen size restores the placement', (
    WidgetTester tester,
  ) async {
    final AnchoredPopoverController controller = AnchoredPopoverController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            child: SizedBox(
              width: 100,
              height: 40,
              child: AnchoredPopover(
                controller: controller,
                autoDismiss: false,
                popoverBuilder: (_, _) => const SizedBox(width: 80, height: 24),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    );
    controller.show();
    await tester.pumpAndSettle();
    addTearDown(tester.view.resetPhysicalSize);

    final Finder card = find.byType(PopoverSurface);

    tester.view.physicalSize = const Size(600, 800);
    await tester.pumpAndSettle();
    final Offset first = tester.getTopLeft(card);
    tester.view.physicalSize = const Size(800, 600);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(card), isNot(first));

    tester.view.physicalSize = const Size(600, 800);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(card), first);
  });
}
