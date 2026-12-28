import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../overlay/ui_text_field_chrome.dart';
import '../theme/ui_kit_theme.dart';
import '../theme/ui_scope.dart';
import '../utils/ui_debouncer.dart';
import '../utils/ui_text_field_style.dart';

/// Visual border and surface styles for [UITextField].
enum UITextFieldVariant { outlined, filled, underlined, minimal, flowing }

/// Active interaction state passed into slot builders and style resolvers.
enum UITextFieldState { idle, focused, error, disabled, readOnly }

/// Reusable field style configuration with factory presets.
@immutable
class UITextFieldPreset {
  /// Constructor to initialize the values
  const UITextFieldPreset({
    required this.variant,
    this.fillColor,
    this.borderColor,
    this.focusedBorderColor,
    this.errorColor,
    this.disabledColor,
    this.borderWidth = 1.25,
    this.focusedBorderWidth = 1.75,
    this.radius,
    this.horizontalPadding,
    this.verticalPadding,
    this.height,
    this.flowingLabel,
    this.labelStyle,
    this.textStyle,
    this.hintStyle,
    this.errorStyle,
  });

  /// To set the outline type text field
  const UITextFieldPreset.outlined({
    this.fillColor,
    this.borderColor,
    this.focusedBorderColor,
    this.errorColor,
    this.disabledColor,
    this.borderWidth = 1.25,
    this.focusedBorderWidth = 1.75,
    this.radius,
    this.horizontalPadding,
    this.verticalPadding,
    this.height,
    this.flowingLabel,
    this.labelStyle,
    this.textStyle,
    this.hintStyle,
    this.errorStyle,
  }) : variant = UITextFieldVariant.outlined;

  /// To set the filled type text field
  const UITextFieldPreset.filled({
    this.fillColor,
    this.borderColor,
    this.focusedBorderColor,
    this.errorColor,
    this.disabledColor,
    this.borderWidth = 1.0,
    this.focusedBorderWidth = 1.5,
    this.radius,
    this.horizontalPadding,
    this.verticalPadding,
    this.height,
    this.flowingLabel,
    this.labelStyle,
    this.textStyle,
    this.hintStyle,
    this.errorStyle,
  }) : variant = UITextFieldVariant.filled;

  /// To set the only underline type text field
  const UITextFieldPreset.underlined({
    this.fillColor,
    this.borderColor,
    this.focusedBorderColor,
    this.errorColor,
    this.disabledColor,
    this.borderWidth = 1.25,
    this.focusedBorderWidth = 2.0,
    this.radius = 0.0,
    this.horizontalPadding,
    this.verticalPadding,
    this.height,
    this.flowingLabel,
    this.labelStyle,
    this.textStyle,
    this.hintStyle,
    this.errorStyle,
  }) : variant = UITextFieldVariant.underlined;

  /// To set the minimalistic type text field
  const UITextFieldPreset.minimal({
    this.fillColor,
    this.borderColor,
    this.focusedBorderColor,
    this.errorColor,
    this.disabledColor,
    this.borderWidth = 0.0,
    this.focusedBorderWidth = 0.0,
    this.radius,
    this.horizontalPadding = 0.0,
    this.verticalPadding,
    this.height,
    this.flowingLabel,
    this.labelStyle,
    this.textStyle,
    this.hintStyle,
    this.errorStyle,
  }) : variant = UITextFieldVariant.minimal;

  /// Borderless edit box where 'hint' or 'label' acts as a placeholder and floats
  /// upward on focus or input. Pass `flowingLabel: true` to any bordered preset
  /// (`.outlined()`, `.filled()`, `.underlined()`) for a bordered floating field.
  const UITextFieldPreset.flowing({
    this.fillColor,
    this.borderColor,
    this.focusedBorderColor,
    this.errorColor,
    this.disabledColor,
    this.borderWidth = 0.0,
    this.focusedBorderWidth = 0.0,
    this.radius,
    this.horizontalPadding,
    this.verticalPadding,
    this.height,
    bool? flowingLabel = true,
    this.labelStyle,
    this.textStyle,
    this.hintStyle,
    this.errorStyle,
  }) : variant = UITextFieldVariant.flowing,
       flowingLabel = flowingLabel ?? true;

  /// Variable initialization
  final UITextFieldVariant variant;
  final Color? fillColor;
  final Color? borderColor;
  final Color? focusedBorderColor;
  final Color? errorColor;
  final Color? disabledColor;
  final double borderWidth;
  final double focusedBorderWidth;
  final double? radius;
  final double? horizontalPadding;
  final double? verticalPadding;
  final double? height;
  final bool? flowingLabel;
  final TextStyle? labelStyle;
  final TextStyle? textStyle;
  final TextStyle? hintStyle;
  final TextStyle? errorStyle;

  UITextFieldPreset copyWith({
    UITextFieldVariant? variant,
    Color? fillColor,
    Color? borderColor,
    Color? focusedBorderColor,
    Color? errorColor,
    Color? disabledColor,
    double? borderWidth,
    double? focusedBorderWidth,
    double? radius,
    double? horizontalPadding,
    double? verticalPadding,
    double? height,
    bool? flowingLabel,
    TextStyle? labelStyle,
    TextStyle? textStyle,
    TextStyle? hintStyle,
    TextStyle? errorStyle,
  }) {
    return UITextFieldPreset(
      variant: variant ?? this.variant,
      fillColor: fillColor ?? this.fillColor,
      borderColor: borderColor ?? this.borderColor,
      focusedBorderColor: focusedBorderColor ?? this.focusedBorderColor,
      errorColor: errorColor ?? this.errorColor,
      disabledColor: disabledColor ?? this.disabledColor,
      borderWidth: borderWidth ?? this.borderWidth,
      focusedBorderWidth: focusedBorderWidth ?? this.focusedBorderWidth,
      radius: radius ?? this.radius,
      horizontalPadding: horizontalPadding ?? this.horizontalPadding,
      verticalPadding: verticalPadding ?? this.verticalPadding,
      height: height ?? this.height,
      flowingLabel: flowingLabel ?? this.flowingLabel,
      labelStyle: labelStyle ?? this.labelStyle,
      textStyle: textStyle ?? this.textStyle,
      hintStyle: hintStyle ?? this.hintStyle,
      errorStyle: errorStyle ?? this.errorStyle,
    );
  }
}

typedef UITextFieldSlotBuilder = Widget Function(
  BuildContext context,
  UITextFieldState state,
  bool isObscured,
  VoidCallback toggleObscure,
  VoidCallback clearText,
);

typedef UITextFieldErrorBuilder = Widget Function(
  BuildContext context,
  String errorText,
  UITextFieldState state,
);

typedef UITextFieldContainerBuilder = Widget Function(
  BuildContext context,
  UITextFieldState state,
  Widget inputRow,
);

/// Customizable text field using [UIScope] and [UIKitTheme] with style presets,
/// typography tokens, configurable height, floating labels along the top border,
/// eye toggle, and slot builders.
class UITextField extends StatefulWidget {
  /// Constructor to initialize the values
  const UITextField({
    super.key,
    this.controller,
    this.focusNode,
    this.preset = const UITextFieldPreset.outlined(),
    this.label,
    this.hint,
    this.helperText,
    this.errorText,
    this.validator,
    this.autovalidateMode = AutovalidateMode.disabled,
    this.onChanged,
    this.onDebouncedChanged,
    this.debounceDuration = const Duration(milliseconds: 300),
    this.onSubmitted,
    this.onTap,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.obscureText = false,
    this.enableObscureToggle = false,
    this.useEyeIcon = false,
    this.showClearButton = false,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.textAlign = TextAlign.start,
    this.inputFormatters,
    this.autofillHints,
    this.prefixBuilder,
    this.suffixBuilder,
    this.errorBuilder,
    this.containerBuilder,
    this.clearIcon,
    this.obscureIcon,
    this.visibleIcon,
  }) : assert(
         maxLines == 1 || !obscureText,
         'Obscured fields must have maxLines == 1.',
       );

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final UITextFieldPreset preset;
  final String? label;
  final String? hint;
  final String? helperText;
  final String? errorText;
  final String? Function(String? value)? validator;
  final AutovalidateMode autovalidateMode;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onDebouncedChanged;
  final Duration debounceDuration;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final bool obscureText;
  final bool enableObscureToggle;
  final bool useEyeIcon;
  final bool showClearButton;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final TextAlign textAlign;
  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;
  final UITextFieldSlotBuilder? prefixBuilder;
  final UITextFieldSlotBuilder? suffixBuilder;
  final UITextFieldErrorBuilder? errorBuilder;
  final UITextFieldContainerBuilder? containerBuilder;
  final Widget? clearIcon;
  final Widget? obscureIcon;
  final Widget? visibleIcon;

  @override
  State<UITextField> createState() => _UITextFieldState();
}

class _UITextFieldState extends State<UITextField> {
  TextEditingController? _internalController;
  FocusNode? _internalFocusNode;
  late bool _isObscured;
  String? _validationError;

  late final UIDebouncer _debouncer = UIDebouncer(
    duration: widget.debounceDuration,
  );

  TextEditingController get _effectiveController =>
      widget.controller ?? (_internalController ??= TextEditingController());

  FocusNode get _effectiveFocusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _isObscured = widget.obscureText;
    _effectiveFocusNode.addListener(_handleFocusChange);
    _effectiveController.addListener(_handleControllerChange);
    if (widget.autovalidateMode == AutovalidateMode.always) {
      _validationError = widget.validator?.call(_effectiveController.text);
    }
  }

  @override
  void didUpdateWidget(covariant UITextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.debounceDuration != widget.debounceDuration) {
      _debouncer.cancel();
    }

    if (oldWidget.obscureText != widget.obscureText) {
      _isObscured = widget.obscureText;
    }

    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_handleControllerChange);
      if (oldWidget.controller == null) {
        _internalController?.removeListener(_handleControllerChange);
      }
      _effectiveController.addListener(_handleControllerChange);
    }

    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode?.removeListener(_handleFocusChange);
      if (oldWidget.focusNode == null) {
        _internalFocusNode?.removeListener(_handleFocusChange);
      }
      _effectiveFocusNode.addListener(_handleFocusChange);
    }
  }

  @override
  void dispose() {
    _debouncer.dispose();
    _effectiveFocusNode.removeListener(_handleFocusChange);
    _effectiveController.removeListener(_handleControllerChange);
    _internalController?.dispose();
    _internalFocusNode?.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!mounted) return;
    if (widget.autovalidateMode == AutovalidateMode.onUserInteraction &&
        !_effectiveFocusNode.hasFocus) {
      _validationError = widget.validator?.call(_effectiveController.text);
    }
    setState(() {});
  }

  void _handleControllerChange() {
    if (!mounted) return;
    if (widget.autovalidateMode == AutovalidateMode.always ||
        (widget.autovalidateMode == AutovalidateMode.onUserInteraction &&
            _validationError != null)) {
      _validationError = widget.validator?.call(_effectiveController.text);
    }
    setState(() {});
  }

  void _handleTextChanged(String value) {
    if (widget.autovalidateMode != AutovalidateMode.disabled) {
      _validationError = widget.validator?.call(value);
    }
    widget.onChanged?.call(value);

    if (widget.onDebouncedChanged != null) {
      _debouncer.run(() {
        if (mounted) {
          widget.onDebouncedChanged?.call(value);
        }
      }, overrideDuration: widget.debounceDuration);
    }
    setState(() {});
  }

  void _toggleObscure() {
    if (!widget.enabled) return;
    setState(() {
      _isObscured = !_isObscured;
    });
  }

  void _clearText() {
    if (!widget.enabled || widget.readOnly) return;
    _effectiveController.clear();
    _handleTextChanged('');
    if (!_effectiveFocusNode.hasFocus) {
      _effectiveFocusNode.requestFocus();
    }
  }

  KeyEventResult _handleBackspaceKey(FocusNode node, KeyEvent event) {
    if (event.logicalKey != LogicalKeyboardKey.backspace ||
        event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    final value = _effectiveController.value;
    final selection = value.selection;
    if (!selection.isValid) return KeyEventResult.ignored;

    final start = selection.start;
    final end = selection.end;
    if (!selection.isCollapsed) {
      final next = value.text.replaceRange(start, end, '');
      _effectiveController.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: start),
      );
      _handleTextChanged(next);
    } else if (start > 0) {
      final next = value.text.replaceRange(start - 1, start, '');
      _effectiveController.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: start - 1),
      );
      _handleTextChanged(next);
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final effectiveError = widget.errorText ?? _validationError;
    final hasText = _effectiveController.text.isNotEmpty;
    final isFocused = _effectiveFocusNode.hasFocus;

    final style = UITextFieldStyleSpec.resolve(
      context,
      preset: widget.preset,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      isFocused: isFocused,
      hasExplicitLabel: widget.label != null,
      candidateFlowingText: widget.label ?? widget.hint,
      effectiveError: effectiveError,
    );

    final effectiveTextInputType =
        widget.keyboardType ??
        (widget.maxLines != 1 ? TextInputType.multiline : TextInputType.text);

    final effectiveFormatters = <TextInputFormatter>[
      ...?widget.inputFormatters,
      if (widget.maxLength != null)
        LengthLimitingTextInputFormatter(widget.maxLength),
    ];

    final textWidget = SizedBox(
      width: double.infinity,
      child: Focus(
        onKeyEvent: _handleBackspaceKey,
        child: EditableText(
          controller: _effectiveController,
          focusNode: _effectiveFocusNode,
          style: style.textStyle,
          cursorColor: style.cursorColor,
          backgroundCursorColor: style.backgroundCursorColor,
          selectionColor: style.selectionColor,
          showCursor: widget.enabled && !widget.readOnly,
          readOnly: widget.readOnly || !widget.enabled,
          autofocus: widget.autofocus,
          obscureText: _isObscured,
          maxLines: widget.maxLines,
          minLines: widget.minLines,
          keyboardType: effectiveTextInputType,
          textInputAction: widget.textInputAction,
          textCapitalization: widget.textCapitalization,
          textAlign: widget.textAlign,
          inputFormatters: effectiveFormatters,
          autofillHints: widget.autofillHints,
          onChanged: _handleTextChanged,
          onSubmitted: widget.onSubmitted,
          onTapOutside: (_) {
            if (_effectiveFocusNode.hasFocus) {
              _effectiveFocusNode.unfocus();
            }
          },
        ),
      ),
    );

    final prefixSlot = widget.prefixBuilder?.call(
      context,
      style.state,
      _isObscured,
      _toggleObscure,
      _clearText,
    );

    final trailingSlot = UITextFieldTrailingSlot(
      style: style,
      isObscured: _isObscured,
      canClear: widget.enabled && !widget.readOnly && hasText,
      enabled: widget.enabled,
      showClearButton: widget.showClearButton,
      enableObscureToggle: widget.enableObscureToggle,
      useEyeIcon: widget.useEyeIcon,
      onClear: _clearText,
      onToggleObscure: _toggleObscure,
      clearIcon: widget.clearIcon,
      obscureIcon: widget.obscureIcon,
      visibleIcon: widget.visibleIcon,
      customSuffix: widget.suffixBuilder?.call(
        context,
        style.state,
        _isObscured,
        _toggleObscure,
        _clearText,
      ),
    );

    return UITextFieldFrame(
      preset: widget.preset,
      style: style,
      input: textWidget,
      isFocused: isFocused,
      hasText: hasText,
      isSingleLine: widget.maxLines == 1,
      label: widget.label,
      hint: widget.hint,
      helperText: widget.helperText,
      effectiveError: effectiveError,
      errorBuilder: widget.errorBuilder,
      containerBuilder: widget.containerBuilder,
      prefix: prefixSlot,
      suffix: trailingSlot,
      onTap: () {
        if (!widget.enabled) return;
        widget.onTap?.call();
        if (!_effectiveFocusNode.hasFocus) {
          _effectiveFocusNode.requestFocus();
        }
      },
    );
  }
}
