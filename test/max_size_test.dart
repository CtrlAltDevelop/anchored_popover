import 'package:anchored_popover/anchored_popover.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

void main() {
  testWidgets('maxHeight caps the popover and scrolls its content', (
    WidgetTester tester,
  ) async {
    final AnchoredPopoverController controller = AnchoredPopoverController();
    await tester.pumpWidget(
      host(
        AnchoredPopover(
          controller: controller,
          maxHeight: 100,
          maxWidth: 120,
          popoverBuilder: (_, _) =>
              const SizedBox(key: popoverKey, width: 400, height: 500),
          child: const SizedBox.expand(),
        ),
      ),
    );
    controller.show();
    await tester.pumpAndSettle();

    final Finder scroll = find.ancestor(
      of: find.byKey(popoverKey),
      matching: find.byType(SingleChildScrollView),
    );
    expect(scroll, findsOneWidget);
    final Size size = tester.getSize(scroll);
    expect(size.height, lessThanOrEqualTo(100));
    expect(size.width, lessThanOrEqualTo(120));
  });

  testWidgets('without limits there is no scroll view', (
    WidgetTester tester,
  ) async {
    final AnchoredPopoverController controller = AnchoredPopoverController();
    await tester.pumpWidget(
      host(
        AnchoredPopover(
          controller: controller,
          popoverBuilder: (_, _) => const SizedBox(key: popoverKey, height: 20),
          child: const SizedBox.expand(),
        ),
      ),
    );
    controller.show();
    await tester.pumpAndSettle();

    expect(find.byType(SingleChildScrollView), findsNothing);
  });
}
