import 'dart:async';
import 'dart:convert';

import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/core/widget/widget_config.dart';
import 'package:bambuddy_mobile/core/widget/widget_publisher.dart';
import 'package:bambuddy_mobile/core/widget/widget_store.dart';
import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('home_widget');

  late Map<String, Object?> stored;
  late int fleetWrites, redraws;
  late bool refuseRedraw;
  void Function()? duringRedraw;
  late DateTime now;

  setUp(() async {
    stored = {};
    refuseRedraw = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          final args = call.arguments is Map ? call.arguments as Map : const {};
          switch (call.method) {
            case 'saveWidgetData':
              if (args['id'] == 'fleet') fleetWrites++;
              stored[args['id'] as String] = args['data'];
            case 'getWidgetData':
              return stored[args['id']] ?? args['defaultValue'];
            case 'updateWidget':
              if (refuseRedraw) throw PlatformException(code: 'x');
              redraws++;
              duringRedraw?.call();
            case 'getInstalledWidgets':
              return [
                {
                  'widgetId': 5,
                  'androidClassName': 'a.b.${WidgetStore.singleProvider}',
                  'label': '',
                },
                {
                  'widgetId': 6,
                  'androidClassName': 'a.b.${WidgetStore.fleetProvider}',
                  'label': '',
                },
              ];
          }
          return true;
        });
    fleetWrites = redraws = 0;
    // The state is static: what an earlier test published must not count.
    await WidgetPublisher.clear();
    fleetWrites = redraws = 0;
    now = DateTime(2026, 1, 1, 12);
  });

  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  PrinterStatus printing(int progress, {int id = 1, String print = 'Benchy'}) =>
      PrinterStatus(
        id: id,
        name: 'P$id',
        connected: true,
        state: 'RUNNING',
        progress: progress.toDouble(),
        remainingTime: 60,
        currentPrint: print,
        coverUrl: '/cover',
      );

  Future<void> publish(
    List<PrinterStatus> printers, {
    Future<String?> Function(PrinterStatus)? cover,
    String server = 'http://a',
  }) => withClock(
    Clock(() => now),
    () => WidgetPublisher.publish(
      {for (final p in printers) p.id: p},
      pl,
      server: serverTag(server),
      describeHms: null,
      fetchCover: cover ?? (_) async => '/c',
    ),
  );

  Map<String, dynamic> fleet() =>
      jsonDecode(stored['fleet']! as String) as Map<String, dynamic>;
  Map<String, dynamic> first() =>
      (fleet()['printers'] as List).first as Map<String, dynamic>;

  test('the same fleet is written once, a changed one again', () async {
    await publish([printing(40)]);
    await publish([printing(40)]);
    expect(fleetWrites, 1);
    await publish([printing(41)]);
    expect(fleetWrites, 2);
    expect(redraws, 4, reason: 'two widgets, each time');
  });

  test('a clock that moved on is no change by itself', () async {
    await publish([printing(40)]);
    now = now.add(const Duration(minutes: 1));
    await publish([printing(40)]);
    expect(fleetWrites, 1);
  });

  test('an unchanged fleet still says every ten minutes it was seen', () async {
    await publish([printing(40)]);
    final at = stored['fleet_seen_at'];
    now = now.add(const Duration(minutes: 9));
    await publish([printing(40)]);
    expect(stored['fleet_seen_at'], at);
    now = now.add(const Duration(minutes: 1));
    await publish([printing(40)]);
    expect(stored['fleet_seen_at'], '${now.millisecondsSinceEpoch}');
    expect(fleetWrites, 1);
  });

  test('a fleet that was not drawn is written again, unchanged', () async {
    await publish([printing(40)]);
    refuseRedraw = true;
    await expectLater(
      publish([printing(41)]),
      throwsA(isA<PlatformException>()),
    );
    refuseRedraw = false;
    await publish([printing(41)]);
    expect(fleetWrites, 3);
  });

  test(
    'after forget the same fleet is written over the other isolate',
    () async {
      await publish([printing(40)]);
      WidgetPublisher.forget();
      await publish([printing(40)]);
      expect(fleetWrites, 2);
    },
  );

  test(
    'forgotten in the middle of a write, that write does not count',
    () async {
      final slow = Completer<String?>();
      final writing = publish([printing(40)], cover: (_) => slow.future);
      await pumpEventQueue();
      WidgetPublisher.forget();
      slow.complete(null);
      await writing;
      expect(fleetWrites, 0, reason: 'the other isolate has written since');
      await publish([printing(40)]);
      expect(fleetWrites, 1);
    },
  );

  test('forgotten while it is being drawn, a write does not count', () async {
    duringRedraw = WidgetPublisher.forget;
    await publish([printing(40)]);
    duringRedraw = null;
    await publish([printing(40)]);
    expect(fleetWrites, 2);
  });

  test('of what arrives during a slow write the newest is kept', () async {
    final slow = Completer<String?>();
    final first_ = publish([printing(40)], cover: (_) => slow.future);
    await publish([printing(41)]);
    await publish([printing(42)]);
    slow.complete(null);
    await first_;
    expect(first()['progress'], 42);
    expect(fleetWrites, 2, reason: '41 was overtaken');
  });

  test('a failed write does not stop the next one', () async {
    await expectLater(
      publish([printing(40)], cover: (_) async => throw StateError('x')),
      throwsStateError,
    );
    await publish([printing(40)]);
    expect(first()['progress'], 40);
  });

  test('leaving the server empties the widgets', () async {
    await publish([printing(40)]);
    await WidgetPublisher.clear();
    expect(stored['fleet'], isNull);
    await publish([printing(40)]);
    expect(first()['progress'], 40, reason: 'back on the same server');
  });

  test(
    'a print still being written does not come back after leaving',
    () async {
      final slow = Completer<String?>();
      final writing = publish([printing(40)], cover: (_) => slow.future);
      await pumpEventQueue();
      await WidgetPublisher.clear();
      slow.complete(null);
      await writing;
      expect(stored['fleet'], isNull);
    },
  );

  test('emptied but not redrawn, the widgets still fill again', () async {
    await publish([printing(40)]);
    refuseRedraw = true;
    await expectLater(WidgetPublisher.clear(), throwsA(anything));
    refuseRedraw = false;
    await publish([printing(40)]);
    expect(stored['fleet'], isNotNull);
  });

  group('the cover', () {
    late List<int> fetched;
    Future<String?> fetch(PrinterStatus p) async {
      fetched.add(p.id);
      return '/c${p.id}';
    }

    setUp(() => fetched = []);

    test('is fetched for the printer a widget shows only', () async {
      await publish([printing(40), printing(50, id: 2)], cover: fetch);
      expect(fetched, [1]);
      expect(first()['cover'], '/c1');
    });

    // Its config says the address, as one saved before servers had ids does.
    test('follows the printer picked for the widget', () async {
      await WidgetStore.saveConfig(
        5,
        const WidgetConfig(printerId: 2, server: 'http://a'),
      );
      await publish([printing(40), printing(50, id: 2)], cover: fetch);
      expect(fetched, [2]);
    });

    test(
      'is fetched after a pick though the printers did not change',
      () async {
        final both = [printing(40), printing(50, id: 2)];
        await publish(both, cover: fetch);
        await WidgetStore.saveConfig(
          5,
          const WidgetConfig(printerId: 2, server: 'http://a'),
        );
        await publish(both, cover: fetch);
        expect(fetched, [1, 2]);
        await publish(both, cover: fetch);
        expect(fetched, [1, 2]);
      },
    );

    test(
      'a pick that is gone from the server shows the one printing',
      () async {
        await WidgetStore.saveConfig(
          5,
          const WidgetConfig(printerId: 9, server: 'http://a'),
        );
        await publish([printing(40)], cover: fetch);
        expect(fetched, [1]);
      },
    );

    group('of a print that ended', () {
      PrinterStatus ended(
        String print, {
        String state = 'FINISH',
        String? gcode,
      }) => PrinterStatus(
        gcodeFile: gcode,
        id: 1,
        name: 'P1',
        connected: true,
        state: state,
        currentPrint: print,
      );

      test('stays while the print is on the plate, not asked for', () async {
        await publish([printing(99)], cover: fetch);
        await publish([ended('Benchy')], cover: fetch);
        expect(first()['cover'], '/c1');
        // The other isolate, or the app started anew: it knows the storage only.
        WidgetPublisher.forget();
        await publish([ended('Benchy')], cover: fetch);
        expect(first()['cover'], '/c1');
        expect(fetched, [1]);
      });

      test('is not lent to another file', () async {
        await publish([printing(99)], cover: fetch);
        await publish([ended('Vase')], cover: fetch);
        expect(first()['cover'], isNull);
      });

      test('nor to another plate of the same project', () async {
        final plate1 = PrinterStatus(
          id: 1,
          connected: true,
          state: 'RUNNING',
          currentPrint: 'Benchy',
          gcodeFile: 'plate_1.gcode',
          coverUrl: '/cover',
        );
        await publish([plate1], cover: fetch);
        await publish([ended('Benchy', gcode: 'plate_1.gcode')], cover: fetch);
        expect(first()['cover'], '/c1');
        await publish([ended('Benchy', gcode: 'plate_2.gcode')], cover: fetch);
        expect(first()['cover'], isNull);
      });

      test(
        'nor to another server, whose printers count from one too',
        () async {
          await publish([printing(99)], cover: fetch);
          await publish([ended('Benchy')], cover: fetch, server: 'http://b');
          expect(first()['cover'], isNull);
        },
      );

      test('gives way to the next print, though its first write was '
          'overtaken', () async {
        await publish([printing(99)], cover: fetch);
        await publish([ended('Benchy')], cover: fetch);
        final slow = Completer<String?>();
        final vase = printing(1, print: 'Vase');
        final writing = publish([vase], cover: (_) => slow.future);
        await pumpEventQueue();
        WidgetPublisher.forget();
        // One file per printer: the picture of the vase is under Benchy's path.
        slow.complete('/c1');
        await writing;
        expect(first()['file'], 'Benchy', reason: 'overtaken, not stored');

        await publish([ended('Vase')], cover: fetch);
        expect(first()['cover'], isNull, reason: 'nobody knows whose it is');
        await publish([vase], cover: fetch);
        expect(first()['file'], 'Vase');
        expect(first()['cover'], '/c1');
      });

      test('goes with the print, and does not come back', () async {
        await publish([printing(99)], cover: fetch);
        await publish([ended('Benchy', state: 'IDLE')], cover: fetch);
        expect(first()['cover'], isNull);
        await publish([ended('Benchy')], cover: fetch);
        expect(first()['cover'], isNull);
      });

      test('is gone once the app has left the server', () async {
        await publish([printing(99)], cover: fetch);
        await WidgetPublisher.clear();
        await publish([ended('Benchy')], cover: fetch);
        expect(first()['cover'], isNull);
      });
    });

    test('is asked for again when what it came with was not drawn', () async {
      await publish([printing(40)], cover: (_) async => null);
      now = now.add(const Duration(minutes: 1));
      refuseRedraw = true;
      await expectLater(
        publish([printing(40)], cover: fetch),
        throwsA(isA<PlatformException>()),
      );
      refuseRedraw = false;
      await publish([printing(40)], cover: fetch);
      expect(fetched, [1, 1]);
    });

    test('leaving the server drops the publish that waited too', () async {
      final slow = Completer<String?>();
      final asked = Completer<void>();
      final first = publish(
        [printing(40)],
        cover: (_) {
          asked.complete();
          return slow.future;
        },
      );
      await asked.future;
      final second = publish([printing(41)], cover: fetch);
      await WidgetPublisher.clear();
      slow.complete('/old');
      await Future.wait([first, second]);
      expect(stored['fleet'], isNull);
      expect(fetched, isEmpty);
    });

    test('one the server did not have yet is asked for again', () async {
      Future<String?> none(PrinterStatus p) async {
        fetched.add(p.id);
        return null;
      }

      await publish([printing(40)], cover: none);
      now = now.add(const Duration(seconds: 59));
      await publish([printing(40)], cover: none);
      expect(fetched, [1], reason: 'not on every frame');
      now = now.add(const Duration(seconds: 1));
      await publish([printing(40)], cover: fetch);
      expect(fetched, [1, 1]);
      expect(first()['cover'], '/c1');
      now = now.add(const Duration(minutes: 5));
      await publish([printing(40)], cover: fetch);
      expect(fetched, [1, 1]);
    });

    test('ignores a pick made on another server', () async {
      await WidgetStore.saveConfig(
        5,
        const WidgetConfig(printerId: 2, server: 'http://b'),
      );
      await publish([printing(40), printing(50, id: 2)], cover: fetch);
      expect(fetched, [1]);
    });
  });

  test('the palette is written once', () async {
    await WidgetPublisher.publishPalette(bambuddyBrand);
    final before = redraws;
    await WidgetPublisher.publishPalette(bambuddyBrand);
    expect(redraws, before);
    expect(stored['palette'], contains('"accentWash"'));
  });

  group('settings that cannot be read are the defaults', () {
    for (final raw in [null, '', '{', '[]', '3', '{"printer":"x","theme":7}']) {
      test('$raw', () async {
        stored['widget_config_9'] = raw;
        expect(await WidgetStore.loadConfig(9), const WidgetConfig());
      });
    }
  });
}
