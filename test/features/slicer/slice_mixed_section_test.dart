import 'package:bambuddy_mobile/core/ams/color_names.dart';
import 'package:bambuddy_mobile/core/models/mixed_filament.dart';
import 'package:bambuddy_mobile/core/slicer/mix_color.dart';
import 'package:bambuddy_mobile/features/slicer/slice_mixed_section.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

void main() {
  const fade = MixedFilament(
    slotId: 7,
    components: [1, 2],
    color: '#8888CC',
    gradient: (start: 0.9, end: 0.1),
  );
  String? colours(int id) => id == 1 ? '#FF6600' : '#008080';

  Future<void> show(WidgetTester tester, {MixColorizer? colorizer}) =>
      pumpPhone(
        tester,
        SliceMixedSection(
          states: const [
            (mix: fade, edit: null, send: false, colour: '#8888CC'),
          ],
          colorOf: colours,
          catalog: ColorCatalog.empty,
          colorizer: colorizer,
          onTune: (_) {},
        ),
        overrides: [noServerProfileOverride],
      );

  testWidgets('a gradient whose colour model has not loaded still shows its '
      'two ends, not a flat grey', (tester) async {
    await show(tester);

    final gradient = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((b) => b.decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.gradient)
        .whereType<LinearGradient>()
        .single;

    expect(gradient.colors, [const Color(0xFFFF6600), const Color(0xFF008080)]);
  });
}
