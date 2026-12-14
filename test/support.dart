import 'package:material_ui/material_ui.dart';

const Key anchorKey = Key('anchor');
const Key popoverKey = Key('popover');

Widget host(Widget popover) => MaterialApp(
  home: Scaffold(
    body: Align(
      child: SizedBox(
        key: anchorKey,
        width: 100,
        height: 40,
        child: popover,
      ),
    ),
  ),
);
