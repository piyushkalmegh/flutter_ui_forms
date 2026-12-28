import 'package:flutter/widgets.dart';

import '../utils/ui_debouncer.dart';

/// Manages popup open/close state, keyboard highlight index, and filter query
/// for dropdown and combobox widgets without coupling to overlay geometry.
class UIDropdownController extends ChangeNotifier {
  UIDropdownController({
    this._itemCount = 0,
    this._isItemEnabled,
    Duration searchDebounce = const Duration(milliseconds: 180),
    this._onDebouncedQueryChanged,
  }) : _debouncer = searchDebounce > Duration.zero
           ? UIDebouncer(duration: searchDebounce)
           : null;

  int _itemCount;
  bool Function(int index)? _isItemEnabled;
  ValueChanged<String>? _onDebouncedQueryChanged;
  final UIDebouncer? _debouncer;

  bool _isOpen = false;
  int _highlightedIndex = -1;
  String _searchQuery = '';
  int _typeAheadIndex = -1;

  bool get isOpen => _isOpen;
  int get highlightedIndex => _highlightedIndex;
  String get searchQuery => _searchQuery;
  int get itemCount => _itemCount;

  /// Updates the total visible option count after filtering or item changes.
  void updateItemCount(int count, {bool Function(int index)? isItemEnabled}) {
    final normalized = count < 0 ? 0 : count;
    var changed = false;

    if (_itemCount != normalized) {
      _itemCount = normalized;
      changed = true;
    }
    if (isItemEnabled != null) {
      _isItemEnabled = isItemEnabled;
    }

    if (_highlightedIndex >= _itemCount) {
      _highlightedIndex = _itemCount == 0
          ? -1
          : _findEnabledIndex(_itemCount - 1, -1);
      changed = true;
    } else if (_highlightedIndex >= 0 && !_isEnabled(_highlightedIndex)) {
      _highlightedIndex = _findEnabledIndex(_highlightedIndex, 1);
      changed = true;
    }

    if (changed) notifyListeners();
  }

  void open({int? initialHighlightIndex}) {
    final nextIndex = _resolveOpenIndex(initialHighlightIndex);
    final changed = !_isOpen || _highlightedIndex != nextIndex;
    _isOpen = true;
    _highlightedIndex = nextIndex;
    if (changed) notifyListeners();
  }

  void close({bool clearQuery = false}) {
    var changed = false;
    if (_isOpen) {
      _isOpen = false;
      changed = true;
    }
    if (_highlightedIndex != -1) {
      _highlightedIndex = -1;
      changed = true;
    }
    if (clearQuery && _searchQuery.isNotEmpty) {
      _searchQuery = '';
      _debouncer?.cancel();
      changed = true;
    }
    if (changed) notifyListeners();
  }

  void toggle({int? initialHighlightIndex}) {
    if (_isOpen) {
      close();
    } else {
      open(initialHighlightIndex: initialHighlightIndex);
    }
  }

  void setHighlightedIndex(int index) {
    if (index < 0 || index >= _itemCount || !_isEnabled(index)) {
      if (_highlightedIndex != -1) {
        _highlightedIndex = -1;
        notifyListeners();
      }
      return;
    }
    if (_highlightedIndex != index) {
      _highlightedIndex = index;
      notifyListeners();
    }
  }

  void moveHighlight(int delta) {
    if (_itemCount == 0) return;
    if (!_isOpen) {
      open();
      return;
    }

    final start = _highlightedIndex < 0
        ? (delta >= 0 ? 0 : _itemCount - 1)
        : _highlightedIndex + delta;
    final next = _findEnabledIndex(start, delta >= 0 ? 1 : -1);
    if (next != -1 && next != _highlightedIndex) {
      _highlightedIndex = next;
      notifyListeners();
    }
  }

  void highlightFirst() {
    if (_itemCount == 0) return;
    final next = _findEnabledIndex(0, 1);
    if (next != -1 && next != _highlightedIndex) {
      _highlightedIndex = next;
      notifyListeners();
    }
  }

  void highlightLast() {
    if (_itemCount == 0) return;
    final next = _findEnabledIndex(_itemCount - 1, -1);
    if (next != -1 && next != _highlightedIndex) {
      _highlightedIndex = next;
      notifyListeners();
    }
  }

  /// Updates the active filter query; debounces downstream search callbacks
  /// without mutating any [TextEditingController] composing range.
  void setSearchQuery(String query, {bool immediate = false}) {
    final queryChanged = _searchQuery != query;
    _searchQuery = query;

    if (immediate || _debouncer == null) {
      _debouncer?.cancel();
      _onDebouncedQueryChanged?.call(query);
    } else {
      _debouncer.run(() => _onDebouncedQueryChanged?.call(_searchQuery));
    }

    if (queryChanged) notifyListeners();
  }

  void setOnDebouncedQueryChanged(ValueChanged<String>? callback) {
    _onDebouncedQueryChanged = callback;
  }

  /// Optional single-character or prefix jump for closed/keyboard-driven menus.
  int? matchTypeAhead(
    String prefix,
    int itemCount,
    String Function(int index) labelAt,
  ) {
    final normalized = prefix.trim().toLowerCase();
    if (normalized.isEmpty || itemCount <= 0) return null;

    final start = (_typeAheadIndex + 1) % itemCount;
    for (var offset = 0; offset < itemCount; offset++) {
      final index = (start + offset) % itemCount;
      if (!_isEnabled(index)) continue;
      if (labelAt(index).toLowerCase().startsWith(normalized)) {
        _typeAheadIndex = index;
        setHighlightedIndex(index);
        return index;
      }
    }
    return null;
  }

  bool _isEnabled(int index) => _isItemEnabled?.call(index) ?? true;

  int _resolveOpenIndex(int? preferred) {
    if (_itemCount == 0) return -1;
    if (preferred != null &&
        preferred >= 0 &&
        preferred < _itemCount &&
        _isEnabled(preferred)) {
      return preferred;
    }
    return _findEnabledIndex(0, 1);
  }

  int _findEnabledIndex(int start, int step) {
    if (_itemCount == 0) return -1;
    var index = start.clamp(0, _itemCount - 1);
    for (var visited = 0; visited < _itemCount; visited++) {
      if (_isEnabled(index)) return index;
      index = (index + step + _itemCount) % _itemCount;
    }
    return -1;
  }

  @override
  void dispose() {
    _debouncer?.cancel();
    super.dispose();
  }
}
