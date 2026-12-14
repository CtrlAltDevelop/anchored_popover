import 'package:anchored_popover/anchored_popover.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

Future<void> open(WidgetTester tester, {required bool arrows}) async {
  final AnchoredPopoverController controller = AnchoredPopoverController();
  await tester.pumpWidget(
    host(
      AnchoredPopover(
        controller: controller,
        autofocus: true,
        arrowKeyNavigation: arrows,
        popoverBuilder: (_, _) => Column(
          mainAxisSize: MainAxisSize.min,
          children: const <Widget>[
            TextButton(key: Key('a'), onPressed: _noop, child: Text('A')),
            TextButton(key: Key('b'), onPressed: _noop, child: Text('B')),
            TextButton(key: Key('c'), onPressed: _noop, child: Text('C')),
          ],
        ),
        child: const SizedBox.expand(),
      ),
    ),
  );
  controller.show();
  await tester.pumpAndSettle();
}

void _noop() {}

bool focused(WidgetTester tester, String key) {
  final BuildContext? primary = FocusManager.instance.primaryFocus?.context;
  return primary != null &&
      find
          .descendant(
            of: find.byKey(Key(key)),
            matching: find.byWidgetPredicate(
              (Widget w) => w is Focus && w == primary.widget,
            ),
          )
          .evaluate()
          .isNotEmpty;
}

Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pump();
}

void main() {
  testWidgets('arrow keys move focus and wrap around at the ends', (
    WidgetTester tester,
  ) async {
    await open(tester, arrows: true);
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(focused(tester, 'a'), isTrue);
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(focused(tester, 'b'), isTrue);
    await press(tester, LogicalKeyboardKey.arrowUp);
    await press(tester, LogicalKeyboardKey.arrowUp);
    expect(focused(tester, 'c'), isTrue);
    await press(tester, LogicalKeyboardKey.arrowDown);
    expect(focused(tester, 'a'), isTrue);
  });

  testWidgets('home and end jump to the first and last item', (
    WidgetTester tester,
  ) async {
    await open(tester, arrows: true);
    await press(tester, LogicalKeyboardKey.end);
    expect(focused(tester, 'c'), isTrue);
    await press(tester, LogicalKeyboardKey.home);
    expect(focused(tester, 'a'), isTrue);
  });

  testWidgets('without it focus does not wrap', (WidgetTester tester) async {
    await open(tester, arrows: false);
    await press(tester, LogicalKeyboardKey.end);
    expect(focused(tester, 'c'), isFalse);
  });
}
