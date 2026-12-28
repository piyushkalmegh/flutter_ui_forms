import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Dismisses an open overlay on outside pointer-down or [LogicalKeyboardKey.escape].
class UIDismissLayer extends StatelessWidget {
  const UIDismissLayer({
    super.key,
    required this.onDismiss,
    required this.child,
    this.dismissOnEscape = true,
    this.dismissOnOutsideTap = true,
    this.barrierSemanticsLabel = 'Dismiss menu',
  });

  final VoidCallback onDismiss;
  final Widget child;
  final bool dismissOnEscape;
  final bool dismissOnOutsideTap;
  final String barrierSemanticsLabel;

  @override
  Widget build(BuildContext context) {
    Widget content = child;

    if (dismissOnOutsideTap) {
      content = Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (_) => onDismiss(),
              child: Semantics(
                label: barrierSemanticsLabel,
                button: true,
                child: const SizedBox.expand(),
              ),
            ),
          ),
          content,
        ],
      );
    }

    if (!dismissOnEscape) {
      return content;
    }

    return Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.escape): _DismissMenuIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          _DismissMenuIntent: CallbackAction<_DismissMenuIntent>(
            onInvoke: (_) {
              onDismiss();
              return null;
            },
          ),
        },
        child: content,
      ),
    );
  }
}

class _DismissMenuIntent extends Intent {
  const _DismissMenuIntent();
}
