import 'package:anchored_popover/anchored_popover.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

Widget popover(PopoverTrigger trigger, {Widget? child}) => host(
  AnchoredPopover(
    trigger: trigger,
    popoverBuilder: (_, _) => const SizedBox(key: popoverKey, height: 20),
    child: child ?? const SizedBox.expand(),
  ),
);

void main() {
  group('PopoverTrigger.doubleTap', () {
    testWidgets('opens on a double tap but not a single tap', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(popover(PopoverTrigger.doubleTap));

      await tester.tap(find.byKey(anchorKey));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(popoverKey), findsNothing);

      await tester.tap(find.byKey(anchorKey));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byKey(anchorKey));
      await tester.pumpAndSettle();
      expect(find.byKey(popoverKey), findsOneWidget);
    });
  });
}
