import 'package:flutter/widgets.dart';

import '../overlay/ui_anchored_popup.dart';
import '../theme/ui_kit_theme.dart';
import '../theme/ui_scope.dart';
import '../utils/ui_field_label.dart';
import '../utils/ui_form.dart';
import '../utils/ui_picker_formatters.dart';

/// Zero-dependency anchored date picker compatible with [UIScope] and [UIForm].
class UIDatePicker extends StatefulWidget {
  const UIDatePicker({
    super.key,
    this.value,
    this.onChanged,
    this.fieldKey,
    this.label,
    this.placeholder = 'Select date',
    this.errorText,
    this.enabled = true,
    this.minDate,
    this.maxDate,
    this.firstDayOfWeek = 1,
    this.formatter = formatIsoDate,
    this.allowClear = true,
    this.maxPopupWidth = 320,
    this.preferredGap = 6,
    this.maxPopupHeight = 360,
    this.minPopupHeight = 220,
    this.preferFlipAbove = true,
  }) : assert(
         firstDayOfWeek >= 1 && firstDayOfWeek <= 7,
         'firstDayOfWeek must be 1 (Mon)..7 (Sun)',
       );

  final DateTime? value;
  final ValueChanged<DateTime?>? onChanged;
  final String? fieldKey;
  final String? label;
  final String placeholder;
  final String? errorText;
  final bool enabled;
  final DateTime? minDate;
  final DateTime? maxDate;
  final int firstDayOfWeek;
  final String Function(DateTime date) formatter;
  final bool allowClear;
  final double maxPopupWidth;
  final double preferredGap;
  final double maxPopupHeight;
  final double minPopupHeight;
  final bool preferFlipAbove;

  @override
  State<UIDatePicker> createState() => _UIDatePickerState();
}

class _UIDatePickerState extends State<UIDatePicker> {
  final GlobalKey _triggerKey = GlobalKey();
  final UIAnchoredPopupController _popup = UIAnchoredPopupController();

  bool _isOpen = false;
  DateTime? _selected;
  late DateTime _viewMonth;
  UIFormController? _form;

  @override
  void initState() {
    super.initState();
    _selected = widget.value == null ? null : dateOnly(widget.value!);
    final anchor = _selected ?? DateTime.now();
    _viewMonth = DateTime(anchor.year, anchor.month, 1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _form = UIForm.maybeOf(context);
  }

  @override
  void didUpdateWidget(covariant UIDatePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _selected = widget.value == null ? null : dateOnly(widget.value!);
      if (_selected != null) {
        _viewMonth = DateTime(_selected!.year, _selected!.month, 1);
      }
    }
    if (!widget.enabled && (_isOpen || _popup.isOpen)) {
      _closePopup();
    }
  }

  @override
  void dispose() {
    _popup.hide(notify: false);
    _isOpen = false;
    super.dispose();
  }

  bool get _isInteractive => widget.enabled && (_form?.isInteractive ?? true);

  void _openPopup() {
    if (!_isInteractive) return;
    final anchorContext = _triggerKey.currentContext;
    if (anchorContext == null) return;

    setState(() => _isOpen = true);
    _popup.show(
      anchorContext: anchorContext,
      preferredWidth: widget.maxPopupWidth,
      maxHeight: widget.maxPopupHeight,
      minHeight: widget.minPopupHeight,
      gap: widget.preferredGap,
      preferFlipAbove: widget.preferFlipAbove,
      onDismiss: () {
        if (mounted && _isOpen) {
          setState(() => _isOpen = false);
        }
      },
      builder: (overlayContext, close) {
        return StatefulBuilder(
          builder: (popupContext, setPopupState) {
            final theme = UIScope.of(popupContext);
            final cells = buildMonthGrid(
              _viewMonth,
              firstDayOfWeek: widget.firstDayOfWeek,
            );
            const weekdayLabels = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
            final rotatedWeekdays = List<String>.generate(
              7,
              (i) => weekdayLabels[(widget.firstDayOfWeek - 1 + i) % 7],
            );

            return Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          setPopupState(() {
                            _viewMonth = DateTime(
                              _viewMonth.year,
                              _viewMonth.month - 1,
                              1,
                            );
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Text(
                            '‹',
                            style: theme.resolveLabelStyle(popupContext),
                          ),
                        ),
                      ),
                      Text(
                        '${_viewMonth.year}-${_viewMonth.month.toString().padLeft(2, '0')}',
                        style: theme.resolveLabelStyle(popupContext),
                      ),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          setPopupState(() {
                            _viewMonth = DateTime(
                              _viewMonth.year,
                              _viewMonth.month + 1,
                              1,
                            );
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Text(
                            '›',
                            style: theme.resolveLabelStyle(popupContext),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 1,
                    color: theme
                        .resolveBorder(popupContext)
                        .withValues(alpha: 0.45),
                  ),
                  const SizedBox(height: 8),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              for (final lbl in rotatedWeekdays)
                                Expanded(
                                  child: Center(
                                    child: Text(
                                      lbl,
                                      style: theme.resolveHintStyle(
                                        popupContext,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          for (var week = 0; week < 6; week++)
                            Row(
                              children: [
                                for (var dayIdx = 0; dayIdx < 7; dayIdx++)
                                  _buildDayCell(
                                    context: popupContext,
                                    theme: theme,
                                    day: cells[week * 7 + dayIdx],
                                    onPicked: (picked) {
                                      _commit(picked);
                                      close();
                                    },
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 1,
                    color: theme
                        .resolveBorder(popupContext)
                        .withValues(alpha: 0.45),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          _commit(DateTime.now());
                          close();
                        },
                        child: Text(
                          'Today',
                          style: theme
                              .resolveLabelStyle(popupContext)
                              .copyWith(
                                color: theme.resolveFocus(popupContext),
                              ),
                        ),
                      ),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: close,
                        child: Text(
                          'Close',
                          style: theme.resolveLabelStyle(popupContext),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _closePopup() {
    _popup.hide(notify: false);
    if (_isOpen && mounted) {
      setState(() => _isOpen = false);
    }
  }

  void _togglePopup() {
    if (_isOpen || _popup.isOpen) {
      _closePopup();
    } else {
      _openPopup();
    }
  }

  void _commit(DateTime? next) {
    final normalized = next == null
        ? null
        : clampDate(next, widget.minDate, widget.maxDate);

    setState(() {
      _selected = normalized;
      if (normalized != null) {
        _viewMonth = DateTime(normalized.year, normalized.month, 1);
      }
    });

    final key = widget.fieldKey;
    if (key != null) {
      _form?.clearError(key);
    }

    widget.onChanged?.call(normalized);
  }

  bool _isDisabledDay(DateTime day) {
    final d = dateOnly(day);
    if (widget.minDate != null && d.isBefore(dateOnly(widget.minDate!))) {
      return true;
    }
    if (widget.maxDate != null && d.isAfter(dateOnly(widget.maxDate!))) {
      return true;
    }
    return false;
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

    final borderColor = hasError
        ? theme.resolveError(context)
        : (_isOpen
              ? theme.resolveFocus(context)
              : theme.resolveBorder(context));

    final trigger = GestureDetector(
      key: _triggerKey,
      behavior: HitTestBehavior.opaque,
      onTap: interactive ? _togglePopup : null,
      child: Container(
        height: theme.resolveFieldHeight() ?? 44,
        padding: EdgeInsets.symmetric(
          horizontal: theme.config.horizontalPadding,
        ),
        decoration: BoxDecoration(
          color: interactive
              ? theme.resolveSurface(context)
              : (theme.config.disabledColor ?? const Color(0xFF94A3B8))
                    .withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(theme.resolveRadius(context)),
          border: Border.all(color: borderColor, width: _isOpen ? 1.75 : 1.25),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _selected == null
                    ? widget.placeholder
                    : widget.formatter(_selected!),
                style: _selected == null
                    ? theme.resolveHintStyle(context)
                    : theme.resolveInputTextStyle(context),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (widget.allowClear && _selected != null && interactive)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _commit(null),
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text('×', style: theme.resolveLabelStyle(context)),
                ),
              ),
          ],
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.label != null) ...[
          UIFieldLabel(text: widget.label!),
          const SizedBox(height: 6),
        ],
        trigger,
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

  Widget _buildDayCell({
    required BuildContext context,
    required UIKitTheme theme,
    required DateTime day,
    required ValueChanged<DateTime> onPicked,
  }) {
    final inMonth = day.month == _viewMonth.month;
    final disabled = _isDisabledDay(day);
    final isSelected =
        _selected != null && dateOnly(day) == dateOnly(_selected!);

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: disabled ? null : () => onPicked(day),
        child: Container(
          height: 34,
          margin: const EdgeInsets.all(1),
          alignment: Alignment.center,
          decoration: isSelected
              ? BoxDecoration(
                  color: theme.resolveFocus(context),
                  borderRadius: BorderRadius.circular(6),
                )
              : null,
          child: Text(
            '${day.day}',
            style: theme
                .resolveInputTextStyle(context)
                .copyWith(
                  color: isSelected
                      ? const Color(0xFFFFFFFF)
                      : disabled || !inMonth
                      ? const Color(0xFF94A3B8)
                      : null,
                ),
          ),
        ),
      ),
    );
  }
}
