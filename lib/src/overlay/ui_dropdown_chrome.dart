import 'package:flutter/widgets.dart';

import '../theme/ui_scope.dart';
import '../widgets/ui_text_field.dart';

/// Shared chevron indicator for dropdown triggers.
class UIDropdownChevron extends StatelessWidget {
  const UIDropdownChevron({
    super.key,
    required this.isOpen,
    required this.color,
    this.size = 18.0,
  });

  final bool isOpen;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.55, size * 0.2),
          painter: _ChevronPainter(isOpen: isOpen, color: color),
        ),
      ),
    );
  }
}

class _ChevronPainter extends CustomPainter {
  const _ChevronPainter({required this.isOpen, required this.color});

  final bool isOpen;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    if (isOpen) {
      path
        ..moveTo(0, size.height)
        ..lineTo(size.width * 0.5, 0)
        ..lineTo(size.width, size.height);
    } else {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width * 0.5, size.height)
        ..lineTo(size.width, 0);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ChevronPainter oldDelegate) =>
      oldDelegate.isOpen != isOpen || oldDelegate.color != color;
}

/// Resolves shared trigger colors and [BoxDecoration] for dropdown facades.
class UIDropdownPresetStyle {
  const UIDropdownPresetStyle({
    required this.backgroundColor,
    required this.borderColor,
    required this.chevronColor,
    required this.decoration,
  });

  final Color backgroundColor;
  final Color borderColor;
  final Color chevronColor;
  final Decoration decoration;

  factory UIDropdownPresetStyle.resolve(
    BuildContext context, {
    required UITextFieldPreset preset,
    required bool enabled,
    required bool isOpen,
    required bool hasError,
  }) {
    final uiTheme = UIScope.of(context);
    final disabledBase =
        uiTheme.config.disabledColor ?? const Color(0xFF94A3B8);

    final borderColor = !enabled
        ? (preset.disabledColor ?? disabledBase)
        : hasError
        ? (preset.errorColor ?? uiTheme.resolveError(context))
        : isOpen
        ? (preset.focusedBorderColor ?? uiTheme.resolveFocus(context))
        : (preset.borderColor ?? uiTheme.resolveBorder(context));

    final backgroundColor = !enabled
        ? (preset.disabledColor ?? disabledBase.withValues(alpha: 0.14))
        : preset.fillColor ??
              switch (preset.variant) {
                UITextFieldVariant.filled =>
                  uiTheme.resolveBorder(context).withValues(alpha: 0.18),
                UITextFieldVariant.outlined ||
                UITextFieldVariant.underlined ||
                UITextFieldVariant.minimal ||
                UITextFieldVariant.flowing => uiTheme.resolveSurface(context),
              };

    final radius = preset.radius ?? uiTheme.resolveRadius(context);
    final width = isOpen ? preset.focusedBorderWidth : preset.borderWidth;

    final Decoration decoration = switch (preset.variant) {
      UITextFieldVariant.outlined => BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(radius),
        border: width > 0 ? Border.all(color: borderColor, width: width) : null,
      ),
      UITextFieldVariant.filled => BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(radius),
        border: width > 0
            ? Border.all(
                color: isOpen
                    ? borderColor
                    : borderColor.withValues(alpha: 0.45),
                width: width,
              )
            : null,
      ),
      UITextFieldVariant.underlined => BoxDecoration(
        color: backgroundColor,
        border: width > 0
            ? Border(
                bottom: BorderSide(color: borderColor, width: width),
              )
            : null,
      ),
      UITextFieldVariant.minimal || UITextFieldVariant.flowing => BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(radius),
      ),
    };

    final chevronColor = !enabled
        ? disabledBase
        : hasError
        ? uiTheme.resolveError(context)
        : isOpen
        ? uiTheme.resolveFocus(context)
        : const Color(0xFF475569);

    return UIDropdownPresetStyle(
      backgroundColor: backgroundColor,
      borderColor: borderColor,
      chevronColor: chevronColor,
      decoration: decoration,
    );
  }
}

/// Shared label + field + helper/error text wrapper for dropdown facades.
class UIDropdownFieldFrame extends StatelessWidget {
  const UIDropdownFieldFrame({
    super.key,
    required this.preset,
    required this.isOpen,
    required this.field,
    this.label,
    this.helperText,
    this.errorText,
  });

  final UITextFieldPreset preset;
  final bool isOpen;
  final Widget field;
  final String? label;
  final String? helperText;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final uiTheme = UIScope.of(context);
    final hasError = errorText != null && errorText!.isNotEmpty;
    final errorColor = preset.errorColor ?? uiTheme.resolveError(context);

    final supporting = hasError
        ? Text(
            errorText!,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ).copyWith(color: errorColor).merge(preset.errorStyle),
          )
        : (helperText != null
              ? Text(
                  helperText!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                )
              : null);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: hasError
                  ? errorColor
                  : isOpen
                  ? uiTheme.resolveFocus(context)
                  : const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 6),
        ],
        field,
        if (supporting != null) ...[const SizedBox(height: 5), supporting],
      ],
    );
  }
}
