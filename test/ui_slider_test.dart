import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_ui_forms/flutter_ui_forms.dart';

Widget _wrapSliderTest(Widget child, {UIFormController? formController}) {
  Widget tree = Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: const MediaQueryData(size: Size(420, 820)),
      child: UIScope(
        config: const UIThemeConfig(),
        child: ColoredBox(
          color: const Color(0xFFFFFFFF),
          child: Center(child: SizedBox(width: 320, child: child)),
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
  group('UISlider', () {
    testWidgets('tap-to-seek updates value and clamps to bounds', (
      tester,
    ) async {
      double value = 0;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return _wrapSliderTest(
              UISlider(
                label: 'Volume',
                value: value,
                min: 0,
                max: 100,
                thumbRadius: 10,
                formatter: (v) => '${v.round()}%',
                onChanged: (next) => setState(() => value = next),
              ),
            );
          },
        ),
      );

      final trackFinder = find.byType(LayoutBuilder).first;
      final topLeft = tester.getTopLeft(trackFinder);
      final size = tester.getSize(trackFinder);

      await tester.tapAt(
        Offset(topLeft.dx + size.width * 0.5, topLeft.dy + size.height * 0.5),
      );
      await tester.pump();
      expect(value, closeTo(50, 2.0));

      await tester.tapAt(
        Offset(topLeft.dx + size.width - 1, topLeft.dy + size.height * 0.5),
      );

      await tester.pump();
      expect(value, 100);
    });

    testWidgets('horizontal drag updates value smoothly', (tester) async {
      double value = 0;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return _wrapSliderTest(
              UISlider(
                value: value,
                min: 0,
                max: 100,
                thumbRadius: 10,
                onChanged: (next) => setState(() => value = next),
              ),
            );
          },
        ),
      );

      final trackFinder = find.byType(LayoutBuilder).first;
      final topLeft = tester.getTopLeft(trackFinder);
      final size = tester.getSize(trackFinder);
      final usableWidth = size.width - 20;

      final start = Offset(topLeft.dx + 10, topLeft.dy + size.height * 0.5);
      await tester.dragFrom(start, Offset(usableWidth * 0.75, 0));
      await tester.pump();

      expect(value, closeTo(75, 2.0));
    });

    testWidgets('snaps values to divisions increments', (tester) async {
      double value = 0;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return _wrapSliderTest(
              UISlider(
                value: value,
                min: 0,
                max: 50,
                divisions: 10,
                thumbRadius: 10,
                formatter: (v) => '${v.round()}%',
                onChanged: (next) => setState(() => value = next),
              ),
            );
          },
        ),
      );

      final trackFinder = find.byType(LayoutBuilder).first;
      final topLeft = tester.getTopLeft(trackFinder);
      final size = tester.getSize(trackFinder);

      await tester.tapAt(
        Offset(
          topLeft.dx + 10 + (size.width - 20) * 0.26,
          topLeft.dy + size.height * 0.5,
        ),
      );
      await tester.pump();

      expect(value, 15);
      expect(find.text('15%'), findsOneWidget);
    });

    testWidgets('thumbBuilder receives value, dragging, and enabled flags', (
      tester,
    ) async {
      double value = 20;
      bool? lastDragging;
      bool? lastEnabled;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return _wrapSliderTest(
              UISlider(
                value: value,
                min: 0,
                max: 100,
                trackHeight: 8,
                thumbRadius: 14,
                onChanged: (next) => setState(() => value = next),
                thumbBuilder: (context, v, dragging, enabled) {
                  lastDragging = dragging;
                  lastEnabled = enabled;
                  return Container(
                    key: const ValueKey('custom-thumb'),
                    child: Text(
                      dragging ? 'drag:${v.round()}' : 'idle:${v.round()}',
                    ),
                  );
                },
              ),
            );
          },
        ),
      );

      expect(find.byKey(const ValueKey('custom-thumb')), findsOneWidget);
      expect(find.text('idle:20'), findsOneWidget);
      expect(lastEnabled, isTrue);

      final trackFinder = find.byType(LayoutBuilder).first;
      final topLeft = tester.getTopLeft(trackFinder);
      final size = tester.getSize(trackFinder);

      final gesture = await tester.startGesture(
        Offset(
          topLeft.dx + 14 + (size.width - 28) * 0.2,
          topLeft.dy + size.height * 0.5,
        ),
      );
      await gesture.moveBy(const Offset(24, 0));
      await tester.pump();
      expect(lastDragging, isTrue);

      await gesture.moveBy(Offset((size.width - 28) * 0.4 - 24, 0));
      await tester.pump();
      expect(value, closeTo(60, 3.0));

      await gesture.up();
      await tester.pump();
      expect(lastDragging, isFalse);
      expect(find.text('idle:${value.round()}'), findsOneWidget);
    });

    testWidgets('disabled UISlider blocks taps and drags', (tester) async {
      var calls = 0;

      await tester.pumpWidget(
        _wrapSliderTest(
          UISlider(
            label: 'Locked',
            value: 40,
            enabled: false,
            onChanged: (_) => calls++,
          ),
        ),
      );

      final trackFinder = find.byType(LayoutBuilder).first;
      final topLeft = tester.getTopLeft(trackFinder);
      final size = tester.getSize(trackFinder);

      await tester.tapAt(
        Offset(topLeft.dx + size.width * 0.8, topLeft.dy + size.height * 0.5),
      );
      await tester.pump();
      await tester.dragFrom(
        Offset(topLeft.dx + 20, topLeft.dy + size.height * 0.5),
        const Offset(120, 0),
      );
      await tester.pump();

      expect(calls, 0);
    });

    testWidgets('interacting clears UIFormController error for fieldKey', (
      tester,
    ) async {
      final form = UIFormController(
        initialErrors: {'discount': 'Set a discount above 0%'},
      );
      double value = 0;

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return _wrapSliderTest(
              formController: form,
              UISlider(
                fieldKey: 'discount',
                label: 'Discount',
                value: value,
                min: 0,
                max: 50,
                divisions: 10,
                onChanged: (next) => setState(() => value = next),
              ),
            );
          },
        ),
      );

      expect(find.text('Set a discount above 0%'), findsOneWidget);

      final trackFinder = find.byType(LayoutBuilder).first;
      final topLeft = tester.getTopLeft(trackFinder);
      final size = tester.getSize(trackFinder);

      await tester.tapAt(
        Offset(topLeft.dx + size.width * 0.6, topLeft.dy + size.height * 0.5),
      );
      await tester.pump();

      expect(value, greaterThan(0));
      expect(form.errorOf('discount'), isNull);
      expect(find.text('Set a discount above 0%'), findsNothing);
    });
  });
}
