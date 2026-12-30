import 'dart:ui' show SemanticsAction;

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

/// An 800x600 page with a 100x40 anchor at (300, 300).
Widget page(Widget popover, {TextDirection direction = TextDirection.ltr}) =>
    MaterialApp(
      home: Directionality(
        textDirection: direction,
        child: Material(
          child: Stack(
            children: <Widget>[
              Positioned(
                key: anchorKey,
                left: 300,
                top: 300,
                width: 100,
                height: 40,
                child: popover,
              ),
            ],
          ),
        ),
      ),
    );

AnchoredPopover popover({
  AnchoredPopoverController? controller,
  PopoverTrigger trigger = PopoverTrigger.manual,
  PopoverPlacement? placement,
  AnchoredPopoverTheme? style,
  Duration? longPressDuration,
  bool hoverLongPress = false,
  bool openOnContextMenuKey = false,
  bool dismissOnTapInside = false,
  bool autoDismiss = false,
  Object? group,
  void Function(PopoverCloseCause)? onDismissedBecause,
  Widget Function(BuildContext, bool, Widget)? anchorBuilder,
  Widget content = card,
  Widget child = const SizedBox.expand(),
}) => AnchoredPopover(
  controller: controller,
  trigger: trigger,
  placement: placement,
  style: style,
  longPressDuration: longPressDuration,
  hoverLongPress: hoverLongPress,
  openOnContextMenuKey: openOnContextMenuKey,
  dismissOnTapInside: dismissOnTapInside,
  autoDismiss: autoDismiss,
  group: group,
  onDismissedBecause: onDismissedBecause,
  anchorBuilder: anchorBuilder,
  popoverBuilder: (_, _) => content,
  child: child,
);

Future<void> open(WidgetTester tester, AnchoredPopoverController c) async {
  c.show();
  await tester.pumpAndSettle();
}

Rect surface(WidgetTester tester) =>
    tester.getRect(find.byType(PopoverSurface));

void main() {
  testWidgets('placement puts the popover on each side', (tester) async {
    final c = make();
    Future<Rect> at(PopoverPlacement placement, [TextDirection? d]) async {
      await tester.pumpWidget(
        page(
          popover(controller: c, placement: placement),
          direction: d ?? TextDirection.ltr,
        ),
      );
      await open(tester, c);
      return surface(tester);
    }

    expect((await at(PopoverPlacement.above())).bottom, 292);
    expect((await at(PopoverPlacement.below(gap: 4))).top, 344);
    expect((await at(PopoverPlacement.below(align: -1))).left, 300);
    expect((await at(PopoverPlacement.before())).right, 292);
    expect((await at(PopoverPlacement.after())).left, 408);
    expect((await at(PopoverPlacement.before(), TextDirection.rtl)).left, 408);
    expect(
      (await at(PopoverPlacement.below(align: -1), TextDirection.rtl)).right,
      400,
    );
  });

  testWidgets('maybeOf reaches the popover from its content', (tester) async {
    final c = make();
    await tester.pumpWidget(
      page(
        popover(
          controller: c,
          content: Builder(
            builder: (context) => TextButton(
              onPressed: () => AnchoredPopover.maybeOf(context)!.hide(),
              child: const Text('done'),
            ),
          ),
        ),
      ),
    );
    await open(tester, c);
    await tester.tap(find.text('done'));
    await tester.pumpAndSettle();
    expect(c.isOpen, isFalse);
  });

  testWidgets('hideAll closes all, or one group', (tester) async {
    final a = make();
    final b = make();
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: <Widget>[
            popover(controller: a, group: 'a', child: const Text('a')),
            popover(controller: b, child: const Text('b')),
          ],
        ),
      ),
    );
    await open(tester, a);
    await open(tester, b);
    AnchoredPopover.hideAll(group: 'a');
    expect((a.isOpen, b.isOpen), (false, true));
    AnchoredPopover.hideAll();
    expect(b.isOpen, isFalse);
  });

  testWidgets('anchorBuilder follows the open state', (tester) async {
    final c = make();
    await tester.pumpWidget(
      page(
        popover(
          controller: c,
          anchorBuilder: (_, isOpen, child) => Text(isOpen ? 'open' : 'closed'),
        ),
      ),
    );
    expect(find.text('closed'), findsOneWidget);
    await open(tester, c);
    expect(find.text('open'), findsOneWidget);
    c.hide();
    await tester.pumpAndSettle();
    expect(find.text('closed'), findsOneWidget);
  });

  testWidgets('onDismissedBecause names the cause', (tester) async {
    final c = make();
    final causes = <PopoverCloseCause>[];
    await tester.pumpWidget(
      page(
        popover(
          controller: c,
          autoDismiss: true,
          onDismissedBecause: causes.add,
        ),
      ),
    );
    await open(tester, c);
    c.hide();
    await open(tester, c);
    await tester.tapAt(const Offset(10, 10));
    await open(tester, c);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await open(tester, c);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(causes, <PopoverCloseCause>[
      PopoverCloseCause.code,
      PopoverCloseCause.tapOutside,
      PopoverCloseCause.escape,
      PopoverCloseCause.timeout,
    ]);
  });

  testWidgets('style overrides the theme for one popover', (tester) async {
    final c = make();
    await tester.pumpWidget(
      page(
        popover(
          controller: c,
          autoDismiss: true,
          style: const AnchoredPopoverTheme(
            backgroundColor: Colors.red,
            padding: EdgeInsets.all(20),
            showDuration: Duration(seconds: 1),
          ),
        ),
      ),
    );
    await open(tester, c);
    expect(surface(tester).size, const Size(120, 80));
    final material = tester.widget<Material>(
      find.descendant(
        of: find.byType(PopoverSurface),
        matching: find.byType(Material),
      ),
    );
    expect(material.color, Colors.red);
    await tester.pump(const Duration(seconds: 1));
    expect(c.isOpen, isFalse);
  });

  testWidgets('useRootOverlay escapes a nested overlay', (tester) async {
    for (final bool root in <bool>[false, true]) {
      final c = make();
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          home: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 200,
              height: 100,
              child: Overlay(
                initialEntries: <OverlayEntry>[
                  OverlayEntry(
                    builder: (_) => Align(
                      alignment: Alignment.bottomCenter,
                      child: AnchoredPopover(
                        controller: c,
                        useRootOverlay: root,
                        autoDismiss: false,
                        flip: false,
                        placement: PopoverPlacement.below(),
                        popoverBuilder: (_, _) => card,
                        child: const SizedBox(width: 100, height: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await open(tester, c);
      expect(surface(tester).top > 100, root);
    }
  });

  testWidgets('longPressDuration changes how long to hold', (tester) async {
    final c = make();
    Future<bool> held(Duration wanted, Duration hold) async {
      await tester.pumpWidget(
        page(
          popover(
            controller: c,
            trigger: PopoverTrigger.longPress,
            longPressDuration: wanted,
          ),
        ),
      );
      final gesture = await tester.startGesture(const Offset(350, 320));
      await tester.pump(hold);
      final bool opened = c.isOpen;
      await gesture.up();
      c.hide();
      await tester.pumpAndSettle();
      return opened;
    }

    const short = Duration(milliseconds: 150);
    const long = Duration(seconds: 1);
    expect(await held(short, const Duration(milliseconds: 200)), isTrue);
    // The same recogniser, given a new duration.
    expect(await held(long, const Duration(milliseconds: 700)), isFalse);
    expect(await held(long, const Duration(milliseconds: 1100)), isTrue);
  });

  testWidgets('longPressDuration keeps the screen reader long press', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final c = make();
    await tester.pumpWidget(
      page(
        popover(
          controller: c,
          trigger: PopoverTrigger.longPress,
          longPressDuration: const Duration(seconds: 1),
          child: const Text('row'),
        ),
      ),
    );
    final node = tester.getSemantics(find.text('row'));
    expect(
      node.getSemanticsData().hasAction(SemanticsAction.longPress),
      isTrue,
    );
    node.owner!.performAction(node.id, SemanticsAction.longPress);
    expect(c.isOpen, isTrue);
    semantics.dispose();
  });

  testWidgets('hoverLongPress opens a hover popover by touch', (tester) async {
    final c = make();
    await tester.pumpWidget(
      page(
        popover(
          controller: c,
          trigger: PopoverTrigger.hover,
          hoverLongPress: true,
        ),
      ),
    );
    await tester.longPressAt(const Offset(350, 320));
    await tester.pumpAndSettle();
    expect(c.isOpen, isTrue);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(c.isOpen, isFalse);
  });

  testWidgets('openOnContextMenuKey opens from the keyboard', (tester) async {
    final c = make();
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      page(
        popover(
          controller: c,
          openOnContextMenuKey: true,
          child: TextButton(
            focusNode: focus,
            onPressed: () {},
            child: const Text('row'),
          ),
        ),
      ),
    );
    focus.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.f10);
    expect(c.isOpen, isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    expect(c.isOpen, isTrue);
    c.hide();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.f10);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(c.isOpen, isTrue);
  });

  testWidgets('dismissOnTapInside closes, but not from a button', (
    tester,
  ) async {
    final c = make();
    int pressed = 0;
    await tester.pumpWidget(
      page(
        popover(
          controller: c,
          dismissOnTapInside: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Text('text'),
              TextButton(
                onPressed: () => pressed++,
                child: const Text('button'),
              ),
            ],
          ),
        ),
      ),
    );
    await open(tester, c);
    await tester.tap(find.text('button'));
    expect((pressed, c.isOpen), (1, true));
    await tester.tap(find.text('text'));
    expect(c.isOpen, isFalse);
  });

  testWidgets('PopoverMenu closes before running the action', (tester) async {
    final c = make();
    final log = <bool>[];
    await tester.pumpWidget(
      page(
        popover(
          controller: c,
          content: PopoverMenu(
            items: <PopoverMenuItem>[
              PopoverMenuItem(
                label: 'Rename',
                icon: Icons.edit,
                onSelected: () => log.add(c.isOpen),
              ),
              const PopoverMenuItem(label: 'Paste', onSelected: null),
              PopoverMenuItem(
                label: 'Delete',
                isDestructive: true,
                onSelected: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await open(tester, c);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Paste'));
    expect(c.isOpen, isTrue);
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();
    expect(log, <bool>[false]);
  });

  testWidgets('PopoverMenu scrolls and wraps instead of overflowing', (
    tester,
  ) async {
    final c = make();
    await tester.pumpWidget(
      page(
        popover(
          controller: c,
          content: PopoverMenu(
            items: <PopoverMenuItem>[
              PopoverMenuItem(label: 'very long ' * 30, onSelected: () {}),
              for (int i = 0; i < 30; i++)
                PopoverMenuItem(label: 'item $i', onSelected: () {}),
            ],
          ),
        ),
      ),
    );
    await open(tester, c);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('item 29'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('item 29'));
    await tester.pumpAndSettle();
    expect(c.isOpen, isFalse);
  });

  testWidgets('the scale transition does not repaint the content', (
    tester,
  ) async {
    final c = make();
    int paints = 0;
    await tester.pumpWidget(
      page(
        popover(
          controller: c,
          content: CustomPaint(
            size: const Size(80, 40),
            painter: _Counter(() => paints++),
          ),
        ),
      ),
    );
    c.show();
    for (int frame = 0; frame < 12; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    // Without the boundary there is one paint per frame of the entrance.
    expect(paints, 1);
  });
}

class _Counter extends CustomPainter {
  _Counter(this.onPaint);

  final VoidCallback onPaint;

  @override
  void paint(Canvas canvas, Size size) => onPaint();

  @override
  bool shouldRepaint(_Counter oldDelegate) => false;
}
