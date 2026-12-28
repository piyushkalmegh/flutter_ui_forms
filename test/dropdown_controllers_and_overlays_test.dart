import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_ui_forms/flutter_ui_forms.dart';
import 'package:flutter_ui_forms/src/controllers/ui_selection_controller.dart';

class _Option {
  const _Option(this.id, this.label);
  final String id;
  final String label;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is _Option && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

Widget _wrapFormHarness(Widget child) {
  return UIScope(
    // theme: const UIKitTheme(),
    config: const UIThemeConfig(
      primaryColor: Color(0xFF2563EB),
      fontFamily: 'Inter',
      radius: 10.0,
      fieldHeight: 48.0,
    ),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Overlay(
        initialEntries: [
          OverlayEntry(
            builder: (context) =>
                Center(child: SizedBox(width: 320, child: child)),
          ),
        ],
      ),
    ),
  );
}

void main() {
  const options = <_Option>[
    _Option('r1', 'Alpha'),
    _Option('r2', 'Beta'),
    _Option('r3', 'Gamma'),
  ];

  group('UISelectionController deltas', () {
    test('single-select replaces value and respects allowEmpty', () {
      final controller = UISelectionController<_Option>(
        allowMultiple: false,
        allowEmpty: false,
        initialSelection: const [_Option('r1', 'Alpha')],
      );

      expect(controller.singleValue, const _Option('r1', 'Alpha'));
      expect(controller.clear(), isFalse);
      expect(controller.selectSingle(null), isFalse);

      expect(controller.selectSingle(const _Option('r2', 'Beta')), isTrue);
      expect(controller.selected, const [_Option('r2', 'Beta')]);
      expect(controller.selectSingle(const _Option('r2', 'Beta')), isFalse);
    });

    test(
      'multi-select toggles, deduplicates, and supports selectAll/clear',
      () {
        final controller = UISelectionController<_Option>(
          allowMultiple: true,
          initialSelection: const [
            _Option('r1', 'Alpha'),
            _Option('r1', 'Alpha'),
          ],
        );

        expect(controller.selected, const [_Option('r1', 'Alpha')]);

        expect(controller.toggle(const _Option('r2', 'Beta')), isTrue);
        expect(controller.length, 2);

        expect(controller.toggle(const _Option('r1', 'Alpha')), isTrue);
        expect(controller.selected, const [_Option('r2', 'Beta')]);

        expect(controller.selectAll(options), isTrue);
        expect(controller.selected, options);

        expect(controller.clear(), isTrue);
        expect(controller.isEmpty, isTrue);
      },
    );
  });

  group('UIDropdown overlay & keyboard behavior', () {
    testWidgets('opens OverlayPortal, selects item, and closes overlay', (
      tester,
    ) async {
      _Option? selected;

      await tester.pumpWidget(
        _wrapFormHarness(
          StatefulBuilder(
            builder: (context, setState) {
              return UIDropdown<_Option>(
                items: options,
                itemLabel: (item) => item.label,
                value: selected,
                onChanged: (value) => setState(() => selected = value),
              );
            },
          ),
        ),
      );

      expect(find.text('Beta'), findsNothing);

      // Open menu via trigger tap.
      await tester.tap(find.text('Select an option'));
      await tester.pumpAndSettle();

      expect(find.text('Beta'), findsOneWidget);

      // Pick Beta -> should notify and close OverlayPortal.
      await tester.tap(find.text('Beta'));
      await tester.pumpAndSettle();

      expect(selected, const _Option('r2', 'Beta'));
      expect(find.text('Gamma'), findsNothing);
    });

    testWidgets('dismisses open OverlayPortal on Escape', (tester) async {
      await tester.pumpWidget(
        _wrapFormHarness(
          UIDropdown<_Option>(items: options, itemLabel: (item) => item.label),
        ),
      );

      await tester.tap(find.text('Select an option'));
      await tester.pumpAndSettle();
      expect(find.text('Alpha'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();

      expect(find.text('Gamma'), findsNothing);
    });
  });

  group('UIMultiDropdown overlay, select-all, and clear-all', () {
    testWidgets(
      'keeps overlay open on toggle, supports select all & clear all, dismisses on Escape',
      (tester) async {
        List<_Option> current = const [];

        await tester.pumpWidget(
          _wrapFormHarness(
            StatefulBuilder(
              builder: (context, setState) {
                return UIMultiDropdown<_Option>(
                  items: options,
                  itemLabel: (item) => item.label,
                  values: current,
                  showSelectAll: true,
                  onChanged: (values) => setState(() => current = values),
                );
              },
            ),
          ),
        );

        await tester.tap(find.text('Select options'));
        await tester.pumpAndSettle();

        // Toggle one row -> menu remains open for multi-select.
        await tester.tap(find.text('Alpha').last);
        await tester.pumpAndSettle();
        expect(current, const [_Option('r1', 'Alpha')]);
        expect(find.text('Select all'), findsOneWidget);

        // Select all visible options.
        await tester.tap(find.text('Select all'));
        await tester.pumpAndSettle();
        expect(current, options);

        // Clear all selections.
        await tester.tap(find.text('Clear all'));
        await tester.pumpAndSettle();
        expect(current, isEmpty);

        // Dismiss overlay via Escape.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('Select all'), findsNothing);
      },
    );
  });
}
