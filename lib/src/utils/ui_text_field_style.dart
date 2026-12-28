import 'package:flutter/widgets.dart';

import '../theme/ui_scope.dart';
import '../widgets/ui_text_field.dart';

/// Resolved theme tokens for a single [UITextField] render pass.
class UITextFieldStyleSpec {
  const UITextFieldStyleSpec({
    required this.state,
    required this.decoration,
    required this.textStyle,
    required this.hintStyle,
    required this.labelStyle,
    required this.errorStyle,
    required this.helperStyle,
    required this.cursorColor,
    required this.selectionColor,
    required this.backgroundCursorColor,
    required this.iconColor,
    required this.labelColor,
    required this.horizontalPadding,
    required this.verticalPadding,
    required this.useFlowingLabel,
    this.height,
  });

  final UITextFieldState state;
  final Decoration decoration;
  final TextStyle textStyle;
  final TextStyle hintStyle;
  final TextStyle labelStyle;
  final TextStyle errorStyle;
  final TextStyle helperStyle;
  final Color cursorColor;
  final Color selectionColor;
  final Color backgroundCursorColor;
  final Color iconColor;
  final Color labelColor;
  final double horizontalPadding;
  final double verticalPadding;
  final bool useFlowingLabel;
  final double? height;

  static UITextFieldState resolveState({
    required bool enabled,
    required bool readOnly,
    required bool isFocused,
    required String? effectiveError,
  }) {
    if (!enabled) return UITextFieldState.disabled;
    if (effectiveError != null && effectiveError.isNotEmpty) {
      return UITextFieldState.error;
    }
    if (isFocused) return UITextFieldState.focused;
    if (readOnly) return UITextFieldState.readOnly;
    return UITextFieldState.idle;
  }

  factory UITextFieldStyleSpec.resolve(
    BuildContext context, {
    required UITextFieldPreset preset,
    required bool enabled,
    required bool readOnly,
    required bool isFocused,
    required bool hasExplicitLabel,
    required String? candidateFlowingText,
    required String? effectiveError,
  }) {
    final uiTheme = UIScope.of(context);
    final state = resolveState(
      enabled: enabled,
      readOnly: readOnly,
      isFocused: isFocused,
      effectiveError: effectiveError,
    );

    final disabledBase =
        uiTheme.config.disabledColor ?? const Color(0xFF94A3B8);
    final errorColor = preset.errorColor ?? uiTheme.resolveError(context);
    final focusColor =
        preset.focusedBorderColor ?? uiTheme.resolveFocus(context);
    final borderBase = preset.borderColor ?? uiTheme.resolveBorder(context);

    final bgColor = switch (state) {
      UITextFieldState.disabled =>
        preset.disabledColor ?? disabledBase.withValues(alpha: 0.14),
      _ when preset.fillColor != null => preset.fillColor!,
      _ => switch (preset.variant) {
        UITextFieldVariant.filled => borderBase.withValues(alpha: 0.18),
        UITextFieldVariant.outlined ||
        UITextFieldVariant.underlined ||
        UITextFieldVariant.minimal ||
        UITextFieldVariant.flowing => uiTheme.resolveSurface(context),
      },
    };

    final borderColor = switch (state) {
      UITextFieldState.disabled => preset.disabledColor ?? disabledBase,
      UITextFieldState.error => errorColor,
      UITextFieldState.focused => focusColor,
      UITextFieldState.idle || UITextFieldState.readOnly => borderBase,
    };

    final radius = preset.radius ?? uiTheme.resolveRadius(context);
    final width = state == UITextFieldState.focused
        ? preset.focusedBorderWidth
        : preset.borderWidth;

    final Decoration decoration = switch (preset.variant) {
      UITextFieldVariant.outlined => BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(radius),
        border: width > 0 ? Border.all(color: borderColor, width: width) : null,
      ),
      UITextFieldVariant.filled => BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(radius),
        border: width > 0
            ? Border.all(
                color: state == UITextFieldState.focused
                    ? borderColor
                    : borderColor.withValues(alpha: 0.45),
                width: width,
              )
            : null,
      ),
      UITextFieldVariant.underlined => BoxDecoration(
        color: bgColor,
        border: width > 0
            ? Border(
                bottom: BorderSide(color: borderColor, width: width),
              )
            : null,
      ),
      UITextFieldVariant.minimal || UITextFieldVariant.flowing => BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(radius),
        border: width > 0 ? Border.all(color: borderColor, width: width) : null,
      ),
    };

    final labelColor = switch (state) {
      UITextFieldState.disabled => disabledBase,
      UITextFieldState.error => errorColor,
      UITextFieldState.focused => focusColor,
      UITextFieldState.idle ||
      UITextFieldState.readOnly => const Color(0xFF1E293B),
    };

    final iconColor = switch (state) {
      UITextFieldState.disabled => disabledBase,
      UITextFieldState.error => errorColor,
      UITextFieldState.focused => focusColor,
      UITextFieldState.idle ||
      UITextFieldState.readOnly => const Color(0xFF64748B),
    };

    final textStyle = uiTheme
        .resolveInputTextStyle(context)
        .copyWith(
          color: state == UITextFieldState.disabled ? disabledBase : null,
        )
        .merge(preset.textStyle);

    final hintStyle = uiTheme
        .resolveHintStyle(context)
        .copyWith(fontSize: textStyle.fontSize)
        .merge(preset.hintStyle);

    final labelStyle = uiTheme
        .resolveLabelStyle(context)
        .copyWith(color: labelColor)
        .merge(preset.labelStyle);

    final errorStyle = uiTheme
        .resolveErrorStyle(context)
        .copyWith(color: errorColor)
        .merge(preset.errorStyle);

    final helperStyle = TextStyle(
      fontFamily: uiTheme.fontFamily,
      fontSize: 12,
      color: const Color(0xFF64748B),
    );

    final useFlowingLabel =
        hasExplicitLabel ||
            (candidateFlowingText != null && candidateFlowingText.isNotEmpty)
        ? (candidateFlowingText != null &&
              candidateFlowingText.isNotEmpty &&
              (preset.flowingLabel ??
                  (preset.variant == UITextFieldVariant.flowing ||
                      uiTheme.resolveFlowingLabel())))
        : false;

    return UITextFieldStyleSpec(
      state: state,
      decoration: decoration,
      textStyle: textStyle,
      hintStyle: hintStyle,
      labelStyle: labelStyle,
      errorStyle: errorStyle,
      helperStyle: helperStyle,
      cursorColor: focusColor,
      selectionColor: focusColor.withValues(alpha: 0.22),
      backgroundCursorColor: borderBase,
      iconColor: iconColor,
      labelColor: labelColor,
      horizontalPadding:
          preset.horizontalPadding ?? uiTheme.config.horizontalPadding,
      verticalPadding: preset.verticalPadding ?? uiTheme.config.verticalPadding,
      useFlowingLabel: useFlowingLabel,
      height: preset.height ?? uiTheme.resolveFieldHeight(),
    );
  }
}
