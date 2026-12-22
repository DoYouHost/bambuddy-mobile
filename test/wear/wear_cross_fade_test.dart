import 'package:bambuddy_mobile/wear/widgets/wear_cross_fade.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A label that changes in place crosses over and its width follows over the
/// same time. The test font gives every character the same width, so a longer
/// word is a wider one and "Pause" to "Fortsetzen" is a real jump.
void main() {
  late ValueNotifier<String> label;

  Future<void> pump(WidgetTester tester, {bool reduceMotion = false}) async {
    label = ValueNotifier('Pause');
    addTearDown(label.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Center(
            child: ValueListenableBuilder<String>(
              valueListenable: label,
              builder: (_, value, _) =>
                  WearCrossFade(value: value, child: Text(value)),
            ),
          ),
        ),
      ),
    );
  }

  double width(WidgetTester tester) =>
      tester.getSize(find.byType(WearCrossFade)).width;

  /// The width at every 50 ms of the 600 that follow the change.
  Future<List<double>> widths(WidgetTester tester, String next) async {
    final out = [width(tester)];
    label.value = next;
    await tester.pump();
    out.add(width(tester));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      out.add(width(tester));
    }
    return out;
  }

  /// Widths of both labels once settled, so a test can say where the change
  /// starts and where it has to end.
  Future<(double short, double long)> restWidths(WidgetTester tester) async {
    final short = width(tester);
    label.value = 'Fortsetzen';
    await tester.pumpAndSettle();
    final long = width(tester);
    label.value = 'Pause';
    await tester.pumpAndSettle();
    return (short, long);
  }

  void expectGlide(List<double> w, {required double from, required double to}) {
    expect(w.first, closeTo(from, 0.5), reason: 'starts where it was');
    expect(w.last, closeTo(to, 0.5), reason: 'ends on the new label');
    final span = (to - from).abs();
    for (var i = 1; i < w.length; i++) {
      final step = to > from ? w[i] - w[i - 1] : w[i - 1] - w[i];
      expect(step, greaterThanOrEqualTo(-0.01), reason: 'one way only: $w');
      expect(step, lessThan(span * 0.4), reason: 'no frame jumps: $w');
    }
    final between = w.where((x) => (x - from).abs() > 1 && (x - to).abs() > 1);
    expect(
      between.toSet().length,
      greaterThanOrEqualTo(3),
      reason: 'passes through the widths between: $w',
    );
  }

  testWidgets('grows to a longer label with no jump', (tester) async {
    await pump(tester);
    final (short, long) = await restWidths(tester);

    expectGlide(await widths(tester, 'Fortsetzen'), from: short, to: long);
  });

  testWidgets('shrinks to a shorter label with no jump at the end', (
    tester,
  ) async {
    await pump(tester);
    final (short, long) = await restWidths(tester);
    label.value = 'Fortsetzen';
    await tester.pumpAndSettle();

    expectGlide(await widths(tester, 'Pause'), from: long, to: short);
  });

  testWidgets('a label that was cut short leaves cut short', (tester) async {
    label = ValueNotifier('Fortsetzen Fortsetzen');
    addTearDown(label.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 100,
            child: ValueListenableBuilder<String>(
              valueListenable: label,
              builder: (_, value, _) => WearCrossFade(
                value: value,
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    label.value = 'A';
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(
      tester.getSize(find.text('Fortsetzen Fortsetzen')).width,
      lessThanOrEqualTo(100),
      reason: 'not drawn in full over its neighbours on the way out',
    );
  });

  testWidgets('leaves exactly one label behind', (tester) async {
    await pump(tester);
    label.value = 'Fortsetzen';
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Pause'), findsOneWidget, reason: 'on its way out');
    expect(find.text('Fortsetzen'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Pause'), findsNothing);
  });

  testWidgets('is the new label at once where animations are off', (
    tester,
  ) async {
    await pump(tester, reduceMotion: true);
    label.value = 'Fortsetzen';
    await tester.pump();

    expect(find.text('Pause'), findsNothing);
    expect(find.text('Fortsetzen'), findsOneWidget);
  });
}
