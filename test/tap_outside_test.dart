import 'package:anchored_popover/anchored_popover.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

const Key innerKey = Key('inner');
const Offset farCorner = Offset(5, 5);

/// Hit-testable, unlike a bare SizedBox, so taps on it are real taps.
Widget box(Key key, double width, double height) => ColoredBox(
  key: key,
  color: const Color(0xFF2196F3),
  child: SizedBox(width: width, height: height),
);

Future<void> openPlain(
  WidgetTester tester, {
  bool dismissOnTapOutside = true,
  Color? barrierColor,
  PopoverTrigger trigger = PopoverTrigger.manual,
  VoidCallback? onAnchorTap,
}) async {
  final AnchoredPopoverController controller = AnchoredPopoverController();
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    host(
      AnchoredPopover(
        controller: controller,
        trigger: trigger,
        autoDismiss: false,
        dismissOnTapOutside: dismissOnTapOutside,
        barrierColor: barrierColor,
        popoverBuilder: (_, _) => box(popoverKey, 80, 24),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onAnchorTap,
          child: const SizedBox.expand(),
        ),
      ),
    ),
  );
  controller.show();
  await tester.pumpAndSettle();
}

Future<(AnchoredPopoverController, AnchoredPopoverController)> openNested(
  WidgetTester tester, {
  bool outerDismissOnTapOutside = true,
  bool innerDismissOnTapOutside = true,
}) async {
  final AnchoredPopoverController outer = AnchoredPopoverController();
  final AnchoredPopoverController inner = AnchoredPopoverController();
  addTearDown(outer.dispose);
  addTearDown(inner.dispose);
  await tester.pumpWidget(
    host(
      AnchoredPopover(
        controller: outer,
        trigger: PopoverTrigger.manual,
        autoDismiss: false,
        dismissOnTapOutside: outerDismissOnTapOutside,
        popoverBuilder: (_, _) => AnchoredPopover(
          controller: inner,
          trigger: PopoverTrigger.manual,
          autoDismiss: false,
          dismissOnTapOutside: innerDismissOnTapOutside,
          popoverBuilder: (_, _) => box(innerKey, 40, 20),
          child: box(popoverKey, 80, 24),
        ),
        child: const SizedBox.expand(),
      ),
    ),
  );
  outer.show();
  await tester.pumpAndSettle();
  inner.show();
  await tester.pumpAndSettle();
  return (outer, inner);
}

void main() {
  group('tap outside', () {
    testWidgets('closes the popover', (WidgetTester tester) async {
      await openPlain(tester);
      await tester.tapAt(farCorner);
      await tester.pumpAndSettle();
      expect(find.byKey(popoverKey), findsNothing);
    });

    testWidgets('a tap on the popover itself does not close it', (
      WidgetTester tester,
    ) async {
      await openPlain(tester);
      await tester.tap(find.byKey(popoverKey));
      await tester.pumpAndSettle();
      expect(find.byKey(popoverKey), findsOneWidget);
    });

    testWidgets(
      'disabled with no scrim: taps reach the anchor, popover stays',
      (WidgetTester tester) async {
        int taps = 0;
        await openPlain(
          tester,
          dismissOnTapOutside: false,
          onAnchorTap: () => taps++,
        );
        await tester.tap(find.byKey(anchorKey), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(taps, 1);
        expect(find.byKey(popoverKey), findsOneWidget);
      },
    );

    testWidgets('disabled with a scrim: barrier absorbs taps, popover stays', (
      WidgetTester tester,
    ) async {
      int taps = 0;
      await openPlain(
        tester,
        dismissOnTapOutside: false,
        barrierColor: const Color(0x80000000),
        onAnchorTap: () => taps++,
      );
      await tester.tapAt(farCorner);
      await tester.tap(find.byKey(anchorKey), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(taps, 0);
      expect(find.byKey(popoverKey), findsOneWidget);
    });

    testWidgets('hover trigger lays no dismissing barrier', (
      WidgetTester tester,
    ) async {
      await openPlain(tester, trigger: PopoverTrigger.hover);
      await tester.tapAt(farCorner);
      await tester.pumpAndSettle();
      expect(find.byKey(popoverKey), findsOneWidget);
    });

    testWidgets('a tap during the exit transition is harmless', (
      WidgetTester tester,
    ) async {
      final AnchoredPopoverController controller = AnchoredPopoverController();
      addTearDown(controller.dispose);
      int dismissed = 0;
      await tester.pumpWidget(
        host(
          AnchoredPopover(
            controller: controller,
            trigger: PopoverTrigger.manual,
            autoDismiss: false,
            onDismiss: () => dismissed++,
            popoverBuilder: (_, _) => box(popoverKey, 80, 24),
            child: const SizedBox.expand(),
          ),
        ),
      );
      controller.show();
      await tester.pumpAndSettle();
      await tester.tapAt(farCorner);
      await tester.pump(const Duration(milliseconds: 10));
      await tester.tapAt(farCorner);
      await tester.pumpAndSettle();
      expect(find.byKey(popoverKey), findsNothing);
      expect(dismissed, 1);
    });

    testWidgets('can reopen and dismiss again after an outside tap', (
      WidgetTester tester,
    ) async {
      final AnchoredPopoverController controller = AnchoredPopoverController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        host(
          AnchoredPopover(
            controller: controller,
            trigger: PopoverTrigger.manual,
            autoDismiss: false,
            popoverBuilder: (_, _) => box(popoverKey, 80, 24),
            child: const SizedBox.expand(),
          ),
        ),
      );
      for (int i = 0; i < 2; i++) {
        controller.show();
        await tester.pumpAndSettle();
        expect(find.byKey(popoverKey), findsOneWidget);
        await tester.tapAt(farCorner);
        await tester.pumpAndSettle();
        expect(find.byKey(popoverKey), findsNothing);
        expect(controller.isOpen, isFalse);
      }
    });
  });

  group('tap outside, nested', () {
    testWidgets('an outside tap closes only the innermost popover', (
      WidgetTester tester,
    ) async {
      final (outer, inner) = await openNested(tester);
      await tester.tapAt(farCorner);
      await tester.pumpAndSettle();
      expect(inner.isOpen, isFalse);
      expect(outer.isOpen, isTrue);
      await tester.tapAt(farCorner);
      await tester.pumpAndSettle();
      expect(outer.isOpen, isFalse);
    });

    testWidgets('a tap inside the inner popover closes neither', (
      WidgetTester tester,
    ) async {
      final (outer, inner) = await openNested(tester);
      await tester.tap(find.byKey(innerKey));
      await tester.pumpAndSettle();
      expect(inner.isOpen, isTrue);
      expect(outer.isOpen, isTrue);
    });

    testWidgets('a tap on the outer popover closes the inner one only', (
      WidgetTester tester,
    ) async {
      final (outer, inner) = await openNested(tester);
      // The inner barrier covers the outer popover, so the tap lands on it.
      await tester.tap(find.byKey(popoverKey), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(inner.isOpen, isFalse);
      expect(outer.isOpen, isTrue);
    });

    testWidgets(
      'inner barrier disabled: outer still dismisses on outside tap',
      (WidgetTester tester) async {
        final (outer, inner) = await openNested(
          tester,
          innerDismissOnTapOutside: false,
        );
        await tester.tapAt(farCorner);
        await tester.pumpAndSettle();
        expect(outer.isOpen, isFalse);
        // The parent closing takes its nested popover with it.
        expect(inner.isOpen, isFalse);
      },
    );

    testWidgets(
      'outer barrier disabled: inner outside tap still closes inner',
      (WidgetTester tester) async {
        final (outer, inner) = await openNested(
          tester,
          outerDismissOnTapOutside: false,
        );
        await tester.tapAt(farCorner);
        await tester.pumpAndSettle();
        expect(inner.isOpen, isFalse);
        expect(outer.isOpen, isTrue);
      },
    );

    testWidgets('both barriers disabled: nothing closes', (
      WidgetTester tester,
    ) async {
      final (outer, inner) = await openNested(
        tester,
        outerDismissOnTapOutside: false,
        innerDismissOnTapOutside: false,
      );
      await tester.tapAt(farCorner);
      await tester.pumpAndSettle();
      expect(inner.isOpen, isTrue);
      expect(outer.isOpen, isTrue);
    });
  });
}
