import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_ui_forms/flutter_ui_forms.dart';

Widget _wrapStepperTest(Widget child, {UIFormController? formController}) {
  Widget tree = Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: const MediaQueryData(size: Size(420, 820)),
      child: UIScope(
        config: const UIThemeConfig(),
        child: ColoredBox(
          color: const Color(0xFFFFFFFF),
          child: Center(child: SizedBox(width: 260, child: child)),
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
  group('UIStepper', () {
    testWidgets('increments, decrements, and clamps to min/max bounds', (
      tester,
    ) async {
      double value = 1;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return _wrapStepperTest(
              UIStepper(
                label: 'Quantity',
                value: value,
                min: 0,
                max: 2,
                step: 1,
                onChanged: (next) => setState(() => value = next),
              ),
            );
          },
        ),
      );

      expect(find.text('Quantity'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);

      // Increment -> 2, then clamp at max.
      await tester.tap(find.text('+'));
      await tester.pump();
      expect(value, 2);
      expect(find.text('2'), findsOneWidget);

      await tester.tap(find.text('+'));
      await tester.pump();
      expect(value, 2);

      // Decrement -> 1 -> 0, then clamp at min.
      await tester.tap(find.text('−'));
      await tester.pump();
      await tester.tap(find.text('−'));
      await tester.pump();
      await tester.tap(find.text('−'));
      await tester.pump();

      expect(value, 0);
      expect(find.text('0'), findsOneWidget);
    });

    testWidgets('supports fractional step and custom formatter', (
      tester,
    ) async {
      double value = 1.0;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return _wrapStepperTest(
              UIStepper(
                value: value,
                min: 0.5,
                max: 3.0,
                step: 0.5,
                formatter: (v) => '${v.toStringAsFixed(1)}x',
                onChanged: (next) => setState(() => value = next),
              ),
            );
          },
        ),
      );

      expect(find.text('1.0x'), findsOneWidget);

      await tester.tap(find.text('+'));
      await tester.pump();
      expect(value, 1.5);
      expect(find.text('1.5x'), findsOneWidget);
    });

    testWidgets(
      'repeats on long press and stops at max without timers leaking',
      (tester) async {
        double value = 0;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              return _wrapStepperTest(
                UIStepper(
                  value: value,
                  min: 0,
                  max: 5,
                  step: 1,
                  longPressDelay: const Duration(milliseconds: 200),
                  repeatInterval: const Duration(milliseconds: 60),
                  onChanged: (next) => setState(() => value = next),
                ),
              );
            },
          ),
        );

        final gesture = await tester.startGesture(
          tester.getCenter(find.text('+')),
        );
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pump(const Duration(milliseconds: 400));

        expect(value, 5);

        await gesture.up();
        await tester.pump();

        // Unmount cleanly and confirm no pending timers or exceptions remain.
        await tester.pumpWidget(const SizedBox.shrink());
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'manual EditableText reverts invalid input without firing onChanged',
      (tester) async {
        double value = 7;
        var callbacks = 0;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              return _wrapStepperTest(
                UIStepper(
                  value: value,
                  min: 0,
                  max: 20,
                  step: 1,
                  allowManualInput: true,
                  onChanged: (next) {
                    callbacks++;
                    setState(() => value = next);
                  },
                ),
              );
            },
          ),
        );

        await tester.tap(find.text('7'));
        await tester.pump();

        await tester.enterText(find.byType(EditableText), 'abc');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();

        expect(value, 7);
        expect(callbacks, 0);
        expect(find.text('7'), findsOneWidget);
      },
    );

    testWidgets('manual EditableText handles physical backspace key', (
      tester,
    ) async {
      double value = 12;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return _wrapStepperTest(
              UIStepper(
                value: value,
                min: 0,
                max: 99,
                step: 1,
                allowManualInput: true,
                onChanged: (next) => setState(() => value = next),
              ),
            );
          },
        ),
      );

      await tester.tap(find.text('12'));
      await tester.pump();

      final controller = tester
          .widget<EditableText>(find.byType(EditableText))
          .controller;
      controller.selection = const TextSelection.collapsed(offset: 2);

      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();

      expect(controller.text, '1');
    });

    testWidgets('disabled stepper ignores taps and manual editing', (
      tester,
    ) async {
      var calls = 0;

      await tester.pumpWidget(
        _wrapStepperTest(
          UIStepper(
            value: 4,
            enabled: false,
            allowManualInput: true,
            onChanged: (_) => calls++,
          ),
        ),
      );

      await tester.tap(find.text('+'));
      await tester.pump();
      await tester.tap(find.text('−'));
      await tester.pump();
      await tester.tap(find.text('4'));
      await tester.pump();

      expect(calls, 0);
      expect(find.byType(EditableText), findsNothing);
    });
  });
}
