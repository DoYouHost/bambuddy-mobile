import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/printers/nozzle_rack.dart';
import 'package:bambuddy_mobile/features/dashboard/temp_readings.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

void main() {
  group('PrinterStatus.fromJson', () {
    test('parses status of a printing printer, ignoring unknown fields', () {
      final status = PrinterStatus.fromJson(
        readFixture('printer_status_printing.json') as Map<String, dynamic>,
      );

      expect(status.id, 1);
      expect(status.name, 'X1C Warsztat');
      expect(status.connected, isTrue);
      expect(status.state, 'RUNNING');
      expect(status.currentPrint, 'benchy.3mf');
      expect(status.gcodeFile, 'benchy_plate_1.gcode');
      expect(status.progress, 42.5);
      expect(status.remainingTime, 137);
      expect(status.layerNum, 87);
      expect(status.totalLayers, 203);
      expect(status.temperatures, {
        'nozzle': 219.7,
        'bed': 60.0,
        'chamber': 31.2,
      });
      expect(status.isPrinting, isTrue);
    });

    test('a real WS frame from a print start reports its stage', () {
      // The captured frame is a printer that has just been sent a job: RUNNING,
      // layer 0, 0%, and `stg_cur: 54` — "Waiting for heatbed temperature".
      // This is the frame the first-layer alert has to keep quiet through, and
      // proof that the number really does arrive on the WebSocket lane, where
      // `mc_print_sub_stage` never does.
      final frame =
          readFixture('ws_printer_status.json') as Map<String, dynamic>;
      final data = Map<String, dynamic>.from(frame['data'] as Map);
      data['id'] = frame['printer_id'];
      final status = PrinterStatus.fromJson(data);

      expect(status.state, 'RUNNING');
      expect(status.layerNum, 0);
      expect(status.stgCur, 54);
      expect(status.inNamedStage, isTrue);
    });

    test('the stage number decides what a stage is, not its name', () {
      // `stg_cur_name` is derived server-side and says "Printing" at stage 0,
      // so a non-null name is no evidence of a stage. Both lanes carry the
      // number; the REST-only `mc_print_sub_stage` bambuddy reads is not an
      // option for the app.
      PrinterStatus parse(Object? stage) => PrinterStatus.fromJson({
        'id': 1,
        'stg_cur': stage,
        'stg_cur_name': 'Printing',
      });

      expect(parse(0).stgCur, 0);
      expect(parse(0).inNamedStage, isFalse, reason: '0 is "Printing"');
      expect(parse(9).inNamedStage, isTrue, reason: '9 is scanning the bed');
      expect(parse(254).inNamedStage, isTrue);
      // The two idle codes: -1 on X1, 255 on A1/P1.
      expect(parse(-1).inNamedStage, isFalse);
      expect(parse(255).inNamedStage, isFalse);
      // A server that sends no number at all keeps the previous behaviour.
      expect(parse(null).stgCur, isNull);
      expect(parse(null).inNamedStage, isFalse);
      // Tolerant parsing like every other number here.
      expect(parse('9').stgCur, 9);
      expect(parse('nonsense').stgCur, isNull);
    });

    test('parses control fields (fans, speed, light)', () {
      final status = PrinterStatus.fromJson(
        readFixture('printer_status_printing.json') as Map<String, dynamic>,
      );

      expect(status.coolingFanSpeed, 53);
      expect(status.bigFan1Speed, 73);
      expect(status.bigFan2Speed, 60);
      expect(status.heatbreakFanSpeed, 0);
      expect(status.speedLevel, 2);
      expect(status.speedPercent, 100, reason: 'level 2 = Standard = 100%');
      expect(status.chamberLight, isTrue);
      expect(status.airductMode, 0);
      expect(status.airductIsHeating, isFalse, reason: '0 = cooling');
    });

    test('airductIsHeating: 0 cools, 1 heats, the rest null', () {
      bool? heat(int? m) =>
          PrinterStatus(id: 1, airductMode: m).airductIsHeating;

      expect(heat(0), isFalse);
      expect(heat(1), isTrue);
      expect(heat(7), isNull);
      expect(heat(null), isNull);
    });

    test('speedPercent maps levels and returns null for unknown', () {
      int? pct(int? level) =>
          PrinterStatus(id: 1, speedLevel: level).speedPercent;

      expect(pct(1), 50);
      expect(pct(2), 100);
      expect(pct(3), 124);
      expect(pct(4), 166);
      expect(pct(9), isNull);
      expect(pct(null), isNull);
    });

    test('parses status of an idle printer', () {
      final status = PrinterStatus.fromJson(
        readFixture('printer_status_idle.json') as Map<String, dynamic>,
      );

      expect(status.state, 'IDLE');
      expect(status.currentPrint, isNull);
      expect(status.isPrinting, isFalse);
    });

    test('tolerates numbers as strings and unparseable temperature values', () {
      final status = PrinterStatus.fromJson(
        readFixture('printer_status_error.json') as Map<String, dynamic>,
      );

      expect(status.state, 'FAILED');
      expect(status.progress, 61.0, reason: 'progress came in as a string');
      expect(status.remainingTime, 88);
      expect(status.layerNum, isNull);
      expect(status.temperatures, {
        'nozzle': 25.0,
      }, reason: '"off" is not a number — entry skipped, not crashed');
    });

    test(
      'time metadata (chamber_target_set_time) is skipped in temperatures',
      () {
        final status = PrinterStatus.fromJson(const {
          'id': 1,
          'temperatures': {
            'nozzle': 210,
            'chamber': 30,
            'chamber_target_set_time': 1751000000,
          },
        });

        expect(status.temperatures, {
          'nozzle': 210.0,
          'chamber': 30.0,
        }, reason: 'a *_time key is a timestamp, not a sensor — not a tile');
      },
    );

    test('a minimal payload (id only) does not crash the parser', () {
      final status = PrinterStatus.fromJson(const {'id': 7});

      expect(status.id, 7);
      expect(status.state, isNull);
      expect(status.temperatures, isNull);
      expect(status.isPrinting, isFalse);
    });

    test('preparing phase (RUNNING, progress 0) counts as printing', () {
      const status = PrinterStatus(
        id: 1,
        state: 'RUNNING',
        progress: 0,
        remainingTime: 0,
        stgCurName: 'Auto bed leveling',
      );

      expect(
        status.isPrinting,
        isTrue,
        reason: 'heating/leveling is a print stage',
      );
      expect(status.isPreparing, isTrue);
    });

    group('preparingStage', () {
      PrinterStatus of({
        String state = 'RUNNING',
        double progress = 0,
        String? stage = 'Auto bed leveling',
      }) => PrinterStatus(
        id: 1,
        state: state,
        progress: progress,
        stgCurName: stage,
      );

      test('is the trimmed stage name while the print prepares', () {
        expect(of(stage: '  Heating bed ').preparingStage, 'Heating bed');
      });

      test('is null once the print has progress', () {
        expect(of(progress: 3).preparingStage, isNull);
      });

      test('is null for a blank or missing name', () {
        expect(of(stage: '   ').preparingStage, isNull);
        expect(of(stage: null).preparingStage, isNull);
      });

      test('is null when the printer is not printing', () {
        expect(of(state: 'IDLE').preparingStage, isNull);
        expect(of(state: 'FINISH').preparingStage, isNull);
      });
    });

    test('FAILED is not printing despite positive progress', () {
      const status = PrinterStatus(
        id: 1,
        state: 'FAILED',
        progress: 61,
        remainingTime: 88,
      );

      expect(status.isPrinting, isFalse);
    });
  });

  group('AMS / filament slots', () {
    PrinterStatus realStatus() {
      final frame =
          readFixture('ws_printer_status.json') as Map<String, dynamic>;
      final data = Map<String, dynamic>.from(frame['data'] as Map);
      data['id'] = frame['printer_id'];
      return PrinterStatus.fromJson(data);
    }

    test('parses an AMS unit with slots and readings', () {
      final status = realStatus();

      expect(status.ams, hasLength(1));
      final unit = status.ams!.first;
      expect(unit.id, 0);
      expect(unit.humidity, 28);
      expect(unit.temp, 31.0, reason: 'temp came in as string "31.0"');
      expect(unit.trays, hasLength(4));

      final tray0 = unit.trays![0];
      expect(tray0.id, 0);
      expect(tray0.trayType, 'PETG');
      expect(tray0.trayColor, 'FFFFFFFF');
      expect(tray0.remain, -1, reason: 'no RFID tag → unknown amount');

      final tray3 = unit.trays![3];
      expect(tray3.trayType, 'PLA');
      expect(tray3.traySubBrands, 'PLA Basic');
      expect(tray3.remain, 66);
      expect(
        tray3.materialLabel,
        'PLA Basic',
        reason: 'brand variant takes priority over raw type',
      );
    });

    group('AMS 3H dryer', () {
      test('reads the drying zone apart from the unit readings', () {
        final unit = AmsUnit.fromJson({
          'id': 32,
          'humidity': 40,
          'temp': 26.0,
          'dryer_slots': [3, 4],
          'dryer_humidity': 12,
          'dryer_temp': '55.5',
        });
        expect(unit.hasDryer, isTrue);
        expect(unit.dryerSlots, [3, 4]);
        expect(unit.dryerHumidity, 12);
        expect(unit.dryerTemp, 55.5);
        expect(unit.humidity, 40);
        expect(unit.temp, 26.0);
      });

      test('an older server, without the fields, has no dryer', () {
        final unit = AmsUnit.fromJson({'id': 0, 'humidity': 30});
        expect(unit.hasDryer, isFalse);
        expect(unit.dryerSlots, isEmpty);
        expect(unit.dryerHumidity, isNull);
        expect(unit.dryerTemp, isNull);
      });

      test('a unit without a dryer sends an empty list and nulls', () {
        final unit = AmsUnit.fromJson({
          'id': 0,
          'dryer_slots': <int>[],
          'dryer_humidity': null,
          'dryer_temp': null,
        });
        expect(unit.hasDryer, isFalse);
      });

      test('odd entries are dropped instead of failing the unit', () {
        expect(
          AmsUnit.fromJson({
            'id': 32,
            'dryer_slots': [3, 'x', null, '4'],
          }).dryerSlots,
          [3, 4],
        );
        expect(
          AmsUnit.fromJson({'id': 32, 'dryer_slots': 'nonsense'}).hasDryer,
          isFalse,
        );
      });

      test('the dryer is active from checking to stopping, as on the web', () {
        bool active(Map<String, Object?> json) => AmsUnit.fromJson({
          'id': 32,
          'dryer_slots': [3, 4],
          ...json,
        }).isDryerActive;
        expect(active({}), isFalse);
        expect(active({'dry_time': 30}), isTrue);
        for (final status in [1, 2, 3, 4]) {
          expect(active({'dry_status': status}), isTrue, reason: '$status');
        }
        // 5 is an error, not a phase of a cycle.
        expect(active({'dry_status': 5}), isFalse);
        expect(active({'dry_status': 0}), isFalse);
        // A parked timer is not a running cycle.
        expect(
          active({'dry_time': 30, 'dry_countdown_stalled': true}),
          isFalse,
        );
        // A unit drying as a whole has no AMS 3H dryer to light.
        expect(
          AmsUnit.fromJson({'id': 0, 'dry_time': 30}).isDryerActive,
          isFalse,
        );
      });

      test('a changed dryer reading is a changed unit', () {
        AmsUnit unit(int humidity) => AmsUnit.fromJson({
          'id': 32,
          'dryer_slots': [3, 4],
          'dryer_humidity': humidity,
        });
        expect(unit(12), equals(unit(12)));
        expect(unit(12), isNot(equals(unit(13))));
      });
    });

    test('parses external spool (vt_tray) and tray_now/model', () {
      final status = realStatus();

      expect(status.vtTray, hasLength(2));
      expect(status.vtTray!.first.id, 254);
      expect(status.vtTray!.first.trayType, 'TPU');
      expect(status.trayNow, 2);
      expect(status.model, 'X2D');
      expect(status.wifiSignal, -59);
      expect(status.doorOpen, isFalse);
      expect(status.hasDetails, isTrue);
    });

    test('AmsTray.isEmpty: missing material or transparent color', () {
      expect(
        const AmsTray(trayType: 'PLA', trayColor: '000000FF').isEmpty,
        isFalse,
      );
      expect(
        const AmsTray(trayType: '', trayColor: '000000FF').isEmpty,
        isTrue,
        reason: 'empty type = empty slot',
      );
      expect(const AmsTray(trayType: null).isEmpty, isTrue);
      expect(
        const AmsTray(trayType: 'PLA', trayColor: '00000000').isEmpty,
        isTrue,
        reason: 'alpha 00 = fully transparent = empty',
      );
    });

    test(
      'resilience: a non-list AMS and a non-map element do not crash the parser',
      () {
        final status = PrinterStatus.fromJson(const {
          'id': 1,
          'ams': 'nonsense',
          'vt_tray': [
            {'id': 254, 'tray_type': 'PLA'},
            'junk',
          ],
        });

        expect(status.ams, isNull, reason: 'non-list AMS → null, not a crash');
        expect(status.vtTray, hasLength(1), reason: 'non-map element skipped');
      },
    );

    test('no AMS data → hasDetails false', () {
      expect(const PrinterStatus(id: 1).hasDetails, isFalse);
    });

    test('parses active_extruder and ams_extruder_map (string keys)', () {
      final status = realStatus();
      expect(status.activeExtruder, 1);
      expect(status.amsExtruderMap, {0: 1});
      expect(
        status.isDualNozzle(null),
        isTrue,
        reason: 'the X2D capture reports a second nozzle temperature',
      );
    });

    test('externalSpools sorts by ascending id', () {
      final status = realStatus();
      final spools = status.externalSpools;
      expect(spools.map((t) => t.id), [254, 255]);
      expect(spools.map((t) => t.trayType), ['TPU', 'PLA']);
    });

    // Confirmed on a physical printer: 254 (TPU) on the left (extruder 1),
    // 255 (PLA) on the right (extruder 0) — reverse of id order.
    test('extruderForExternal maps in reverse of id', () {
      final status = realStatus();
      expect(status.extruderForExternal(254), 1, reason: '254 → left (ext 1)');
      expect(status.extruderForExternal(255), 0, reason: '255 → right (ext 0)');
      expect(status.extruderForExternal(999), isNull);
    });

    test('activeTray: tray_now in AMS points to that unit\'s slot', () {
      final status = realStatus(); // tray_now=2 → AMS0 slot 2 (PETG)
      expect(status.activeTray?.trayType, 'PETG');
      expect(identical(status.activeTray, status.ams!.first.trays![2]), isTrue);
    });

    // The heart of the reported bug: on an external spool, the material of
    // the ACTIVE extruder counts, not the first one on the list.
    test('activeTray: external spool → material of the ACTIVE extruder', () {
      const tpu = AmsTray(id: 254, trayType: 'TPU', trayColor: '0ACC38FF');
      const pla = AmsTray(id: 255, trayType: 'PLA', trayColor: '91202BFF');

      // active_extruder=1 (left) → TPU (254 maps to the left extruder).
      const onExt1 = PrinterStatus(
        id: 1,
        trayNow: 254,
        activeExtruder: 1,
        vtTray: [tpu, pla],
      );
      expect(onExt1.activeTray?.trayType, 'TPU');

      // active_extruder=0 (right) → PLA (255 maps to the right extruder).
      const onExt0 = PrinterStatus(
        id: 1,
        trayNow: 254,
        activeExtruder: 0,
        vtTray: [tpu, pla],
      );
      expect(onExt0.activeTray?.trayType, 'PLA');
    });
  });

  group('tray_change_log', () {
    test('reads [[tray, layer], …] and drops a malformed entry', () {
      final s = PrinterStatus.fromJson({
        'id': 1,
        'tray_change_log': [
          [2, 0],
          ['1', '350'],
          [7],
          'x',
        ],
      });
      expect(s.trayChangeLog, [(2, 0), (1, 350)]);
      expect(PrinterStatus.fromJson({'id': 1}).trayChangeLog, isNull);
    });

    test('a frame without it keeps the last one; offline drops it', () {
      const prev = PrinterStatus(
        id: 1,
        connected: true,
        trayChangeLog: [(2, 0), (1, 5)],
      );
      expect(
        const PrinterStatus(
          id: 1,
          connected: true,
        ).mergedWith(prev).trayChangeLog,
        [(2, 0), (1, 5)],
      );
      expect(
        const PrinterStatus(
          id: 1,
          connected: false,
        ).mergedWith(prev).trayChangeLog,
        isNull,
      );
    });
  });

  group('PrinterStatus.mergedWith', () {
    test(
      'a WS frame (without airduct) inherits chamber mode from the last poll',
      () {
        // The poll gave the chamber mode (REST), but the next WS frame doesn't carry it.
        const fromPoll = PrinterStatus(id: 1, state: 'RUNNING', airductMode: 1);
        const fromWs = PrinterStatus(id: 1, state: 'RUNNING', progress: 50);

        final merged = fromWs.mergedWith(fromPoll);
        expect(merged.airductMode, 1); // carried over → chip doesn't flicker
        expect(merged.progress, 50); // live field takes the fresh value from WS
      },
    );

    test('coverPath tells one print from the next, without its name', () {
      PrinterStatus of(String? print, {String? file, String? url = '/cover'}) =>
          PrinterStatus(
            id: 1,
            coverUrl: url,
            currentPrint: print,
            gcodeFile: file,
          );
      final benchy = of('Benchy').coverPath();
      expect(benchy, startsWith('/cover?v='));
      expect(benchy, isNot(contains('Benchy')));
      expect(of('Benchy').coverPath(), benchy);
      expect(of('Vase').coverPath(), isNot(benchy));
      expect(
        of('Benchy', file: 'plate_2.gcode').coverPath(),
        isNot(of('Benchy', file: 'plate_1.gcode').coverPath()),
      );
      expect(
        of('Benchy').coverPath(view: 'top'),
        startsWith('/cover?view=top&v='),
      );
      expect(
        of('Benchy', url: '/cover?a=1').coverPath(),
        startsWith('/cover?a=1&v='),
      );
      expect(of(null).coverPath(), '/cover');
      expect(of(null).coverPath(view: 'top'), '/cover?view=top');
      expect(of('Benchy', url: null).coverPath(), isNull);
      expect(of('Benchy', url: '').coverPath(), isNull);
    });

    test(
      'a poll (without WS fields) inherits model/cover/spool from the last WS frame',
      () {
        const fromWs = PrinterStatus(
          id: 1,
          model: 'X2D',
          coverUrl: 'http://c/cover.png',
          doorOpen: true,
          wifiSignal: -55,
        );
        const fromPoll = PrinterStatus(id: 1, state: 'RUNNING', airductMode: 0);

        final merged = fromPoll.mergedWith(fromWs);
        expect(merged.model, 'X2D');
        expect(merged.coverUrl, 'http://c/cover.png');
        expect(merged.doorOpen, isTrue);
        expect(merged.wifiSignal, -55);
        expect(merged.airductMode, 0); // fresh from the poll stays
      },
    );

    test(
      'a fresh value takes priority over the previous one (does not overwrite with null)',
      () {
        const prev = PrinterStatus(id: 1, airductMode: 1, model: 'X2D');
        const fresh = PrinterStatus(id: 1, airductMode: 0, model: 'P1S');
        final merged = fresh.mergedWith(prev);
        expect(merged.airductMode, 0);
        expect(merged.model, 'P1S');
      },
    );

    test('previous == null → returns itself', () {
      const s = PrinterStatus(id: 1, state: 'IDLE');
      expect(identical(s.mergedWith(null), s), isTrue);
    });

    test('a partial poll (live fields null) inherits the last known value', () {
      // A booting printer: the previous snapshot had it all, the next one loses
      // progress/temperatures/fan — they must not blank out to `—`.
      const prev = PrinterStatus(
        id: 1,
        state: 'RUNNING',
        progress: 40,
        remainingTime: 88,
        coolingFanSpeed: 60,
        temperatures: {'nozzle': 210.0},
      );
      const partial = PrinterStatus(id: 1, state: 'RUNNING');

      final merged = partial.mergedWith(prev);
      expect(merged.progress, 40);
      expect(merged.remainingTime, 88);
      expect(merged.coolingFanSpeed, 60);
      expect(merged.temperatures, {'nozzle': 210.0});
    });

    test(
      'temperatures merge per-key (a missing sensor does not blank a tile)',
      () {
        const prev = PrinterStatus(
          id: 1,
          temperatures: {'nozzle': 200.0, 'bed': 60.0},
        );
        // The next frame carries only a fresh nozzle reading — the bed must remain.
        const fresh = PrinterStatus(id: 1, temperatures: {'nozzle': 205.0});

        final merged = fresh.mergedWith(prev);
        expect(merged.temperatures, {'nozzle': 205.0, 'bed': 60.0});
      },
    );

    test('connected:false propagates despite the inheritance rule', () {
      const prev = PrinterStatus(id: 1, connected: true);
      const fresh = PrinterStatus(id: 1, connected: false);
      expect(fresh.mergedWith(prev).connected, isFalse);
    });

    test('offline blanks live telemetry (backend carries a stale cache)', () {
      // The printer was printing, then dropped: the backend flips connected:false,
      // but does NOT clear state — the frame carries the old RUNNING/progress/temps.
      const prev = PrinterStatus(
        id: 1,
        connected: true,
        state: 'RUNNING',
        progress: 60,
        remainingTime: 42,
        gcodeFile: 'benchy.gcode',
        coverUrl: 'http://c/cover.png',
        temperatures: {'nozzle': 210.0, 'bed': 60.0},
        coolingFanSpeed: 70,
        chamberLight: true,
      );
      const offline = PrinterStatus(
        id: 1,
        connected: false,
        state:
            'RUNNING', // the server keeps the last state despite the disconnect
        progress: 60,
        temperatures: {'nozzle': 208.0},
      );

      final merged = offline.mergedWith(prev);
      expect(merged.connected, isFalse);
      expect(merged.state, isNull); // no live state → OFFLINE, not RUNNING
      expect(merged.isPrinting, isFalse);
      expect(merged.progress, isNull);
      expect(merged.remainingTime, isNull);
      expect(merged.gcodeFile, isNull);
      expect(merged.coverUrl, isNull);
      expect(merged.temperatures, isNull);
      expect(merged.coolingFanSpeed, isNull);
      expect(merged.chamberLight, isNull);
    });

    test('a WebSocket frame, which carries no heater flag, keeps the one the '
        'status route sent', () {
      final polled = PrinterStatus.fromJson(const {
        'id': 1,
        'connected': true,
        'supports_chamber_heater': true,
      });
      expect(polled.supportsChamberHeater, isTrue);
      final frame = PrinterStatus.fromJson(const {'id': 1, 'connected': true});
      expect(frame.supportsChamberHeater, isNull);

      expect(frame.mergedWith(polled).supportsChamberHeater, isTrue);
      const offline = PrinterStatus(id: 1, connected: false);
      expect(offline.mergedWith(polled).supportsChamberHeater, isTrue);
      // A later answer that says no wins over the remembered yes.
      const no = PrinterStatus(id: 1, supportsChamberHeater: false);
      expect(no.mergedWith(polled).supportsChamberHeater, isFalse);
    });

    test('offline preserves identity, hardware, AMS storage and hms_errors', () {
      const prev = PrinterStatus(
        id: 1,
        connected: true,
        name: 'X2D',
        model: 'X2D',
        supportsDrying: true,
        ams: [AmsUnit(id: 0)],
        hmsErrors: [HmsError(code: '0300')],
      );
      const offline = PrinterStatus(id: 1, connected: false);

      final merged = offline.mergedWith(prev);
      expect(merged.name, 'X2D');
      expect(merged.model, 'X2D');
      expect(merged.supportsDrying, isTrue);
      expect(merged.ams, isNotNull);
      // hms_errors carried over: PrintMonitor pauses the clear-grace clock on them.
      expect(merged.hmsErrors, isNotNull);
    });

    test('the stage number is dropped when the printer goes offline', () {
      // Live telemetry, unlike the plate gate below: a printer nobody can reach
      // is not levelling its bed, and a stale stage would keep the first-layer
      // and milestone gates shut for a print that starts after it wakes.
      const prev = PrinterStatus(id: 1, connected: true, stgCur: 9);
      const offline = PrinterStatus(id: 1, connected: false);

      expect(prev.inNamedStage, isTrue);
      expect(offline.mergedWith(prev).stgCur, isNull);
      expect(offline.mergedWith(prev).inNamedStage, isFalse);
    });

    test('the plate-clear gate survives the printer going offline', () {
      // Not telemetry: the gate is bambuddy's own flag, persisted so it outlives
      // the printer being switched off. Under Auto Power Off that is how every
      // print ends, and dropping the flag here hid the only control that
      // releases it (server #2864).
      const prev = PrinterStatus(
        id: 1,
        connected: true,
        awaitingPlateClear: true,
      );
      const offline = PrinterStatus(
        id: 1,
        connected: false,
        awaitingPlateClear: true,
      );

      expect(offline.mergedWith(prev).awaitingPlateClear, isTrue);
      // Same normalisation with nothing to merge onto (first frame after start).
      expect(offline.mergedWith(null).awaitingPlateClear, isTrue);
      // The server releasing the gate still propagates — this is not stickiness.
      const cleared = PrinterStatus(
        id: 1,
        connected: false,
        awaitingPlateClear: false,
      );
      expect(cleared.mergedWith(prev).awaitingPlateClear, isFalse);
    });

    test('coming back online repopulates telemetry from the fresh frame', () {
      const offline = PrinterStatus(id: 1, connected: false, model: 'P1S');
      const online = PrinterStatus(
        id: 1,
        connected: true,
        state: 'RUNNING',
        progress: 5,
        temperatures: {'nozzle': 200.0},
      );

      final merged = online.mergedWith(offline);
      expect(merged.connected, isTrue);
      expect(merged.state, 'RUNNING');
      expect(merged.progress, 5);
      expect(merged.temperatures, {'nozzle': 200.0});
      expect(merged.model, 'P1S'); // hardware survived the outage
    });

    test(
      'a file change (entering calibration) does NOT inherit the old cover',
      () {
        // It was printing a model with a cover, now it enters calibration without
        // its own cover — the previous model's preview must not carry over.
        const prev = PrinterStatus(
          id: 1,
          state: 'RUNNING',
          gcodeFile: 'benchy.gcode',
          coverUrl: 'http://c/cover.png',
        );
        const cali = PrinterStatus(
          id: 1,
          state: 'RUNNING',
          gcodeFile: 'auto_cali_for_user_param.gcode',
        );
        expect(cali.mergedWith(prev).coverUrl, isNull);
      },
    );

    test(
      'the same file without cover_url (REST poll) still inherits the cover',
      () {
        const prev = PrinterStatus(
          id: 1,
          gcodeFile: 'benchy.gcode',
          coverUrl: 'http://c/cover.png',
        );
        const poll = PrinterStatus(
          id: 1,
          gcodeFile: 'benchy.gcode',
          progress: 30,
        );
        expect(poll.mergedWith(prev).coverUrl, 'http://c/cover.png');
      },
    );
  });

  group('P2S/X2D accessory fans', () {
    test('parses left_aux_fan_speed and exhaust_fan_present', () {
      final s = PrinterStatus.fromJson(const {
        'id': 1,
        'model': 'X2D',
        'left_aux_fan_speed': 40,
        'exhaust_fan_present': true,
      });
      expect(s.leftAuxFanSpeed, 40);
      expect(s.exhaustFanPresent, isTrue);
    });

    test('server < 1.2.5.2 sends no fields → null, not false', () {
      final s = PrinterStatus.fromJson(const {'id': 1, 'model': 'P2S'});
      expect(s.leftAuxFanSpeed, isNull);
      // Must stay null: false means "the server checked and there isn't one".
      expect(s.exhaustFanPresent, isNull);
    });

    test('exhaust label on the P2S, X2D, H2, H3C and P3C, also by internal '
        'code', () {
      for (final model in [
        'P2S', 'p2s', 'X2D', 'N7', 'N6', 'X2 D', //
        'H2D', 'H2D Pro', 'H2C', 'H2S', 'O1C2', 'O2D', // #3521
        'H3C', 'N10', 'P3C', 'N11',
      ]) {
        expect(
          PrinterStatus(id: 1, model: model).usesExhaustFanLabel,
          isTrue,
          reason: model,
        );
      }
      for (final model in ['X1C', 'X1', 'X1E', 'P1S', 'A1 mini', null]) {
        expect(
          PrinterStatus(id: 1, model: model).usesExhaustFanLabel,
          isFalse,
          reason: '$model',
        );
      }
    });

    test('a built-in exhaust fan is offered whatever the server says of a '
        'kit', () {
      for (final model in ['H2D', 'H3C', 'P3C', 'N11']) {
        final s = PrinterStatus(
          id: 1,
          model: model,
          bigFan2Speed: 0,
          exhaustFanPresent: false,
        );
        expect(s.chamberFanAvailable, isTrue, reason: model);
      }
    });

    test('P2S without the exhaust kit — tile hidden', () {
      const s = PrinterStatus(
        id: 1,
        model: 'P2S',
        bigFan2Speed: 0,
        exhaustFanPresent: false,
      );
      expect(s.chamberFanAvailable, isFalse);
    });

    test('P2S with the kit — tile visible', () {
      const s = PrinterStatus(
        id: 1,
        model: 'P2S',
        bigFan2Speed: 60,
        exhaustFanPresent: true,
      );
      expect(s.chamberFanAvailable, isTrue);
    });

    test('P2S on an old server — pre-change behavior (we show it)', () {
      const s = PrinterStatus(id: 1, model: 'P2S', bigFan2Speed: 0);
      expect(s.chamberFanAvailable, isTrue);
    });

    test('X1C with exhaust_fan_present=false still has a chamber fan', () {
      // The easiest regression to hit here: X1C/P1S have no airduct, so the server
      // reports `false` for a fan that physically exists.
      const s = PrinterStatus(
        id: 1,
        model: 'X1C',
        bigFan2Speed: 45,
        exhaustFanPresent: false,
      );
      expect(s.chamberFanAvailable, isTrue);
    });

    test('no big_fan2_speed → no tile regardless of model', () {
      const s = PrinterStatus(id: 1, model: 'X2D', exhaustFanPresent: true);
      expect(s.chamberFanAvailable, isFalse);
    });

    test('merge inherits both fields from the previous frame', () {
      const prev = PrinterStatus(
        id: 1,
        model: 'P2S',
        leftAuxFanSpeed: 30,
        exhaustFanPresent: true,
      );
      const poll = PrinterStatus(id: 1, bigFan1Speed: 50);
      final merged = poll.mergedWith(prev);
      expect(merged.leftAuxFanSpeed, 30);
      expect(merged.exhaustFanPresent, isTrue);
    });

    test('offline blanks speed, but keeps the presence information', () {
      const prev = PrinterStatus(
        id: 1,
        model: 'P2S',
        leftAuxFanSpeed: 30,
        bigFan2Speed: 60,
        exhaustFanPresent: false,
      );
      const off = PrinterStatus(id: 1, connected: false);
      final merged = off.mergedWith(prev);
      expect(merged.leftAuxFanSpeed, isNull);
      // The kit doesn't disappear on power loss — otherwise a base P2S would
      // flash the chamber tile on return, waiting for the first airduct frame.
      expect(merged.exhaustFanPresent, isFalse);
    });
  });

  group('PrinterStatus.isCalibration', () {
    test('the auto_cali_for_user_param file counts as calibration', () {
      const s = PrinterStatus(
        id: 1,
        state: 'RUNNING',
        gcodeFile: 'auto_cali_for_user_param.gcode',
      );
      expect(s.isCalibration, isTrue);
    });

    test('a regular print is not calibration', () {
      const s = PrinterStatus(
        id: 1,
        state: 'RUNNING',
        gcodeFile: 'benchy.gcode',
      );
      expect(s.isCalibration, isFalse);
    });

    test('no filename → not calibration', () {
      const s = PrinterStatus(id: 1, state: 'IDLE');
      expect(s.isCalibration, isFalse);
    });
  });

  group('nozzles', () {
    PrinterStatus withNozzles(
      List<Map<String, String>> nozzles, {
      Map<String, int>? extruderMap,
      Map<String, String>? inlets,
    }) => PrinterStatus.fromJson({
      'id': 1,
      'nozzles': nozzles,
      'ams_extruder_map': ?extruderMap,
      'ams_switch_inlet': ?inlets,
    });

    test('parses the fitted nozzles', () {
      final status = withNozzles([
        {'nozzle_type': 'hardened_steel', 'nozzle_diameter': '0.4'},
      ]);

      expect(status.nozzles, hasLength(1));
      expect(status.nozzles!.single.nozzleType, 'hardened_steel');
      expect(status.nozzleDiameterFor(0, 0), '0.4');
    });

    test('answers the diameter of the nozzle the AMS unit feeds', () {
      // Dual-head printers can carry two different sizes, and the slot
      // configuration has to name the one that will actually melt this spool.
      final status = withNozzles(
        [
          {'nozzle_diameter': '0.4'},
          {'nozzle_diameter': '0.8'},
        ],
        extruderMap: {'0': 1},
      );

      expect(status.nozzleDiameterFor(0, 0), '0.8');
      expect(
        status.nozzleDiameterFor(1, 0),
        isNull,
        reason: 'two sizes and no mapping for this unit — the caller guesses',
      );
    });

    test('answers per side for the external holder', () {
      // Unit 255 is in no extruder map: the tray id is the whole answer, and
      // reading it as extruder 0 gave Ext-L the right-hand nozzle's size.
      final status = withNozzles([
        {'nozzle_diameter': '0.4'},
        {'nozzle_diameter': '0.8'},
      ]);

      expect(
        status.nozzleDiameterFor(255, 0),
        '0.8',
        reason: 'tray 0 is Ext-L, extruder 1',
      );
      expect(status.nozzleDiameterFor(255, 1), '0.4');
    });

    test('a matched pair needs no side', () {
      // The stub second entry a single-nozzle printer reports, and the common
      // dual machine wearing two 0.4s, both answer without knowing the side.
      final single = withNozzles([
        {'nozzle_diameter': '0.4'},
        {'nozzle_diameter': ''},
      ]);
      final matched = withNozzles([
        {'nozzle_diameter': '0.4'},
        {'nozzle_diameter': '0.4'},
      ]);

      expect(single.nozzleDiameterFor(3, 0), '0.4');
      expect(matched.nozzleDiameterFor(255, 0), '0.4');
    });

    test('reads the side off the switch inlet when the map is empty', () {
      // An FTS machine reports 0xE for every AMS, so `ams_extruder_map` is
      // empty and the inlet binding is the only side there is.
      final status = withNozzles(
        [
          {'nozzle_diameter': '0.4'},
          {'nozzle_diameter': '0.8'},
        ],
        extruderMap: const {},
        inlets: {'0': 'A', '1': 'B'},
      );

      expect(status.nozzleDiameterFor(0, 0), '0.8', reason: 'inlet A → left');
      expect(status.nozzleDiameterFor(1, 0), '0.4', reason: 'inlet B → right');
      expect(
        status.nozzleDiameterFor(2, 0),
        isNull,
        reason: 'a unit on neither inlet stays unknown',
      );
    });

    group('on a hotend rack', () {
      // The toolhead wears hotend 7 (0.4 standard); hotend 4 is 0.6 high flow.
      PrinterStatus h3c({List<Map<String, Object>>? rack}) =>
          PrinterStatus.fromJson({
            'id': 1,
            'nozzles': [
              {'nozzle_diameter': '0.4', 'nozzle_type': 'HS01'},
              {'nozzle_diameter': '0.4', 'nozzle_type': 'HS01'},
            ],
            'ams': [
              {'id': 32, 'ams_type': 6, 'tray': <Object>[]},
              {'id': 0, 'ams_type': 1, 'tray': <Object>[]},
            ],
            'nozzle_rack':
                rack ??
                [
                  {'id': 19, 'nozzle_diameter': '0.6', 'nozzle_type': 'HH01'},
                  {
                    'id': 0,
                    'addr_id': 6,
                    'nozzle_diameter': '0.2',
                    'nozzle_type': 'HT01',
                  },
                ],
          });

      test('a rack AMS slot reads its own hotend', () {
        final status = h3c();

        expect(status.rackHotendForSlot(32, 3)!.position, 3);
        expect(status.nozzleDiameterFor(32, 3), '0.6');
        expect(status.nozzleFlowFor(32, 3), NozzleFlow.highFlow);
      });

      test('the mounted hotend is found by its home position', () {
        expect(h3c().nozzleDiameterFor(32, 6), '0.2');
        expect(h3c().nozzleFlowFor(32, 6), NozzleFlow.tpu285);
      });

      test('an external input feeds hotend 255 - its id', () {
        // Stored tray 6 is input 251, which feeds hotend 4 (position 4).
        expect(h3c().rackHotendForSlot(255, 6)!.position, 4);
        expect(h3c().rackHotendForSlot(255, 1)!.position, 0);
        // Tray 5 is input 250, position 5.
        expect(h3c().rackHotendForSlot(255, 5)!.position, 5);
      });

      test('an unlisted hotend has the toolhead size and no flow', () {
        final status = h3c(rack: const []);

        expect(status.nozzleDiameterFor(32, 3), '0.4');
        expect(status.nozzleFlowFor(32, 3), isNull);
      });

      test('a regular AMS on the same printer is not a rack slot', () {
        final status = h3c();

        expect(status.rackHotendForSlot(0, 3), isNull);
        expect(status.nozzleDiameterFor(0, 3), '0.4');
        expect(status.nozzleFlowFor(0, 3), NozzleFlow.standard);
      });

      test('a printer without a rack has no rack hotend', () {
        final status = withNozzles([
          {'nozzle_diameter': '0.4', 'nozzle_type': 'stainless_steel'},
        ]);

        expect(status.rackHotendForSlot(0, 0), isNull);
        expect(status.rackHotendForSlot(255, 0), isNull);
        expect(status.nozzleFlowFor(0, 0), isNull);
      });
    });

    test('answers null when the printer reported no nozzles', () {
      // Guessing 0.4 here would hide the gap; the caller decides what to send.
      expect(const PrinterStatus(id: 1).nozzleDiameterFor(0, 0), isNull);
      expect(withNozzles(const []).nozzleDiameterFor(0, 0), isNull);
      expect(
        withNozzles([
          {'nozzle_diameter': ''},
          {'nozzle_diameter': ''},
        ]).nozzleDiameterFor(0, 0),
        isNull,
      );
    });

    test('survives the printer going offline', () {
      // Which nozzle is fitted does not change while the printer is
      // unreachable, unlike the telemetry around it.
      final offline = const PrinterStatus(id: 1, connected: false).mergedWith(
        withNozzles([
          {'nozzle_diameter': '0.6'},
        ]),
      );

      expect(offline.nozzleDiameterFor(0, 0), '0.6');
    });
  });

  group('AmsTray.emptyKind (getEmptySlotKind)', () {
    AmsTray tray(Map<String, Object?> json) => AmsTray.fromJson(json);

    test('a named slot has none', () {
      expect(tray({'tray_type': 'PLA', 'exists': false}).emptyKind, isNull);
    });

    test('the presence bit decides where it is sent', () {
      expect(
        tray({'exists': true, 'state': 9}).emptyKind,
        EmptySlotKind.unconfigured,
      );
      expect(
        tray({'exists': false, 'state': 11}).emptyKind,
        EmptySlotKind.empty,
      );
    });

    test('without it, states 9 and 10 are empty and anything else is not', () {
      expect(tray({'state': 9}).emptyKind, EmptySlotKind.empty);
      expect(tray({'state': '10'}).emptyKind, EmptySlotKind.empty);
      expect(tray({'state': 11}).emptyKind, EmptySlotKind.unconfigured);
      expect(tray({}).emptyKind, EmptySlotKind.unconfigured);
      expect(tray({'tray_type': ''}).emptyKind, EmptySlotKind.unconfigured);
    });
  });

  group('H3C (rack printer)', () {
    // Shaped like the server's status for the live H3C capture in
    // `test_h3c_ams3h.py`: one AMS 3H as unit 32, nine inputs 247-255.
    PrinterStatus h3c({int? trayNow, int? amsType = 6}) =>
        PrinterStatus.fromJson({
          'id': 1,
          'tray_now': trayNow,
          'ams': [
            {
              'id': 32,
              'ams_type': ?amsType,
              'module_type': 'n10a',
              'tray': [
                for (var i = 0; i < 9; i++)
                  {'id': i, 'tray_type': 'PLA', 'tray_color': '0000${i}0FF'},
              ],
            },
          ],
          'vt_tray': [
            for (var id = 247; id <= 255; id++)
              {'id': id, 'tray_type': id == 250 ? 'PETG' : ''},
          ],
        });

    test('names the hotend on the toolhead by its rack position', () {
      PrinterStatus withRack(List<Map<String, Object?>> rack, {int? unit}) =>
          PrinterStatus.fromJson({
            'id': 1,
            'ams': [
              if (unit != null) {'id': unit, 'tray': const <Object>[]},
            ],
            'nozzle_rack': rack,
          });
      final rack = [
        {'id': 0, 'addr_id': 4},
        {'id': 16, 'addr_id': 0},
      ];
      expect(withRack(rack, unit: 32).mountedRackPosition, 5);
      // No AMS 3H: not a rack printer, whatever its rack says.
      expect(withRack(rack, unit: 0).mountedRackPosition, isNull);
      expect(
        withRack([
          {'id': 0},
        ], unit: 32).mountedRackPosition,
        isNull,
      );
    });

    test('the nozzle reading takes the rack position as its name only', () {
      final readings = buildTempReadings(
        {'nozzle': 210, 'nozzle_target': 220, 'bed': 60},
        null,
        rackPosition: 5,
      );
      final nozzle = readings.firstWhere((r) => r.kind == TempKind.nozzle);
      expect(nozzle.label(pl), pl.tempNozzleNumbered('5'));
      expect(nozzle.index, isNull, reason: 'it addresses no second nozzle');
      expect(
        readings.firstWhere((r) => r.kind == TempKind.bed).label(pl),
        pl.tempBed,
      );
    });

    test('tray_now 28-36 names an AMS 3H slot, with or without ams_type', () {
      for (final type in [6, null]) {
        final status = h3c(trayNow: 34, amsType: type);
        expect(status.trayLayout.rack, isTrue);
        expect(status.activeTray?.trayColor, '000060FF', reason: '$type');
      }
    });

    test('an H3C with its AMS unplugged still reads 255 as nothing loaded', () {
      final status = PrinterStatus.fromJson({
        'id': 1,
        'model': 'H3C',
        'tray_now': 255,
        'ams': const <Object>[],
        'vt_tray': [
          {'id': 254, 'tray_type': 'PLA'},
          {'id': 255, 'tray_type': 'PLA'},
        ],
      });
      expect(status.trayLayout.rack, isTrue);
      expect(status.activeTray, isNull);
    });

    test('255 on a rack printer is nothing loaded, not Ext-1', () {
      expect(h3c(trayNow: 255).activeTray, isNull);
      expect(h3c(trayNow: 254).activeTray?.id, 254);
    });

    test('an input 247-253 is the active spool by its own id', () {
      expect(h3c(trayNow: 250).activeTray?.trayType, 'PETG');
      expect(h3c(trayNow: 250).activeTray?.id, 250);
    });

    test('a slot in its hotend is state 27, and only on an AMS 3H', () {
      PrinterStatus unit({required int amsType, required int state}) =>
          PrinterStatus.fromJson({
            'id': 1,
            'ams': [
              {
                'id': 32,
                'ams_type': amsType,
                'tray': [
                  {'id': 0, 'tray_type': 'PLA', 'state': 26},
                  {'id': 1, 'tray_type': 'PLA', 'state': state},
                ],
              },
            ],
          });

      expect(
        unit(amsType: 6, state: 27).ams!.single.hasRackSlotInHotend,
        isTrue,
      );
      expect(
        unit(amsType: 6, state: 26).ams!.single.hasRackSlotInHotend,
        isFalse,
      );
      expect(
        unit(amsType: 1, state: 27).ams!.single.hasRackSlotInHotend,
        isFalse,
      );
      expect(h3c().ams!.single.hasRackSlotInHotend, isFalse);
    });

    test('in_hotend decides where the server sends it (#3737)', () {
      AmsUnit unit(int amsType, List<bool?> inHotend, {int state = 27}) =>
          PrinterStatus.fromJson({
            'id': 1,
            'ams': [
              {
                'id': amsType == 7 ? 33 : 32,
                'ams_type': amsType,
                'tray': [
                  for (final (i, value) in inHotend.indexed)
                    {'id': i, 'state': state, 'in_hotend': value},
                ],
              },
            ],
          }).ams!.single;

      // The AMS 3P says state 27 for every slot.
      expect(unit(7, [false, true]).hasRackSlotInHotend, isTrue);
      expect(unit(7, [false, false]).hasRackSlotInHotend, isFalse);
      expect(unit(7, [null, null]).hasRackSlotInHotend, isFalse);
      // It wins over the AMS 3H's state too.
      expect(unit(6, [false, false]).hasRackSlotInHotend, isFalse);
      expect(unit(6, [true], state: 26).hasRackSlotInHotend, isTrue);

      expect(unit(7, [false]).takesSlotCommands, isTrue);
      expect(unit(7, [null]).takesSlotCommands, isFalse);
      expect(unit(7, const []).takesSlotCommands, isFalse);
      expect(unit(6, [null]).takesSlotCommands, isTrue);
      expect(unit(1, [null]).takesSlotCommands, isTrue);
    });

    test('the AMS 3H dries with the AMS-HT presets', () {
      final unit = h3c().ams!.single;
      expect(unit.isAms3h, isTrue);
      expect(unit.canDry, isTrue);
      expect(unit.isHtDryModule, isTrue);
    });

    test('an X1C-style report stays a regular printer', () {
      final status = PrinterStatus.fromJson({
        'id': 1,
        'tray_now': 6,
        'ams': [
          {
            'id': 1,
            'module_type': 'ams',
            'tray': [
              for (var i = 0; i < 4; i++) {'id': i, 'tray_type': 'PLA'},
            ],
          },
        ],
        'vt_tray': [
          {'id': 254},
          {'id': 255},
        ],
      });
      expect(status.trayLayout.rack, isFalse);
      expect(status.activeTray, same(status.ams!.single.trays![2]));
      expect(status.ams!.single.canDry, isFalse);
    });
  });

  group('slot addressing', () {
    test('a holder\'s side is its id, however many the report carries', () {
      // A two-nozzle printer can report one holder for a while — the server
      // keeps a lone `vt_tray` until `vir_slot` arrives (`bambu_mqtt.py`) —
      // and 254 is still the left one, as on the web.
      final one = PrinterStatus.fromJson(const {
        'id': 1,
        'vt_tray': [
          {'id': 254, 'tray_type': 'PLA'},
        ],
      });

      expect(one.extruderForExternal(254), 1);
      expect(
        one.extruderForExternal(255),
        isNull,
        reason: 'a spool this printer does not report',
      );
    });

    test('an AMS-HT slot is found by tray_now', () {
      // An HT unit holds one tray and is numbered from 128, so `unit * 4 + slot`
      // put it at 512 and `tray_now: 128` matched nothing.
      final status = PrinterStatus.fromJson(const {
        'id': 1,
        'tray_now': 128,
        'ams': [
          {
            'id': 128,
            'tray': [
              {'id': 0, 'tray_type': 'PA-CF'},
            ],
          },
        ],
      });

      expect(status.activeTray?.trayType, 'PA-CF');
    });

    test('a tray without an id matches nothing rather than something else', () {
      // Reading a missing slot id as 0 made unit 1's phantom slot collide with
      // unit 0's fourth one.
      final status = PrinterStatus.fromJson(const {
        'id': 1,
        'tray_now': 3,
        'ams': [
          {
            'id': 0,
            'tray': [
              {'tray_type': 'PLA'},
            ],
          },
          {
            'id': 1,
            'tray': [
              {'tray_type': 'PETG'},
            ],
          },
        ],
      });

      expect(status.activeTray, isNull);
    });
  });

  group('trayAt', () {
    test('reads a tray by its id local to the unit', () {
      final status = PrinterStatus.fromJson({
        'id': 1,
        'ams': [
          {
            'id': 0,
            'tray': [
              {'id': 0, 'tray_type': 'PLA'},
              {'id': 3, 'tray_type': 'PETG'},
            ],
          },
          {
            'id': 1,
            'tray': [
              {'id': 0, 'tray_type': 'TPU'},
            ],
          },
        ],
      });

      expect(status.trayAt(amsId: 0, trayId: 3)?.trayType, 'PETG');
      expect(status.trayAt(amsId: 1, trayId: 0)?.trayType, 'TPU');
    });

    // `vt_tray` reports the holder's global id, so the local pair (255, side)
    // has to be converted before it can match anything.
    test('converts the holder pair to the global id vt_tray carries', () {
      final status = PrinterStatus.fromJson({
        'id': 1,
        'vt_tray': [
          {'id': 254, 'tray_type': 'PLA'},
          {'id': 255, 'tray_type': 'ABS'},
        ],
      });

      expect(status.trayAt(amsId: 255, trayId: 0)?.trayType, 'PLA');
      expect(status.trayAt(amsId: 255, trayId: 1)?.trayType, 'ABS');
    });

    // An AMS-HT is its own unit id and holds one tray, so the unit lookup has
    // to match on the id rather than on a position in the list.
    test('finds the single tray of an AMS-HT by its own unit id', () {
      final status = PrinterStatus.fromJson({
        'id': 1,
        'ams': [
          {
            'id': 128,
            'tray': [
              {'id': 0, 'tray_type': 'PA-CF'},
            ],
          },
        ],
      });

      expect(status.trayAt(amsId: 128, trayId: 0)?.trayType, 'PA-CF');
    });

    test('a unit that reports no id falls back to its position', () {
      final status = PrinterStatus.fromJson({
        'id': 1,
        'ams': [
          {
            'tray': [
              {'id': 1, 'tray_type': 'PLA'},
            ],
          },
        ],
      });

      expect(status.trayAt(amsId: 0, trayId: 1)?.trayType, 'PLA');
    });

    test('an absent unit, slot or holder side reads as null', () {
      final status = PrinterStatus.fromJson({
        'id': 1,
        'ams': [
          {
            'id': 0,
            'tray': [
              {'id': 0, 'tray_type': 'PLA'},
            ],
          },
        ],
        'vt_tray': [
          {'id': 254, 'tray_type': 'ABS'},
        ],
      });

      expect(status.trayAt(amsId: 0, trayId: 2), isNull);
      expect(status.trayAt(amsId: 4, trayId: 0), isNull);
      expect(status.trayAt(amsId: 255, trayId: 1), isNull);
      expect(PrinterStatus(id: 1).trayAt(amsId: 0, trayId: 0), isNull);
    });
  });

  group('ams_switch_inlet', () {
    PrinterStatus withInlets(Object? raw) =>
        PrinterStatus.fromJson({'id': 1, 'ams_switch_inlet': raw});

    test('parses the string-keyed inlet map', () {
      expect(withInlets({'0': 'A', '1': 'B'}).amsSwitchInlet, {0: 'A', 1: 'B'});
    });

    test('an older server that never sends it leaves it null', () {
      // The whole compatibility story: no field, no FTS assumptions, and
      // `ams_extruder_map` keeps answering exactly as it did before.
      final status = PrinterStatus.fromJson(const {
        'id': 1,
        'ams_extruder_map': {'0': 1},
      });

      expect(status.amsSwitchInlet, isNull);
      expect(status.extruderForSlot(0, 0), 1);
      expect(status.extruderForSlot(1, 0), isNull);
    });

    test('a non-map value does not take the parser down', () {
      expect(withInlets('nonsense').amsSwitchInlet, isNull);
      expect(withInlets({'0': 7, 'x': 'A'}).amsSwitchInlet, isEmpty);
    });

    test('a frame without the field keeps the last known binding', () {
      // Same rule as the rest of the merge: a WebSocket push that omits it
      // must not unbind the AMS the REST snapshot had bound.
      final previous = withInlets({'0': 'A'});
      final merged = const PrinterStatus(
        id: 1,
        progress: 12,
      ).mergedWith(previous);

      expect(merged.amsSwitchInlet, {0: 'A'});
    });

    test('the binding survives the printer going offline', () {
      // Plumbing does not change while the machine is unreachable — and the
      // AMS inventory it belongs to is kept for the same reason.
      final offline = const PrinterStatus(
        id: 1,
        connected: false,
      ).mergedWith(withInlets({'0': 'B'}));

      expect(offline.amsSwitchInlet, {0: 'B'});
    });

    test('two nozzles is the web\'s rule: nozzle_count or nozzle_2', () {
      // `PrintersPage.tsx`: the printer row's nozzle count, or a second nozzle
      // temperature. An FTS inlet map or a second holder is not part of it.
      expect(withInlets({'0': 'A'}).isDualNozzle(2), isTrue);
      expect(withInlets({'0': 'A'}).isDualNozzle(1), isFalse);
      final secondTemp = PrinterStatus.fromJson(const {
        'id': 1,
        'temperatures': {'nozzle': 200.0, 'nozzle_2': 25.0},
      });
      expect(secondTemp.isDualNozzle(null), isTrue);
      final twoHolders = PrinterStatus.fromJson(const {
        'id': 1,
        'vt_tray': [
          {'id': 254},
          {'id': 255},
        ],
      });
      expect(twoHolders.isDualNozzle(1), isFalse);
    });

    test('an emptied binding wins over the last known one', () {
      // The server sends `{}` once the accessory is unplugged, and an empty
      // map is a value, not a gap — the stale binding has to go.
      final merged = withInlets(const {}).mergedWith(withInlets({'0': 'A'}));

      expect(merged.amsSwitchInlet, isEmpty);
    });
  });

  group('tray configuration fields', () {
    test('parses the filament id and calibration index of a slot', () {
      final frame =
          readFixture('ws_printer_status.json') as Map<String, dynamic>;
      final data = Map<String, dynamic>.from(frame['data'] as Map);
      data['id'] = frame['printer_id'];
      final status = PrinterStatus.fromJson(data);

      // The name alone cannot identify which preset a slot holds — two presets
      // share one, and a user preset resolves to no name at all.
      expect(status.ams!.first.trays![3].trayInfoIdx, 'GFA00');
      expect(status.ams!.first.trays![3].caliIdx, -1);
      expect(status.vtTray!.first.trayInfoIdx, 'GFU01');
    });

    test('a slot whose filament id changed is not equal to the old one', () {
      // Equality drives whether a fresh poll is published at all — a slot
      // reconfigured to another preset has to get through.
      expect(
        const AmsTray(id: 0, trayType: 'PLA', trayInfoIdx: 'GFL99'),
        isNot(const AmsTray(id: 0, trayType: 'PLA', trayInfoIdx: 'GFL05')),
      );
    });
  });

  group('Filament Track Switch', () {
    test('parses the switch and which hotend holds which slot', () {
      final status = PrinterStatus.fromJson({
        'id': 1,
        'fila_switch': {'installed': true, 'ready': true},
        'extruder_slots': {
          '0': {'ams_id': 1, 'slot_id': 2, 'has_filament': true},
          '1': {'ams_id': null, 'slot_id': null, 'has_filament': false},
        },
      });

      expect(status.filaSwitch!.installed, isTrue);
      expect(status.filaSwitch!.ready, isTrue);
      expect(status.extruderSlots![0]!.holds(amsId: 1, slotId: 2), isTrue);
      expect(status.extruderSlots![0]!.holds(amsId: 1, slotId: 3), isFalse);
      expect(
        status.extruderSlots![1]!.holds(amsId: 1, slotId: 2),
        isFalse,
        reason: 'a hotend fed from nothing holds no slot',
      );
    });

    test('reads a server that never mentions the switch as not having one', () {
      // Every server older than the one that added the field, and every printer
      // without the accessory, answer the same way — and the same way matters,
      // because it is what keeps the load command shaped as it always was.
      final status = PrinterStatus.fromJson({'id': 1});

      expect(status.filaSwitch, isNull);
      expect(status.extruderSlots, isNull);
    });

    test('a switch reported without `ready` is not ready', () {
      // False blocks the load with an explanation. True would send a command
      // the firmware drops without a word, which is the bug being fixed.
      final status = PrinterStatus.fromJson({
        'id': 1,
        'fila_switch': {'installed': true},
      });

      expect(status.filaSwitch!.installed, isTrue);
      expect(status.filaSwitch!.ready, isFalse);
    });

    test('a frame that omits the switch keeps the one already known', () {
      // The two lanes carry disjoint subsets, so absence is silence, not news —
      // the same rule the rest of the status follows.
      final known = PrinterStatus.fromJson({
        'id': 1,
        'fila_switch': {'installed': true, 'ready': true},
        'extruder_slots': {
          '0': {'ams_id': 0, 'slot_id': 1},
        },
      });

      final merged = const PrinterStatus(id: 1, progress: 12).mergedWith(known);

      expect(merged.filaSwitch!.installed, isTrue);
      expect(merged.extruderSlots![0]!.holds(amsId: 0, slotId: 1), isTrue);
    });

    test('the fitted switch survives the printer going offline', () {
      // Hardware, like the nozzles: unplugging the printer does not remove it,
      // and the slot sheet still has to ask the question on reconnect.
      final offline = const PrinterStatus(id: 1, connected: false).mergedWith(
        PrinterStatus.fromJson({
          'id': 1,
          'fila_switch': {'installed': true, 'ready': true},
        }),
      );

      expect(offline.filaSwitch!.installed, isTrue);
    });

    test('a switch that changed makes the status unequal', () {
      // Equality decides whether a fresh poll is published at all: a switch that
      // has just become ready has to reach the sheet that is blocking on it.
      PrinterStatus withReady(bool ready) => PrinterStatus.fromJson({
        'id': 1,
        'fila_switch': {'installed': true, 'ready': ready},
      });

      expect(withReady(true), isNot(withReady(false)));
      expect(withReady(true), withReady(true));
    });
  });

  group('Printer.fromJson', () {
    test('parses a list of printers, ignoring unknown fields', () {
      final raw = readFixture('printers_list.json') as List<dynamic>;
      final printers = raw
          .map((e) => Printer.fromJson(e as Map<String, dynamic>))
          .toList();

      expect(printers, hasLength(2));
      expect(printers[0].name, 'X1C Warsztat');
      expect(printers[0].ipAddress, '192.168.1.50');
      expect(printers[1].location, isNull);
      expect(printers[1].isActive, isFalse);
    });
  });

  group('HmsError.level', () {
    test('is the high half of the code: 0x20070 is serious', () {
      expect(const HmsError(code: '0x20070').level, 2);
    });

    test('reads the fatal and info ends of the scale', () {
      expect(const HmsError(code: '0x10001').level, 1);
      expect(const HmsError(code: '0x40001').level, 4);
    });

    test('reads a print_error level off its first hex digit', () {
      expect(const HmsError(code: '0x4001', attr: 0x03004001).level, 1);
      expect(const HmsError(code: '0x8004', attr: 0x03008004).level, 2);
      expect(const HmsError(code: '0xc003', attr: 0x0300c003).level, 3);
      expect(const HmsError(code: '0x2001', attr: 0x03002001).level, isNull);
    });

    test('a blank full_code is no full_code', () {
      // HMSError.full_code defaults to "" server-side; the parser folds it.
      final e = HmsError.fromJson(const {
        'code': '0x10007',
        'attr': 0x05000500,
        'full_code': '',
      });
      expect(e.isHmsChannel, isTrue);
      expect(e.level, 1);
    });

    test('full_code decides the channel when the server sends it', () {
      // Synthetic: no real `hms[]` error group reaches 0x4000
      // (hms_errors.py::lookup_fault), which is what makes the first digit
      // tell the two channels apart here at all.
      const invalid = HmsError(code: '0x8004', fullCode: '0300010000008004');
      expect(invalid.isHmsChannel, isTrue);
      expect(invalid.level, isNull);
      const printError = HmsError(code: '0x8004', fullCode: '03008004');
      expect(printError.isHmsChannel, isFalse);
      expect(printError.level, 2);
    });

    test('is null for a missing, canonical or out-of-range code', () {
      expect(const HmsError().level, isNull);
      expect(const HmsError(code: '0500-0600-0002-0070').level, isNull);
      expect(const HmsError(code: '0x90001').level, isNull);
    });

    test('ignores severity, which the server fills from the part id', () {
      expect(const HmsError(code: '0x30001', severity: 1).level, 3);
    });

    test('a print_error level is the digits 4, 8 and C, and nothing else', () {
      // hms_errors.py::alert_level_from_print_error: {0x4: 1, 0x8: 2, 0xC: 3},
      // every other first digit is Bambu's invalid 0.
      int? level(int code) => HmsError(
        code: '0x${code.toRadixString(16)}',
        fullCode: (0x03000000 | code).toRadixString(16).padLeft(8, '0'),
      ).level;
      expect(level(0x3FFF), isNull);
      expect(level(0x4000), 1);
      expect(level(0x4FFF), 1);
      expect(level(0x5000), isNull);
      expect(level(0x7FFF), isNull);
      expect(level(0x8000), 2);
      expect(level(0x8FFF), 2);
      expect(level(0x9000), isNull);
      expect(level(0xC000), 3);
      expect(level(0xCFFF), 3);
      expect(level(0xD000), isNull);
      expect(level(0xF000), isNull);
    });

    test(
      'a code sent as a number is read as that number, not as hex digits',
      () {
        // 65546 is 0x1000A. Spelled "65546" and read as hex it would be 0x65546:
        // level 6, which does not exist, and the fault would never alert.
        final e = HmsError.fromJson({'code': 65546, 'attr': 0x03009100});
        expect(e.code, '0x1000a');
        expect(e.level, 1);
        expect(e.ecode, '030091000001000A');
        expect(e.displayCode, '0300-9100-0001-000A');

        final runout = HmsError.fromJson({'code': 0x8004, 'attr': 0x03008004});
        expect(runout.level, 2);
        expect(runout.shortCode, '0300_8004');
      },
    );

    test('a code that is no whole number is no code', () {
      for (final odd in <Object?>[-1, 1.5, double.nan, true, '', '  ', null]) {
        expect(HmsError.fromJson({'code': odd}).code, isNull, reason: '$odd');
      }
      // A whole number that arrives as a double is still that number.
      expect(HmsError.fromJson({'code': 65546.0}).code, '0x1000a');
    });

    test('an hms[] level outside 1..4 is no level', () {
      expect(const HmsError(code: '0x0000a').level, isNull);
      expect(const HmsError(code: '0x5000a').level, isNull);
      expect(const HmsError(code: '0x1000a').level, 1);
    });

    test('reads the code however the hex is spelled', () {
      for (final code in ['0x1000a', '0X1000A', '1000a', ' 0x1000a ']) {
        final e = HmsError.fromJson({'code': code, 'attr': 0x03009100});
        expect(e.level, 1, reason: code);
        expect(e.isHmsChannel, isTrue, reason: code);
        expect(e.ecode, '030091000001000A', reason: code);
      }
    });

    test(
      'the X2D power-up frame of report #46 parses to two level-1 faults',
      () {
        final faults = [
          for (final (attr, full) in const [
            (0x03009100, '030091000001000A'),
            (0x03000100, '030001000001000A'),
          ])
            HmsError.fromJson({
              'code': '0x1000a',
              'attr': attr,
              'module': 3,
              'severity': 1,
              'actions': const <String>[],
              'job_id': null,
              'full_code': full,
            }),
        ];
        expect(faults.map((e) => e.level), [1, 1]);
        expect(faults.map((e) => e.ecode), [
          '030091000001000A',
          '030001000001000A',
        ], reason: 'one code, two parts: the key must keep them apart');
        expect(faults.map((e) => e.jobId), [null, null]);
      },
    );
  });

  group('AmsUnit.dryerSlots', () {
    AmsUnit unit(Map<String, dynamic> extra) =>
        AmsUnit.fromJson({'id': 32, ...extra});

    test('a Bambuddy names them dryer_slots', () {
      expect(
        unit({
          'dryer_slots': [5, 7],
        }).dryerSlots,
        [5, 7],
      );
      expect(
        unit({
          'dryer_slots': [5, 7],
        }).hasDryer,
        isTrue,
      );
    });

    test(
      'a Printbuddy names them dry_zone_slots, and sends no zone reading',
      () {
        final u = unit({
          'dry_zone_slots': [5, 7],
        });
        expect(u.dryerSlots, [5, 7]);
        expect(u.hasDryer, isTrue);
        expect(u.dryerHumidity, isNull);
        expect(u.dryerTemp, isNull);
      },
    );

    test('where both are sent the Bambuddy key wins', () {
      expect(
        unit({
          'dryer_slots': [1],
          'dry_zone_slots': [5, 7],
        }).dryerSlots,
        [1],
      );
    });

    test('neither, null and nonsense are no dryer', () {
      expect(unit({}).hasDryer, isFalse);
      expect(unit({'dry_zone_slots': null}).hasDryer, isFalse);
      expect(unit({'dry_zone_slots': 'x'}).hasDryer, isFalse);
      expect(unit({'dry_zone_slots': const []}).hasDryer, isFalse);
    });
  });
}
