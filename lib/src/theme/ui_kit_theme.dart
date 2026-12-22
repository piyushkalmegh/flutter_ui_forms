import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'ui_platform_mode.dart';
import 'ui_theme_config.dart';

/// UIKitTheme useful to apply theme to all the components and can change dynamically
@immutable
class UIKitTheme {
  /// Constructor initialization
  const UIKitTheme({this.config = const UIThemeConfig()});

  /// factory config
  factory UIKitTheme.fromConfig(UIThemeConfig config) {
    return UIKitTheme(config: config);
  }

  /// UIThemeConfig initializer
  final UIThemeConfig config;

  /// Font Family initializer
  String? get fontFamily => config.fontFamily;

  /// Secondary color initializer
  Color? get secondaryColor => config.secondaryColor;

  /// Height initializer
  double? get fieldHeight => config.fieldHeight;

  /// Flowing Label initializer
  bool get flowingLabel => config.flowingLabel;

  /// Platform check
  bool isCupertino(BuildContext context) {
    return config.platformMode.resolvesToCupertino(defaultTargetPlatform);
  }

  /// Apply font family
  TextStyle _applyFontFamily(TextStyle style) {
    if (config.fontFamily == null || style.fontFamily != null) {
      return style;
    }
    return style.copyWith(fontFamily: config.fontFamily);
  }

  /// Primary color resolver
  Color resolvePrimary(BuildContext context) {
    if (config.primaryColor != null) return config.primaryColor!;
    return isCupertino(context)
        ? const Color(0xFF007AFF)
        : const Color(0xFF2563EB);
  }

  /// Secondary color resolver
  Color resolveSecondary(BuildContext context) {
    if (config.secondaryColor != null) return config.secondaryColor!;
    return isCupertino(context)
        ? const Color(0xFF5856D6)
        : const Color(0xFF4F46E5);
  }

  /// Focus Resolver
  Color resolveFocus(BuildContext context) {
    return config.focusColor ?? resolvePrimary(context);
  }

  /// Border Resolver
  Color resolveBorder(BuildContext context) {
    if (config.borderColor != null) return config.borderColor!;
    return isCupertino(context)
        ? const Color(0xFFD1D1D6)
        : const Color(0xFFCBD5E1);
  }

  /// Surface Resolver
  Color resolveSurface(BuildContext context) {
    if (config.surfaceColor != null) return config.surfaceColor!;
    return const Color(0xFFFFFFFF);
  }

  /// Error Resolver
  Color resolveError(BuildContext context) {
    if (config.errorColor != null) return config.errorColor!;
    return isCupertino(context)
        ? const Color(0xFFFF3B30)
        : const Color(0xFFDC2626);
  }

  /// Enable/Disable Resolver
  Color resolveDisabled(BuildContext context) {
    if (config.disabledColor != null) return config.disabledColor!;
    return const Color(0xFF94A3B8);
  }

  /// Radius Resolver
  double resolveRadius(BuildContext context) {
    if (isCupertino(context) && config.radius > 8.0) return 8.0;
    return config.radius;
  }

  /// Height Resolver
  double? resolveFieldHeight() => config.fieldHeight;

  /// Flowing Label Resolver
  bool resolveFlowingLabel() => config.flowingLabel;

  /// Label Style Resolver
  TextStyle resolveLabelStyle(BuildContext context) {
    final base = TextStyle(
      fontFamily: config.fontFamily,
      fontSize: isCupertino(context) ? 13 : 12.5,
      fontWeight: FontWeight.w600,
      color: const Color(0xFF1E293B),
    );
    if (config.labelStyle == null) return base;
    return _applyFontFamily(base.merge(config.labelStyle));
  }

  /// Input Text Style Resolver
  TextStyle resolveInputTextStyle(BuildContext context) {
    final base = TextStyle(
      fontFamily: config.fontFamily,
      fontSize: isCupertino(context) ? 15 : 14,
      fontWeight: FontWeight.w400,
      color: const Color(0xFF0F172A),
    );
    if (config.inputTextStyle == null) return base;
    return _applyFontFamily(base.merge(config.inputTextStyle));
  }

  /// Hint Style Resolver
  TextStyle resolveHintStyle(BuildContext context) {
    final inputFontSize = resolveInputTextStyle(context).fontSize;
    final base = TextStyle(
      fontFamily: config.fontFamily,
      fontSize: inputFontSize,
      fontWeight: FontWeight.w400,
      color: const Color(0xFF94A3B8),
    );
    if (config.hintStyle == null) return base;
    return _applyFontFamily(base.merge(config.hintStyle));
  }

  /// Error Style Resolver
  TextStyle resolveErrorStyle(BuildContext context) {
    final base = TextStyle(
      fontFamily: config.fontFamily,
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: resolveError(context),
    );
    if (config.errorStyle == null) return base;
    return _applyFontFamily(base.merge(config.errorStyle));
  }

  /// UIKITTheme to override colors provided
  UIKitTheme withOverrides({
    UIPlatformMode? platformMode,
    Color? primaryColor,
    Color? secondaryColor,
    Color? surfaceColor,
    Color? borderColor,
    Color? focusColor,
    Color? errorColor,
    Color? disabledColor,
    String? fontFamily,
    TextStyle? labelStyle,
    TextStyle? inputTextStyle,
    TextStyle? hintStyle,
    TextStyle? errorStyle,
    double? radius,
    double? horizontalPadding,
    double? verticalPadding,
    double? fieldHeight,
    bool? flowingLabel,
    double? flowingLabelScale,
  }) {
    return UIKitTheme(
      config: config.copyWith(
        platformMode: platformMode,
        primaryColor: primaryColor,
        secondaryColor: secondaryColor,
        surfaceColor: surfaceColor,
        borderColor: borderColor,
        focusColor: focusColor,
        errorColor: errorColor,
        disabledColor: disabledColor,
        fontFamily: fontFamily,
        labelStyle: labelStyle,
        inputTextStyle: inputTextStyle,
        hintStyle: hintStyle,
        errorStyle: errorStyle,
        radius: radius,
        horizontalPadding: horizontalPadding,
        verticalPadding: verticalPadding,
        fieldHeight: fieldHeight,
        flowingLabel: flowingLabel,
        flowingLabelScale: flowingLabelScale,
      ),
    );
  }

  /// Set config
  UIKitTheme copyWith({UIThemeConfig? config}) {
    return UIKitTheme(config: config ?? this.config);
  }

  /// Set theme config
  static UIKitTheme lerp(UIKitTheme a, UIKitTheme b, double t) {
    return UIKitTheme(config: UIThemeConfig.lerp(a.config, b.config, t));
  }
}
