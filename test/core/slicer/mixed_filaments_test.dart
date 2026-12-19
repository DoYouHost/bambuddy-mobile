import 'dart:io';

import 'package:bambuddy_mobile/core/models/mixed_filament.dart';
import 'package:bambuddy_mobile/core/models/plate_list.dart';
import 'package:bambuddy_mobile/core/slicer/mix_color.dart';
import 'package:bambuddy_mobile/core/slicer/mixed_filaments.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MixColorizer colorizer;
  setUpAll(() {
    colorizer = MixColorizer.parse(
      File('assets/slicer/mix-recipes.json').readAsStringSync(),
      File('assets/slicer/mix-model.json').readAsStringSync(),
    );
  });

  const cyan = '#0086D6';
  const magenta = '#EC008C';
  const yellow = '#FFE600';
  final colours = {1: cyan, 2: magenta, 3: yellow};
  String? colourOf(int id) => colours[id];

  MixedFilament plain({
    List<int> components = const [1, 2],
    List<double> ratios = const [0.7, 0.3],
  }) => MixedFilament(
    slotId: 5,
    components: components,
    type: 'PLA',
    color: '#5B50D6',
    ratios: ratios,
  );

  const gradient = MixedFilament(
    slotId: 7,
    components: [1, 2],
    color: '#8888CC',
    gradient: (start: 0.9, end: 0.1),
  );

  group('MixedFilament.tryParse', () {
    test('reads the slot, the recipe and the gradient', () {
      final mix = MixedFilament.tryParse({
        'slot_id': 5,
        'type': 'PLA',
        'color': '#5B50D6',
        'components': [1, 2],
        'ratios': [0.7, 0.3],
        'gradient': null,
        'used_in_plate': false,
      })!;
      expect(mix.slotId, 5);
      expect(mix.components, [1, 2]);
      expect(mix.ratios, [0.7, 0.3]);
      expect(mix.gradient, isNull);
      expect(mix.usedInPlate, isFalse);

      final fade = MixedFilament.tryParse({
        'slot_id': 7,
        'components': [1, 2],
        'ratios': <double>[],
        'gradient': {'start': 0.9, 'end': 0.1},
      })!;
      expect(fade.gradient, (start: 0.9, end: 0.1));
      expect(fade.usedInPlate, isTrue);
    });

    test('an entry with no slot or no components is left out, not fatal', () {
      final mixes = MixedFilament.parseList([
        {
          'slot_id': 0,
          'components': [1],
        },
        {'slot_id': 5, 'components': <int>[]},
        {
          'components': [1, 2],
        },
        'nonsense',
        {
          'slot_id': 6,
          'components': [1, 2],
        },
      ]);
      expect(mixes.map((m) => m.slotId), [6]);
      expect(MixedFilament.parseList(null), isEmpty);
      expect(MixedFilament.parseList({'a': 1}), isEmpty);
    });
  });

  group('MixedPlan and the plate list', () {
    test('a requirements body carries the mixes and the layer-height flag', () {
      final plan = MixedPlan.fromJson({
        'filaments': <Object>[],
        'mixed_filaments': [
          {
            'slot_id': 5,
            'components': [1, 2],
            'ratios': [0.7, 0.3],
          },
        ],
        'variable_layer_height': true,
      });
      expect(plan.mixes.single.slotId, 5);
      expect(plan.variableLayerHeight, isTrue);
    });

    test('a server that says nothing of mixes is no mixes', () {
      expect(
        MixedPlan.fromJson(const {'filaments': <Object>[]}),
        MixedPlan.none,
      );
      expect(MixedPlan.fromJson(const {}).variableLayerHeight, isFalse);
    });

    test(
      'a plate row carries its mixes, the list whether the project has any',
      () {
        final list = PlateList.fromJson({
          'plates': [
            {
              'index': 1,
              'mixed_filaments': [
                {
                  'slot_id': 5,
                  'components': [1, 2],
                },
              ],
            },
            {'index': 2},
          ],
          'has_mixed_filaments': true,
        });
        expect(list.hasMixedFilaments, isTrue);
        expect(list.plates[0].mixedFilaments.single.slotId, 5);
        expect(list.plates[1].mixedFilaments, isEmpty);
        expect(
          PlateList.fromJson(const {'plates': <Object>[]}).hasMixedFilaments,
          isFalse,
        );
      },
    );
  });

  group('studioRatios', () {
    test('keeps a set that adds up, and normalizes one that does not', () {
      expect(studioRatios(plain()), [0.7, 0.3]);
      final off = studioRatios(plain(ratios: const [2, 6]));
      expect(off[0], closeTo(0.25, 1e-9));
      expect(off[1], closeTo(0.75, 1e-9));
    });

    test('equal shares where the file gives none, or the wrong count, or '
        'a non-positive one', () {
      expect(studioRatios(plain(ratios: const [])), [0.5, 0.5]);
      expect(studioRatios(plain(ratios: const [1])), [0.5, 0.5]);
      expect(studioRatios(plain(ratios: const [0, 1])), [0.5, 0.5]);
      expect(
        studioRatios(plain(components: const [1, 2, 3], ratios: const [])),
        everyElement(closeTo(1 / 3, 1e-9)),
      );
    });
  });

  group('studioMixColor', () {
    test('a plain mix is its components at its shares', () {
      expect(
        studioMixColor(plain(), colourOf, colorizer),
        colorizer.mix([cyan, magenta], [0.7, 0.3]),
      );
      expect(
        studioMixColor(plain(), colourOf, colorizer, const [0.5, 0.5]),
        colorizer.mix([cyan, magenta], [0.5, 0.5]),
      );
    });

    test('a gradient is its first and last components at 50/50, whatever its '
        'range', () {
      expect(
        studioMixColor(gradient, colourOf, colorizer),
        colorizer.mix([cyan, magenta], [0.5, 0.5]),
      );
    });

    test('null where a component has no colour, or the model did not load', () {
      expect(
        studioMixColor(plain(), (id) => id == 1 ? cyan : null, colorizer),
        isNull,
      );
      expect(studioMixColor(plain(), (_) => 'nope', colorizer), isNull);
      expect(studioMixColor(plain(), colourOf, null), isNull);
      expect(
        studioMixColor(plain(), colourOf, colorizer, const [1.0]),
        isNull,
        reason: 'a share for each component, or none',
      );
    });
  });

  group('describeMix', () {
    String name(String c) =>
        const {cyan: 'Cyan', magenta: 'Magenta', yellow: 'Yellow'}[c] ?? c;
    String slot(int n) => 'Slot $n';

    test('a plain mix lists its parts with whole percents', () {
      final r = describeMix(
        plain(),
        colorOf: colourOf,
        nameOf: name,
        slotLabel: slot,
      );
      expect(
        [for (final p in r.parts) (p.label, p.percent)],
        [('Cyan', 70), ('Magenta', 30)],
      );
      expect(r.gradient, isNull);
    });

    test('a gradient has no share per part, but its two ends', () {
      final r = describeMix(
        gradient,
        colorOf: colourOf,
        nameOf: name,
        slotLabel: slot,
      );
      expect(r.parts.map((p) => p.percent), [null, null]);
      expect(r.gradient, (start: 90, end: 10));
    });

    test('a component the plate does not list is named by its slot', () {
      final r = describeMix(
        plain(components: const [1, 9]),
        colorOf: colourOf,
        nameOf: name,
        slotLabel: slot,
      );
      expect(r.parts.last.label, 'Slot 9');
      expect(r.parts.last.color, isNull);
    });

    test('two parts that read the same get their hex', () {
      final r = describeMix(
        plain(),
        colorOf: (_) => '#FFFFFF',
        nameOf: (_) => 'White',
        slotLabel: slot,
      );
      expect(r.parts.map((p) => p.label), [
        'White (#FFFFFF)',
        'White (#FFFFFF)',
      ]);
    });

    test('an edit is described, not the project\'s own recipe', () {
      final r = describeMix(
        plain(),
        colorOf: colourOf,
        nameOf: name,
        slotLabel: slot,
        ratios: const [0.5, 0.5],
      );
      expect(r.parts.map((p) => p.percent), [50, 50]);
    });
  });

  group('the editor\'s controls', () {
    test('two components: the lead share moves, the other takes the rest', () {
      expect(withShare([70, 30], 0, 50), [50, 50]);
      expect(withShare([70, 30], 0, 0), [1, 99], reason: 'never below 1%');
      expect(withShare([70, 30], 0, 100), [99, 1], reason: 'nor leaves 0');
      expect(withShare([70, 30], 0, 400), [99, 1]);
      expect(withShare([70, 30], 0, -5), [1, 99]);
    });

    test('three: every share keeps 1% and the total stays 100', () {
      expect(withShare([40, 30, 30], 0, 50), [50, 30, 20]);
      // The first cannot take what the second needs the last to keep.
      expect(withShare([40, 59, 1], 0, 90), [40, 59, 1]);
      expect(withShare([40, 58, 2], 0, 90), [41, 58, 1]);
      for (final v in [0, 1, 33, 98, 99, 100, 250]) {
        final s = withShare([34, 33, 33], 1, v);
        expect(s.fold<int>(0, (a, b) => a + b), 100, reason: '$v');
        expect(s.every((x) => x >= 1), isTrue, reason: '$v');
      }
    });

    test(
      'a share the project holds under half a percent still starts at 1, and '
      'the shares add up to 100',
      () {
        MixedFilament mixOf(List<double> r) => MixedFilament(
          slotId: 5,
          components: [for (var i = 0; i < r.length; i++) i + 1],
          ratios: r,
        );
        expect(shareInts(mixOf(const [0.004, 0.498, 0.498]), null), [
          1,
          50,
          49,
        ]);
        expect(shareInts(mixOf(const [0.004, 0.996]), null), [1, 99]);
        expect(
          shareInts(mixOf(const [0.001, 0.496, 0.496, 0.007]), null),
          everyElement(greaterThanOrEqualTo(1)),
        );
        // Rounding every share would give 33 + 33 + 33 = 99.
        final thirds = shareInts(mixOf(const [1 / 3, 1 / 3, 1 / 3]), null);
        expect(thirds, [33, 33, 34]);
        for (final r in [
          const [0.004, 0.498, 0.498],
          const [0.001, 0.496, 0.496, 0.007],
          const [0.7, 0.3],
          const [0.01, 0.01, 0.01, 0.97],
        ]) {
          final s = shareInts(mixOf(r), null);
          expect(s.fold<int>(0, (a, b) => a + b), 100, reason: '$r');
          expect(s.every((x) => x >= 1), isTrue, reason: '$r');
        }
      },
    );

    test('moving a slider from such a start never leaves a share below 1', () {
      final s = shareInts(
        MixedFilament(
          slotId: 5,
          components: const [1, 2, 3, 4],
          ratios: const [0.001, 0.496, 0.496, 0.007],
        ),
        null,
      );
      for (var i = 0; i < 3; i++) {
        for (final v in [-5, 0, 1, 50, 99, 200]) {
          final next = withShare(s, i, v);
          expect(next.fold<int>(0, (a, b) => a + b), 100, reason: '$i $v');
          expect(next.every((x) => x >= 1), isTrue, reason: '$i $v');
        }
      }
    });

    test('shares start from the project\'s, as whole percents', () {
      expect(shareInts(plain(), null), [70, 30]);
      expect(
        shareInts(
          plain(),
          const MixEdit(ratios: [0.25, 0.75], color: '#000000'),
        ),
        [25, 75],
      );
    });

    test('a project gradient with an end of 0 or 1 starts at 1 and 99', () {
      const edge = MixedFilament(
        slotId: 8,
        components: [1, 2],
        gradient: (start: 1.0, end: 0.0),
      );
      var ends = gradientInts(edge, null);
      expect(ends, (start: 99, end: 1));
      // Moving only the start sends a range the server takes.
      ends = withEnd(ends, 0, 80);
      expect(ends, (start: 80, end: 1));
    });

    test('a gradient end stays between 1 and 99', () {
      var ends = gradientInts(gradient, null);
      expect(ends, (start: 90, end: 10));
      ends = withEnd(ends, 0, 150);
      expect(ends, (start: 99, end: 10));
      expect(withEnd(ends, 1, -3), (start: 99, end: 1));
      expect(
        gradientInts(
          gradient,
          const MixEdit(
            gradientRange: (start: 0.8, end: 0.2),
            color: '#000000',
          ),
        ),
        (start: 80, end: 20),
      );
    });
  });

  group('mixStates and mixedEditsBody', () {
    List<MixState> states({
      List<MixedFilament>? mixes,
      Map<int, MixEdit> edits = const {},
      Map<int, String> picked = const {},
      bool embedded = false,
    }) => mixStates(
      mixes: mixes ?? [plain(), gradient],
      edits: edits,
      rowColour: (id) => picked[id] ?? colours[id] ?? '',
      projectColour: (id) => colours[id] ?? '',
      useEmbedded: embedded,
      colorizer: colorizer,
    );

    test('nothing touched sends nothing, and a mix keeps its own colour', () {
      final s = states();
      expect(s.any((x) => x.send), isFalse);
      expect(s.map((x) => x.colour), ['#5B50D6', '#8888CC']);
      expect(mixedEditsBody(s), isEmpty);
    });

    test('an edit goes with the colour Studio gives it', () {
      final edit = MixEdit(
        ratios: const [0.5, 0.5],
        color: colorizer.mix([cyan, magenta], [0.5, 0.5]),
      );
      final s = states(edits: {5: edit});
      expect(s[0].send, isTrue);
      expect(s[1].send, isFalse);
      expect(mixedEditsBody(s), [
        {
          'slot_id': 5,
          'ratios': [0.5, 0.5],
          'color': colorizer.mix([cyan, magenta], [0.5, 0.5]),
        },
      ]);
    });

    test('a gradient is sent by its range', () {
      final s = states(
        edits: {
          7: const MixEdit(
            gradientRange: (start: 0.8, end: 0.2),
            color: '#000000',
          ),
        },
      );
      final body = mixedEditsBody(s).single;
      expect(body['slot_id'], 7);
      expect(body['gradient_range'], [0.8, 0.2]);
      expect(body.containsKey('ratios'), isFalse);
      expect(body['color'], colorizer.mix([cyan, magenta], [0.5, 0.5]));
    });

    test('recolouring a component resends the mix with its own shares and the '
        'colour it now prints in', () {
      final s = states(picked: {1: '#00FF00'});
      // Both mixes use slot 1.
      expect(s.map((x) => x.send), [true, true]);
      final body = mixedEditsBody(s);
      expect(body[0]['ratios'], [0.7, 0.3]);
      expect(body[0]['color'], colorizer.mix(['#00FF00', magenta], [0.7, 0.3]));
      expect(body[1]['gradient_range'], [0.9, 0.1]);
    });

    test('a project colour with an alpha is the same colour as the spool\'s '
        'without one', () {
      final s = mixStates(
        mixes: [plain()],
        edits: const {},
        rowColour: (id) => const {1: '#0086d6', 2: '#EC008C'}[id] ?? '',
        projectColour: (id) => const {1: '#0086D6FF', 2: '#EC008CFF'}[id] ?? '',
        useEmbedded: false,
        colorizer: colorizer,
      );
      expect(s.single.send, isFalse);
      expect(
        blendHex(colorizer, '#0086D6FF', '#EC008CFF', 0.5),
        colorizer.mix([cyan, magenta], [0.5, 0.5]),
      );
    });

    test('a recolour of a slot no mix uses sends nothing', () {
      expect(states(picked: {3: '#00FF00'}).any((x) => x.send), isFalse);
    });

    test('the file\'s own filaments: a recolour changes nothing, an edit '
        'still goes', () {
      expect(
        states(picked: {1: '#00FF00'}, embedded: true).any((x) => x.send),
        isFalse,
      );
      final s = states(
        picked: {1: '#00FF00'},
        embedded: true,
        edits: {
          5: const MixEdit(ratios: [0.5, 0.5], color: '#000000'),
        },
      );
      // Coloured from the project's colours, not the picked ones.
      expect(
        mixedEditsBody(s).single['color'],
        colorizer.mix([cyan, magenta], [0.5, 0.5]),
      );
    });

    test('a gradient with an end the server would refuse is not resent for a '
        'recolour', () {
      const wide = MixedFilament(
        slotId: 8,
        components: [1, 2],
        color: '#8888CC',
        gradient: (start: 1.0, end: 0.0),
      );
      expect(
        states(mixes: [wide], picked: {1: '#00FF00'}).single.send,
        isFalse,
      );
    });

    test('every body the app builds is one the server accepts', () {
      // The server's checks, `services/slicer_3mf_mixed.py`: one share per
      // component, each above 0, adding up to 1; a range strictly inside (0, 1).
      for (final picked in [
        const <int, String>{},
        {1: '#00FF00'},
        {2: '#102030', 1: '#FFFFFF'},
      ]) {
        final body = mixedEditsBody(
          states(
            picked: picked,
            edits: {
              5: const MixEdit(ratios: [0.01, 0.99], color: '#000000'),
            },
          ),
        );
        for (final e in body) {
          if (e.containsKey('ratios')) {
            final r = (e['ratios']! as List).cast<double>();
            expect(r.every((x) => x > 0), isTrue);
            expect(r.fold<double>(0, (a, b) => a + b), closeTo(1, 0.001));
          } else {
            final g = (e['gradient_range']! as List).cast<double>();
            expect(g.every((x) => x > 0 && x < 1), isTrue);
          }
          expect(e['color'], matches(RegExp(r'^#[0-9A-Fa-f]{6}$')));
        }
      }
    });

    test('without the colour model the colour falls back to the edit\'s, then '
        'the project\'s', () {
      final s = mixStates(
        mixes: [plain()],
        edits: {
          5: const MixEdit(ratios: [0.5, 0.5], color: '#123456'),
        },
        rowColour: (id) => colours[id] ?? '',
        projectColour: (id) => colours[id] ?? '',
        useEmbedded: false,
        colorizer: null,
      );
      expect(s.single.colour, '#123456');
      final untouchedButRecoloured = mixStates(
        mixes: [plain()],
        edits: const {},
        rowColour: (id) => id == 1 ? '#00FF00' : colours[id] ?? '',
        projectColour: (id) => colours[id] ?? '',
        useEmbedded: false,
        colorizer: null,
      );
      expect(untouchedButRecoloured.single.colour, '#5B50D6');
    });
  });

  group('a colour the server would refuse', () {
    // No colour model and a mix with no colour of its own: the case a failed
    // asset load leaves.
    MixedFilament bare() =>
        const MixedFilament(slotId: 5, components: [1, 2], color: '');

    List<MixState> states({
      Map<int, MixEdit> edits = const {},
      String Function(int)? row,
    }) => mixStates(
      mixes: [bare()],
      edits: edits,
      rowColour: row ?? (id) => id == 1 ? '#00FF00' : '#FF00FF',
      projectColour: (id) => id == 1 ? '#FF0000' : '#FF00FF',
      useEmbedded: false,
      colorizer: null,
    );

    test(
      'a tuned mix goes with a neutral grey rather than an empty colour',
      () {
        final body = mixedEditsBody(
          states(
            edits: {
              5: const MixEdit(ratios: [0.5, 0.5], color: ''),
            },
          ),
        );

        expect(body.single['color'], '#808080');
        expect(body.single['color'], matches(RegExp(r'^#[0-9A-Fa-f]{6}$')));
      },
    );

    test('a recolour that cannot be coloured is left out, not sent empty', () {
      final s = states();

      expect(s.single.send, isFalse);
      expect(mixedEditsBody(s), isEmpty);
    });

    test('a tuned mix keeps a valid colour it has', () {
      final body = mixedEditsBody(
        states(
          edits: {
            5: const MixEdit(ratios: [0.5, 0.5], color: '#123456'),
          },
        ),
      );

      expect(body.single['color'], '#123456');
    });
  });

  group('sublayerIsOn', () {
    test('what the dialog set wins, else the preset\'s, else off', () {
      expect(sublayerIsOn(), isFalse);
      expect(sublayerIsOn(preset: true), isTrue);
      expect(sublayerIsOn(preset: '1'), isTrue);
      expect(sublayerIsOn(set: false, preset: true), isFalse);
      expect(sublayerIsOn(set: true, preset: false), isTrue);
      expect(sublayerIsOn(set: '', preset: true), isTrue);
      expect(sublayerIsOn(set: '0', preset: true), isFalse);
    });
  });
}
