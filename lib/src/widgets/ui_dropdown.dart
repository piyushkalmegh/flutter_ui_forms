import 'package:flutter/widgets.dart';

import '../controllers/ui_dropdown_controller.dart';
import '../controllers/ui_selection_controller.dart';
import '../overlay/ui_anchored_overlay.dart';
import '../overlay/ui_dismiss_layer.dart';
import '../overlay/ui_menu_keyboard_nav.dart';
import '../theme/ui_kit_theme.dart';
import '../theme/ui_scope.dart';
import '../utils/ui_debouncer.dart';
import 'ui_text_field.dart';

typedef UIDropdownItemLabelBuilder<T> = String Function(T item);

typedef UIDropdownFilterBuilder<T> = List<T> Function(
  List<T> items,
  String query,
);

typedef UIDropdownSelectedBuilder<T> = Widget Function(
  BuildContext context,
  T? value,
  String label,
  bool isOpen,
);

typedef UIDropdownItemBuilder<T> = Widget Function(
  BuildContext context,
  T item,
  bool isSelected,
  bool isHighlighted,
  VoidCallback onSelect,
);

typedef UIDropdownMenuBuilder = Widget Function(
  BuildContext context,
  Widget menuContent,
);

class _DropdownArrowIcon extends StatelessWidget {
  const _DropdownArrowIcon({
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
          painter: _DropdownArrowPainter(isOpen: isOpen, color: color),
        ),
      ),
    );
  }
}

class _DropdownArrowPainter extends CustomPainter {
  const _DropdownArrowPainter({required this.isOpen, required this.color});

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
  bool shouldRepaint(covariant _DropdownArrowPainter oldDelegate) {
    return oldDelegate.isOpen != isOpen || oldDelegate.color != color;
  }
}

/// Generic dropdown primitive using [OverlayPortal], [UIScope], and [UIKitTheme]
/// with search filtering, keyboard navigation, and custom row/selection builders.
class UIDropdown<T> extends StatefulWidget {
  /// Constructor to initialize the values
  const UIDropdown({
    super.key,
    required this.items,
    required this.itemLabel,
    this.value,
    this.onChanged,
    this.hint = 'Select an option',
    this.label,
    this.helperText,
    this.errorText,
    this.preset = const UITextFieldPreset.outlined(),
    this.enabled = true,
    this.searchable = false,
    this.searchHint = 'Search...',
    this.onSearchDebounced,
    this.searchDebounceDuration = const Duration(milliseconds: 250),
    this.emptyText = 'No matching options',
    this.filterItems,
    this.selectedBuilder,
    this.itemBuilder,
    this.menuBuilder,
    this.emptyBuilder,
    this.prefixBuilder,
    this.maxMenuHeight = 260,
    this.overlayGap = 6,
    this.itemExtent = 44,
    this.matchTriggerWidth = true,
    this.menuWidth,
    this.itemEquality,
  });

  /// Variable initialization
  final List<T> items;
  final UIDropdownItemLabelBuilder<T> itemLabel;
  final T? value;
  final ValueChanged<T?>? onChanged;
  final String hint;
  final String? label;
  final String? helperText;
  final String? errorText;
  final UITextFieldPreset preset;
  final bool enabled;
  final bool searchable;
  final ValueChanged<String>? onSearchDebounced;
  final Duration searchDebounceDuration;
  final String searchHint;
  final String emptyText;
  final UIDropdownFilterBuilder<T>? filterItems;
  final UIDropdownSelectedBuilder<T>? selectedBuilder;
  final UIDropdownItemBuilder<T>? itemBuilder;
  final UIDropdownMenuBuilder? menuBuilder;
  final WidgetBuilder? emptyBuilder;
  final WidgetBuilder? prefixBuilder;
  final double maxMenuHeight;
  final double overlayGap;
  final double itemExtent;
  final bool matchTriggerWidth;
  final double? menuWidth;
  final bool Function(T a, T b)? itemEquality;

  @override
  State<UIDropdown<T>> createState() => _UIDropdownState<T>();
}

class _UIDropdownState<T> extends State<UIDropdown<T>> {
  final LayerLink _layerLink = LayerLink();
  final OverlayPortalController _overlayController = OverlayPortalController();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _triggerFocusNode = FocusNode();
  final FocusNode _searchFocusNode = FocusNode();

  late final UIDropdownController _dropdownController;
  late final UISelectionController<T> _selectionController;
  late final UIDebouncer _searchDebouncer;

  List<T> _filteredItems = const [];

  @override
  void initState() {
    super.initState();
    _searchDebouncer = UIDebouncer(duration: widget.searchDebounceDuration);
    final initialValue = widget.value;
    _selectionController = UISelectionController<T>(
      allowMultiple: false,
      initialSelection: initialValue == null ? const [] : <T>[initialValue],
      itemsEqual: widget.itemEquality,
    );

    _dropdownController = UIDropdownController(
      itemCount: 0,
      searchDebounce: Duration.zero,
    )..addListener(_handleControllerChanged);

    _recomputeFilteredItems(syncHighlight: false);
    _dropdownController.updateItemCount(_filteredItems.length);
  }

  @override
  void didUpdateWidget(covariant UIDropdown<T> oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.searchDebounceDuration != widget.searchDebounceDuration) {
      _searchDebouncer.dispose();
      _searchDebouncer = UIDebouncer(duration: widget.searchDebounceDuration);
    }

    final nextValue = widget.value;
    if (!_isSameItem(oldWidget.value, nextValue)) {
      _selectionController.replaceAll(
        nextValue == null ? const [] : <T>[nextValue],
      );
    }

    if (oldWidget.items != widget.items ||
        oldWidget.filterItems != widget.filterItems ||
        oldWidget.itemEquality != widget.itemEquality) {
      _recomputeFilteredItems(syncHighlight: _dropdownController.isOpen);
    }

    if (!widget.enabled && _dropdownController.isOpen) {
      _closeMenu(restoreFocus: false);
    }
  }

  @override
  void dispose() {
    _dropdownController
      ..removeListener(_handleControllerChanged)
      ..dispose();
    _selectionController.dispose();
    if (_overlayController.isShowing) {
      _overlayController.hide();
    }
    _searchDebouncer.dispose();
    _searchController.dispose();
    _triggerFocusNode.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _handleControllerChanged() {
    if (_dropdownController.isOpen && !_overlayController.isShowing) {
      _overlayController.show();
    } else if (!_dropdownController.isOpen && _overlayController.isShowing) {
      _overlayController.hide();
    }
    if (mounted) {
      setState(() {});
    }
  }

  bool _isSameItem(T? a, T? b) {
    if (a == null || b == null) return a == b;
    if (widget.itemEquality != null) {
      return widget.itemEquality!(a, b);
    }
    return a == b;
  }

  void _recomputeFilteredItems({bool syncHighlight = true}) {
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      _filteredItems = List<T>.from(widget.items);
    } else if (widget.filterItems != null) {
      _filteredItems = widget.filterItems!(widget.items, query);
    } else {
      final lower = query.toLowerCase();
      _filteredItems = widget.items
          .where((item) => widget.itemLabel(item).toLowerCase().contains(lower))
          .toList();
    }

    _dropdownController.updateItemCount(_filteredItems.length);

    if (!syncHighlight) return;
    if (_filteredItems.isEmpty) {
      _dropdownController.setHighlightedIndex(-1);
    } else {
      final currentValue = _selectionController.singleValue ?? widget.value;
      final selectedIdx = _filteredItems.indexWhere(
        (item) => _isSameItem(item, currentValue),
      );
      _dropdownController.setHighlightedIndex(
        selectedIdx >= 0 ? selectedIdx : 0,
      );
    }
  }

  void _openMenu() {
    if (!widget.enabled || _dropdownController.isOpen) return;
    _searchController.clear();
    _recomputeFilteredItems(syncHighlight: false);

    final currentValue = _selectionController.singleValue ?? widget.value;
    final selectedIdx = _filteredItems.indexWhere(
      (item) => _isSameItem(item, currentValue),
    );
    _dropdownController.open(
      initialHighlightIndex: selectedIdx >= 0 ? selectedIdx : 0,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_dropdownController.isOpen) return;
      if (widget.searchable) {
        _searchFocusNode.requestFocus();
      } else {
        _triggerFocusNode.requestFocus();
      }
    });
  }

  void _closeMenu({bool restoreFocus = true}) {
    if (!_dropdownController.isOpen && !_overlayController.isShowing) return;
    _searchDebouncer.cancel();
    _dropdownController.close(clearQuery: true);
    if (restoreFocus && mounted && widget.enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_dropdownController.isOpen) {
          _triggerFocusNode.requestFocus();
        }
      });
    }
  }

  void _toggleMenu() {
    if (_dropdownController.isOpen) {
      _closeMenu();
    } else {
      _openMenu();
    }
  }

  void _selectAt(int index) {
    if (index < 0 || index >= _filteredItems.length) return;
    final item = _filteredItems[index];
    _selectionController.selectSingle(item);
    widget.onChanged?.call(item);
    _closeMenu();
  }

  Color _disabledBaseColor(UIKitTheme uiTheme) {
    return uiTheme.config.disabledColor ?? const Color(0xFF94A3B8);
  }

  Color _resolveBorderColor(UIKitTheme uiTheme, bool hasError) {
    final isOpen = _dropdownController.isOpen;
    if (!widget.enabled) {
      return widget.preset.disabledColor ?? _disabledBaseColor(uiTheme);
    }
    if (hasError) {
      return widget.preset.errorColor ?? uiTheme.resolveError(context);
    }
    if (isOpen) {
      return widget.preset.focusedBorderColor ?? uiTheme.resolveFocus(context);
    }
    return widget.preset.borderColor ?? uiTheme.resolveBorder(context);
  }

  Color _resolveBackgroundColor(UIKitTheme uiTheme) {
    if (!widget.enabled) {
      return widget.preset.disabledColor ??
          _disabledBaseColor(uiTheme).withValues(alpha: 0.14);
    }
    if (widget.preset.fillColor != null) {
      return widget.preset.fillColor!;
    }
    switch (widget.preset.variant) {
      case UITextFieldVariant.filled:
        return uiTheme.resolveBorder(context).withValues(alpha: 0.18);
      case UITextFieldVariant.outlined:
      case UITextFieldVariant.underlined:
      case UITextFieldVariant.minimal:
      case UITextFieldVariant.flowing:
        return uiTheme.resolveSurface(context);
    }
  }

  Decoration _buildTriggerDecoration(UIKitTheme uiTheme, bool hasError) {
    final isOpen = _dropdownController.isOpen;
    final bgColor = _resolveBackgroundColor(uiTheme);
    final borderColor = _resolveBorderColor(uiTheme, hasError);
    final radiusValue = widget.preset.radius ?? uiTheme.resolveRadius(context);
    final width = isOpen
        ? widget.preset.focusedBorderWidth
        : widget.preset.borderWidth;

    switch (widget.preset.variant) {
      case UITextFieldVariant.outlined:
        return BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(radiusValue),
          border: width > 0
              ? Border.all(color: borderColor, width: width)
              : null,
        );
      case UITextFieldVariant.filled:
        return BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(radiusValue),
          border: width > 0
              ? Border.all(
                  color: isOpen
                      ? borderColor
                      : borderColor.withValues(alpha: 0.45),
                  width: width,
                )
              : null,
        );
      case UITextFieldVariant.underlined:
        return BoxDecoration(
          color: bgColor,
          border: width > 0
              ? Border(
                  bottom: BorderSide(color: borderColor, width: width),
                )
              : null,
        );
      case UITextFieldVariant.minimal:
      case UITextFieldVariant.flowing:
        return BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(radiusValue),
        );
    }
  }

  Widget _buildDefaultSelectedContent(
    BuildContext context,
    UIKitTheme uiTheme,
    String displayText,
    bool isPlaceholder,
  ) {
    final textStyle = TextStyle(
      fontSize: uiTheme.isCupertino(context) ? 15 : 14,
      color: !widget.enabled
          ? _disabledBaseColor(uiTheme)
          : isPlaceholder
          ? const Color(0xFF94A3B8)
          : const Color(0xFF0F172A),
    ).merge(isPlaceholder ? widget.preset.hintStyle : widget.preset.textStyle);

    return Text(
      displayText,
      style: textStyle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildDefaultRow(
    BuildContext context,
    UIKitTheme uiTheme,
    T item,
    bool isSelected,
    bool isHighlighted,
    VoidCallback onSelect,
  ) {
    final primary = uiTheme.resolvePrimary(context);
    final rowBg = isHighlighted
        ? primary.withValues(alpha: 0.10)
        : isSelected
        ? primary.withValues(alpha: 0.06)
        : const Color(0x00000000);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onSelect,
      child: Container(
        height: widget.itemExtent,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: rowBg),
        child: Row(
          children: [
            Expanded(
              child: Text(
                widget.itemLabel(item),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected ? primary : const Color(0xFF0F172A),
                ),
              ),
            ),
            if (isSelected)
              Text(
                '✓',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverlayMenu(BuildContext overlayContext, double maxHeight) {
    final uiTheme = UIScope.of(overlayContext);
    final effectiveWidth = widget.matchTriggerWidth ? null : widget.menuWidth;

    final radiusValue =
        widget.preset.radius ?? uiTheme.resolveRadius(overlayContext);
    final surfaceColor = uiTheme.resolveSurface(overlayContext);
    final borderColor = uiTheme.resolveBorder(overlayContext);

    final searchBarHeight = widget.searchable ? 48.0 : 0.0;
    final listMaxHeight = (maxHeight - searchBarHeight - 8.0).clamp(
      widget.itemExtent,
      widget.maxMenuHeight,
    );

    final listContent = _filteredItems.isEmpty
        ? (widget.emptyBuilder?.call(overlayContext) ??
              SizedBox(
                height: 64,
                child: Center(
                  child: Text(
                    widget.emptyText,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ))
        : ConstrainedBox(
            constraints: BoxConstraints(maxHeight: listMaxHeight),
            child: ListView.builder(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              itemCount: _filteredItems.length,
              itemBuilder: (context, index) {
                final item = _filteredItems[index];
                final isSelected = _isSameItem(item, widget.value);
                final isHighlighted =
                    index == _dropdownController.highlightedIndex;
                void onSelect() => _selectAt(index);

                if (widget.itemBuilder != null) {
                  return widget.itemBuilder!(
                    context,
                    item,
                    isSelected,
                    isHighlighted,
                    onSelect,
                  );
                }
                return _buildDefaultRow(
                  context,
                  uiTheme,
                  item,
                  isSelected,
                  isHighlighted,
                  onSelect,
                );
              },
            ),
          );

    final menuShell = Container(
      width: effectiveWidth,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(radiusValue),
        border: Border.all(color: borderColor, width: 1),
      ),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.searchable) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: borderColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(
                    radiusValue > 4 ? radiusValue - 2 : 4,
                  ),
                ),
                alignment: Alignment.centerLeft,
                child: EditableText(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF0F172A),
                  ),
                  cursorColor: uiTheme.resolveFocus(overlayContext),
                  backgroundCursorColor: borderColor,
                  selectionColor: uiTheme
                      .resolveFocus(overlayContext)
                      .withValues(alpha: 0.22),
                  onChanged: (query) {
                    _dropdownController.setSearchQuery(query, immediate: true);
                    setState(() {
                      _recomputeFilteredItems();
                    });
                    if (widget.onSearchDebounced != null) {
                      _searchDebouncer.run(() {
                        if (mounted && _dropdownController.isOpen) {
                          widget.onSearchDebounced?.call(query);
                        }
                      }, overrideDuration: widget.searchDebounceDuration);
                    }
                  },
                ),
              ),
            ),
          ],
          listContent,
        ],
      ),
    );

    final wrappedMenu = widget.menuBuilder != null
        ? widget.menuBuilder!(overlayContext, menuShell)
        : menuShell;

    return UIDismissLayer(
      onDismiss: () => _closeMenu(),
      child: UIMenuKeyboardNav(
        controller: _dropdownController,
        onSelectHighlighted: _selectAt,
        onDismiss: () => _closeMenu(),
        child: wrappedMenu,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uiTheme = UIScope.of(context);
    final isOpen = _dropdownController.isOpen;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    final hPad =
        widget.preset.horizontalPadding ?? uiTheme.config.horizontalPadding;
    final vPad =
        widget.preset.verticalPadding ?? uiTheme.config.verticalPadding;

    final effectiveValue = widget.value ?? _selectionController.singleValue;
    final hasValue = effectiveValue != null;
    final displayText = hasValue
        ? widget.itemLabel(effectiveValue as T)
        : widget.hint;

    final selectedWidget = widget.selectedBuilder != null
        ? widget.selectedBuilder!(context, effectiveValue, displayText, isOpen)
        : _buildDefaultSelectedContent(
            context,
            uiTheme,
            displayText,
            !hasValue,
          );

    final prefixWidget = widget.prefixBuilder?.call(context);

    final chevronColor = !widget.enabled
        ? _disabledBaseColor(uiTheme)
        : hasError
        ? uiTheme.resolveError(context)
        : isOpen
        ? uiTheme.resolveFocus(context)
        : const Color(0xFF475569);

    final triggerBox = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.enabled ? _toggleMenu : null,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
        decoration: _buildTriggerDecoration(uiTheme, hasError),
        child: Row(
          children: [
            if (prefixWidget != null) ...[
              prefixWidget,
              const SizedBox(width: 8),
            ],
            Expanded(child: selectedWidget),
            const SizedBox(width: 8),
            _DropdownArrowIcon(isOpen: isOpen, color: chevronColor, size: 18.0),
            const SizedBox(width: 5),
          ],
        ),
      ),
    );

    final anchoredTrigger = UIMenuKeyboardNav(
      controller: _dropdownController,
      focusNode: _triggerFocusNode,
      onSelectHighlighted: _selectAt,
      onDismiss: () => _closeMenu(),
      child: Focus(
        canRequestFocus: widget.enabled,
        skipTraversal: true,
        child: UIAnchoredOverlay(
          controller: _overlayController,
          layerLink: _layerLink,
          matchTargetWidth: widget.matchTriggerWidth,
          preferredGap: widget.overlayGap,
          maxMenuHeight: widget.maxMenuHeight,
          target: triggerBox,
          overlayBuilder: _buildOverlayMenu,
        ),
      ),
    );

    final supportingWidget = hasError
        ? Text(
            widget.errorText!,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)
                .copyWith(
                  color:
                      widget.preset.errorColor ?? uiTheme.resolveError(context),
                )
                .merge(widget.preset.errorStyle),
          )
        : (widget.helperText != null
              ? Text(
                  widget.helperText!,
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
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: hasError
                  ? (widget.preset.errorColor ?? uiTheme.resolveError(context))
                  : isOpen
                  ? uiTheme.resolveFocus(context)
                  : const Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 6),
        ],
        anchoredTrigger,
        if (supportingWidget != null) ...[
          const SizedBox(height: 5),
          supportingWidget,
        ],
      ],
    );
  }
}
