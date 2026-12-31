import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../theme/ui_kit_theme.dart';
import '../theme/ui_scope.dart';
import '../utils/ui_field_label.dart';
import '../utils/ui_form.dart';

/// Zero-dependency numeric stepper compatible with [UIScope] and [UIForm].
class UIStepper extends StatefulWidget {
  const UIStepper({
    super.key,
    required this.value,
    this.onChanged,
    this.fieldKey,
    this.label,
    this.errorText,
    this.enabled = true,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.allowLongPress = true,
    this.longPressDelay = const Duration(milliseconds: 380),
    this.repeatInterval = const Duration(milliseconds: 90),
    this.formatter,
    this.allowManualInput = false,
    this.keyboardType,
  }) : assert(min <= max, 'min must be less than or equal to max'),
       assert(step > 0, 'step must be greater than 0');

  final double value;
  final ValueChanged<double>? onChanged;
  final String? fieldKey;
  final String? label;
  final String? errorText;
  final bool enabled;
  final double min;
  final double max;
  final double step;
  final bool allowLongPress;
  final Duration longPressDelay;
  final Duration repeatInterval;
  final String Function(double value)? formatter;
  final bool allowManualInput;
  final TextInputType? keyboardType;

  @override
  State<UIStepper> createState() => _UIStepperState();
}

class _UIStepperState extends State<UIStepper> {
  UIFormController? _form;
  late double _value;

  Timer? _delayTimer;
  Timer? _repeatTimer;
  int _activeDirection = 0;

  late final FocusNode _focusNode;
  late final TextEditingController _textController;

  bool _editing = false;

  @override
  void initState() {
    super.initState();

    _value = _normalize(widget.value);

    _focusNode = FocusNode()..addListener(_handleFocusChange);

    _textController = TextEditingController(text: _formatValue(_value));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _form = UIForm.maybeOf(context);
  }

  @override
  void didUpdateWidget(covariant UIStepper oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.value != widget.value ||
        oldWidget.min != widget.min ||
        oldWidget.max != widget.max ||
        oldWidget.step != widget.step) {
      _value = _normalize(widget.value);

      if (!_focusNode.hasFocus) {
        _textController.text = _formatValue(_value);
      }
    }

    if (!_isInteractive) {
      _stopRepeating();

      if (_editing) {
        _editing = false;
        _focusNode.unfocus();
      }
    }
  }

  @override
  void dispose() {
    _stopRepeating();

    _focusNode
      ..removeListener(_handleFocusChange)
      ..dispose();

    _textController.dispose();

    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Focus and manual input
  // ---------------------------------------------------------------------------
  void _handleFocusChange() {
    if (!_focusNode.hasFocus && _editing) {
      _commitManualInput();
    }
  }

  void _beginManualEdit() {
    if (!widget.allowManualInput || !_isInteractive) return;

    _stopRepeating();

    _textController.text = _formatValue(_value);

    _textController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _textController.text.length,
    );

    setState(() => _editing = true);

    _focusNode.requestFocus();
  }

  /// Handles physical and software keyboard backspace events.
  ///
  /// This follows the same approach used in UITextField.
  KeyEventResult _handleBackspaceKey(FocusNode node, KeyEvent event) {
    if (event.logicalKey != LogicalKeyboardKey.backspace ||
        event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    final value = _textController.value;
    final selection = value.selection;

    if (!selection.isValid) {
      return KeyEventResult.ignored;
    }

    final start = selection.start;
    final end = selection.end;

    if (!selection.isCollapsed) {
      final next = value.text.replaceRange(start, end, '');

      _textController.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: start),
      );
    } else if (start > 0) {
      final next = value.text.replaceRange(start - 1, start, '');

      _textController.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: start - 1),
      );
    }

    return KeyEventResult.handled;
  }

  void _commitManualInput() {
    final raw = _textController.text.trim();
    final parsed = double.tryParse(raw);

    if (parsed == null || !parsed.isFinite) {
      setState(() => _editing = false);
      _textController.text = _formatValue(_value);
      _focusNode.unfocus();
      return;
    }

    final next = _normalize(parsed);
    final changed = next != _value;

    setState(() {
      _editing = false;
      _value = next;
    });

    _textController.text = _formatValue(next);
    _focusNode.unfocus();

    if (!changed) return;

    final key = widget.fieldKey;
    if (key != null) {
      _form?.clearError(key);
    }

    widget.onChanged?.call(next);
  }

  // ---------------------------------------------------------------------------
  // Value handling
  // ---------------------------------------------------------------------------

  bool get _isInteractive => widget.enabled && (_form?.isInteractive ?? true);

  bool get _canDecrement => _isInteractive && _value > widget.min + 1e-9;

  bool get _canIncrement => _isInteractive && _value < widget.max - 1e-9;

  double _normalize(double raw) {
    final clamped = raw.clamp(widget.min, widget.max).toDouble();

    final stepsFromMin = ((clamped - widget.min) / widget.step).round();

    final snapped = widget.min + stepsFromMin * widget.step;

    final bounded = snapped.clamp(widget.min, widget.max).toDouble();

    // Avoid binary floating-point noise.
    return double.parse(bounded.toStringAsPrecision(10));
  }

  void _stepBy(int deltaSteps) {
    if (!_isInteractive) return;

    final next = _normalize(_value + deltaSteps * widget.step);

    if (next == _value) {
      _stopRepeating();
      return;
    }

    setState(() => _value = next);

    final key = widget.fieldKey;

    if (key != null) {
      _form?.clearError(key);
    }

    widget.onChanged?.call(next);
  }

  // ---------------------------------------------------------------------------
  // Long press and repeat
  // ---------------------------------------------------------------------------

  void _startHold(int direction) {
    if (!_isInteractive) return;

    if (_editing) {
      _commitManualInput();
    }

    _stopRepeating();

    _activeDirection = direction;
    _stepBy(direction);

    if (!widget.allowLongPress) return;

    _delayTimer = Timer(widget.longPressDelay, () {
      if (!mounted || !_isInteractive || _activeDirection != direction) {
        return;
      }

      _repeatTimer = Timer.periodic(widget.repeatInterval, (_) {
        if (!mounted || !_isInteractive || _activeDirection != direction) {
          _stopRepeating();
          return;
        }

        final canContinue = direction < 0 ? _canDecrement : _canIncrement;

        if (!canContinue) {
          _stopRepeating();
          return;
        }

        _stepBy(direction);
      });
    });
  }

  void _stopRepeating() {
    _delayTimer?.cancel();
    _delayTimer = null;

    _repeatTimer?.cancel();
    _repeatTimer = null;

    _activeDirection = 0;
  }

  // ---------------------------------------------------------------------------
  // Formatting
  // ---------------------------------------------------------------------------

  String _formatValue(double value) {
    if (widget.formatter != null) {
      return widget.formatter!(value);
    }

    final isWhole = (value - value.roundToDouble()).abs() < 1e-9;

    return isWhole ? value.round().toString() : value.toString();
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = UIScope.of(context);
    final interactive = _isInteractive;

    final formError = widget.fieldKey == null
        ? null
        : _form?.errorOf(widget.fieldKey!);

    final effectiveError = formError ?? widget.errorText;

    final hasError = effectiveError != null && effectiveError.isNotEmpty;

    final height = theme.resolveFieldHeight() ?? 44;
    final radius = theme.resolveRadius(context);

    final borderColor = hasError
        ? theme.resolveError(context)
        : theme.resolveBorder(context);

    final disabledFill = (theme.config.disabledColor ?? const Color(0xFF94A3B8))
        .withValues(alpha: 0.14);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.label != null) ...[
          UIFieldLabel(text: widget.label!),
          const SizedBox(height: 6),
        ],

        Container(
          height: height,
          decoration: BoxDecoration(
            color: interactive ? theme.resolveSurface(context) : disabledFill,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: borderColor, width: 1.25),
          ),
          child: Row(
            children: [
              _StepButton(
                symbol: '−',
                enabled: _canDecrement,
                height: height,
                theme: theme,
                onStart: () => _startHold(-1),
                onEnd: _stopRepeating,
              ),

              Container(
                width: 1,
                height: double.infinity,
                color: borderColor.withValues(alpha: 0.5),
              ),

              Expanded(
                child: _editing && interactive
                    ? Focus(
                        onKeyEvent: _handleBackspaceKey,
                        child: EditableText(
                          controller: _textController,
                          focusNode: _focusNode,
                          style: theme.resolveInputTextStyle(context),
                          cursorColor: theme.resolveFocus(context),
                          backgroundCursorColor: theme.resolveBorder(context),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          keyboardType:
                              widget.keyboardType ??
                              const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                          textInputAction: TextInputAction.done,
                          autocorrect: false,
                          enableSuggestions: false,
                          enableInteractiveSelection: true,
                          onSubmitted: (_) => _commitManualInput(),
                        ),
                      )
                    : GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: widget.allowManualInput && interactive
                            ? _beginManualEdit
                            : null,
                        child: Center(
                          child: Text(
                            _formatValue(_value),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme
                                .resolveInputTextStyle(context)
                                .copyWith(
                                  color: interactive
                                      ? null
                                      : const Color(0xFF94A3B8),
                                ),
                          ),
                        ),
                      ),
              ),

              Container(
                width: 1,
                height: double.infinity,
                color: borderColor.withValues(alpha: 0.5),
              ),

              _StepButton(
                symbol: '+',
                enabled: _canIncrement,
                height: height,
                theme: theme,
                onStart: () => _startHold(1),
                onEnd: _stopRepeating,
              ),
            ],
          ),
        ),

        if (hasError) ...[
          const SizedBox(height: 5),
          Text(
            effectiveError,
            style: theme
                .resolveErrorStyle(context)
                .copyWith(color: theme.resolveError(context)),
          ),
        ],
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Step button
// -----------------------------------------------------------------------------

class _StepButton extends StatefulWidget {
  const _StepButton({
    required this.symbol,
    required this.enabled,
    required this.height,
    required this.theme,
    required this.onStart,
    required this.onEnd,
  });

  final String symbol;
  final bool enabled;
  final double height;
  final UIKitTheme theme;
  final VoidCallback onStart;
  final VoidCallback onEnd;

  @override
  State<_StepButton> createState() => _StepButtonState();
}

class _StepButtonState extends State<_StepButton> {
  bool _pressed = false;

  void _handleDown(TapDownDetails _) {
    if (!widget.enabled) return;

    setState(() => _pressed = true);

    widget.onStart();
  }

  void _finishPress() {
    if (_pressed) {
      setState(() => _pressed = false);
    }

    widget.onEnd();
  }

  @override
  Widget build(BuildContext context) {
    final focus = widget.theme.resolveFocus(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.enabled ? _handleDown : null,
      onTapUp: (_) => _finishPress(),
      onTapCancel: _finishPress,
      child: SizedBox(
        width: widget.height.clamp(44, 56),
        height: double.infinity,
        child: ColoredBox(
          color: _pressed && widget.enabled
              ? focus.withValues(alpha: 0.12)
              : const Color(0x00000000),
          child: Center(
            child: Text(
              widget.symbol,
              style: widget.theme
                  .resolveLabelStyle(context)
                  .copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: widget.enabled
                        ? (_pressed ? focus : null)
                        : const Color(0xFF94A3B8),
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
