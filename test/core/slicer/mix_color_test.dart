import 'dart:convert';
import 'dart:io';

import 'package:bambuddy_mobile/core/slicer/mix_color.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the web UI's `mixColor` answers (`frontend/src/utils/filamentMixer.ts`),
/// made by running that file under node on the same two assets
/// (`test/fixtures/mix_color_vectors.json`, see `assets/slicer/PROVENANCE`). The
/// port has to match to the digit: Studio stores this colour in the file.
void main() {
  final vectors =
      (jsonDecode(
                File('test/fixtures/mix_color_vectors.json').readAsStringSync(),
              )
              as List)
          .cast<Map<String, dynamic>>();
  late MixColorizer full;
  late MixColorizer modelOnly;

  setUpAll(() {
    final recipes = File('assets/slicer/mix-recipes.json').readAsStringSync();
    final model = File('assets/slicer/mix-model.json').readAsStringSync();
    full = MixColorizer.parse(recipes, model);
    modelOnly = MixColorizer.parse(null, model);
  });

  test('every answer of the web code is the port\'s answer', () {
    final wrong = <String>[];
    for (final v in vectors) {
      final colors = (v['c'] as List).cast<String>();
      final weights = [for (final w in v['w'] as List) (w as num).toDouble()];
      final got = full.mix(colors, weights);
      if (got != v['out']) wrong.add('$colors $weights: $got, web ${v['out']}');
    }
    expect(wrong, isEmpty, reason: '${wrong.length} of ${vectors.length}');
    expect(vectors.length, greaterThan(300));
  });

  test('the vectors reach all three ways to a colour', () {
    // Not a claim about the port: that the replay above is not only the
    // measured table. A set the table lacks goes to the polynomial model.
    final viaModel = full.mix(['#123456', '#ABCDEF'], [0.3, 0.7]);
    expect(viaModel, modelOnly.mix(['#123456', '#ABCDEF'], [0.3, 0.7]));
    // A set the table has is read from it, and differs from the model alone.
    final measured = full.mix(['#0086D6', '#EC008C'], [0.3, 0.7]);
    expect(measured, '#8D61A1');
    expect(modelOnly.mix(['#0086D6', '#EC008C'], [0.3, 0.7]), isNot(measured));
  });

  test('odd input is answered, not thrown', () {
    expect(full.mix(const [], const []), '#000000');
    expect(full.mix(['#112233'], [1]), '#112233');
    // Fewer weights than colours: the model blends what it has weights for.
    expect(full.mix(['#112233', '#445566'], [1]), isNotEmpty);
    // A weight of zero leaves its colour out.
    expect(full.mix(['#112233', '#445566'], [0, 1]), '#445566');
    expect(full.mix(['#112233', '#445566'], [1, 0]), '#112233');
    // A colour that is not a colour is grey, and an alpha suffix is ignored.
    expect(full.mix(['#112233', 'nope'], [0.5, 0.5]), isNotEmpty);
    expect(
      full.mix(['#FF0000FF', '#0000FFAA'], [0.5, 0.5]),
      full.mix(['#FF0000', '#0000FF'], [0.5, 0.5]),
    );
  });
}
