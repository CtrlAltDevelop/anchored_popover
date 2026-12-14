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

  setUp(PopoverLayoutDelegate.debugResetCache);

  test('identical inputs from a new delegate reuse the cached position', () {
    final Offset first = delegate().getPositionForChild(screen, popover);
    final Offset second = delegate().getPositionForChild(screen, popover);

    expect(second, first);
    expect(PopoverLayoutDelegate.debugCacheMisses, 1);
    expect(PopoverLayoutDelegate.debugCacheHits, 1);
  });

  test('identical inputs reuse the cached constraints', () {
    final BoxConstraints box = BoxConstraints.tight(screen);
    final BoxConstraints first = delegate(
      matchAnchorWidth: true,
    ).getConstraintsForChild(box);
    final BoxConstraints second = delegate(
      matchAnchorWidth: true,
    ).getConstraintsForChild(box);

    expect(second, first);
    expect(PopoverLayoutDelegate.debugCacheHits, 1);
  });

  group('a changed input is a miss, and the answer follows it', () {
    void expectMiss(
      PopoverLayoutDelegate changed, {
      Size screenSize = screen,
      Size childSize = popover,
    }) {
      delegate().getPositionForChild(screen, popover);
      final Offset got = changed.getPositionForChild(screenSize, childSize);

      expect(PopoverLayoutDelegate.debugCacheHits, 0);
      expect(PopoverLayoutDelegate.debugCacheMisses, 2);
      // The cached value is only ever what an uncached delegate computes.
      PopoverLayoutDelegate.debugResetCache();
      expect(got, changed.getPositionForChild(screenSize, childSize));
    }

    test('anchor rect', () {
      expectMiss(delegate(anchorRect: anchor.shift(const Offset(10, 0))));
    });
    test('popover size', () {
      expectMiss(delegate(), childSize: const Size(120, 40));
    });
    test('screen size', () {
      expectMiss(delegate(), screenSize: const Size(400, 600));
    });
    test('target anchor', () {
      expectMiss(delegate(targetAnchor: Alignment.topCenter));
    });
    test('offset', () {
      expectMiss(delegate(offset: const Offset(0, 12)));
    });
    test('flip', () {
      expectMiss(delegate(flip: false));
    });
  });

  test('the flip result is not served for an input that flips differently', () {
    // Near the bottom edge the popover flips above; near the top it does not.
    final Offset low = delegate(
      anchorRect: const Rect.fromLTWH(300, 540, 100, 40),
    ).getPositionForChild(screen, popover);
    final Offset high = delegate().getPositionForChild(screen, popover);

    expect(low.dy, lessThan(540));
    expect(high.dy, 348);
  });

  test('the cache stays small', () {
    for (int i = 0; i < 100; i++) {
      delegate(
        anchorRect: anchor.shift(Offset(i.toDouble(), 0)),
      ).getPositionForChild(screen, popover);
    }

    expect(PopoverLayoutDelegate.debugCacheSize, lessThanOrEqualTo(16));
  });

  test('the oldest entry is evicted first, a recently used one is kept', () {
    final Rect keep = anchor;
    delegate(anchorRect: keep).getPositionForChild(screen, popover);
    for (int i = 1; i < 40; i++) {
      delegate(
        anchorRect: anchor.shift(Offset(i.toDouble(), 0)),
      ).getPositionForChild(screen, popover);
      delegate(anchorRect: keep).getPositionForChild(screen, popover);
    }

    final int hitsBefore = PopoverLayoutDelegate.debugCacheHits;
    delegate(anchorRect: keep).getPositionForChild(screen, popover);
    expect(PopoverLayoutDelegate.debugCacheHits, hitsBefore + 1);
  });

  testWidgets('returning to an earlier screen size reuses its placement', (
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

    tester.view.physicalSize = const Size(600, 800);
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(800, 600);
    await tester.pumpAndSettle();
    final int hitsBefore = PopoverLayoutDelegate.debugCacheHits;

    // Back at a size already laid out, the new delegate's answer is reused.
    tester.view.physicalSize = const Size(600, 800);
    await tester.pumpAndSettle();
    expect(PopoverLayoutDelegate.debugCacheHits, greaterThan(hitsBefore));
  });
}
