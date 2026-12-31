import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_ui_forms/flutter_ui_forms.dart';

Widget _wrapPickerTest(
  Widget child, {
  Size surfaceSize = const Size(420, 820),
  UIFormController? formController,
}) {
  Widget tree = Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: MediaQueryData(size: surfaceSize),
      child: UIScope(
        config: const UIThemeConfig(),
        child: Overlay(
          initialEntries: [
            OverlayEntry(
              builder: (context) => ColoredBox(
                color: const Color(0xFFFFFFFF),
                child: Center(child: SizedBox(width: 320, child: child)),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  if (formController != null) {
    tree = UIForm(controller: formController, child: tree);
  }
  return tree;
}

void main() {
  group('UIDatePicker', () {
    testWidgets(
      'renders placeholder and opens/closes popup without LayerLink errors',
      (tester) async {
        DateTime? picked;

        await tester.pumpWidget(
          _wrapPickerTest(
            UIDatePicker(
              label: 'Start Date',
              placeholder: 'Pick a date',
              value: null,
              onChanged: (d) => picked = d,
            ),
          ),
        );

        expect(find.text('Start Date'), findsOneWidget);
        expect(find.text('Pick a date'), findsOneWidget);

        await tester.tap(find.text('Pick a date'));
        await tester.pumpAndSettle();

        // Popup footer actions appear inside the OverlayEntry.
        expect(find.text('Today'), findsOneWidget);
        expect(find.text('Close'), findsOneWidget);

        // Escape dismisses the popup cleanly.
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();

        expect(find.text('Today'), findsNothing);
        expect(picked, isNull);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'selects a date, updates trigger text, clears via ×, and resets form error',
      (tester) async {
        final form = UIFormController(
          initialErrors: {'start_date': 'Required'},
        );
        DateTime? picked;

        await tester.pumpWidget(
          _wrapPickerTest(
            formController: form,
            UIDatePicker(
              fieldKey: 'start_date',
              value: DateTime(2026, 12, 10),
              onChanged: (d) => picked = d,
            ),
          ),
        );

        expect(find.text('Required'), findsOneWidget);

        await tester.tap(find.text('2026-12-10'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('15').first);
        await tester.pumpAndSettle();

        expect(picked, DateTime(2026, 12, 15));
        expect(find.text('2026-12-15'), findsOneWidget);
        expect(form.errorOf('start_date'), isNull);

        await tester.tap(find.text('×'));
        await tester.pumpAndSettle();

        expect(picked, isNull);
        expect(find.text('Select date'), findsOneWidget);
      },
    );

    testWidgets('respects minDate and maxDate bounds', (tester) async {
      DateTime? picked;

      await tester.pumpWidget(
        _wrapPickerTest(
          UIDatePicker(
            value: DateTime(2026, 12, 15),
            minDate: DateTime(2026, 12, 12),
            maxDate: DateTime(2026, 12, 20),
            onChanged: (d) => picked = d,
          ),
        ),
      );

      await tester.tap(find.text('2026-12-15'));
      await tester.pumpAndSettle();

      // Day 5 is outside [12, 20] and should not commit.
      await tester.tap(find.text('5').first);
      await tester.pumpAndSettle();
      expect(picked, isNull);

      // Day 18 is inside [12, 20] and should commit.
      await tester.tap(find.text('18').first);
      await tester.pumpAndSettle();
      expect(picked, DateTime(2026, 12, 18));
    });

    testWidgets(
      'clamps popup width inside narrow viewport and disposes cleanly',
      (tester) async {
        await tester.pumpWidget(
          _wrapPickerTest(
            surfaceSize: const Size(300, 700),
            UIDatePicker(value: DateTime(2026, 12, 31), maxPopupWidth: 320),
          ),
        );

        await tester.tap(find.text('2026-12-31'));
        await tester.pumpAndSettle();
        expect(find.text('Close'), findsOneWidget);

        // Unmount while popup is still open to verify OverlayEntry cleanup.
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('UITimePicker', () {
    testWidgets('opens 12-hour popup with AM/PM, Now, and Done actions', (
      tester,
    ) async {
      const initialTime = UITimeValue(hour: 9, minute: 15);
      final expectedLabel = formatTime(initialTime, use24Hour: false);

      UITimeValue? picked;

      await tester.pumpWidget(
        _wrapPickerTest(
          UITimePicker(
            label: 'Reminder',
            value: initialTime,
            onChanged: (t) => picked = t,
          ),
        ),
      );

      await tester.tap(find.text(expectedLabel));
      await tester.pumpAndSettle();

      expect(find.text('AM'), findsOneWidget);
      expect(find.text('PM'), findsOneWidget);
      expect(find.text('Now'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);

      await tester.tap(find.text('PM'));
      await tester.pumpAndSettle();

      expect(picked, const UITimeValue(hour: 21, minute: 15));

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(find.text('Done'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'supports circular wheel scrolling across boundaries without overflow',
      (tester) async {
        UITimeValue? picked;

        await tester.pumpWidget(
          _wrapPickerTest(
            UITimePicker(
              value: const UITimeValue(hour: 11, minute: 50),
              minuteStep: 5,
              onChanged: (t) => picked = t,
            ),
          ),
        );

        await tester.tap(find.text('11:50 AM'));
        await tester.pumpAndSettle();

        final wheels = find.byType(ListWheelScrollView);
        expect(wheels, findsNWidgets(2));

        // Drag hour wheel forward past 12 to wrap around.
        await tester.drag(wheels.at(0), const Offset(0, -140));
        await tester.pumpAndSettle();

        // Drag minute wheel forward past 55 to wrap around.
        await tester.drag(wheels.at(1), const Offset(0, -140));
        await tester.pumpAndSettle();

        expect(picked, isNotNull);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('disabled UITimePicker does not open popup', (tester) async {
      await tester.pumpWidget(
        _wrapPickerTest(
          const UITimePicker(
            fieldKey: 'alarm',
            enabled: false,
            placeholder: 'Disabled time',
          ),
        ),
      );

      await tester.tap(find.text('Disabled time'));
      await tester.pumpAndSettle();

      expect(find.text('Done'), findsNothing);
    });

    testWidgets('tapping Now clears form error on UITimePicker', (
      tester,
    ) async {
      final form = UIFormController(initialErrors: {'alarm': 'Pick a time'});

      await tester.pumpWidget(
        _wrapPickerTest(
          formController: form,
          const UITimePicker(
            fieldKey: 'alarm',
            enabled: true,
            placeholder: 'Enabled time',
          ),
        ),
      );

      await tester.tap(find.text('Enabled time'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Now'));
      await tester.pumpAndSettle();

      expect(form.errorOf('alarm'), isNull);
    });
  });
}
