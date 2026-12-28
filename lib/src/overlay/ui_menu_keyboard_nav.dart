import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../controllers/ui_dropdown_controller.dart';

/// Shared keyboard navigation wrapper for single- and multi-select menus.
///
/// Intentionally does not intercept `Backspace` or text-editing intents so IME
/// composition and undo/redo stacks inside comboboxes remain untouched.
class UIMenuKeyboardNav extends StatelessWidget {
  const UIMenuKeyboardNav({
    super.key,
    required this.controller,
    required this.onSelectHighlighted,
    required this.child,
    this.focusNode,
    this.autofocus = false,
    this.spaceSelectsWhenClosed = true,
    this.onDismiss,
  });

  final UIDropdownController controller;
  final ValueChanged<int> onSelectHighlighted;
  final Widget child;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool spaceSelectsWhenClosed;
  final VoidCallback? onDismiss;

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowDown) {
      controller.moveHighlight(1);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowUp) {
      controller.moveHighlight(-1);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.home && controller.isOpen) {
      controller.highlightFirst();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.end && controller.isOpen) {
      controller.highlightLast();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.escape && controller.isOpen) {
      onDismiss?.call();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (!controller.isOpen) {
        controller.open();
        return KeyEventResult.handled;
      }
      final index = controller.highlightedIndex;
      if (index >= 0) {
        onSelectHighlighted(index);
        return KeyEventResult.handled;
      }
    }

    if (key == LogicalKeyboardKey.space && !controller.isOpen) {
      if (spaceSelectsWhenClosed) {
        controller.open();
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: focusNode,
      autofocus: autofocus,
      onKeyEvent: _handleKeyEvent,
      child: child,
    );
  }
}
