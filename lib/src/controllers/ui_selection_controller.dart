import 'package:flutter/widgets.dart';

import '../utils/ui_item_adapter.dart';

/// Pure selection-state controller supporting single-value (`UIDropdown`) and
/// multi-value (`UIMultiDropdown`) deltas using an item equality adapter.
class UISelectionController<T> extends ChangeNotifier {
  UISelectionController({
    Iterable<T> initialSelection = const [],
    this.allowMultiple = false,
    this.maxSelections,
    this.allowEmpty = true,
    bool Function(T a, T b)? itemsEqual,
  }) : _itemsEqual = itemsEqual,
       _selected = List<T>.unmodifiable(
         _deduplicate<T>(initialSelection, itemsEqual, allowMultiple),
       );

  final bool allowMultiple;
  final int? maxSelections;
  final bool allowEmpty;
  final bool Function(T a, T b)? _itemsEqual;

  List<T> _selected;

  /// Current selected values (length 0 or 1 when [allowMultiple] is `false`).
  List<T> get selected => _selected;

  /// Convenience getter for single-select callers (`UIDropdown`).
  T? get singleValue => _selected.isEmpty ? null : _selected.first;

  bool get isEmpty => _selected.isEmpty;
  bool get isNotEmpty => _selected.isNotEmpty;
  int get length => _selected.length;

  bool contains(T item) => _indexOf(item) != -1;

  /// Replaces the selection cleanly (used by `ui_form.dart` resets and
  /// external controller sync).
  void replaceAll(Iterable<T> items) {
    final next = List<T>.unmodifiable(
      _deduplicate<T>(items, _itemsEqual, allowMultiple),
    );
    if (_listsEqual(_selected, next)) return;
    _selected = next;
    notifyListeners();
  }

  /// Sets a single value for `UIDropdown`. Passing `null` clears when
  /// [allowEmpty] is `true`.
  bool selectSingle(T? item) {
    if (item == null) {
      if (!allowEmpty) return false;
      if (_selected.isEmpty) return false;
      _selected = List<T>.empty();
      notifyListeners();
      return true;
    }

    if (_selected.length == 1 && _equals(_selected.first, item)) {
      return false;
    }
    _selected = List<T>.unmodifiable(<T>[item]);
    notifyListeners();
    return true;
  }

  /// Toggles [item] for `UIMultiDropdown`. Returns `true` if state changed.
  bool toggle(T item) {
    if (!allowMultiple) {
      return selectSingle(item);
    }

    final existingIndex = _indexOf(item);
    if (existingIndex != -1) {
      if (!allowEmpty && _selected.length == 1) return false;
      final next = List<T>.of(_selected)..removeAt(existingIndex);
      _selected = List<T>.unmodifiable(next);
      notifyListeners();
      return true;
    }

    final cap = maxSelections;
    if (cap != null && _selected.length >= cap) {
      return false;
    }

    final next = List<T>.of(_selected)..add(item);
    _selected = List<T>.unmodifiable(next);
    notifyListeners();
    return true;
  }

  /// Selects all provided [items] (respecting [maxSelections] in multi mode).
  bool selectAll(Iterable<T> items) {
    if (!allowMultiple) {
      final first = items.isEmpty ? null : items.first;
      return first == null ? false : selectSingle(first);
    }

    final deduped = _deduplicate<T>(items, _itemsEqual, true);
    final capped = maxSelections == null
        ? deduped
        : deduped.take(maxSelections!).toList(growable: false);
    final next = List<T>.unmodifiable(capped);

    if (_listsEqual(_selected, next)) return false;
    _selected = next;
    notifyListeners();
    return true;
  }

  bool clear() {
    if (!allowEmpty || _selected.isEmpty) return false;
    _selected = List<T>.empty();
    notifyListeners();
    return true;
  }

  int _indexOf(T candidate) {
    for (var i = 0; i < _selected.length; i++) {
      if (_equals(_selected[i], candidate)) return i;
    }
    return -1;
  }

  bool _equals(T a, T b) {
    final custom = _itemsEqual;
    if (custom != null) return custom(a, b);
    return a == b;
  }

  bool _listsEqual(List<T> a, List<T> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_equals(a[i], b[i])) return false;
    }
    return true;
  }

  static List<T> _deduplicate<T>(
    Iterable<T> source,
    bool Function(T a, T b)? itemsEqual,
    bool allowMultiple,
  ) {
    final result = <T>[];
    for (final item in source) {
      var exists = false;
      for (final existing in result) {
        final match = itemsEqual != null
            ? itemsEqual(existing, item)
            : existing == item;
        if (match) {
          exists = true;
          break;
        }
      }
      if (!exists) {
        result.add(item);
        if (!allowMultiple) break;
      }
    }
    return result;
  }
}

/// Optional bridge helper if your facade compares items by ID via [UIItemAdapter].
bool Function(T a, T b) itemAdapterEquality<T, K>(
  UIItemAdapter<T, K> adapter,
  K Function(T item) idOf,
) {
  return (a, b) => idOf(a) == idOf(b);
}
