import 'package:flutter/widgets.dart';

import '../theme/ui_scope.dart';

/// Shared popup container for single- and multi-select dropdown menus.
class UIDropdownMenuShell extends StatelessWidget {
  const UIDropdownMenuShell({
    super.key,
    required this.radius,
    required this.body,
    this.width,
    this.searchable = false,
    this.searchController,
    this.searchFocusNode,
    this.onSearchChanged,
    this.actionBar,
  });

  final double radius;
  final Widget body;
  final double? width;
  final bool searchable;
  final TextEditingController? searchController;
  final FocusNode? searchFocusNode;
  final ValueChanged<String>? onSearchChanged;
  final Widget? actionBar;

  @override
  Widget build(BuildContext context) {
    final uiTheme = UIScope.of(context);
    final surfaceColor = uiTheme.resolveSurface(context);
    final borderColor = uiTheme.resolveBorder(context);
    final focusColor = uiTheme.resolveFocus(context);

    return Container(
      width: width,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: 1),
      ),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (searchable &&
              searchController != null &&
              searchFocusNode != null) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: borderColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(
                    radius > 4 ? radius - 2 : 4,
                  ),
                ),
                alignment: Alignment.centerLeft,
                child: EditableText(
                  controller: searchController!,
                  focusNode: searchFocusNode!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF0F172A),
                  ),
                  cursorColor: focusColor,
                  backgroundCursorColor: borderColor,
                  selectionColor: focusColor.withValues(alpha: 0.22),
                  onChanged: onSearchChanged,
                ),
              ),
            ),
          ],
          ?actionBar,
          body,
        ],
      ),
    );
  }
}
