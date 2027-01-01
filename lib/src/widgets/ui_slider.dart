import 'package:flutter/widgets.dart';

import '../theme/ui_scope.dart';
import '../utils/ui_field_label.dart';
import '../utils/ui_form.dart';

/// Builder for a custom slider thumb/tip widget.
typedef UISliderThumbBuilder = Widget Function(
  BuildContext context,
  double value,
  bool dragging,
  bool enabled,
);

/// Zero-dependency single-thumb slider compatible with [UIScope] and [UIForm].
class UISlider extends StatefulWidget {
  const UISlider({
    super.key,
    required this.value,
    this.onChanged,
    this.fieldKey,
    this.label,
    this.errorText,
    this.enabled = true,
    this.min = 0,
    this.max = 100,
    this.divisions,
    this.showValueLabel = true,
    this.formatter,
    this.trackHeight = 4.0,
    this.thumbRadius = 10.0,
    this.thumbBuilder,
  }) : assert(min < max, 'min must be less than max'),
       assert(
         divisions == null || divisions > 0,
         'divisions must be greater than 0',
       ),
       assert(trackHeight > 0, 'trackHeight must be greater than 0'),
       assert(thumbRadius > 0, 'thumbRadius must be greater than 0');

  final double value;
  final ValueChanged<double>? onChanged;
  final String? fieldKey;
  final String? label;
  final String? errorText;
  final bool enabled;
  final double min;
  final double max;
  final int? divisions;
  final bool showValueLabel;
  final String Function(double value)? formatter;
  final double trackHeight;
  final double thumbRadius;
  final UISliderThumbBuilder? thumbBuilder;

  @override
  State<UISlider> createState() => _UISliderState();
}

class _UISliderState extends State<UISlider> {
  UIFormController? _form;
  late double _value;
  bool _dragging = false;

  @override
  void initState() {
    super.initState();
    _value = _normalize(widget.value);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _form = UIForm.maybeOf(context);
  }

  @override
  void didUpdateWidget(covariant UISlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value ||
        oldWidget.min != widget.min ||
        oldWidget.max != widget.max ||
        oldWidget.divisions != widget.divisions) {
      _value = _normalize(widget.value);
    }
    if (!_isInteractive) {
      _dragging = false;
    }
  }

  bool get _isInteractive => widget.enabled && (_form?.isInteractive ?? true);

  double _normalize(double raw) {
    final clamped = raw.clamp(widget.min, widget.max).toDouble();
    final divisions = widget.divisions;
    if (divisions == null) {
      return clamped;
    }
    final span = widget.max - widget.min;
    final step = span / divisions;
    final steps = ((clamped - widget.min) / step).round();
    final snapped = widget.min + steps * step;
    final bounded = snapped.clamp(widget.min, widget.max).toDouble();
    return double.parse(bounded.toStringAsPrecision(10));
  }

  double get _fraction {
    final span = widget.max - widget.min;
    if (span <= 0) return 0;
    return ((_value - widget.min) / span).clamp(0.0, 1.0);
  }

  void _updateFromLocalDx(double localDx, double trackWidth) {
    if (!_isInteractive || trackWidth <= 0) return;
    final ratio = (localDx / trackWidth).clamp(0.0, 1.0);
    final raw = widget.min + ratio * (widget.max - widget.min);
    final next = _normalize(raw);
    if (next == _value) return;

    setState(() => _value = next);

    final key = widget.fieldKey;
    if (key != null) {
      _form?.clearError(key);
    }
    widget.onChanged?.call(next);
  }

  String _formatValue(double v) {
    if (widget.formatter != null) return widget.formatter!(v);
    if (widget.divisions != null) {
      final isWhole = (v - v.roundToDouble()).abs() < 1e-9;
      return isWhole ? v.round().toString() : v.toStringAsFixed(1);
    }
    return v.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final theme = UIScope.of(context);
    final interactive = _isInteractive;

    final formError = widget.fieldKey == null
        ? null
        : _form?.errorOf(widget.fieldKey!);
    final effectiveError = formError ?? widget.errorText;
    final hasError = effectiveError != null && effectiveError.isNotEmpty;

    final focusColor = theme.resolveFocus(context);
    final borderColor = hasError
        ? theme.resolveError(context)
        : theme.resolveBorder(context);
    final disabledColor = theme.config.disabledColor ?? const Color(0xFF94A3B8);
    final activeTrackColor = interactive ? focusColor : disabledColor;
    final inactiveTrackColor = borderColor.withValues(alpha: 0.35);

    final trackHeight = widget.trackHeight;
    final thumbRadius = widget.thumbRadius;
    final touchHeight = (thumbRadius * 2 + 16).clamp(36.0, 64.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.label != null || widget.showValueLabel) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (widget.label != null)
                Expanded(child: UIFieldLabel(text: widget.label!)),
              if (widget.showValueLabel)
                Text(
                  _formatValue(_value),
                  style: theme
                      .resolveHintStyle(context)
                      .copyWith(
                        color: interactive ? focusColor : disabledColor,
                        fontWeight: FontWeight.w600,
                      ),
                ),
            ],
          ),
          const SizedBox(height: 6),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            final totalWidth = constraints.maxWidth.isFinite
                ? constraints.maxWidth
                : 240.0;
            final usableWidth = (totalWidth - thumbRadius * 2).clamp(
              1.0,
              double.infinity,
            );
            final thumbCenterX = thumbRadius + _fraction * usableWidth;

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: interactive
                  ? (details) {
                      setState(() => _dragging = true);
                      _updateFromLocalDx(
                        details.localPosition.dx - thumbRadius,
                        usableWidth,
                      );
                    }
                  : null,
              onHorizontalDragUpdate: interactive
                  ? (details) {
                      _updateFromLocalDx(
                        details.localPosition.dx - thumbRadius,
                        usableWidth,
                      );
                    }
                  : null,
              onHorizontalDragEnd: interactive
                  ? (_) => setState(() => _dragging = false)
                  : null,
              onHorizontalDragCancel: interactive
                  ? () => setState(() => _dragging = false)
                  : null,
              onTapDown: interactive
                  ? (details) {
                      _updateFromLocalDx(
                        details.localPosition.dx - thumbRadius,
                        usableWidth,
                      );
                    }
                  : null,
              child: SizedBox(
                height: touchHeight,
                width: totalWidth,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.centerLeft,
                  children: [
                    // Inactive track
                    Positioned(
                      left: thumbRadius,
                      right: thumbRadius,
                      child: Container(
                        height: trackHeight,
                        decoration: BoxDecoration(
                          color: inactiveTrackColor,
                          borderRadius: BorderRadius.circular(trackHeight / 2),
                        ),
                      ),
                    ),
                    // Active track
                    Positioned(
                      left: thumbRadius,
                      width: (_fraction * usableWidth).clamp(0.0, usableWidth),
                      child: Container(
                        height: trackHeight,
                        decoration: BoxDecoration(
                          color: activeTrackColor,
                          borderRadius: BorderRadius.circular(trackHeight / 2),
                        ),
                      ),
                    ),
                    // Thumb / custom tip
                    Positioned(
                      left: thumbCenterX - thumbRadius,
                      child: SizedBox(
                        width: thumbRadius * 2,
                        height: thumbRadius * 2,
                        child: Center(
                          child:
                              widget.thumbBuilder?.call(
                                context,
                                _value,
                                _dragging,
                                interactive,
                              ) ??
                              Container(
                                width: thumbRadius * 2,
                                height: thumbRadius * 2,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: theme.resolveSurface(context),
                                  border: Border.all(
                                    color: activeTrackColor,
                                    width: _dragging ? 3 : 2,
                                  ),
                                  boxShadow: _dragging
                                      ? [
                                          BoxShadow(
                                            color: focusColor.withValues(
                                              alpha: 0.25,
                                            ),
                                            blurRadius: 8,
                                            spreadRadius: 3,
                                          ),
                                        ]
                                      : null,
                                ),
                              ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        if (hasError) ...[
          const SizedBox(height: 4),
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
