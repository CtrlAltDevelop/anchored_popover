import 'package:anchored_popover/anchored_popover.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const Key anchorKey = Key('anchor');
const Key popoverKey = Key('popover');
const Key innerKey = Key('inner');

Widget host(Widget popover, {Alignment alignment = Alignment.center}) =>
    MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: alignment,
          child: SizedBox(
            key: anchorKey,
            width: 100,
            height: 40,
            child: popover,
          ),
        ),
      ),
    );

Widget content() => const SizedBox(key: popoverKey, width: 80, height: 24);

void main() {
  group('flipHorizontal', () {
    PopoverLayoutDelegate delegate({bool flipHorizontal = true}) =>
        PopoverLayoutDelegate(
          anchorRect: const Rect.fromLTWH(700, 300, 90, 40),
          targetAnchor: Alignment.centerRight,
          followerAnchor: Alignment.centerLeft,
          offset: const Offset(8, 0),
          screenPadding: const EdgeInsets.all(8),
          flipHorizontal: flipHorizontal,
        );

    test('mirrors to the anchor left side when the right side overflows', () {
      final Offset position = delegate().getPositionForChild(
        const Size(800, 600),
        const Size(100, 40),
      );

      expect(position.dx, 592);
    });

    test('is clamped instead when flipHorizontal is off', () {
      final Offset position = delegate(
        flipHorizontal: false,
      ).getPositionForChild(const Size(800, 600), const Size(100, 40));

      expect(position.dx, 692);
    });

    test('does not flip into a side that does not fit either', () {
      final Offset position = delegate().getPositionForChild(
        const Size(800, 600),
        const Size(700, 40),
      );

      expect(position.dx, 92);
    });

    testWidgets('AnchoredPopover places a side popover on the roomier side', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        host(
          AnchoredPopover(
            targetAnchor: Alignment.centerRight,
            followerAnchor: Alignment.centerLeft,
            offset: const Offset(8, 0),
            flipHorizontal: true,
            popoverBuilder: (_, _) => content(),
            child: const Placeholder(),
          ),
          alignment: Alignment.centerRight,
        ),
      );

      await tester.longPress(find.byKey(anchorKey));
      await tester.pumpAndSettle();

      final double anchorLeft = tester.getRect(find.byKey(anchorKey)).left;
      expect(
        tester.getRect(find.byKey(popoverKey)).right,
        lessThanOrEqualTo(anchorLeft),
      );
    });
  });

  group('transitionStyle', () {
    Future<void> openMidway(
      WidgetTester tester,
      PopoverTransitionStyle style,
    ) async {
      // A fresh tree, so a second call in one test does not reuse the first.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        host(
          AnchoredPopover(
            transitionStyle: style,
            transitionDuration: const Duration(seconds: 1),
            popoverBuilder: (_, _) => content(),
            child: const Placeholder(),
          ),
        ),
      );
      await tester.longPress(find.byKey(anchorKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }

    double widthOnScreen(WidgetTester tester) =>
        tester.getRect(find.byKey(popoverKey)).width;

    int transitions(WidgetTester tester) =>
        find
            .ancestor(
              of: find.byKey(popoverKey),
              matching: find.byType(FadeTransition),
            )
            .evaluate()
            .length +
        find
            .ancestor(
              of: find.byKey(popoverKey),
              matching: find.byType(ScaleTransition),
            )
            .evaluate()
            .length;

    testWidgets('scale grows without fading', (WidgetTester tester) async {
      await openMidway(tester, PopoverTransitionStyle.scale);
      final int scaleOnly = transitions(tester);

      expect(widthOnScreen(tester), lessThan(80));
      await tester.pumpAndSettle();
      await openMidway(tester, PopoverTransitionStyle.fadeScale);
      expect(transitions(tester), scaleOnly + 1);
    });

    testWidgets('fade keeps full size while it fades', (
      WidgetTester tester,
    ) async {
      await openMidway(tester, PopoverTransitionStyle.fade);

      expect(widthOnScreen(tester), 80);
      final FadeTransition fade = tester.widget(
        find
            .ancestor(
              of: find.byKey(popoverKey),
              matching: find.byType(FadeTransition),
            )
            .first,
      );
      expect(fade.opacity.value, lessThan(1));
    });

    testWidgets('none shows it at full size with no transition widgets', (
      WidgetTester tester,
    ) async {
      await openMidway(tester, PopoverTransitionStyle.none);
      final int none = transitions(tester);

      expect(widthOnScreen(tester), 80);
      await tester.pumpAndSettle();
      await openMidway(tester, PopoverTransitionStyle.fade);
      expect(transitions(tester), none + 1);
    });

    testWidgets('transitionBuilder still wins over the style', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        host(
          AnchoredPopover(
            transitionStyle: PopoverTransitionStyle.none,
            transitionBuilder: (_, _, Widget child) =>
                Container(key: const Key('custom'), child: child),
            popoverBuilder: (_, _) => content(),
            child: const Placeholder(),
          ),
        ),
      );
      await tester.longPress(find.byKey(anchorKey));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('custom')), findsOneWidget);
    });
  });

  group('dismissOnFocusLost', () {
    Future<FocusNode> openFocused(
      WidgetTester tester, {
      required bool dismissOnFocusLost,
    }) async {
      final FocusNode outside = FocusNode();
      addTearDown(outside.dispose);
      final AnchoredPopoverController controller = AnchoredPopoverController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[
                Focus(focusNode: outside, child: const Text('outside')),
                AnchoredPopover(
                  controller: controller,
                  trigger: PopoverTrigger.manual,
                  autoDismiss: false,
                  dismissOnTapOutside: false,
                  autofocus: true,
                  dismissOnFocusLost: dismissOnFocusLost,
                  popoverBuilder: (_, _) => TextButton(
                    key: popoverKey,
                    onPressed: () {},
                    child: const Text('go'),
                  ),
                  child: const SizedBox(key: anchorKey, width: 50, height: 20),
                ),
              ],
            ),
          ),
        ),
      );
      controller.show();
      await tester.pumpAndSettle();
      return outside;
    }

    testWidgets('closes when focus moves out of the popover', (
      WidgetTester tester,
    ) async {
      final FocusNode outside = await openFocused(
        tester,
        dismissOnFocusLost: true,
      );
      expect(find.byKey(popoverKey), findsOneWidget);

      outside.requestFocus();
      await tester.pumpAndSettle();

      expect(find.byKey(popoverKey), findsNothing);
    });

    testWidgets('stays open by default', (WidgetTester tester) async {
      final FocusNode outside = await openFocused(
        tester,
        dismissOnFocusLost: false,
      );

      outside.requestFocus();
      await tester.pumpAndSettle();

      expect(find.byKey(popoverKey), findsOneWidget);
    });
  });

  group('dismissAnnouncement', () {
    final List<String> announced = <String>[];

    setUp(() {
      announced.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(SystemChannels.accessibility, (
            dynamic message,
          ) async {
            final Map<dynamic, dynamic> map = message as Map<dynamic, dynamic>;
            if (map['type'] == 'announce') {
              announced.add(
                (map['data'] as Map<dynamic, dynamic>)['message'] as String,
              );
            }
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(
            SystemChannels.accessibility,
            null,
          );
    });

    testWidgets('is announced once the popover closes', (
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
            dismissAnnouncement: 'Menu closed',
            popoverBuilder: (_, _) => content(),
            child: const Placeholder(),
          ),
        ),
      );

      controller.show();
      await tester.pumpAndSettle();
      expect(announced, isEmpty);

      controller.hide();
      await tester.pumpAndSettle();
      expect(announced, <String>['Menu closed']);
    });

    testWidgets('nothing is announced when it is not set', (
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
            popoverBuilder: (_, _) => content(),
            child: const Placeholder(),
          ),
        ),
      );

      controller.show();
      await tester.pumpAndSettle();
      controller.hide();
      await tester.pumpAndSettle();

      expect(announced, isEmpty);
    });
  });

  group('nested popovers', () {
    Future<(AnchoredPopoverController, AnchoredPopoverController)> openBoth(
      WidgetTester tester, {
      required bool closeNestedWithParent,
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
            dismissOnTapOutside: false,
            closeNestedWithParent: closeNestedWithParent,
            popoverBuilder: (_, _) => AnchoredPopover(
              controller: inner,
              trigger: PopoverTrigger.manual,
              autoDismiss: false,
              dismissOnTapOutside: false,
              popoverBuilder: (_, _) =>
                  const SizedBox(key: innerKey, width: 40, height: 20),
              child: const SizedBox(key: popoverKey, width: 80, height: 24),
            ),
            child: const Placeholder(),
          ),
        ),
      );
      outer.show();
      await tester.pumpAndSettle();
      inner.show();
      await tester.pumpAndSettle();
      return (outer, inner);
    }

    testWidgets('closing the parent closes the popovers opened from it', (
      WidgetTester tester,
    ) async {
      final (outer, inner) = await openBoth(
        tester,
        closeNestedWithParent: true,
      );
      expect(inner.isOpen, isTrue);

      outer.hide();
      await tester.pump(const Duration(milliseconds: 10));

      expect(inner.isOpen, isFalse);
    });

    testWidgets('closeNestedWithParent false leaves them to close themselves', (
      WidgetTester tester,
    ) async {
      final (outer, inner) = await openBoth(
        tester,
        closeNestedWithParent: false,
      );

      outer.hide();
      await tester.pump(const Duration(milliseconds: 10));

      expect(inner.isOpen, isTrue);
      await tester.pumpAndSettle();
    });
  });

  group('anchor relayout', () {
    testWidgets('an unmoved anchor does not relayout the popover', (
      WidgetTester tester,
    ) async {
      final GlobalKey<AnchoredPopoverState> key =
          GlobalKey<AnchoredPopoverState>();
      Widget app(Alignment alignment) => host(
        AnchoredPopover(
          key: key,
          autoDismiss: false,
          popoverBuilder: (_, _) => content(),
          child: const Placeholder(),
        ),
        alignment: alignment,
      );
      await tester.pumpWidget(app(Alignment.center));
      key.currentState!.show();
      await tester.pumpAndSettle();
      final int before = key.currentState!.debugAnchorRevision;

      tester.binding.handleMetricsChanged();
      await tester.pump();
      expect(key.currentState!.debugAnchorRevision, before);

      await tester.pumpWidget(app(Alignment.centerLeft));
      tester.binding.handleMetricsChanged();
      await tester.pump();
      expect(key.currentState!.debugAnchorRevision, before + 1);
    });
  });
}
