import 'package:bambuddy_mobile/core/models/next_pause.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/notifications/hms_catalog.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/core/widget/widget_snapshot.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';
import '../../hms_samples.dart';

/// Every fault has words, so every fault counts.
String? _describeAll(HmsError e) => 'desc';

/// No fault has any: what the catalogue answers for the undocumented codes
/// printers emit while perfectly healthy.
String? _describeNone(HmsError e) => null;

const _fault = HmsError(code: 'A', severity: 2);

Map<String, Object?> _fleet(
  List<PrinterStatus> printers, {
  String? Function(HmsError) describe = _describeNone,
  Map<int, String> covers = const {},
}) => widgetSnapshot(
  {for (final p in printers) p.id: p},
  pl,
  server: 'http://a',
  describeHms: describe,
  finishTime: (minutes) => '+$minutes',
  covers: covers,
);

List<Map<String, Object?>> _rows(Map<String, Object?> fleet) =>
    (fleet['printers']! as List).cast();

Map<String, Object?> _one(
  PrinterStatus printer, {
  String? Function(HmsError) describe = _describeNone,
}) => _rows(_fleet([printer], describe: describe)).single;

PrinterStatus _printing({
  int id = 1,
  String state = 'RUNNING',
  double? progress = 40,
  int? remaining = 72,
  NextPause? pause,
  List<HmsError> faults = const [],
}) => PrinterStatus(
  id: id,
  name: 'X1C',
  connected: true,
  state: state,
  progress: progress,
  remainingTime: remaining,
  currentPrint: 'Benchy',
  layerNum: 120,
  totalLayers: 310,
  nextPause: pause,
  hmsErrors: faults,
);

void main() {
  test('a print says what it is, how far and until when', () {
    final p = _one(_printing());
    expect(p, containsPair('state', 'printing'));
    expect(p, containsPair('active', true));
    expect(p, containsPair('progress', 40));
    expect(p, containsPair('percent', '40%'));
    expect(p, containsPair('file', 'Benchy'));
    expect(p, containsPair('end', pl.widgetUntil('+72')));
    expect(p['time'], endsWith(pl.widgetUntil('+72')));
    expect(p, containsPair('layers', '120/310'));
    expect(p, containsPair('pause', ''));
    expect(p, containsPair('pauseAt', null));
  });

  test('nor has one that a fault has paused', () {
    final p = _one(
      _printing(state: 'PAUSE', faults: [_fault]),
      describe: _describeAll,
    );
    expect(p, containsPair('state', 'error'));
    expect(p, containsPair('end', pl.widgetStatusError));
    for (final text in ['time', 'label']) {
      expect(p[text], isNot(contains(pl.widgetUntil('+72'))), reason: text);
    }
  });

  test('a paused print has no finish time in the small sizes', () {
    final p = _one(_printing(state: 'PAUSE'));
    expect(p, containsPair('state', 'paused'));
    expect(p, containsPair('end', pl.widgetStatusPaused));
    for (final text in ['time', 'label']) {
      expect(p[text], isNot(contains(pl.widgetUntil('+72'))), reason: text);
    }
    expect(
      p['time'],
      contains('12'),
      reason: 'an hour and 12 minutes are left',
    );
  });

  test('a finished print names what is on the plate, an idle printer not', () {
    PrinterStatus of(String state) => PrinterStatus(
      id: 1,
      connected: true,
      state: state,
      currentPrint: 'Benchy',
    );
    expect(_one(of('FINISH')), containsPair('state', 'finished'));
    expect(_one(of('FINISH'))['label'], contains('Benchy'));
    expect(_one(of('FINISH')), containsPair('file', 'Benchy'));
    expect(_one(of('IDLE')), containsPair('file', ''));
  });

  for (final remaining in [null, 0, -3]) {
    test('remaining_time $remaining is no estimate', () {
      final p = _one(_printing(remaining: remaining));
      expect(p, containsPair('time', pl.widgetStatusPrinting));
      expect(p, containsPair('end', pl.widgetStatusPrinting));
    });
  }

  group('the next planned pause', () {
    test('is marked on the bar and told in minutes', () {
      final p = _one(
        _printing(pause: const NextPause(layer: 190, minutes: 25)),
      );
      expect(p['pause'], contains('25'));
      expect(p['pauseAt'], closeTo(.4 + 25 / 120, .001));
      expect(p['label'], contains('190'), reason: 'read out in full');
    });

    test('is told by its layer when the server knows no minutes', () {
      final p = _one(_printing(pause: const NextPause(layer: 190)));
      expect(p, containsPair('pause', pl.printPauseAtLayer(190)));
      expect(p['pauseAt'], closeTo(190 / 310, .001));
    });
  });

  group('a fault', () {
    test('left from before a disconnect does not hide that it is offline', () {
      final p = _one(
        const PrinterStatus(id: 1, connected: false, hmsErrors: [_fault]),
        describe: _describeAll,
      );
      expect(p, containsPair('state', 'offline'));
      expect(p, containsPair('error', ''));
    });

    test('during a print keeps the progress', () {
      final p = _one(_printing(faults: [_fault]), describe: _describeAll);
      expect(p, containsPair('state', 'error'));
      expect(p, containsPair('error', 'desc'));
      expect(p, containsPair('active', true));
      expect(p, containsPair('percent', '40%'));
    });

    test('with no words is not one', () {
      final p = _one(_printing(faults: [_fault]));
      expect(p, containsPair('state', 'printing'));
    });

    test('from hms[] reads in the server words the alert uses', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final catalog = HmsCatalog();
      await catalog.load(const Locale('pl'));
      final p = _one(
        PrinterStatus(
          id: 1,
          connected: true,
          state: 'IDLE',
          hmsErrors: [hmsX2dChamberHeater.fault],
        ),
        describe: catalog.describe,
      );
      expect(p, containsPair('error', hmsX2dChamberHeater.description));
    });
  });

  // The payloads the stand-ins really sent, untouched: no layers, no time left.
  for (final provider in ['klipper', 'octoprint']) {
    test('a $provider shows its file and percent, no layers or time', () {
      final status = PrinterStatus.fromJson(
        readFixture('printbuddy/status_${provider}_printing.json')
            as Map<String, dynamic>,
      );
      final p = _one(status);
      expect(p, containsPair('state', 'printing'));
      expect(p, containsPair('progress', status.progressPercent));
      expect(p['file'], contains('long4d'));
      expect(p, containsPair('layers', ''));
      expect(p, containsPair('end', pl.widgetStatusPrinting));
    });
  }

  group('the fleet', () {
    const idle = PrinterStatus(id: 1, connected: true, state: 'IDLE');
    const off = PrinterStatus(id: 2, connected: false);

    test('lists what prints first and what is gone last', () {
      final fleet = _fleet([off, idle, _printing(id: 7), _printing(id: 3)]);
      expect(_rows(fleet).map((p) => p['id']), [3, 7, 1, 2]);
      expect(fleet['auto'], 3);
      expect(fleet['count'], pl.widgetMultiActive(2, 4));
      expect(fleet['idle'], pl.widgetMultiIdleCount(1));
      expect(fleet['offline'], pl.widgetMultiOfflineCount(1));
    });

    test('with nothing printing shows the first by id', () {
      expect(_fleet([off, idle])['auto'], 1);
    });

    test('of nobody says so', () {
      final fleet = _fleet([]);
      expect(_rows(fleet), isEmpty);
      expect(fleet['auto'], isNull);
      expect(fleet['noPrinter'], pl.widgetNoPrinter);
    });

    test('leaves the hours of old data for Kotlin to fill in', () {
      expect(_fleet([])['stale'], contains('%d'));
    });
  });

  test('every colour is opaque, or RemoteViews would tint it wrong', () {
    final palette = widgetPalette(bambuddyBrand);
    expect(palette.keys, unorderedEquals(['light', 'dark']));
    for (final colours in palette.values) {
      for (final MapEntry(:key, :value) in colours.entries) {
        expect(value >> 24, 0xFF, reason: key);
      }
    }
  });
}
