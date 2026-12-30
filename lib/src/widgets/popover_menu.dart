import 'package:material_ui/material_ui.dart';

import '../anchored_popover.dart';

/// One row of a [PopoverMenu].
@immutable
class PopoverMenuItem {
  /// Creates a menu row.
  const PopoverMenuItem({
    required this.label,
    required this.onSelected,
    this.icon,
    this.isDestructive = false,
  });

  /// The row's text.
  final String label;

  /// Called after the popover has been told to close. Null disables the row.
  final VoidCallback? onSelected;

  /// Drawn before [label].
  final IconData? icon;

  /// Whether the row is drawn in the theme's error colour, for an action that
  /// cannot be undone.
  final bool isDestructive;
}

/// A column of actions to return from [AnchoredPopover.popoverBuilder]: a
/// dropdown or context menu.
///
/// Choosing a row closes the popover it is in, then runs the row's
/// [PopoverMenuItem.onSelected]. The rows are [MenuItemButton]s, so they are
/// focusable and read as buttons; add [AnchoredPopover.autofocus] and
/// [AnchoredPopover.arrowKeyNavigation] to drive it from the keyboard.
///
/// ```dart
/// AnchoredPopover(
///   autoDismiss: false,
///   popoverBuilder: (context, dismiss) => PopoverMenu(
///     items: [
///       PopoverMenuItem(label: 'Rename', onSelected: rename),
///       PopoverMenuItem(
///         label: 'Delete',
///         isDestructive: true,
///         onSelected: delete,
///       ),
///     ],
///   ),
///   child: const FileRow(),
/// );
/// ```
class PopoverMenu extends StatelessWidget {
  /// Creates a menu of [items].
  const PopoverMenu({required this.items, super.key});

  /// The rows, top to bottom.
  final List<PopoverMenuItem> items;

  @override
  Widget build(BuildContext context) {
    final Color error = Theme.of(context).colorScheme.error;
    // Looked up now: MenuItemButton calls back after the frame, by when this
    // context may be gone.
    final AnchoredPopoverState? popover = AnchoredPopover.maybeOf(context);
    // Scrolls when there are more rows than room.
    return IntrinsicWidth(
      child: SingleChildScrollView(
        primary: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final PopoverMenuItem item in items)
              MenuItemButton(
                style: item.isDestructive
                    ? MenuItemButton.styleFrom(
                        foregroundColor: error,
                        iconColor: error,
                      )
                    : null,
                // Lets a label too long for one line wrap.
                overflowAxis: Axis.vertical,
                leadingIcon: item.icon == null ? null : Icon(item.icon),
                onPressed: item.onSelected == null
                    ? null
                    : () {
                        if (popover != null && popover.mounted) {
                          popover.hide();
                        }
                        item.onSelected!();
                      },
                child: Text(item.label),
              ),
          ],
        ),
      ),
    );
  }
}
