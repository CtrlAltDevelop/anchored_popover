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
  group('PopoverTrigger.focus', () {
    testWidgets(
      'opens when the anchor gains focus and closes when it loses it',
      (WidgetTester tester) async {
        final FocusNode node = FocusNode();
        addTearDown(node.dispose);
        await tester.pumpWidget(
          popover(
            PopoverTrigger.focus,
            child: Focus(focusNode: node, child: const SizedBox.expand()),
          ),
        );

        node.requestFocus();
        await tester.pumpAndSettle();
        expect(find.byKey(popoverKey), findsOneWidget);

        node.unfocus();
        await tester.pumpAndSettle();
        expect(find.byKey(popoverKey), findsNothing);
      },
    );
  });
}
