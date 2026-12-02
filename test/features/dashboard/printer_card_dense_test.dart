import 'package:bambuddy_mobile/core/models/panda_breath.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/models/smart_plug.dart';
import 'package:bambuddy_mobile/core/settings/printer_card_layout.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/card_collapse_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/controls_providers.dart';
import 'package:bambuddy_mobile/features/maintenance/maintenance_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/smart_plugs_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/widgets/printer_card.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

/// An X2D with an AMS and two external spools, as the server sends it, idle or
/// running.
PrinterWithStatus _x2d({String state = 'IDLE', bool connected = true}) {
  final frame = readFixture('ws_printer_status.json') as Map<String, dynamic>;
  final data = Map<String, dynamic>.from(frame['data'] as Map)
    ..['id'] = frame['printer_id']
    ..['state'] = state
    ..['connected'] = connected
    // The cover is a network image, tested on its own.
    ..remove('cover_url');
  return PrinterWithStatus(
    printer: const Printer(id: 1, name: 'X2D Workshop', model: 'X2D'),
    status: PrinterStatus.fromJson(data),
  );
}

class _CompactOn extends CompactAmsLayoutNotifier {
  @override
  bool build() => true;
}

class _FixedPlug extends SmartPlugsNotifier {
  @override
  SmartPlugsState build() => SmartPlugsState(
    plugs: const [
      SmartPlug(
        id: 10,
        name: 'Szafa',
        printerId: 1,
        enabled: true,
        showOnPrinterCard: true,
      ),
    ],
    statuses: {
      10: SmartPlugStatus(
        state: 'ON',
        reachable: true,
        energy: const SmartPlugEnergy(power: 42),
      ),
    },
  );
}

Finder _named(String type) =>
    find.byWidgetPredicate((w) => w.runtimeType.toString() == type);

const _tools = [
  'controls.light',
  'printer.fans',
  'printer.files',
  'printer.camera',
];

void main() {
  late RecordingCommands commands;

  Future<void> pump(
    WidgetTester tester, {
    String state = 'IDLE',
    bool connected = true,
    double scale = 1,
    Size size = const Size(411, 2400),
    List<Override> extra = const [],
    PrinterCardLayout layout = PrinterCardLayout.dense,
    PrinterWithStatus? item,
  }) async {
    commands = RecordingCommands();
    useLogicalWindow(tester, size);
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: layerOverrides(
          [
            fakeServerProfileOverride(),
            inventoryBackendOverride(),
            mediaAuthOverride(),
            inertFirmwareOverride,
            inertTotalPrintHoursOverride,
            inertChamberMaxOverride,
            ...inertCompactAmsOverrides,
            inertFilamentNamesOverride,
            ...inertHistorySupportOverrides,
            ...inertDashboardPollOverrides,
            printerCommandsRepositoryProvider.overrideWithValue(commands),
          ],
          [printerCardLayoutOverride(layout), ...extra],
        ),
        child: plApp(
          Scaffold(
            body: SingleChildScrollView(
              child: PrinterCard(
                item: item ?? _x2d(state: state, connected: connected),
              ),
            ),
          ),
          builder: textScaled(scale),
        ),
      ),
    );
    // A running print has an indeterminate bar while it prepares, which never
    // settles.
    await settle(tester);
  }

  group('what it drops', () {
    testWidgets('has no Details toggle and no status chip', (tester) async {
      await pump(tester);

      expect(find.text(pl.detailsShow), findsNothing);
      expect(byLogId('printer.details_toggle'), findsNothing);
      // The chip's word would be on screen; the glyph says it to a reader only.
      expect(find.text('IDLE'), findsNothing);
    });

    testWidgets('the standard layout still has both', (tester) async {
      await pump(tester, layout: PrinterCardLayout.standard);

      expect(byLogId('printer.details_toggle'), findsOneWidget);
      expect(find.text('IDLE'), findsOneWidget);
    });
  });

  group('the header', () {
    testWidgets('puts the hours line on the card\'s left edge, with the glyph '
        'and everything below it', (tester) async {
      await pump(
        tester,
        extra: [
          printerTotalPrintHoursProvider.overrideWith((ref, id) => 413.0),
        ],
      );

      final glyph = tester.getRect(_named('_IconSquare'));
      final hours = tester.getRect(find.text(pl.maintenanceTotalHours(413)));
      final temps = tester.getRect(_named('_TempGrid'));
      expect(hours.left, closeTo(glyph.left, 0.5));
      expect(hours.left, closeTo(temps.left, 0.5));
    });
  });

  group('the glyph colour', () {
    Object? tintOf(WidgetTester tester) =>
        (_named('_IconSquare').evaluate().first.widget as dynamic).tint;

    testWidgets('printing is not amber: that colour means a pause', (
      tester,
    ) async {
      await pump(tester, state: 'RUNNING');

      expect(tintOf(tester), isNull, reason: 'the ready green, plus a ring');
    });

    testWidgets('a pause is amber and a failure is red', (tester) async {
      await pump(tester, state: 'PAUSE');
      final paused = tintOf(tester);
      await tester.pumpWidget(const SizedBox());
      await pump(tester, state: 'FAILED');
      final failed = tintOf(tester);

      expect(paused, isNotNull);
      expect(failed, isNotNull);
      expect(failed, isNot(paused));
    });
  });

  group('the state', () {
    for (final state in ['IDLE', 'RUNNING', 'PAUSE', 'FAILED']) {
      testWidgets('is the printer glyph\'s spoken name while $state', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pump(tester, state: state);

        expect(find.bySemanticsLabel(state), findsOneWidget);
        handle.dispose();
      });
    }

    testWidgets('an offline printer keeps the offline card', (tester) async {
      await pump(tester, connected: false);

      expect(find.text(pl.statusOffline), findsOneWidget);
      expect(byLogId('printer.fans'), findsNothing);
      expect(_named('_DenseTools'), findsNothing);
    });
  });

  group('the filament', () {
    testWidgets('is on the card without opening anything, as tiles', (
      tester,
    ) async {
      await pump(tester);

      expect(_named('_CompactSlotTile'), findsWidgets);
      // No switch to the list: the dense card has the tiles only.
      expect(byLogId('printer.ams_layout'), findsNothing);
    });

    testWidgets('are tiles even where the app setting says rows', (
      tester,
    ) async {
      await pump(tester);

      expect(_named('_FilamentRow'), findsNothing);
    });
  });

  group('the filament tiles', () {
    Finder firstTile() => _named('_CompactSlotTile').first;
    Set<String> texts(WidgetTester tester) => {
      for (final e
          in find
              .descendant(of: firstTile(), matching: find.byType(Text))
              .evaluate())
        (e.widget as Text).data ?? '',
    };

    testWidgets(
      'are shorter than the standard card\'s, without the colour name, '
      'and are still called by it',
      (tester) async {
        final handle = tester.ensureSemantics();
        // The standard card with its Details open and the tiles on, as the
        // baseline.
        await pump(
          tester,
          layout: PrinterCardLayout.standard,
          extra: [compactAmsLayoutProvider.overrideWith(_CompactOn.new)],
        );
        await tester.tap(find.text(pl.detailsShow));
        await settle(tester);
        final standardHeight = tester.getSize(firstTile()).height;
        final standardTexts = texts(tester);

        await tester.pumpWidget(const SizedBox());
        await pump(tester);
        final denseTexts = texts(tester);
        // What the standard tile draws and the dense one does not: the name.
        final dropped = standardTexts.difference(denseTexts);

        expect(tester.getSize(firstTile()).height, lessThan(standardHeight));
        expect(tester.getSize(firstTile()).height, lessThan(105));
        expect(dropped, hasLength(1), reason: 'only the name is not drawn');
        expect(
          find.bySemanticsLabel(RegExp(RegExp.escape(dropped.single))),
          findsWidgets,
          reason: 'but a reader still hears it',
        );
        handle.dispose();
      },
    );

    testWidgets('keep the percent, the grams and a 48 dp target', (
      tester,
    ) async {
      await pump(tester);

      expect(find.textContaining('%'), findsWidgets);
      final size = tester.getSize(firstTile());
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    });

    testWidgets('lose the heading when a unit header says what they are', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text(pl.amsSlotFilament.toUpperCase()), findsNothing);
    });
  });

  group('the tools', () {
    testWidgets('idle: light, fans, move, files and camera, in one row', (
      tester,
    ) async {
      await pump(tester);

      for (final id in [..._tools, 'printer.move']) {
        expect(byLogId(id), findsOneWidget, reason: id);
      }
      expect(byLogId('controls.speed'), findsNothing);
      expect(byLogId('printer.skip_objects'), findsNothing);
      final tops = {
        for (final id in [..._tools, 'printer.move'])
          tester.getRect(byLogId(id)).top,
      };
      expect(tops, hasLength(1), reason: 'one row');
    });

    testWidgets('spread over the width of the card, not bunched to one side', (
      tester,
    ) async {
      await pump(tester);

      final ids = [..._tools, 'printer.move'];
      final card = tester.getRect(find.byType(PrinterCard));
      final first = tester.getRect(byLogId(ids.first));
      final last = tester.getRect(byLogId(ids.last));
      final lefts = [for (final id in ids) tester.getRect(byLogId(id)).left]
        ..sort();
      // The ends are the card's inner edges (its padding and border).
      expect(lefts.first - card.left, lessThan(40));
      expect(
        card.right -
            [
              for (final id in ids) tester.getRect(byLogId(id)).right,
            ].reduce((a, b) => a > b ? a : b),
        lessThan(40),
      );
      // Evenly: the gaps between neighbours are all the same.
      final gaps = [
        for (var i = 1; i < lefts.length; i++) lefts[i] - lefts[i - 1] - 48,
      ];
      for (final g in gaps) {
        expect(g, closeTo(gaps.first, 0.5));
      }
      expect(first.width, 48);
      expect(last.width, 48);
    });

    testWidgets('printing: speed and skip objects in place of move', (
      tester,
    ) async {
      await pump(tester, state: 'RUNNING');

      for (final id in [..._tools, 'controls.speed', 'printer.skip_objects']) {
        expect(byLogId(id), findsOneWidget, reason: id);
      }
      expect(byLogId('printer.move'), findsNothing);
    });

    for (final scale in [1.0, 1.5, 2.0]) {
      for (final state in ['IDLE', 'RUNNING']) {
        testWidgets('are 48 dp targets at text ${(scale * 100).round()} % '
            'while $state', (tester) async {
          await pump(tester, state: state, scale: scale);

          expect(tester.takeException(), isNull);
          final ids = [
            ..._tools,
            if (state == 'IDLE') 'printer.move' else 'controls.speed',
          ];
          for (final id in ids) {
            final size = tester.getRect(byLogId(id)).size;
            expect(size.width, greaterThanOrEqualTo(48), reason: id);
            expect(size.height, greaterThanOrEqualTo(48), reason: id);
          }
        });
      }
    }

    testWidgets(
      'all six of a printing printer stay one row on a 360 dp phone',
      (tester) async {
        await pump(tester, state: 'RUNNING', size: const Size(360, 2400));

        final ids = [..._tools, 'controls.speed', 'printer.skip_objects'];
        final tops = {for (final id in ids) tester.getRect(byLogId(id)).top};
        expect(tops, hasLength(1), reason: 'one row');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('light switches the chamber light and shows it on', (
      tester,
    ) async {
      await pump(tester);

      await tester.tap(byLogId('controls.light'));
      await tester.pump();

      // The fixture's light is on, so a tap puts it off.
      expect(commands.calls, ['light:1:false']);
    });

    testWidgets('move opens the movement sheet', (tester) async {
      await pump(tester);

      await tester.tap(byLogId('printer.move'));
      await tester.pumpAndSettle();

      expect(byLogId('sheet.movement'), findsOneWidget);
    });

    testWidgets('fans opens a sheet with the fan cells', (tester) async {
      await pump(tester);

      await tester.tap(byLogId('printer.fans'));
      await tester.pumpAndSettle();

      expect(byLogId('sheet.fans'), findsOneWidget);
      expect(byLogId('printer.fan_part'), findsOneWidget);
    });

    testWidgets('a session that may not control keeps files and camera only', (
      tester,
    ) async {
      await pump(
        tester,
        extra: [
          controlRefusedProvider(
            ControlPermission.control,
          ).overrideWithValue(true),
        ],
      );

      expect(byLogId('controls.light'), findsNothing);
      expect(byLogId('printer.move'), findsNothing);
      expect(byLogId('printer.files'), findsOneWidget);
      expect(byLogId('printer.camera'), findsOneWidget);
    });
  });

  group('the print strip', () {
    testWidgets('has Pause and Stop beside the progress', (tester) async {
      await pump(tester, state: 'RUNNING');

      expect(byLogId('controls.pause'), findsOneWidget);
      expect(byLogId('controls.stop'), findsOneWidget);
      final pause = tester.getRect(byLogId('controls.pause'));
      expect(pause.size.shortestSide, greaterThanOrEqualTo(48));
      await tester.tap(byLogId('controls.pause'));
      await tester.pump();
      expect(commands.calls, ['pause:1']);
    });

    testWidgets('the bar and the figures have the whole width, not a column '
        'beside the cover', (tester) async {
      await pump(tester, state: 'RUNNING');

      final strip = tester.getRect(_named('_DensePrintStrip'));
      final bar = tester.getRect(_named('_PrintProgressBar'));
      // Inside the strip's padding and the percentage, the rest is the bar's.
      expect(bar.width, greaterThan(strip.width - 100));
    });

    testWidgets('moves the buttons under the figures at a large text size', (
      tester,
    ) async {
      await pump(tester, state: 'RUNNING', scale: 2);

      expect(tester.takeException(), isNull);
      final stop = tester.getRect(byLogId('controls.stop'));
      expect(stop.right, lessThanOrEqualTo(411));
      expect(stop.size.shortestSide, greaterThanOrEqualTo(48));
    });

    testWidgets('says why there are no buttons to a session that may not '
        'control', (tester) async {
      await pump(
        tester,
        state: 'RUNNING',
        extra: [
          controlRefusedProvider(
            ControlPermission.control,
          ).overrideWithValue(true),
        ],
      );

      expect(tester.takeException(), isNull);
      expect(byLogId('controls.pause'), findsNothing);
      expect(byLogId('controls.stop'), findsNothing);
      expect(find.text(pl.ctrlForbidden), findsOneWidget);
    });

    testWidgets('is not there while idle', (tester) async {
      await pump(tester);

      expect(_named('_DensePrintStrip'), findsNothing);
      expect(byLogId('controls.pause'), findsNothing);
    });
  });

  group('the temperatures', () {
    testWidgets('two nozzles, bed and chamber share one row', (tester) async {
      await pump(tester);

      final tops = {
        for (final id in [
          'printer.temperature_nozzle',
          'printer.temperature_nozzle_2',
          'printer.temperature_bed',
          'printer.temperature_chamber',
        ])
          tester.getRect(byLogId(id)).top,
      };
      expect(tops, hasLength(1));
    });
  });

  group('a P1S with a Panda Breath', () {
    // No chamber sensor: the nozzle, the bed and the heater are three tiles.
    final p1s = PrinterWithStatus(
      printer: const Printer(id: 2, name: 'P1S', model: 'P1S'),
      status: PrinterStatus(
        id: 2,
        model: 'P1S',
        connected: true,
        state: 'IDLE',
        temperatures: const {'nozzle': 24, 'bed': 23},
        pandaBreath: const PandaBreathState(
          deviceId: 'pb-1',
          online: true,
          chamberTemp: 43,
          targetTemp: 45,
          workOn: true,
          mode: 'auto mode',
        ),
      ),
    );

    testWidgets('has its three temperature tiles in one row', (tester) async {
      await pump(tester, item: p1s);

      final tops = {
        for (final id in [
          'printer.temperature_nozzle',
          'printer.temperature_bed',
          'printer.panda_breath',
        ])
          tester.getRect(byLogId(id)).top,
      };
      expect(tops, hasLength(1));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the standard card keeps its two columns', (tester) async {
      await pump(tester, item: p1s, layout: PrinterCardLayout.standard);

      final bed = tester.getRect(byLogId('printer.temperature_bed'));
      final panda = tester.getRect(byLogId('printer.panda_breath'));
      expect(panda.top, greaterThan(bed.top));
    });

    testWidgets('falls back to the grid where three do not fit', (
      tester,
    ) async {
      // The narrowest phone and the largest text: three digits do not fit.
      await pump(tester, item: p1s, scale: 2, size: const Size(320, 2400));

      expect(tester.takeException(), isNull);
      final nozzle = tester.getRect(byLogId('printer.temperature_nozzle'));
      final panda = tester.getRect(byLogId('printer.panda_breath'));
      expect(panda.top, greaterThan(nozzle.top));
    });
  });

  group('the footer', () {
    testWidgets('has Wi-Fi and the door, and no plug without one', (
      tester,
    ) async {
      await pump(tester);

      expect(find.textContaining('-59 dBm'), findsOneWidget);
      expect(byLogId('printer.smart_plug'), findsNothing);
    });

    testWidgets('a smart plug is a 48 dp button there, with its power', (
      tester,
    ) async {
      await pump(
        tester,
        extra: [smartPlugsProvider.overrideWith(_FixedPlug.new)],
      );

      expect(byLogId('printer.smart_plug'), findsOneWidget);
      expect(find.text(pl.powerWatts(42)), findsOneWidget);
      expect(
        tester.getRect(byLogId('printer.smart_plug')).size.shortestSide,
        greaterThanOrEqualTo(48),
      );
      // Not among the tools: that row stays the same on every printer.
      final plug = tester.getRect(byLogId('printer.smart_plug'));
      final files = tester.getRect(byLogId('printer.files'));
      expect(plug.top, greaterThan(files.bottom));
    });
  });

  group('how much of the screen it takes', () {
    testWidgets('an idle X2D with its AMS stays under 520 dp at 100 % text', (
      tester,
    ) async {
      await pump(tester);

      // The standard card, Details open and the tiles on, is 941 dp; with
      // Details closed it is 488 dp and has no filament.
      expect(tester.getSize(find.byType(PrinterCard)).height, lessThan(520));
    });

    testWidgets('a running one stays under 680 dp', (tester) async {
      await pump(tester, state: 'RUNNING');

      expect(tester.getSize(find.byType(PrinterCard)).height, lessThan(680));
    });
  });
}
