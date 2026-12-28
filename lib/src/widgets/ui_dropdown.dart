import 'package:flutter/widgets.dart';

import '../controllers/ui_dropdown_controller.dart';
import '../controllers/ui_selection_controller.dart';
import '../overlay/ui_anchored_overlay.dart';
import '../overlay/ui_dismiss_layer.dart';
import '../overlay/ui_dropdown_chrome.dart';
import '../overlay/ui_dropdown_menu_shell.dart';
import '../overlay/ui_menu_keyboard_nav.dart';
import '../theme/ui_kit_theme.dart';
import '../theme/ui_scope.dart';
import '../utils/ui_debouncer.dart';
import '../utils/ui_form.dart';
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

/// Generic dropdown primitive using [OverlayPortal], [UIScope], and [UIKitTheme]
/// with search filtering, keyboard navigation, form integration, and custom builders.
class UIDropdown<T> extends StatefulWidget {
  /// Constructor to initialize the values.
  const UIDropdown({
    super.key,
    required this.items,
    required this.itemLabel,
    this.value,
    this.onChanged,
    this.fieldKey,
    this.validator,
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

  final List<T> items;
  final UIDropdownItemLabelBuilder<T> itemLabel;
  final T? value;
  final ValueChanged<T?>? onChanged;
  final String? fieldKey;
  final String? Function(T? value)? validator;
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
  late UIDebouncer _searchDebouncer;

  UIFormController? _formController;
  String? _registeredFieldKey;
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
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextForm = UIForm.maybeOf(context);
    final nextKey = widget.fieldKey;

    if (_formController != nextForm || _registeredFieldKey != nextKey) {
      _formController = nextForm;
      _registeredFieldKey = nextKey;
    }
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

    if (!_isEffectiveEnabled() && _dropdownController.isOpen) {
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

  bool _isEffectiveEnabled() {
    return widget.enabled && (_formController?.isInteractive ?? true);
  }

  T? get _effectiveValue => widget.value ?? _selectionController.singleValue;

  String? get _effectiveErrorText {
    final key = _registeredFieldKey;
    final formError = key == null ? null : _formController?.errorOf(key);
    return formError ?? widget.errorText;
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
    final equality = widget.itemEquality;
    if (equality != null) return equality(a, b);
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
      final selectedIdx = _filteredItems.indexWhere(
        (item) => _isSameItem(item, _effectiveValue),
      );
      _dropdownController.setHighlightedIndex(
        selectedIdx >= 0 ? selectedIdx : 0,
      );
    }
  }

  void _openMenu() {
    if (!_isEffectiveEnabled() || _dropdownController.isOpen) return;
    _searchController.clear();
    _recomputeFilteredItems(syncHighlight: false);

    final selectedIdx = _filteredItems.indexWhere(
      (item) => _isSameItem(item, _effectiveValue),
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
    if (restoreFocus && mounted && _isEffectiveEnabled()) {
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

    final key = _registeredFieldKey;
    if (key != null) {
      _formController?.clearError(key);
    }

    widget.onChanged?.call(item);
    _closeMenu();
  }

  void _handleSearchChanged(String query) {
    _dropdownController.setSearchQuery(query, immediate: true);
    setState(() => _recomputeFilteredItems());
    if (widget.onSearchDebounced != null) {
      _searchDebouncer.run(() {
        if (mounted && _dropdownController.isOpen) {
          widget.onSearchDebounced?.call(query);
        }
      }, overrideDuration: widget.searchDebounceDuration);
    }
  }

  Widget _buildDefaultSelectedContent(
    BuildContext context,
    UIKitTheme uiTheme,
    String displayText,
    bool isPlaceholder,
  ) {
    final disabledBase =
        uiTheme.config.disabledColor ?? const Color(0xFF94A3B8);
    final enabled = _isEffectiveEnabled();
    final textStyle = TextStyle(
      fontSize: uiTheme.isCupertino(context) ? 15 : 14,
      color: !enabled
          ? disabledBase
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
    final radius =
        widget.preset.radius ?? uiTheme.resolveRadius(overlayContext);
    final searchBarHeight = widget.searchable ? 48.0 : 0.0;
    final listMaxHeight = (maxHeight - searchBarHeight - 8.0).clamp(
      widget.itemExtent,
      widget.maxMenuHeight,
    );

    final body = _filteredItems.isEmpty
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
                final isSelected = _isSameItem(item, _effectiveValue);
                final isHighlighted =
                    index == _dropdownController.highlightedIndex;
                void onSelect() => _selectAt(index);

                return widget.itemBuilder?.call(
                      context,
                      item,
                      isSelected,
                      isHighlighted,
                      onSelect,
                    ) ??
                    _buildDefaultRow(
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

    final shell = UIDropdownMenuShell(
      width: widget.matchTriggerWidth ? null : widget.menuWidth,
      radius: radius,
      searchable: widget.searchable,
      searchController: _searchController,
      searchFocusNode: _searchFocusNode,
      onSearchChanged: _handleSearchChanged,
      body: body,
    );

    final menu = widget.menuBuilder?.call(overlayContext, shell) ?? shell;

    return UIDismissLayer(
      onDismiss: () => _closeMenu(),
      child: UIMenuKeyboardNav(
        controller: _dropdownController,
        onSelectHighlighted: _selectAt,
        onDismiss: () => _closeMenu(),
        child: menu,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uiTheme = UIScope.of(context);
    final enabled = _isEffectiveEnabled();
    final isOpen = _dropdownController.isOpen;
    final errorText = _effectiveErrorText;
    final hasError = errorText?.isNotEmpty ?? false;

    final style = UIDropdownPresetStyle.resolve(
      context,
      preset: widget.preset,
      enabled: enabled,
      isOpen: isOpen,
      hasError: hasError,
    );

    final currentValue = _effectiveValue;
    final displayText = currentValue != null
        ? widget.itemLabel(currentValue as T)
        : widget.hint;

    final selectedWidget =
        widget.selectedBuilder?.call(
          context,
          currentValue,
          displayText,
          isOpen,
        ) ??
        _buildDefaultSelectedContent(
          context,
          uiTheme,
          displayText,
          currentValue == null,
        );

    final triggerBox = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? _toggleMenu : null,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal:
              widget.preset.horizontalPadding ??
              uiTheme.config.horizontalPadding,
          vertical:
              widget.preset.verticalPadding ?? uiTheme.config.verticalPadding,
        ),
        decoration: style.decoration,
        child: Row(
          children: [
            ...?switch (widget.prefixBuilder?.call(context)) {
              final prefix? => [prefix, const SizedBox(width: 8)],
              null => null,
            },
            Expanded(child: selectedWidget),
            const SizedBox(width: 8),
            UIDropdownChevron(isOpen: isOpen, color: style.chevronColor),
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
        canRequestFocus: enabled,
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

    return UIDropdownFieldFrame(
      preset: widget.preset,
      isOpen: isOpen,
      label: widget.label,
      helperText: widget.helperText,
      errorText: errorText,
      field: anchoredTrigger,
    );
  }
}
