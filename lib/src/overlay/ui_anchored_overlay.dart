import 'package:flutter/widgets.dart';

/// Anchors a zero-dependency [OverlayPortal] menu to a trigger widget using
/// [CompositedTransformTarget] and [CompositedTransformFollower].
class UIAnchoredOverlay extends StatefulWidget {
  const UIAnchoredOverlay({
    super.key,
    required this.controller,
    required this.layerLink,
    required this.target,
    required this.overlayBuilder,
    this.matchTargetWidth = true,
    this.preferredGap = 6,
    this.maxMenuHeight = 280,
    this.minMenuHeight = 96,
    this.preferFlipAbove = true,
  });

  final OverlayPortalController controller;
  final LayerLink layerLink;
  final Widget target;
  final Widget Function(BuildContext context, double maxHeight) overlayBuilder;
  final bool matchTargetWidth;
  final double preferredGap;
  final double maxMenuHeight;
  final double minMenuHeight;
  final bool preferFlipAbove;

  @override
  State<UIAnchoredOverlay> createState() => _UIAnchoredOverlayState();
}

class _UIAnchoredOverlayState extends State<UIAnchoredOverlay> {
  final GlobalKey _targetKey = GlobalKey();

  _OverlayPlacement _computePlacement(BuildContext overlayContext) {
    final targetBox =
        _targetKey.currentContext?.findRenderObject() as RenderBox?;
    final media = MediaQuery.maybeOf(overlayContext);
    final screenHeight = media?.size.height ?? 800;
    final viewPadding = media?.padding ?? EdgeInsets.zero;

    if (targetBox == null || !targetBox.hasSize) {
      return _OverlayPlacement(
        targetSize: Size.zero,
        offset: Offset(0, widget.preferredGap),
        targetAnchor: Alignment.bottomLeft,
        followerAnchor: Alignment.topLeft,
        maxHeight: widget.maxMenuHeight,
      );
    }

    final size = targetBox.size;
    final origin = targetBox.localToGlobal(Offset.zero);
    final bottomLimit = screenHeight - viewPadding.bottom - 12;
    final topLimit = viewPadding.top + 12;

    final spaceBelow = (bottomLimit - (origin.dy + size.height)).clamp(
      0.0,
      double.infinity,
    );
    final spaceAbove = (origin.dy - topLimit).clamp(0.0, double.infinity);

    final shouldFlip =
        widget.preferFlipAbove &&
        spaceBelow < widget.minMenuHeight &&
        spaceAbove > spaceBelow;

    if (shouldFlip) {
      final maxHeight = spaceAbove.clamp(
        widget.minMenuHeight,
        widget.maxMenuHeight,
      );
      return _OverlayPlacement(
        targetSize: size,
        offset: Offset(0, -widget.preferredGap),
        targetAnchor: Alignment.topLeft,
        followerAnchor: Alignment.bottomLeft,
        maxHeight: maxHeight,
      );
    }

    final maxHeight = spaceBelow.clamp(
      widget.minMenuHeight,
      widget.maxMenuHeight,
    );
    return _OverlayPlacement(
      targetSize: size,
      offset: Offset(0, widget.preferredGap),
      targetAnchor: Alignment.bottomLeft,
      followerAnchor: Alignment.topLeft,
      maxHeight: maxHeight,
    );
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: widget.layerLink,
      child: OverlayPortal(
        controller: widget.controller,
        overlayChildBuilder: (overlayContext) {
          final placement = _computePlacement(overlayContext);
          final width =
              widget.matchTargetWidth && placement.targetSize.width > 0
              ? placement.targetSize.width
              : null;

          return CompositedTransformFollower(
            link: widget.layerLink,
            showWhenUnlinked: false,
            targetAnchor: placement.targetAnchor,
            followerAnchor: placement.followerAnchor,
            offset: placement.offset,
            child: Align(
              alignment: Alignment.topLeft,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: width ?? 0,
                  maxWidth: width ?? double.infinity,
                  maxHeight: placement.maxHeight,
                ),
                child: widget.overlayBuilder(
                  overlayContext,
                  placement.maxHeight,
                ),
              ),
            ),
          );
        },
        child: KeyedSubtree(key: _targetKey, child: widget.target),
      ),
    );
  }
}

class _OverlayPlacement {
  const _OverlayPlacement({
    required this.targetSize,
    required this.offset,
    required this.targetAnchor,
    required this.followerAnchor,
    required this.maxHeight,
  });

  final Size targetSize;
  final Offset offset;
  final Alignment targetAnchor;
  final Alignment followerAnchor;
  final double maxHeight;
}
