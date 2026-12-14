import 'package:anchored_popover/anchored_popover.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support.dart';

Future<void> open(WidgetTester tester, {double? blur}) async {
  final AnchoredPopoverController controller = AnchoredPopoverController();
  await tester.pumpWidget(
    host(
      AnchoredPopover(
        controller: controller,
        barrierBlur: blur,
        popoverBuilder: (_, _) => const SizedBox(key: popoverKey, height: 20),
        child: const SizedBox.expand(),
      ),
    ),
  );
  controller.show();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('barrierBlur blurs what is behind the popover', (
    WidgetTester tester,
  ) async {
    await open(tester, blur: 6);

    expect(find.byType(BackdropFilter), findsOneWidget);
  });

  testWidgets('no blur by default', (WidgetTester tester) async {
    await open(tester);

    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('barrierBlur alone still dismisses on outside tap', (
    WidgetTester tester,
  ) async {
    await open(tester, blur: 6);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(find.byKey(popoverKey), findsNothing);
  });
}
