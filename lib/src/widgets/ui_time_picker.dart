import 'package:flutter/widgets.dart';

import '../overlay/ui_anchored_popup.dart';
import '../theme/ui_kit_theme.dart';
import '../theme/ui_scope.dart';
import '../utils/ui_field_label.dart';
import '../utils/ui_form.dart';
import '../utils/ui_picker_formatters.dart';

/// Zero-dependency anchored time picker compatible with [UIScope] and [UIForm].
class UITimePicker extends StatefulWidget {
  const UITimePicker({
    super.key,
    this.value,
    this.onChanged,
    this.fieldKey,
    this.label,
    this.placeholder = 'Select time',
    this.errorText,
    this.enabled = true,
    this.use24Hour = false,
    this.minuteStep = 1,
    this.allowClear = true,
    this.maxPopupWidth = 320,
    this.preferredGap = 6,
    this.maxPopupHeight = 280,
    this.minPopupHeight = 180,
    this.preferFlipAbove = true,
  }) : assert(minuteStep >= 1 && minuteStep <= 30, 'minuteStep must be 1..30');

  final UITimeValue? value;
  final ValueChanged<UITimeValue?>? onChanged;
  final String? fieldKey;
  final String? label;
  final String placeholder;
  final String? errorText;
  final bool enabled;
  final bool use24Hour;
  final int minuteStep;
  final bool allowClear;
  final double maxPopupWidth;
  final double preferredGap;
  final double maxPopupHeight;
  final double minPopupHeight;
  final bool preferFlipAbove;

  @override
  State<UITimePicker> createState() => _UITimePickerState();
}

class _UITimePickerState extends State<UITimePicker> {
  final GlobalKey _triggerKey = GlobalKey();
  final UIAnchoredPopupController _popup = UIAnchoredPopupController();

  bool _isOpen = false;
  UITimeValue? _selected;
  UIFormController? _form;

  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;

  // Track live wheel indices inside _UITimePickerState so selected rows highlight cleanly:
  int _liveHourIndex = 0;
  int _liveMinuteIndex = 0;

  @override
  void initState() {
    super.initState();
    _selected = widget.value;
    final active = _selected ?? const UITimeValue(hour: 9, minute: 0);
    _hourController = FixedExtentScrollController(
      initialItem: _hourIndexFor(active),
    );
    _minuteController = FixedExtentScrollController(
      initialItem: _minuteIndexFor(active),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _form = UIForm.maybeOf(context);
  }

  @override
  void didUpdateWidget(covariant UITimePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value ||
        oldWidget.use24Hour != widget.use24Hour ||
        oldWidget.minuteStep != widget.minuteStep) {
      _selected = widget.value;
      _rebuildWheelControllers();
    }
    if (!widget.enabled && (_isOpen || _popup.isOpen)) {
      _closePopup();
    }
  }

  @override
  void dispose() {
    _popup.hide(notify: false);
    _isOpen = false;
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  void _rebuildWheelControllers() {
    final active = _selected ?? const UITimeValue(hour: 9, minute: 0);
    final oldHour = _hourController;
    final oldMinute = _minuteController;
    _hourController = FixedExtentScrollController(
      initialItem: _hourIndexFor(active),
    );
    _minuteController = FixedExtentScrollController(
      initialItem: _minuteIndexFor(active),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldHour.dispose();
      oldMinute.dispose();
    });
  }

  int _hourIndexFor(UITimeValue time) {
    return widget.use24Hour ? time.hour : time.hour12 - 1;
  }

  int _minuteIndexFor(UITimeValue time) {
    final minutes = _minuteValues();
    final rawIndex = time.minute ~/ widget.minuteStep;
    return rawIndex.clamp(0, minutes.length - 1);
  }

  List<int> _hourValues() {
    if (widget.use24Hour) {
      return List<int>.generate(24, (i) => i);
    }
    return List<int>.generate(12, (i) => i + 1);
  }

  List<int> _minuteValues() {
    return <int>[for (var m = 0; m < 60; m += widget.minuteStep) m];
  }

  void _syncWheelControllers() {
    final active = _selected ?? const UITimeValue(hour: 9, minute: 0);
    final nextHourIdx = _hourIndexFor(active);
    final nextMinuteIdx = _minuteIndexFor(active);

    if (_hourController.hasClients &&
        _hourController.selectedItem != nextHourIdx) {
      _hourController.jumpToItem(nextHourIdx);
    }
    if (_minuteController.hasClients &&
        _minuteController.selectedItem != nextMinuteIdx) {
      _minuteController.jumpToItem(nextMinuteIdx);
    }
  }

  bool get _isInteractive => widget.enabled && (_form?.isInteractive ?? true);

  void _openPopup() {
    if (!_isInteractive) return;
    final anchorContext = _triggerKey.currentContext;
    if (anchorContext == null) return;

    _syncWheelControllers();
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
            final active = _selected ?? const UITimeValue(hour: 9, minute: 0);
            final hours = _hourValues();
            final minutes = _minuteValues();

            return Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    formatTime(active, use24Hour: widget.use24Hour),
                    style: theme.resolveLabelStyle(popupContext),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 1,
                    color: theme
                        .resolveBorder(popupContext)
                        .withValues(alpha: 0.45),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 170,
                    child: Row(
                      children: [
                        Expanded(
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              // Center selection lens only behind hours & minutes
                              IgnorePointer(
                                child: Container(
                                  height: 36,
                                  margin: const EdgeInsets.only(
                                    left: 15,
                                    right: 15,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme
                                        .resolveFocus(popupContext)
                                        .withValues(alpha: 0.05),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: theme
                                          .resolveFocus(popupContext)
                                          .withValues(alpha: 0.45),
                                      width: 1,
                                    ),
                                  ),
                                ),
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    child: ListWheelScrollView.useDelegate(
                                      itemExtent: 36,
                                      diameterRatio: 1.15,
                                      perspective: 0.004,
                                      useMagnifier: true,
                                      magnification: 1.22,
                                      overAndUnderCenterOpacity: 0.45,
                                      physics: const FixedExtentScrollPhysics(),
                                      controller: _hourController,
                                      onSelectedItemChanged: (idx) {
                                        final hourIdx = idx % hours.length;
                                        final picked = hours[hourIdx];
                                        final nextHour = widget.use24Hour
                                            ? picked
                                            : (active.isPm
                                                  ? (picked % 12) + 12
                                                  : picked % 12);
                                        _commit(
                                          active.copyWith(hour: nextHour),
                                          onLocalUpdate: () => setPopupState(
                                            () => _liveHourIndex = hourIdx,
                                          ),
                                        );
                                      },
                                      // Hours wheel
                                      childDelegate: ListWheelChildBuilderDelegate(
                                        builder: (context, idx) {
                                          final hourIdx = idx % hours.length;
                                          final isCenter =
                                              hourIdx == _liveHourIndex;
                                          return Center(
                                            child: Text(
                                              hours[hourIdx].toString().padLeft(
                                                2,
                                                '0',
                                              ),
                                              style: theme
                                                  .resolveInputTextStyle(
                                                    context,
                                                  )
                                                  .copyWith(
                                                    fontSize: isCenter
                                                        ? 18
                                                        : 14,
                                                    fontWeight: isCenter
                                                        ? FontWeight.w700
                                                        : FontWeight.w400,
                                                    color: isCenter
                                                        ? theme.resolveFocus(
                                                            context,
                                                          )
                                                        : theme
                                                              .resolveInputTextStyle(
                                                                context,
                                                              )
                                                              .color
                                                              ?.withValues(
                                                                alpha: 0.55,
                                                              ),
                                                  ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: ListWheelScrollView.useDelegate(
                                      itemExtent: 36,
                                      diameterRatio: 1.15,
                                      perspective: 0.004,
                                      useMagnifier: true,
                                      magnification: 1.22,
                                      overAndUnderCenterOpacity: 0.45,
                                      physics: const FixedExtentScrollPhysics(),
                                      controller: _minuteController,
                                      onSelectedItemChanged: (idx) {
                                        final minIdx = idx % minutes.length;
                                        _commit(
                                          active.copyWith(
                                            minute: minutes[minIdx],
                                          ),
                                          onLocalUpdate: () => setPopupState(
                                            () => _liveMinuteIndex = minIdx,
                                          ),
                                        );
                                      },
                                      // Minute wheel
                                      childDelegate: ListWheelChildBuilderDelegate(
                                        builder: (context, idx) {
                                          final minIdx = idx % minutes.length;
                                          final isCenter =
                                              minIdx == _liveMinuteIndex;
                                          return Center(
                                            child: Text(
                                              minutes[minIdx]
                                                  .toString()
                                                  .padLeft(2, '0'),
                                              style: theme
                                                  .resolveInputTextStyle(
                                                    context,
                                                  )
                                                  .copyWith(
                                                    fontSize: isCenter
                                                        ? 18
                                                        : 14,
                                                    fontWeight: isCenter
                                                        ? FontWeight.w700
                                                        : FontWeight.w400,
                                                    color: isCenter
                                                        ? theme.resolveFocus(
                                                            context,
                                                          )
                                                        : theme
                                                              .resolveInputTextStyle(
                                                                context,
                                                              )
                                                              .color
                                                              ?.withValues(
                                                                alpha: 0.55,
                                                              ),
                                                  ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (!widget.use24Hour) ...[
                          const SizedBox(width: 10),
                          _buildPeriodSelector(
                            context: popupContext,
                            theme: theme,
                            active: active,
                            onChanged: (next) {
                              _commit(
                                next,
                                onLocalUpdate: () => setPopupState(() {}),
                              );
                            },
                          ),
                        ],
                      ],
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
                          final now = DateTime.now();
                          _commit(
                            UITimeValue(hour: now.hour, minute: now.minute),
                            syncWheels: true,
                            onLocalUpdate: () => setPopupState(() {}),
                          );
                        },
                        child: Text(
                          'Now',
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
                          'Done',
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

  void _commit(
    UITimeValue? next, {
    bool syncWheels = false,
    VoidCallback? onLocalUpdate,
  }) {
    setState(() => _selected = next);
    onLocalUpdate?.call();
    if (syncWheels) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncWheelControllers();
      });
    }
    final key = widget.fieldKey;
    if (key != null) {
      _form?.clearError(key);
    }
    widget.onChanged?.call(next);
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
                    : formatTime(_selected!, use24Hour: widget.use24Hour),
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

  Widget _buildPeriodSelector({
    required BuildContext context,
    required UIKitTheme theme,
    required UITimeValue active,
    required ValueChanged<UITimeValue> onChanged,
  }) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final isPm in const [false, true])
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              final baseHour = active.hour % 12;
              onChanged(active.copyWith(hour: isPm ? baseHour + 12 : baseHour));
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: active.isPm == isPm ? theme.resolveFocus(context) : null,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                isPm ? 'PM' : 'AM',
                style: theme
                    .resolveLabelStyle(context)
                    .copyWith(
                      color: active.isPm == isPm
                          ? const Color(0xFFFFFFFF)
                          : null,
                    ),
              ),
            ),
          ),
      ],
    );
  }
}
