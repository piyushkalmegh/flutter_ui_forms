import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../theme/ui_scope.dart';

/// Opens a viewport-clamped anchored popup using [OverlayEntry] without
/// [LayerLink] or [OverlayPortal], avoiding leader/follower lifecycle assertions.
class UIAnchoredPopupController {
  OverlayEntry? _entry;

  bool get isOpen => _entry != null;

  void show({
    required BuildContext anchorContext,
    required Widget Function(BuildContext context, VoidCallback close) builder,
    double preferredWidth = 320,
    double minWidth = 240,
    double maxHeight = 360,
    double minHeight = 180,
    double gap = 6,
    double edgeMargin = 12,
    bool preferFlipAbove = true,
    VoidCallback? onDismiss,
  }) {
    hide(notify: false);

    final overlay =
        Overlay.maybeOf(anchorContext, rootOverlay: true) ??
        Overlay.maybeOf(anchorContext);
    if (overlay == null) return;

    final renderBox = anchorContext.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return;

    final media = MediaQuery.maybeOf(anchorContext);
    final screenSize = media?.size ?? const Size(400, 800);
    final padding = media?.padding ?? EdgeInsets.zero;

    final origin = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    final minLeft = padding.left + edgeMargin;
    final maxRight = screenSize.width - padding.right - edgeMargin;
    final maxAvailableAtLeft = (maxRight - minLeft).clamp(
      160.0,
      double.infinity,
    );

    final popupWidth = preferredWidth.clamp(
      minWidth.clamp(160.0, maxAvailableAtLeft),
      maxAvailableAtLeft,
    );
    final desiredWidth = (popupWidth + 15).clamp(160.0, maxAvailableAtLeft);
    final left = origin.dx.clamp(
      minLeft,
      (maxRight - desiredWidth).clamp(minLeft, double.infinity),
    );

    final topLimit = padding.top + edgeMargin;
    final bottomLimit = screenSize.height - padding.bottom - edgeMargin;
    final spaceBelow = (bottomLimit - (origin.dy + size.height + gap)).clamp(
      0.0,
      double.infinity,
    );
    final spaceAbove = (origin.dy - gap - topLimit).clamp(0.0, double.infinity);

    final flipAbove =
        preferFlipAbove && spaceBelow < minHeight && spaceAbove > spaceBelow;

    final effectiveMaxHeight = (flipAbove ? spaceAbove : spaceBelow).clamp(
      minHeight.clamp(100.0, maxHeight),
      maxHeight,
    );

    late final OverlayEntry entry;
    void close() {
      if (_entry != entry) return;
      entry.remove();
      _entry = null;
      onDismiss?.call();
    }

    entry = OverlayEntry(
      builder: (overlayContext) {
        final theme = UIScope.of(overlayContext);
        final radius = theme.resolveRadius(overlayContext);
        final surface = theme.resolveSurface(overlayContext);
        final border = theme.resolveBorder(overlayContext);

        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: close,
                child: const SizedBox.expand(),
              ),
            ),
            Positioned(
              left: left,
              top: flipAbove ? null : origin.dy + size.height + gap,
              bottom: flipAbove ? screenSize.height - origin.dy + gap : null,
              child: SizedBox(
                width: desiredWidth,
                child: Focus(
                  autofocus: true,
                  onKeyEvent: (node, event) {
                    if (event is KeyDownEvent &&
                        event.logicalKey == LogicalKeyboardKey.escape) {
                      close();
                      return KeyEventResult.handled;
                    }
                    return KeyEventResult.ignored;
                  },
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: effectiveMaxHeight),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(radius),
                        border: Border.all(color: border),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x260F172A),
                            blurRadius: 20,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      child: builder(overlayContext, close),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );

    _entry = entry;
    overlay.insert(entry);
  }

  void hide({bool notify = true}) {
    final entry = _entry;
    if (entry == null) return;
    _entry = null;
    entry.remove();
    if (notify) {
      // Caller already tracks open state via onDismiss when closing interactively.
    }
  }
}
