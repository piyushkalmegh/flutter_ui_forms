import 'package:flutter/widgets.dart';

import '../theme/ui_scope.dart';
import '../utils/ui_text_field_style.dart';
import '../widgets/ui_text_field.dart';

/// Eye indicator used by [UITextField] password toggles.
class UITextFieldEyeIcon extends StatelessWidget {
  const UITextFieldEyeIcon({
    super.key,
    required this.obscured,
    required this.color,
    this.size = 18.0,
  });

  final bool obscured;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _EyePainter(obscured: obscured, color: color),
      ),
    );
  }
}

class _EyePainter extends CustomPainter {
  const _EyePainter({required this.obscured, required this.color});

  final bool obscured;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;
    final midY = h * 0.5;

    final eyePath = Path()
      ..moveTo(w * 0.12, midY)
      ..quadraticBezierTo(w * 0.5, h * 0.12, w * 0.88, midY)
      ..quadraticBezierTo(w * 0.5, h * 0.88, w * 0.12, midY)
      ..close();

    canvas.drawPath(eyePath, paint);

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.5, midY), w * 0.13, fillPaint);

    if (obscured) {
      canvas.drawLine(
        Offset(w * 0.18, h * 0.82),
        Offset(w * 0.82, h * 0.18),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _EyePainter oldDelegate) =>
      oldDelegate.obscured != obscured || oldDelegate.color != color;
}

/// Builds clear, obscure toggle, and custom suffix slots for [UITextField].
class UITextFieldTrailingSlot extends StatelessWidget {
  const UITextFieldTrailingSlot({
    super.key,
    required this.style,
    required this.isObscured,
    required this.canClear,
    required this.enabled,
    required this.showClearButton,
    required this.enableObscureToggle,
    required this.useEyeIcon,
    required this.onClear,
    required this.onToggleObscure,
    this.clearIcon,
    this.obscureIcon,
    this.visibleIcon,
    this.customSuffix,
  });

  final UITextFieldStyleSpec style;
  final bool isObscured;
  final bool canClear;
  final bool enabled;
  final bool showClearButton;
  final bool enableObscureToggle;
  final bool useEyeIcon;
  final VoidCallback onClear;
  final VoidCallback onToggleObscure;
  final Widget? clearIcon;
  final Widget? obscureIcon;
  final Widget? visibleIcon;
  final Widget? customSuffix;

  @override
  Widget build(BuildContext context) {
    final uiTheme = UIScope.of(context);
    final children = <Widget>[];

    if (showClearButton && canClear) {
      children.add(
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onClear,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child:
                clearIcon ??
                IconTheme.merge(
                  data: IconThemeData(color: style.iconColor, size: 18),
                  child: const Text('×', style: TextStyle(fontSize: 18)),
                ),
          ),
        ),
      );
    }

    if (enableObscureToggle) {
      final Widget toggleChild;
      if (isObscured) {
        toggleChild =
            obscureIcon ??
            (useEyeIcon
                ? UITextFieldEyeIcon(obscured: true, color: style.iconColor)
                : Text(
                    'Show',
                    style: TextStyle(
                      fontFamily: uiTheme.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: style.iconColor,
                    ),
                  ));
      } else {
        toggleChild =
            visibleIcon ??
            (useEyeIcon
                ? UITextFieldEyeIcon(obscured: false, color: style.iconColor)
                : Text(
                    'Hide',
                    style: TextStyle(
                      fontFamily: uiTheme.fontFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: style.iconColor,
                    ),
                  ));
      }

      children.add(
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? onToggleObscure : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: toggleChild,
          ),
        ),
      );
    }

    if (customSuffix != null) {
      children.add(customSuffix!);
    }

    if (children.isEmpty) return const SizedBox.shrink();
    return Row(mainAxisSize: MainAxisSize.min, children: children);
  }
}

/// Wraps [EditableText] with optional flowing label, border box, and footer.
class UITextFieldFrame extends StatelessWidget {
  const UITextFieldFrame({
    super.key,
    required this.preset,
    required this.style,
    required this.input,
    required this.isFocused,
    required this.hasText,
    required this.isSingleLine,
    this.label,
    this.hint,
    this.helperText,
    this.effectiveError,
    this.errorBuilder,
    this.containerBuilder,
    this.prefix,
    this.suffix,
    this.onTap,
  });

  final UITextFieldPreset preset;
  final UITextFieldStyleSpec style;
  final Widget input;
  final bool isFocused;
  final bool hasText;
  final bool isSingleLine;
  final String? label;
  final String? hint;
  final String? helperText;
  final String? effectiveError;
  final UITextFieldErrorBuilder? errorBuilder;
  final UITextFieldContainerBuilder? containerBuilder;
  final Widget? prefix;
  final Widget? suffix;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final uiTheme = UIScope.of(context);
    final hasTrailing = suffix != null && suffix is! SizedBox;
    final candidateFlowingText = label ?? hint;

    final Widget wrappedField;
    if (style.useFlowingLabel && candidateFlowingText != null) {
      final isFloated = isFocused || hasText;
      final floatedFontSize =
          (style.labelStyle.fontSize ?? 12.0) *
          uiTheme.config.flowingLabelScale;
      final idleFontSize =
          style.hintStyle.fontSize ?? style.labelStyle.fontSize ?? 14.0;
      final hasBorderLine =
          preset.variant == UITextFieldVariant.outlined ||
          preset.variant == UITextFieldVariant.filled ||
          preset.borderWidth > 0;

      final showSecondaryHint =
          label != null &&
          hint != null &&
          hint!.isNotEmpty &&
          hint != label &&
          isFloated &&
          !hasText;

      final fieldHeight = style.height ?? 52.0;
      final topBorderHeadroom = (floatedFontSize * 0.65).clamp(8.0, 12.0);

      Widget innerBox = Container(
        padding: EdgeInsets.symmetric(
          horizontal: style.horizontalPadding,
          vertical: style.verticalPadding,
        ),
        decoration: style.decoration,
        child: Row(
          children: [
            if (prefix != null) ...[prefix!, const SizedBox(width: 8)],
            Expanded(
              child: Stack(
                alignment: AlignmentDirectional.centerStart,
                children: [
                  if (showSecondaryHint)
                    IgnorePointer(
                      child: Text(
                        hint!,
                        style: style.hintStyle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  input,
                ],
              ),
            ),
            if (hasTrailing) ...[const SizedBox(width: 6), suffix!],
          ],
        ),
      );

      innerBox = isSingleLine
          ? SizedBox(height: fieldHeight, child: innerBox)
          : ConstrainedBox(
              constraints: BoxConstraints(minHeight: fieldHeight),
              child: innerBox,
            );

      final labelTextWidget = AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        style: style.labelStyle.copyWith(
          fontSize: isFloated ? floatedFontSize : idleFontSize,
          fontWeight: isFloated
              ? (style.labelStyle.fontWeight ?? FontWeight.w600)
              : FontWeight.w400,
          color: isFloated ? style.labelColor : const Color(0xFF94A3B8),
        ),
        child: Text(
          candidateFlowingText,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      );

      final restingTop =
          topBorderHeadroom +
          ((fieldHeight - idleFontSize) / 2).clamp(8.0, 28.0);
      final labelLeft = style.horizontalPadding + (prefix != null ? 24.0 : 0.0);

      final stackedField = SizedBox(
        height: isSingleLine ? fieldHeight + topBorderHeadroom : null,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: topBorderHeadroom,
              left: 0,
              right: 0,
              bottom: isSingleLine ? 0 : null,
              child: innerBox,
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              top: isFloated ? topBorderHeadroom : restingTop,
              left: labelLeft,
              child: IgnorePointer(
                child: FractionalTranslation(
                  translation: isFloated ? const Offset(0, -0.5) : Offset.zero,
                  child: (isFloated && hasBorderLine)
                      ? ColoredBox(
                          color: const Color(0xFFFFFFFF),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 2.0,
                            ),
                            child: labelTextWidget,
                          ),
                        )
                      : labelTextWidget,
                ),
              ),
            ),
          ],
        ),
      );

      final tappable = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: stackedField,
      );

      wrappedField =
          containerBuilder?.call(context, style.state, tappable) ?? tappable;
    } else {
      final inputArea = SizedBox(
        width: double.infinity,
        child: Stack(
          alignment: AlignmentDirectional.centerStart,
          children: [
            if (hint != null && !hasText)
              IgnorePointer(
                child: Text(
                  hint!,
                  style: style.hintStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            input,
          ],
        ),
      );

      Widget boxContent = Container(
        padding: EdgeInsets.symmetric(
          horizontal: style.horizontalPadding,
          vertical: style.verticalPadding,
        ),
        decoration: style.decoration,
        child: Row(
          children: [
            if (prefix != null) ...[prefix!, const SizedBox(width: 8)],
            Expanded(child: inputArea),
            if (hasTrailing) ...[const SizedBox(width: 6), suffix!],
          ],
        ),
      );

      if (style.height != null) {
        boxContent = isSingleLine
            ? SizedBox(height: style.height, child: boxContent)
            : ConstrainedBox(
                constraints: BoxConstraints(minHeight: style.height!),
                child: boxContent,
              );
      }

      final inputRow = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: boxContent,
      );

      wrappedField =
          containerBuilder?.call(context, style.state, inputRow) ?? inputRow;
    }

    final hasError = effectiveError != null && effectiveError!.isNotEmpty;
    final supporting = hasError
        ? (errorBuilder?.call(context, effectiveError!, style.state) ??
              Text(effectiveError!, style: style.errorStyle))
        : (helperText != null
              ? Text(helperText!, style: style.helperStyle)
              : null);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (label != null && !style.useFlowingLabel) ...[
          Text(label!, style: style.labelStyle),
          const SizedBox(height: 6),
        ],
        wrappedField,
        if (supporting != null) ...[const SizedBox(height: 5), supporting],
      ],
    );
  }
}
