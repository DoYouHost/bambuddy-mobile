import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

Map<String, dynamic> fixture(String name) =>
    readFixture('printbuddy/status_$name.json') as Map<String, dynamic>;

PrinterStatus parse(String name) => PrinterStatus.fromJson(fixture(name));

PrinterStatus with_(Map<String, dynamic> extra, {String base = 'klipper'}) =>
    PrinterStatus.fromJson({...fixture(base), ...extra});

void main() {
  group('what a Printbuddy sends for each provider', () {
    test(
      'a Klipper reports its position, its Z offset and what it has not got',
      () {
        final s = parse('klipper');

        expect(s.position, const ToolheadPosition(x: 0, y: 0, z: 0));
        expect(s.zOffset, 0.0);
        expect(s.chamberLightSupported, isFalse, reason: 'said: no');
        expect(s.chamberHeaterSupported, isFalse);
        expect(s.chamberTempMax, isNull);
        expect(
          s.toolSlots,
          isNull,
          reason: 'the server sends [] for every printer',
        );
      },
    );

    test('an OctoPrint does not say about the light: null, not false', () {
      final s = parse('octoprint');

      expect(s.chamberLightSupported, isNull);
      expect(s.position, isNull);
      expect(s.zOffset, isNull);
    });

    test('a Bambu behind a Printbuddy carries none of it', () {
      final s = parse('bambu');

      expect(s.position, isNull);
      expect(s.toolSlots, isNull);
      expect(s.ams, hasLength(1));
    });

    test(
      'every captured status keeps its state, progress and temperatures',
      () {
        expect(parse('klipper').state, 'IDLE');
        expect(parse('klipper').temperatures, containsPair('nozzle', 103.26));
        expect(parse('octoprint').temperatures, containsPair('bed', 21.3));
        expect(parse('bambu').progress, 42.0);
      },
    );
  });

  group('tool_slots', () {
    const tools = [
      {
        'id': 0,
        'extruder': 'extruder',
        'nozzle_diameter': '0.4',
        'active': true,
        'filament_present': true,
        'docked': false,
        'path_present': null,
      },
      {
        'id': 1,
        'extruder': 'extruder1',
        'nozzle_diameter': '0.6',
        'active': false,
        'filament_present': null,
        'docked': true,
        'path_present': false,
      },
    ];

    test(
      'a multi-tool Klipper lists its tools, with sensors that may be absent',
      () {
        final slots = with_({'tool_slots': tools}).toolSlots!;

        expect(slots, hasLength(2));
        expect(slots.first.extruder, 'extruder');
        expect(slots.first.active, isTrue);
        expect(
          slots.first.pathPresent,
          isNull,
          reason: 'no sensor is not "no filament"',
        );
        expect(slots.last.nozzleDiameter, '0.6');
        expect(slots.last.docked, isTrue);
      },
    );

    test(
      'an empty list is no tools, and a list that is not one is none either',
      () {
        expect(with_({'tool_slots': const []}).toolSlots, isNull);
        expect(with_({'tool_slots': 'oops'}).toolSlots, isNull);
        expect(with_({'tool_slots': null}).toolSlots, isNull);
      },
    );

    test('an entry of a shape nobody expected does not take the rest down', () {
      final slots = with_({
        'tool_slots': [
          'junk',
          {'id': '3', 'extruder': 'extruder3'},
        ],
      }).toolSlots;

      expect(slots?.map((s) => s.id), [3]);
    });
  });

  group('position and Z offset', () {
    test('all three axes or nothing', () {
      expect(
        with_({
          'position': {'x': 1, 'y': '2.5', 'z': 3},
        }).position,
        const ToolheadPosition(x: 1, y: 2.5, z: 3),
      );
      expect(
        with_({
          'position': {'x': 1, 'y': 2},
        }).position,
        isNull,
      );
      expect(
        with_({
          'position': {'x': 1, 'y': 2, 'z': 'high'},
        }).position,
        isNull,
      );
      expect(with_({'position': 'home'}).position, isNull);
    });

    test('the Z offset is a number or nothing', () {
      expect(with_({'z_offset': '-0.125'}).zOffset, -0.125);
      expect(with_({'z_offset': 'tall'}).zOffset, isNull);
    });
  });

  group('connection_details and the chamber', () {
    test(
      'details are the map the server gave, and nothing when it is not one',
      () {
        expect(
          with_({
            'connection_details': {'host': 'printer.local', 'ok': true},
          }).connectionDetails,
          {'host': 'printer.local', 'ok': true},
        );
        expect(with_({'connection_details': 'x'}).connectionDetails, isNull);
        expect(with_({'connection_details': null}).connectionDetails, isNull);
      },
    );

    test('the chamber ceiling is a number', () {
      expect(with_({'chamber_temp_max': '60'}).chamberTempMax, 60.0);
      expect(with_({'chamber_temp_max': 'hot'}).chamberTempMax, isNull);
    });
  });

  group('equality and merging', () {
    test('a status differing only in a new field is a different status', () {
      final base = with_({});
      expect(with_({'z_offset': 0.2}), isNot(base));
      expect(
        with_({
          'position': {'x': 1, 'y': 0, 'z': 0},
        }),
        isNot(base),
      );
      expect(with_({'chamber_light_supported': true}), isNot(base));
      expect(with_({'chamber_heater_supported': true}), isNot(base));
      expect(with_({'chamber_temp_max': 70}), isNot(base));
      expect(
        with_({
          'connection_details': {'a': 1},
        }),
        isNot(base),
      );
      expect(
        with_({
          'tool_slots': [
            {'id': 0},
          ],
        }),
        isNot(base),
      );
      expect(with_({}), base);
      expect(with_({}).hashCode, base.hashCode);
    });

    test('a frame that lacks them inherits what was known', () {
      final known = with_({
        'tool_slots': [
          {'id': 0, 'extruder': 'extruder'},
        ],
        'z_offset': 0.15,
        'position': {'x': 10, 'y': 20, 'z': 30},
        'chamber_light_supported': true,
        'chamber_heater_supported': true,
        'chamber_temp_max': 60,
        'connection_details': {'ok': true},
      });
      const bare = PrinterStatus(id: 2, connected: true);

      final merged = bare.mergedWith(known);

      expect(merged.toolSlots, known.toolSlots);
      expect(merged.zOffset, 0.15);
      expect(merged.position, known.position);
      expect(merged.chamberLightSupported, isTrue);
      expect(merged.chamberHeaterSupported, isTrue);
      expect(merged.chamberTempMax, 60);
      expect(merged.connectionDetails, {'ok': true});
    });

    test(
      'a printer that drops off keeps what it is, and loses where it was',
      () {
        final known = with_({
          'tool_slots': [
            {'id': 0, 'extruder': 'extruder'},
          ],
          'z_offset': 0.15,
          'position': {'x': 10, 'y': 20, 'z': 30},
          'chamber_light_supported': true,
          'chamber_heater_supported': true,
          'chamber_temp_max': 60,
        });

        final offline = const PrinterStatus(
          id: 2,
          connected: false,
        ).mergedWith(known);

        expect(offline.toolSlots, isNotNull, reason: 'hardware');
        expect(offline.chamberLightSupported, isTrue);
        expect(offline.chamberHeaterSupported, isTrue);
        expect(offline.chamberTempMax, 60);
        expect(offline.position, isNull, reason: 'a stale position is a lie');
        expect(offline.zOffset, isNull);
      },
    );
  });

  group('hasDetailsOf', () {
    test('a door that means nothing is not data to expand', () {
      final klipper = parse('klipper');

      expect(klipper.doorOpen, isFalse);
      expect(klipper.hasDetails, isTrue, reason: 'the default trusts the door');
      expect(klipper.hasDetailsOf(doorSensor: false), isFalse);
    });

    test('tool slots alone are not details: nothing renders them yet', () {
      // The toggle would open an empty panel. A U1's feeders arrive as an AMS unit
      // and are details; the tool slots of a multi-tool Klipper join them when a
      // screen draws them (stage 4).
      final tools = with_({
        'tool_slots': [
          {'id': 0},
        ],
      });

      expect(tools.toolSlots, isNotNull);
      expect(tools.hasDetailsOf(doorSensor: false), isFalse);
    });

    test('a blank model is no model, so it is not details either', () {
      expect(with_({'model': ''}).model, isNull);
      expect(with_({'model': '  '}).hasDetailsOf(doorSensor: false), isFalse);
      expect(with_({'model': 'X1C'}).model, 'X1C');
    });

    test('an AMS is', () {
      expect(parse('bambu').hasDetailsOf(doorSensor: false), isTrue);
    });
  });

  group('AmsUnit.nameAt', () {
    test('the server\'s own name wins: Printbuddy names its feeder units', () {
      const unit = AmsUnit(id: 0, name: 'Snapmaker U1 Feeders');

      expect(unit.nameAt(0), 'Snapmaker U1 Feeders');
    });

    test('and is trimmed; blank is no name', () {
      expect(const AmsUnit(id: 1, name: '  CFS T1 ').nameAt(0), 'CFS T1');
      expect(const AmsUnit(id: 1, name: '   ').nameAt(0), 'AMS-B');
      expect(const AmsUnit(id: 1).nameAt(0), 'AMS-B');
    });

    test(
      'a Bambuddy sends none, and the unit is named as the web names it',
      () {
        expect(const AmsUnit(id: 0).nameAt(5), 'AMS-A');
        expect(const AmsUnit(id: 128).nameAt(0), 'HT-A');
        expect(
          const AmsUnit().nameAt(2),
          'AMS-C',
          reason: 'no id: its place in the list',
        );
      },
    );

    test('the captured Printbuddy Bambu has a null name, so AMS-A', () {
      expect(parse('bambu').ams!.single.nameAt(0), 'AMS-A');
    });

    test('the name is part of what makes two units equal', () {
      expect(
        const AmsUnit(id: 0, name: 'a'),
        isNot(const AmsUnit(id: 0, name: 'b')),
      );
    });
  });

  group('a zero remaining time', () {
    for (final name in ['klipper_printing', 'octoprint_printing']) {
      test('$name counts no layers, so it is no estimate', () {
        final s = parse(name);

        expect(s.remainingTime, 0, reason: 'what was captured');
        expect(s.minutesLeft, isNull);
        expect(s.etaRank, 1 << 30, reason: 'not the next to free up');
      });
    }

    test('with layers counted it is still no estimate, as on the web', () {
      // A Printbuddy's Elegoo SDCP provider (issue 89): layers counted, a real
      // percentage, and `remaining_time: 0` for the whole print.
      final elegoo = with_({
        'remaining_time': 0,
        'progress': 5.0,
        'layer_num': 5,
        'total_layers': 157,
      }, base: 'bambu');

      expect(elegoo.minutesLeft, isNull);
      expect(elegoo.etaRank, 1 << 30, reason: 'not the next to free up');

      // The web prints no time and ranks no machine at zero either, so a
      // Bambu's own last minute reads the same way.
      final bambu = with_({
        'remaining_time': 0,
        'progress': 99.0,
        'layer_num': 120,
      }, base: 'bambu');

      expect(bambu.minutesLeft, isNull);
      expect(bambu.etaRank, 1 << 30);
    });

    test('a server that sends no layer total reads zero the same way', () {
      const s = PrinterStatus(
        id: 1,
        state: 'RUNNING',
        progress: 99,
        remainingTime: 0,
      );

      expect(s.minutesLeft, isNull);
    });

    test('a missing or negative figure is no estimate', () {
      expect(const PrinterStatus(id: 1, state: 'RUNNING').minutesLeft, isNull);
      expect(
        const PrinterStatus(
          id: 1,
          state: 'RUNNING',
          remainingTime: -3,
        ).minutesLeft,
        isNull,
      );
    });

    test('a real estimate counts with or without layers', () {
      final s = with_({'remaining_time': 5}, base: 'octoprint_printing');

      expect(s.minutesLeft, 5);
      expect(s.etaRank, 5);
    });
  });
}
