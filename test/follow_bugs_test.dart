import 'package:anchored_popover/anchored_popover.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

Widget page(Widget popover, {ValueNotifier<double>? top}) => MaterialApp(
  home: Scaffold(
    body: ValueListenableBuilder<double>(
      valueListenable: top ?? ValueNotifier<double>(300),
      builder: (_, double y, _) => Stack(
        children: <Widget>[
          Positioned(left: 300, top: y, width: 100, height: 40, child: popover),
        ],
      ),
    ),
  ),
);

const Widget card = SizedBox(key: popoverKey, width: 80, height: 40);

void main() {
  testWidgets('keyboard opening under a Scaffold body moves the popover', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 600);
    addTearDown(tester.view.reset);
    final AnchoredPopoverController controller = AnchoredPopoverController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      page(
        AnchoredPopover(
          controller: controller,
          autoDismiss: false,
          decorate: false,
          targetAnchor: Alignment.bottomCenter,
          followerAnchor: Alignment.topCenter,
          offset: Offset.zero,
          popoverBuilder: (_, _) => card,
          child: const SizedBox.expand(),
        ),
      ),
    );
    controller.show();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(popoverKey)).dy, 340);

    tester.view.viewInsets = const FakeViewPadding(bottom: 250);
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(find.byKey(popoverKey)).dy,
      lessThanOrEqualTo(350),
    );
  });

  testWidgets('every-frame follow schedules the frame it needs', (
    WidgetTester tester,
  ) async {
    final ValueNotifier<double> top = ValueNotifier<double>(300);
    final AnchoredPopoverController controller = AnchoredPopoverController();
    addTearDown(controller.dispose);
    addTearDown(top.dispose);
    await tester.pumpWidget(
      page(
        top: top,
        AnchoredPopover(
          controller: controller,
          autoDismiss: false,
          followAnchorEveryFrame: true,
          popoverBuilder: (_, _) => card,
          child: const SizedBox.expand(),
        ),
      ),
    );
    controller.show();
    await tester.pumpAndSettle();
    final double before = tester.getTopLeft(find.byKey(popoverKey)).dy;

    top.value = 200;
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(popoverKey)).dy, before - 100);
  });

  Future<double?> arrowOpacityMidway(
    WidgetTester tester, {
    PopoverTransitionStyle style = PopoverTransitionStyle.fadeScale,
    PopoverTransitionBuilder? builder,
  }) async {
    final AnchoredPopoverController controller = AnchoredPopoverController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      page(
        AnchoredPopover(
          controller: controller,
          autoDismiss: false,
          showArrow: true,
          transitionStyle: style,
          transitionBuilder: builder,
          transitionDuration: const Duration(milliseconds: 200),
          popoverBuilder: (_, _) => card,
          child: const SizedBox.expand(),
        ),
      ),
    );
    controller.show();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final Iterable<FadeTransition> fades = tester.widgetList<FadeTransition>(
      find.ancestor(
        of: find.byWidgetPredicate(
          (Widget w) => w.runtimeType.toString() == 'PopoverArrow',
        ),
        matching: find.byWidgetPredicate(
          (Widget w) => w is FadeTransition && w.opacity.value < 1,
        ),
      ),
    );
    return fades.isEmpty ? null : fades.first.opacity.value;
  }

  for (final PopoverTransitionStyle style in <PopoverTransitionStyle>[
    PopoverTransitionStyle.none,
    PopoverTransitionStyle.scale,
  ]) {
    testWidgets('the arrow does not fade under ${style.name}', (
      WidgetTester tester,
    ) async {
      expect(await arrowOpacityMidway(tester, style: style), isNull);
    });
  }

  testWidgets('the arrow does not fade under a custom transition', (
    WidgetTester tester,
  ) async {
    expect(
      await arrowOpacityMidway(tester, builder: (_, _, Widget child) => child),
      isNull,
    );
  });
}
