import 'dart:convert';
import 'dart:ui' as ui;
import 'dart:ui' show Tristate;
import 'package:flutter/semantics.dart' show SemanticsAction, SemanticsData;

import 'package:bambuddy_mobile/core/demo/demo_backend.dart';
import 'package:bambuddy_mobile/core/format/duration_format.dart';
import 'package:bambuddy_mobile/core/models/ai_detection.dart';
import 'package:bambuddy_mobile/core/models/firmware.dart';
import 'package:bambuddy_mobile/core/models/panda_breath.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/models/smart_plug.dart';
import 'package:bambuddy_mobile/core/settings/ams_view.dart';
import 'package:bambuddy_mobile/core/settings/printer_card_layout.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/firmware_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/providers.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/widgets/ai_detection_item.dart';
import 'package:bambuddy_mobile/features/dashboard/controls_providers.dart';
import 'package:bambuddy_mobile/features/maintenance/maintenance_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/smart_plugs_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/widgets/printer_card.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

/// An X2D with an AMS and two external spools, as the server sends it, idle or
/// running.
Map<String, dynamic> _x2dData({
  String state = 'IDLE',
  bool connected = true,
  Map<String, dynamic> patch = const {},
}) {
  final frame = readFixture('ws_printer_status.json') as Map<String, dynamic>;
  return Map<String, dynamic>.from(frame['data'] as Map)
    ..['id'] = frame['printer_id']
    ..['state'] = state
    ..['connected'] = connected
    // The cover is a network image, tested on its own.
    ..remove('cover_url')
    ..addAll(patch);
}

PrinterWithStatus _x2d({
  String state = 'IDLE',
  bool connected = true,
  Map<String, dynamic> patch = const {},
}) => PrinterWithStatus(
  printer: const Printer(id: 1, name: 'X2D Workshop', model: 'X2D'),
  status: PrinterStatus.fromJson(
    _x2dData(state: state, connected: connected, patch: patch),
  ),
);

/// The live map the fans sheet reads, which a test can replace.
class _Live extends PrinterStatusesNotifier {
  _Live(this.initial, this.handle);

  final Map<int, PrinterStatus> initial;
  final _LiveHandle handle;

  @override
  Map<int, PrinterStatus> build() {
    handle.notifier = this;
    return initial;
  }
}

class _LiveHandle {
  _Live? notifier;

  void put(PrinterStatus status) => notifier!.state = {status.id: status};
}

class _UnreachablePlug extends SmartPlugsNotifier {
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
    statuses: {10: SmartPlugStatus(state: 'ON', reachable: false)},
  );
}

/// The demo's printing X1C: one AMS with four slots, a cover and a name.
PrinterWithStatus _demoX1c() => PrinterWithStatus(
  printer: const Printer(id: 1, name: 'X1 Carbon', model: 'X1C'),
  status: PrinterStatus.fromJson(DemoBackend.instance.statusJson(1)),
);

/// The same print on a machine with two cameras, the live view on the one
/// detection does not read.
PrinterWithStatus _pausedDetection() => PrinterWithStatus(
  printer: const Printer(id: 1, name: 'H2D', model: 'H2D'),
  status: PrinterStatus.fromJson({
    ...DemoBackend.instance.statusJson(1),
    'cameras': ['chamber', 'birdseye'],
    'active_camera': 'birdseye',
  }),
);

/// A plug the key may not switch (a 403 on an earlier command).
/// A plug that only reports (an MQTT one) and cannot be reached.
class _UnreachableMonitorPlug extends SmartPlugsNotifier {
  @override
  SmartPlugsState build() => SmartPlugsState(
    plugs: const [
      SmartPlug(
        id: 10,
        name: 'Szafa',
        printerId: 1,
        enabled: true,
        showOnPrinterCard: true,
        plugType: 'mqtt',
      ),
    ],
    statuses: {10: SmartPlugStatus(state: 'ON', reachable: false)},
  );
}

class _ForbiddenPlug extends SmartPlugsNotifier {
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
    forbidden: true,
  );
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

/// A plug whose reading a test moves, as the five-second poll does.
class _MovingPlug extends SmartPlugsNotifier {
  static _MovingPlug? current;

  /// Starts with the plug off, for the first frame of a card.
  bool startOff = false;

  @override
  SmartPlugsState build() {
    current = this;
    return startOff ? _reading(0, on: false) : _reading(42);
  }

  void put(double watts) => state = _reading(watts);

  /// The plug going off (no reading, the state the server reports) or on again.
  void switchTo({required bool on, double watts = 42}) =>
      state = on ? _reading(watts) : _reading(0, on: false);

  static SmartPlugsState _reading(double watts, {bool on = true}) =>
      SmartPlugsState(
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
            state: on ? 'ON' : 'OFF',
            reachable: true,
            energy: on ? SmartPlugEnergy(power: watts) : null,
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
    AmsView view = AmsView.short,
    PrinterWithStatus? item,
    bool settled = true,
    bool reduceMotion = false,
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
            ...inertPrinterCardOverrides,
            printerCommandsRepositoryProvider.overrideWithValue(commands),
          ],
          [printerCardLayoutOverride(layout), amsViewOverride(view), ...extra],
        ),
        child: plApp(
          Scaffold(
            body: SingleChildScrollView(
              child: PrinterCard(
                item: item ?? _x2d(state: state, connected: connected),
              ),
            ),
          ),
          // Inside the text scaling, which copies the ambient data it is given.
          builder: (context, child) => textScaled(scale)(
            context,
            Builder(
              builder: (inner) => MediaQuery(
                data: MediaQuery.of(
                  inner,
                ).copyWith(disableAnimations: reduceMotion),
                child: child!,
              ),
            ),
          ),
        ),
      ),
    );
    // A running print has an indeterminate bar while it prepares, which never
    // settles. [settled] false leaves the frame the update just built, for a
    // test of what moves.
    if (settled) await settle(tester);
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

  group('the firmware and hours line', () {
    testWidgets('is one line of one size, level along its middle', (
      tester,
    ) async {
      await pump(
        tester,
        extra: [
          printerTotalPrintHoursProvider.overrideWith((ref, id) => 413.0),
          printerFirmwareProvider.overrideWith(
            (ref, id) =>
                const FirmwareUpdateInfo(currentVersion: '01.08.02.00'),
          ),
        ],
      );

      final firmware = find.text('01.08.02.00');
      final hours = find.text(pl.maintenanceTotalHours(413));
      expect(
        tester.getCenter(firmware).dy,
        closeTo(tester.getCenter(hours).dy, 0.5),
        reason: 'the two texts share a middle line',
      );
      expect(
        tester.getRect(firmware).height,
        closeTo(tester.getRect(hours).height, 0.5),
        reason: 'and are as tall as each other',
      );
      expect(
        tester.getRect(firmware).left,
        closeTo(tester.getRect(_named('_IconSquare')).left, 0.5),
      );
    });
  });

  group('a firmware update', () {
    const update = FirmwareUpdateInfo(
      currentVersion: '01.07.01.00',
      latestVersion: '01.07.02.00',
      updateAvailable: true,
    );
    final overrides = [
      printerFirmwareProvider.overrideWith((ref, id) => update),
    ];

    testWidgets('is an icon beside the current version on the dense card, not '
        'the new version as text', (tester) async {
      await pump(tester, extra: overrides);

      expect(find.text('01.07.01.00'), findsOneWidget);
      expect(find.textContaining('01.07.02.00'), findsNothing);
      expect(find.textContaining('→'), findsNothing);
      expect(find.byIcon(Icons.system_update), findsOneWidget);
    });

    testWidgets('is still told in words to a reader and in the tooltip', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester, extra: overrides);

      expect(
        find.bySemanticsLabel(
          RegExp(RegExp.escape(pl.firmwareUpdateAvailable('01.07.02.00'))),
        ),
        findsWidgets,
      );
      handle.dispose();
    });

    testWidgets('keeps the arrow and the new version on the standard card', (
      tester,
    ) async {
      await pump(tester, extra: overrides, layout: PrinterCardLayout.standard);

      expect(find.text('01.07.01.00 → 01.07.02.00'), findsOneWidget);
    });
  });

  group('the filament quick look', () {
    Finder button() => byLogId('printer.ams_quick_look');
    Finder popup() => byLogId('sheet.ams_quick_look');
    Finder rows() => find.descendant(
      of: popup(),
      matching: find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == '_FilamentRow',
      ),
    );

    for (final view in [AmsView.tiles, AmsView.short]) {
      testWidgets('is one button in the unit header of ${view.name}, on both '
          'cards', (tester) async {
        for (final layout in PrinterCardLayout.values) {
          await tester.pumpWidget(const SizedBox());
          await pump(tester, view: view, layout: layout);
          if (layout == PrinterCardLayout.standard) {
            await tester.tap(find.text(pl.detailsShow));
            await settle(tester);
          }

          expect(button(), findsOneWidget, reason: '${view.name} $layout');
        }
      });
    }

    testWidgets('is not there where the list is already shown', (tester) async {
      await pump(tester, view: AmsView.list);

      expect(button(), findsNothing);
    });

    testWidgets('is a 48 dp target with no outline or fill', (tester) async {
      await pump(tester);

      expect(tester.getSize(button()).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(button()).height, greaterThanOrEqualTo(48));
      final style = tester
          .widget<IconButton>(
            find.descendant(of: button(), matching: find.byType(IconButton)),
          )
          .style!;
      expect(style.side?.resolve({}), isNull);
      expect(style.backgroundColor?.resolve({}), isNull);
    });

    testWidgets('opens the detailed list of this printer, with its name', (
      tester,
    ) async {
      await pump(tester);

      await tester.tap(button());
      await settle(tester);

      expect(popup(), findsOneWidget);
      expect(rows(), findsWidgets);
      expect(
        find.descendant(
          of: popup(),
          matching: find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == '_CompactSlotTile',
          ),
        ),
        findsNothing,
      );
      expect(
        find.descendant(of: popup(), matching: find.text('X2D Workshop')),
        findsOneWidget,
      );
    });

    testWidgets('takes nearly the whole screen', (tester) async {
      await pump(tester, size: const Size(411, 900));

      await tester.tap(button());
      await settle(tester);

      final box = tester.getRect(
        find.descendant(of: popup(), matching: find.byType(Material)).first,
      );
      expect(box.height, greaterThan(900 * 0.85));
      expect(box.width, greaterThan(411 * 0.9));
    });

    testWidgets('says there is nothing to show when the printer loses its '
        'AMS while it is open', (tester) async {
      final handle = _LiveHandle();
      final opened = _x2d();
      await pump(
        tester,
        size: const Size(411, 900),
        extra: [
          printerStatusesProvider.overrideWith(
            () => _Live({1: opened.status!}, handle),
          ),
        ],
      );
      await tester.tap(button());
      await settle(tester);

      handle.put(
        PrinterStatus.fromJson(
          _x2dData(
            patch: {'ams': const <Object?>[], 'vt_tray': const <Object?>[]},
          ),
        ),
      );
      await settle(tester);

      expect(rows(), findsNothing);
      expect(
        find.descendant(
          of: popup(),
          matching: find.text(pl.sliceLoadedNothing),
        ),
        findsOneWidget,
      );
    });

    testWidgets('closes by the X, by Back and by a tap on the scrim', (
      tester,
    ) async {
      await pump(tester, size: const Size(411, 900));

      Future<void> open() async {
        await tester.tap(button());
        await settle(tester);
        expect(popup(), findsOneWidget);
      }

      await open();
      await tester.tap(byLogId('ams_quick_look.close'));
      await settle(tester);
      expect(popup(), findsNothing);

      await open();
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(popup(), findsNothing);

      await open();
      await tester.tapAt(const Offset(2, 450));
      await settle(tester);
      expect(popup(), findsNothing);
    });

    testWidgets(
      'the X is a 48 dp target in the corner and named for a reader',
      (tester) async {
        final handle = tester.ensureSemantics();
        await pump(tester, size: const Size(411, 900));
        await tester.tap(button());
        await settle(tester);

        final x = tester.getRect(byLogId('ams_quick_look.close'));
        final box = tester.getRect(
          find.descendant(of: popup(), matching: find.byType(Material)).first,
        );
        expect(x.width, greaterThanOrEqualTo(48));
        expect(x.height, greaterThanOrEqualTo(48));
        expect(box.right - x.right, lessThan(16));
        expect(x.top - box.top, lessThan(16));
        expect(
          find.bySemanticsLabel(
            MaterialLocalizations.of(
              tester.element(byLogId('ams_quick_look.close')),
            ).closeButtonTooltip,
          ),
          findsWidgets,
        );
        handle.dispose();
      },
    );

    testWidgets('follows the printer while it is open', (tester) async {
      final handle = _LiveHandle();
      final opened = _x2d();
      await pump(
        tester,
        size: const Size(411, 900),
        extra: [
          printerStatusesProvider.overrideWith(
            () => _Live({1: opened.status!}, handle),
          ),
        ],
      );
      await tester.tap(button());
      await settle(tester);
      final before = rows().evaluate().length;

      handle.put(
        PrinterStatus.fromJson(_x2dData(patch: {'vt_tray': const <Object?>[]})),
      );
      await settle(tester);

      expect(rows().evaluate().length, lessThan(before));
    });

    testWidgets('says so when the printer goes away while it is open', (
      tester,
    ) async {
      final handle = _LiveHandle();
      final opened = _x2d();
      await pump(
        tester,
        size: const Size(411, 900),
        extra: [
          printerStatusesProvider.overrideWith(
            () => _Live({1: opened.status!}, handle),
          ),
        ],
      );
      await tester.tap(button());
      await settle(tester);

      handle.put(PrinterStatus.fromJson(_x2dData(connected: false)));
      await settle(tester);

      expect(rows(), findsNothing);
      expect(
        find.descendant(of: popup(), matching: find.text(pl.statusOffline)),
        findsOneWidget,
      );
    });

    for (final scale in testTextScales) {
      testWidgets('lays out at text ${(scale * 100).round()} %', (
        tester,
      ) async {
        await pump(tester, size: const Size(411, 900), scale: scale);

        await tester.tap(button());
        await settle(tester);

        expect(tester.takeException(), isNull);
        expect(rows(), findsWidgets);
      });
    }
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

  group('the progress ring', () {
    testWidgets('starts at the top centre and runs counterclockwise', (
      tester,
    ) async {
      await pump(
        tester,
        item: _x2d(state: 'RUNNING', patch: {'progress': 30}),
      );
      final painter = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((c) => c.foregroundPainter)
          .whereType<CustomPainter>()
          .firstWhere((p) => p.runtimeType.toString() == '_ProgressRing');

      // The glyph square is 36 dp; the ring stands 3 dp off it, so on a canvas
      // padded by 10 its line runs at 7 (left, top) and 49 (right).
      const side = 36.0;
      const pad = 10.0;
      const size = 56;
      final bytes = (await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder)..translate(pad, pad);
        painter.paint(canvas, const Size(side, side));
        final image = await recorder.endRecording().toImage(size, size);
        return image.toByteData();
      }))!;
      bool inked(int x, int y) => bytes.getUint8((y * size + x) * 4 + 3) > 128;

      expect(inked(28, 7), isTrue, reason: 'the top centre is where it starts');
      expect(
        inked(7, 28),
        isTrue,
        reason: 'the left edge is next, so it runs counterclockwise',
      );
      expect(
        inked(49, 28),
        isFalse,
        reason: 'the right edge is where a clockwise ring would be',
      );
    });
  });

  group('what moves when the printer reports something new', () {
    PrinterWithStatus printing(
      int percent, {
      int remaining = 109,
      int layer = 16,
    }) => _x2d(
      state: 'RUNNING',
      patch: {
        'progress': percent.toDouble(),
        'remaining_time': remaining,
        'layer_num': layer,
        'total_layers': 183,
      },
    );

    /// Which characters of the one text showing [text] are held back for the
    /// roll to draw (the rest are the real text, standing still).
    List<bool> rolling(WidgetTester tester, String text) {
      final span = tester.widget<Text>(find.text(text)).textSpan as TextSpan;
      return [
        for (final c in span.children!.cast<TextSpan>())
          c.style?.color == const Color(0x00000000),
      ];
    }

    /// The fraction the glyph's progress ring is drawn at right now.
    double? ringNow(WidgetTester tester) {
      for (final e in find.byType(CustomPaint).evaluate()) {
        final painter = (e.widget as CustomPaint).foregroundPainter;
        if (painter.runtimeType.toString() == '_ProgressRing') {
          return (painter as dynamic).fraction as double;
        }
      }
      return null;
    }

    testWidgets('34% becoming 35% moves one digit, not the whole text', (
      tester,
    ) async {
      await pump(tester, item: printing(34));
      await pump(tester, item: printing(35), settled: false);
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('35%'), findsOneWidget);
      expect(rolling(tester, '35%'), [false, true, false]);

      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.text('35%')).data, '35%');
    });

    testWidgets('the layer count moves only the digit that changed', (
      tester,
    ) async {
      await pump(tester, item: printing(34, layer: 126));
      await pump(tester, item: printing(35, layer: 127), settled: false);
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('127/183'), findsOneWidget);
      expect(rolling(tester, '127/183'), [
        false,
        false,
        true,
        false,
        false,
        false,
        false,
      ]);
      await tester.pumpAndSettle();
    });

    testWidgets('the time left moves its last digit and the clock its own', (
      tester,
    ) async {
      final before = pl.remaining(formatMinutes(pl, 109));
      final after = pl.remaining(formatMinutes(pl, 108));
      await pump(tester, item: printing(34));
      expect(find.text(before), findsOneWidget);
      await pump(tester, item: printing(35, remaining: 108), settled: false);
      await tester.pump(const Duration(milliseconds: 100));

      final held = rolling(tester, after);
      expect(held.where((h) => h), hasLength(1));
      expect(held[after.indexOf('8')], isTrue);
      await tester.pumpAndSettle();
    });

    testWidgets('the ring follows the progress instead of jumping to it', (
      tester,
    ) async {
      await pump(tester, item: printing(30));
      expect(ringNow(tester), closeTo(0.30, 1e-9));
      await pump(tester, item: printing(40), settled: false);
      await tester.pump(const Duration(milliseconds: 150));

      expect(ringNow(tester), inExclusiveRange(0.30, 0.40));
      await tester.pumpAndSettle();
      expect(ringNow(tester), closeTo(0.40, 1e-9));
    });

    testWidgets('the ring grows away when the print ends', (tester) async {
      await pump(tester, item: printing(60));
      await pump(tester, state: 'IDLE', settled: false);
      await tester.pump(const Duration(milliseconds: 150));

      expect(ringNow(tester), inExclusiveRange(0.0, 0.60));
      await tester.pumpAndSettle();
      expect(ringNow(tester), isNull);
    });

    testWidgets('a printer going from ready to failed changes colour in '
        'between', (tester) async {
      Color tile() =>
          (tester
                      .widget<DecoratedBox>(
                        find
                            .descendant(
                              of: _named('_IconSquare'),
                              matching: find.byType(DecoratedBox),
                            )
                            .first,
                      )
                      .decoration
                  as BoxDecoration)
              .color!;

      await pump(tester);
      final ready = tile();
      await pump(tester, state: 'FAILED', settled: false);
      await tester.pump(const Duration(milliseconds: 150));
      final between = tile();
      await tester.pumpAndSettle();
      final failed = tile();

      expect(failed, isNot(ready));
      expect(between, isNot(ready));
      expect(between, isNot(failed));
    });

    testWidgets('a screen reader hears the new value once and never the old '
        'one', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, item: printing(34));
      await pump(tester, item: printing(35), settled: false);
      await tester.pump(const Duration(milliseconds: 100));

      final label = tester.getSemantics(find.text('35%')).label;
      expect(label, contains('35%'));
      expect(label, isNot(contains('34%')));
      await tester.pumpAndSettle();
      handle.dispose();
    });

    testWidgets('with animations off everything is where it is going '
        'at once', (tester) async {
      await pump(tester, item: printing(34), reduceMotion: true);
      await pump(
        tester,
        item: printing(35),
        settled: false,
        reduceMotion: true,
      );
      await tester.pump();

      expect(tester.widget<Text>(find.text('35%')).data, '35%');
      expect(ringNow(tester), closeTo(0.35, 1e-9));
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

    testWidgets('follow the app setting: tiles keep the colour name', (
      tester,
    ) async {
      await pump(tester, view: AmsView.tiles);
      final tiles = tester.getSize(_named('_CompactSlotTile').first).height;
      await tester.pumpWidget(const SizedBox());
      await pump(tester, view: AmsView.short);

      expect(
        tester.getSize(_named('_CompactSlotTile').first).height,
        lessThan(tiles),
      );
    });

    testWidgets('the list stays the detailed list, as chosen', (tester) async {
      await pump(tester, view: AmsView.list);

      expect(_named('_FilamentRow'), findsWidgets);
      expect(_named('_CompactSlotTile'), findsNothing);
    });

    testWidgets('are short tiles when that is the setting', (tester) async {
      await pump(tester);

      expect(_named('_FilamentRow'), findsNothing);
      expect(_named('_CompactSlotTile'), findsWidgets);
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
          view: AmsView.tiles,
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

    testWidgets('keep the percent, the grams line and a 48 dp target', (
      tester,
    ) async {
      await pump(tester);

      // The fourth slot of the fixture has a reading. A tile is its material,
      // the slot's pill, the percent and the grams line (blank without a spool's
      // weight, which the fixtures do not carry, so what this proves is that the
      // line is laid out; the text on it is the standard tile's own).
      final tile = _named('_CompactSlotTile').at(3);
      final texts = [
        for (final e
            in find
                .descendant(of: tile, matching: find.byType(Text))
                .evaluate())
          (e.widget as Text).data,
      ];
      expect(texts, hasLength(4));
      expect(texts, contains('66%'));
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

    for (final scale in testTextScales) {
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

      Finder icon(IconData data) => find.descendant(
        of: byLogId('controls.light'),
        matching: find.byIcon(data),
      );
      // The fixture's light is on, and the icon says so.
      expect(icon(Icons.lightbulb), findsOneWidget);
      expect(icon(Icons.lightbulb_outline), findsNothing);

      await tester.tap(byLogId('controls.light'));
      await tester.pump();

      // So a tap puts it off.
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

    testWidgets('a session that may not control keeps fans, files and camera', (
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
      expect(byLogId('printer.fans'), findsOneWidget);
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

    testWidgets('the bar shares the column beside the cover, under the name', (
      tester,
    ) async {
      await pump(tester, state: 'RUNNING');

      final cover = tester.getRect(_named('_CoverThumbnail'));
      final bar = tester.getRect(_named('_PrintProgressBar'));
      final stop = tester.getRect(byLogId('controls.stop'));
      final name = tester.getRect(
        find.descendant(
          of: _named('_DensePrintStrip'),
          matching: find.textContaining('Drawer_fronts'),
        ),
      );
      expect(name.left, greaterThan(cover.right));
      expect(bar.top, greaterThanOrEqualTo(name.bottom));
      expect(bar.left, greaterThan(cover.right));
      expect(bar.right, lessThan(stop.left));
      // In the top row, level with the buttons, not in a row of its own.
      expect(bar.center.dy, lessThan(stop.bottom));
    });

    testWidgets('moves the buttons under the figures at a large text size', (
      tester,
    ) async {
      await pump(tester, state: 'RUNNING', scale: testTextScales.last);

      expect(tester.takeException(), isNull);
      final stop = tester.getRect(byLogId('controls.stop'));
      final cover = tester.getRect(_named('_CoverThumbnail'));
      expect(stop.right, lessThanOrEqualTo(411));
      expect(stop.size.shortestSide, greaterThanOrEqualTo(48));
      // Under the cover row, not beside it.
      expect(stop.top, greaterThanOrEqualTo(cover.bottom));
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

  group('the AI verdict', () {
    final demo = _demoX1c;
    Override verdict(AiDetectionClass cls) => aiDetectionOverride(
      AiDetectionStatus(enabled: true, perPrinter: {1: AiDetection(cls: cls)}),
    );

    testWidgets('is a badge on the cover, not an item under the bar', (
      tester,
    ) async {
      await pump(tester, item: demo(), extra: [verdict(AiDetectionClass.safe)]);

      expect(find.text(pl.aiDetectionSafe), findsNothing);
      final cover = tester.getRect(_named('_CoverThumbnail'));
      final badge = tester.getRect(_named('_AiBadge'));
      expect(badge.center.dx, greaterThan(cover.center.dx));
      expect(badge.center.dy, greaterThan(cover.center.dy));
      expect(cover.overlaps(badge), isTrue);
    });

    testWidgets('is still said to a reader, with its whole sentence', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      const detection = AiDetection(cls: AiDetectionClass.failure, score: 0.9);
      await pump(
        tester,
        item: demo(),
        extra: [
          aiDetectionOverride(
            const AiDetectionStatus(enabled: true, perPrinter: {1: detection}),
          ),
        ],
      );

      // Not the bare word: the sentence the standard card's item says.
      expect(
        find.bySemanticsLabel(
          RegExp(RegExp.escape(aiDetectionSentence(pl, detection))),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets(
      'warning, failure and "not checking" have an icon of their own, '
      'not only a colour',
      (tester) async {
        final icons = <AiDetectionClass, IconData?>{};
        for (final cls in [
          AiDetectionClass.safe,
          AiDetectionClass.warning,
          AiDetectionClass.failure,
          AiDetectionClass.error,
        ]) {
          await tester.pumpWidget(const SizedBox());
          await pump(tester, item: demo(), extra: [verdict(cls)]);
          icons[cls] = tester
              .widget<Icon>(
                find.descendant(
                  of: _named('_AiBadge'),
                  matching: find.byType(Icon),
                ),
              )
              .icon;
        }
        expect(icons.values.toSet(), hasLength(4));
      },
    );

    for (final layout in PrinterCardLayout.values) {
      testWidgets('a pause for the camera opens the way out of it, '
          '${layout.name}', (tester) async {
        final item = _pausedDetection();
        await pump(
          tester,
          item: item,
          layout: layout,
          extra: [
            verdict(AiDetectionClass.paused),
            fixedDashboardOverride(DashboardState(printers: [item])),
            printerStatusesProvider.overrideWith(
              () => FixedStatuses({1: item.status!}),
            ),
          ],
        );
        expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
        expect(find.text(pl.aiDetectionStarting), findsNothing);
        await tester.tap(byLogId('detection.paused'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(byLogId('detection.switch_back'), findsOneWidget);
      });
    }

    testWidgets('sits inside the bounds of its own stack, so every edge of it '
        'can be tapped', (tester) async {
      await pump(tester, item: demo(), extra: [verdict(AiDetectionClass.safe)]);

      final badge = tester.getRect(_named('_AiBadge'));
      final stack = tester.getRect(
        find
            .ancestor(of: _named('_AiBadge'), matching: find.byType(Stack))
            .first,
      );
      expect(stack.contains(badge.topLeft), isTrue);
      expect(
        stack.contains(badge.bottomRight - const Offset(0.5, 0.5)),
        isTrue,
      );
    });

    for (final (cls, ink) in <(AiDetectionClass, Color Function(DashTokens))>[
      (AiDetectionClass.safe, (t) => t.accentGreenInk),
      (AiDetectionClass.warning, (t) => t.warningInk),
      (AiDetectionClass.failure, (t) => t.dangerInk),
    ]) {
      testWidgets('${cls.name} is drawn in its own colour', (tester) async {
        await pump(tester, item: demo(), extra: [verdict(cls)]);

        final icon = tester.widget<Icon>(
          find.descendant(of: _named('_AiBadge'), matching: find.byType(Icon)),
        );
        expect(
          icon.color,
          ink(DashTokens.of(tester.element(_named('_AiBadge')))),
        );
      });
    }

    testWidgets('can be read by a tap anywhere on the cover\'s corner, a 48 dp '
        'target', (tester) async {
      await pump(tester, item: demo(), extra: [verdict(AiDetectionClass.safe)]);

      expect(
        tester.getSize(_named('_AiBadge')).shortestSide,
        greaterThanOrEqualTo(48),
      );
      // On the cover, away from the 24 dp circle in its corner.
      final cover = tester.getRect(_named('_CoverThumbnail'));
      await tester.tapAt(cover.center);
      await tester.pump();

      expect(
        find.text(
          aiDetectionSentence(
            pl,
            const AiDetection(cls: AiDetectionClass.safe),
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('no entry, no badge', (tester) async {
      await pump(tester, item: demo());

      expect(_named('_AiBadge'), findsOneWidget);
      expect(
        find.descendant(of: _named('_AiBadge'), matching: find.byType(Icon)),
        findsNothing,
      );
    });

    testWidgets('takes the strip to two lines of figures: 130 dp at most', (
      tester,
    ) async {
      await pump(tester, item: demo(), extra: [verdict(AiDetectionClass.safe)]);

      // With the verdict as a fifth item the strip was 181 dp.
      expect(
        tester.getSize(_named('_DensePrintStrip')).height,
        lessThanOrEqualTo(130),
      );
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

    testWidgets('keeps the setpoint on the dense card, as the three of a '
        'nozzle, bed and chamber do', (tester) async {
      await pump(tester, item: p1s);

      expect(
        find.descendant(
          of: byLogId('printer.panda_breath'),
          matching: find.text('45°'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the standard card has them in one row too, with the '
        'setpoints the dense tile drops', (tester) async {
      await pump(tester, item: p1s, layout: PrinterCardLayout.standard);

      final ids = [
        'printer.temperature_nozzle',
        'printer.temperature_bed',
        'printer.panda_breath',
      ];
      expect({
        for (final id in ids) tester.getRect(byLogId(id)).top,
      }, hasLength(1));
      expect(tester.takeException(), isNull);
      // The heater's own target, which a printer with a Panda Breath was
      // already shown two columns wide to keep.
      expect(
        find.descendant(
          of: byLogId('printer.panda_breath'),
          matching: find.text('45°'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the standard card falls back to its grid where three do not '
        'fit', (tester) async {
      await pump(
        tester,
        item: p1s,
        layout: PrinterCardLayout.standard,
        scale: testTextScales.last,
        size: const Size(320, 2400),
      );

      expect(tester.takeException(), isNull);
      final nozzle = tester.getRect(byLogId('printer.temperature_nozzle'));
      final panda = tester.getRect(byLogId('printer.panda_breath'));
      expect(panda.top, greaterThan(nozzle.top));
    });

    testWidgets('falls back to the grid where three do not fit', (
      tester,
    ) async {
      // The narrowest phone and the largest text: three digits do not fit.
      await pump(
        tester,
        item: p1s,
        scale: testTextScales.last,
        size: const Size(320, 2400),
      );

      expect(tester.takeException(), isNull);
      final nozzle = tester.getRect(byLogId('printer.temperature_nozzle'));
      final panda = tester.getRect(byLogId('printer.panda_breath'));
      expect(panda.top, greaterThan(nozzle.top));
    });
  });

  group('what the review of the first version found', () {
    testWidgets('the fans sheet follows the live status, not the one it was '
        'opened with', (tester) async {
      final handle = _LiveHandle();
      final opened = _x2d();
      await pump(
        tester,
        extra: [
          printerStatusesProvider.overrideWith(
            () => _Live({1: opened.status!}, handle),
          ),
        ],
      );
      await tester.tap(byLogId('printer.fans'));
      await settle(tester);
      expect(find.text('40%'), findsOneWidget);

      handle.put(
        PrinterStatus.fromJson(_x2dData(patch: {'big_fan1_speed': 99})),
      );
      await settle(tester);

      expect(find.text('99%'), findsOneWidget);
      expect(find.text('40%'), findsNothing);
    });

    testWidgets('the light tool says to a reader whether it is on', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester);

      // The fixture's light is on.
      final node = tester.getSemantics(byLogId('controls.light'));
      expect(
        node.getSemanticsData().flagsCollection.isToggled,
        Tristate.isTrue,
      );
      handle.dispose();
    });

    testWidgets('the fans sheet of a printer that went away says so, not '
        'nothing', (tester) async {
      final handle = _LiveHandle();
      final opened = _x2d();
      await pump(
        tester,
        extra: [
          printerStatusesProvider.overrideWith(
            () => _Live({1: opened.status!}, handle),
          ),
        ],
      );
      await tester.tap(byLogId('printer.fans'));
      await settle(tester);

      handle.put(
        PrinterStatus.fromJson(
          _x2dData(connected: false, patch: {'big_fan1_speed': null}),
        ),
      );
      await settle(tester);

      expect(
        find.descendant(
          of: byLogId('sheet.fans'),
          matching: find.text(pl.statusOffline),
        ),
        findsOneWidget,
      );
    });

    testWidgets('an idle printer for a session that may not control says so', (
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

      expect(find.text(pl.ctrlForbidden), findsOneWidget);
    });

    // With a chamber sensor the Panda Breath is the fourth tile, the dense row's
    // own case; without one it is the third of the standard row.
    for (final (label, temps, dense) in [
      ('three tiles', <String, double>{'nozzle': 24, 'bed': 23}, false),
      (
        'four tiles',
        <String, double>{'nozzle': 24, 'bed': 23, 'chamber': 25},
        true,
      ),
    ]) {
      testWidgets('an offline Panda Breath keeps its cloud and its name in '
          'the row of $label', (tester) async {
        final handle = tester.ensureSemantics();
        final p1s = PrinterWithStatus(
          printer: const Printer(id: 2, name: 'P1S', model: 'P1S'),
          status: PrinterStatus(
            id: 2,
            model: 'P1S',
            connected: true,
            state: 'IDLE',
            temperatures: temps,
            pandaBreath: const PandaBreathState(
              deviceId: 'pb-1',
              online: false,
            ),
          ),
        );
        await pump(tester, item: p1s);

        expect(find.byIcon(Icons.cloud_off), findsOneWidget);
        expect(
          tester.getSemantics(find.byIcon(Icons.cloud_off)).label,
          contains(pl.pandaBreathOffline),
        );
        expect(
          _named('_TempTileFace')
              .evaluate()
              .where((e) => (e.widget as dynamic).dense == true)
              .isNotEmpty,
          dense,
          reason: 'which of the two rows drew it',
        );
        handle.dispose();
      });
    }

    testWidgets('a sensor with no drawing keeps its name in the row', (
      tester,
    ) async {
      await pump(
        tester,
        item: _x2d(
          patch: {
            'temperatures': {
              'nozzle': 24,
              'bed': 23,
              'chamber': 30,
              'wibble': 31,
            },
          },
        ),
      );

      expect(find.text('WIBBLE'), findsOneWidget);
    });

    int denseFaces(WidgetTester tester) => _named(
      '_TempTileFace',
    ).evaluate().where((e) => (e.widget as dynamic).dense == true).length;

    testWidgets('nozzle, bed and chamber keep the standard row, with their '
        'setpoints', (tester) async {
      // One nozzle, as an X1C is: the X2D fixture has two, which is no row.
      await pump(
        tester,
        item: PrinterWithStatus(
          printer: const Printer(id: 2, name: 'X1C', model: 'X1C'),
          status: PrinterStatus(
            id: 2,
            model: 'X1C',
            connected: true,
            state: 'IDLE',
            temperatures: const {
              'nozzle': 220,
              'nozzle_target': 250,
              'bed': 60,
              'bed_target': 60,
              'chamber': 35,
            },
          ),
        ),
      );

      expect(denseFaces(tester), 0);
      expect(find.text('250°'), findsOneWidget);
      expect(
        {
          for (final id in [
            'printer.temperature_nozzle',
            'printer.temperature_bed',
            'printer.temperature_chamber',
          ])
            tester.getRect(byLogId(id)).top,
        },
        hasLength(1),
        reason: 'one row of three',
      );
    });

    testWidgets('a printer with no AMS and no spools has no filament block, '
        'and no gap where it would be', (tester) async {
      final bare = PrinterWithStatus(
        printer: const Printer(id: 2, name: 'P1S', model: 'P1S'),
        status: const PrinterStatus(
          id: 2,
          model: 'P1S',
          connected: true,
          state: 'IDLE',
          temperatures: {'nozzle': 24, 'bed': 23, 'chamber': 25},
        ),
      );
      await pump(tester, item: bare);

      expect(tester.getSize(_named('_DetailsPanel')).height, 0);
    });

    testWidgets('four tiles are the dense row', (tester) async {
      await pump(tester);

      expect(denseFaces(tester), 4);
    });

    testWidgets('a few tools sit together at the start, not at the two edges', (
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

      final lefts = [
        for (final id in ['printer.fans', 'printer.files', 'printer.camera'])
          tester.getRect(byLogId(id)).left,
      ]..sort();
      expect(lefts[1] - lefts[0], closeTo(48 + 8, 0.5));
      expect(lefts[2] - lefts[1], closeTo(48 + 8, 0.5));
    });

    testWidgets('a card with no readings and no plug has no empty line at its '
        'foot', (tester) async {
      await pump(
        tester,
        item: _x2d(patch: {'wifi_signal': null, 'door_open': null}),
      );

      expect(tester.getSize(_named('_DenseFooter')).height, 0);
      final card = tester.getRect(find.byType(PrinterCard));
      final filament = tester.getRect(_named('_DetailsPanel'));
      // The card's padding, its border and the shell's margin, and nothing of a
      // gap: with the footer's gap it would be 12 dp more.
      expect(card.bottom - filament.bottom, lessThan(27));
    });
  });

  group('the plug button\'s power draw', () {
    // The reading inside the pill, whichever widget draws it.
    Text reading(WidgetTester tester, int watts) => tester.widget<Text>(
      find.descendant(
        of: _named('_PlugPill'),
        matching: find.text(pl.powerWatts(watts)),
      ),
    );

    Future<void> pumpMoving(WidgetTester tester, {bool reduceMotion = false}) =>
        pump(
          tester,
          reduceMotion: reduceMotion,
          extra: [smartPlugsProvider.overrideWith(_MovingPlug.new)],
        );

    testWidgets('rolls the digits that changed and settles to a plain text', (
      tester,
    ) async {
      await pumpMoving(tester);
      expect(reading(tester, 42).textSpan, isNull);

      _MovingPlug.current!.put(47);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(reading(tester, 47).textSpan, isA<TextSpan>());
      await tester.pumpAndSettle();
      expect(reading(tester, 47).data, isNotNull);
    });

    testWidgets('is a plain text where animations are off', (tester) async {
      await pumpMoving(tester, reduceMotion: true);

      _MovingPlug.current!.put(47);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(reading(tester, 47).data, isNotNull);
    });

    testWidgets('is not rolled by a poll that brings the same reading', (
      tester,
    ) async {
      await pumpMoving(tester);

      _MovingPlug.current!.put(42);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(reading(tester, 42).data, isNotNull);
    });
  });

  group('the plug button', () {
    Future<void> pumpPlug(
      WidgetTester tester, {
      String state = 'IDLE',
      double scale = 1,
      Size size = const Size(411, 2400),
      SmartPlugsNotifier Function()? plug,
    }) => pump(
      tester,
      state: state,
      scale: scale,
      size: size,
      extra: [smartPlugsProvider.overrideWith(plug ?? _FixedPlug.new)],
    );

    SemanticsData data(WidgetTester tester) =>
        tester.getSemantics(_named('_PlugPill')).getSemanticsData();

    testWidgets('is a button a reader can switch while the printer is idle', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpPlug(tester);

      expect(data(tester).flagsCollection.isButton, isTrue);
      expect(data(tester).flagsCollection.isEnabled, Tristate.isTrue);
      handle.dispose();
    });

    testWidgets('can be activated by a reader, and says so', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpPlug(tester);

      expect(data(tester).hasAction(SemanticsAction.tap), isTrue);
      handle.dispose();
    });

    testWidgets('keeps its power draw readable while it is locked', (
      tester,
    ) async {
      await pumpPlug(tester, state: 'RUNNING');

      final text = tester.widget<Text>(
        find.descendant(
          of: _named('_PlugPill'),
          matching: find.text(pl.powerWatts(42)),
        ),
      );
      expect(text.style!.color!.a, 1);
    });

    testWidgets('is disabled, to the eye and to a reader, while printing', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpPlug(tester, state: 'RUNNING');

      expect(data(tester).flagsCollection.isEnabled, Tristate.isFalse);
      final icon = tester.widget<Icon>(
        find.descendant(of: _named('_PlugPill'), matching: find.byType(Icon)),
      );
      // Dimmed, not the full colour of a plug that can be switched.
      expect(icon.color!.a, lessThan(1));
      handle.dispose();
    });

    testWidgets('has an error border when the plug cannot be reached', (
      tester,
    ) async {
      await pumpPlug(tester, plug: _UnreachablePlug.new);

      final material = tester.widget<Material>(
        find
            .descendant(
              of: _named('_PlugPill'),
              matching: find.byType(Material),
            )
            .first,
      );
      final error = Theme.of(
        tester.element(_named('_PlugPill')),
      ).colorScheme.error;
      expect(
        (material.shape! as RoundedRectangleBorder).side.color.toARGB32() &
            0xFFFFFF,
        error.toARGB32() & 0xFFFFFF,
      );
    });

    testWidgets('goes under the readings at a large text size on a narrow '
        'phone', (tester) async {
      await pumpPlug(
        tester,
        scale: testTextScales.last,
        size: const Size(360, 2400),
      );

      expect(tester.takeException(), isNull);
      final plug = tester.getRect(byLogId('printer.smart_plug'));
      final readings = tester.getRect(find.textContaining('-59 dBm'));
      expect(plug.top, greaterThanOrEqualTo(readings.bottom));
      expect(plug.right, lessThanOrEqualTo(360));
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

  group('what the third review found', () {
    /// A card whose frame can be swapped under it, so the offline debounce sees
    /// the printer drop.
    Future<ValueNotifier<PrinterWithStatus>> pumpSwap(
      WidgetTester tester,
      PrinterWithStatus first,
    ) async {
      final item = ValueNotifier<PrinterWithStatus>(first);
      addTearDown(item.dispose);
      useLogicalWindow(tester, const Size(411, 2400));
      await tester.pumpWidget(
        ProviderScope(
          retry: neverRetry,
          overrides: layerOverrides(
            [
              fakeServerProfileOverride(),
              inventoryBackendOverride(),
              mediaAuthOverride(),
              ...inertPrinterCardOverrides,
            ],
            [printerCardLayoutOverride(PrinterCardLayout.dense)],
          ),
          child: plApp(
            Scaffold(
              body: SingleChildScrollView(
                child: ValueListenableBuilder<PrinterWithStatus>(
                  valueListenable: item,
                  builder: (_, it, _) => PrinterCard(
                    key: const ValueKey('card'),
                    item: it,
                    inTouchSince: clock.now().subtract(
                      const Duration(hours: 1),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await settle(tester);
      return item;
    }

    testWidgets('a printer that drops inside the grace window greys its glyph '
        'and loses its fans button', (tester) async {
      final item = await pumpSwap(tester, _x2d(state: 'RUNNING'));
      expect(byLogId('printer.fans'), findsOneWidget);

      item.value = _x2d(state: 'RUNNING', connected: false);
      await tester.pump();

      // Still the dense card (the debounce has not run out) ...
      expect(find.text(pl.statusOffline), findsNothing);
      final square = _named('_IconSquare').evaluate().first.widget as dynamic;
      // ... but its glyph is the only status it has, and it says offline.
      expect(square.offline, isTrue);
      expect(byLogId('printer.fans'), findsNothing);
      await tester.pump(const Duration(seconds: 16));
    });

    testWidgets('six tools on a card too narrow for one row sit together, not '
        'at its two edges', (tester) async {
      await pump(tester, state: 'RUNNING', size: const Size(300, 2400));

      final ids = [
        'controls.light',
        'printer.fans',
        'controls.speed',
        'printer.files',
        'printer.camera',
        'printer.skip_objects',
      ];
      final rects = [for (final id in ids) tester.getRect(byLogId(id))];
      final rows = <double, List<Rect>>{};
      for (final r in rects) {
        rows.putIfAbsent(r.top, () => []).add(r);
      }
      expect(rows.length, greaterThan(1), reason: 'it did not fit one row');
      for (final row in rows.values) {
        row.sort((a, b) => a.left.compareTo(b.left));
        for (var i = 1; i < row.length; i++) {
          expect(
            row[i].left - row[i - 1].right,
            DashSpace.sm,
            reason: 'neighbours are one gap apart in every row',
          );
        }
      }
    });

    group('the plug button says why it is dead', () {
      String tip(WidgetTester tester) =>
          (_named('_PlugPill').evaluate().first.widget as dynamic).tooltip
              as String;

      Future<void> pumpPlug(
        WidgetTester tester,
        SmartPlugsNotifier Function() plug, {
        String state = 'IDLE',
      }) => pump(
        tester,
        state: state,
        extra: [smartPlugsProvider.overrideWith(plug)],
      );

      testWidgets('while printing it keeps the reading beside the reason', (
        tester,
      ) async {
        await pumpPlug(tester, _FixedPlug.new, state: 'RUNNING');

        expect(tip(tester), contains(pl.powerWatts(42)));
        expect(tip(tester), contains(pl.smartPlugCantPowerOff));
      });

      testWidgets('a monitoring-only plug that does not answer says so too', (
        tester,
      ) async {
        await pumpPlug(tester, _UnreachableMonitorPlug.new);

        expect(tip(tester), pl.smartPlugUnreachable);
      });

      testWidgets('a session that may not switch it says so', (tester) async {
        await pumpPlug(tester, _ForbiddenPlug.new);

        expect(tip(tester), contains(pl.ctrlForbidden));
      });

      testWidgets('a plug that does not answer says so, even mid-print', (
        tester,
      ) async {
        await pumpPlug(tester, _UnreachablePlug.new, state: 'RUNNING');

        expect(tip(tester), pl.smartPlugUnreachable);
      });
    });
  });

  group('how much of the screen it takes', () {
    // Measured at 411 dp wide and 100 % text. A 411 x 900 dp phone leaves about
    // 650 dp for a card (docs/30-screens.md, "The dense card").
    testWidgets('an idle X2D with its AMS stays under 490 dp', (tester) async {
      await pump(tester);

      // The standard card, Details open and the tiles on, is 941 dp; with
      // Details closed it is 488 dp and has no filament.
      expect(tester.getSize(find.byType(PrinterCard)).height, lessThan(490));
    });

    testWidgets('a running X2D stays under 630 dp', (tester) async {
      await pump(tester, state: 'RUNNING');

      expect(tester.getSize(find.byType(PrinterCard)).height, lessThan(630));
    });

    testWidgets('a printing X1C with four slots fits the 650 dp a phone '
        'leaves', (tester) async {
      await pump(tester, item: _demoX1c());

      expect(tester.getSize(find.byType(PrinterCard)).height, lessThan(620));
    });

    testWidgets('a tile of a four-slot AMS is 93 dp, not the 140 dp of the '
        'standard one', (tester) async {
      await pump(tester, item: _demoX1c());

      final tiles = _named('_CompactSlotTile');
      expect(tiles, findsNWidgets(4));
      expect(tester.getSize(tiles.first).height, lessThan(100));
    });
  });

  group('the plug button switching', () {
    Future<void> pumpMoving(WidgetTester tester, {bool reduceMotion = false}) =>
        pump(
          tester,
          reduceMotion: reduceMotion,
          extra: [smartPlugsProvider.overrideWith(_MovingPlug.new)],
        );

    Finder reading() => find.descendant(
      of: _named('_PlugPill'),
      matching: find.text(pl.powerWatts(42)),
    );

    double pillWidth(WidgetTester tester) =>
        tester.getSize(_named('_PlugPill')).width;

    /// The opacity of the reading's wrapper, which carries the growth.
    double labelOpacity(WidgetTester tester) => tester
        .widget<Opacity>(
          find.ancestor(of: reading(), matching: find.byType(Opacity)).first,
        )
        .opacity;

    testWidgets('keeps the reading on screen while it shrinks away, then '
        'drops it', (tester) async {
      await pumpMoving(tester);
      final full = pillWidth(tester);

      _MovingPlug.current!.switchTo(on: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      expect(reading(), findsOneWidget, reason: 'still showing the last draw');
      expect(pillWidth(tester), inExclusiveRange(48, full));
      expect(labelOpacity(tester), inExclusiveRange(0, 1));
      // The icon cross-fades: both are there until the fade ends.
      expect(find.byIcon(Icons.power), findsOneWidget);
      expect(find.byIcon(Icons.power_off), findsOneWidget);
      await tester.pumpAndSettle();
      expect(reading(), findsNothing);
      expect(find.byIcon(Icons.power_off), findsOneWidget);
      expect(find.byIcon(Icons.power), findsNothing);
    });

    testWidgets('grows the reading out of the button when the plug comes on', (
      tester,
    ) async {
      await pumpMoving(tester);
      _MovingPlug.current!.switchTo(on: false);
      await tester.pumpAndSettle();
      final off = pillWidth(tester);

      _MovingPlug.current!.switchTo(on: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final between = pillWidth(tester);
      await tester.pumpAndSettle();
      final on = pillWidth(tester);

      expect(between, greaterThan(off));
      expect(between, lessThan(on));
      expect(reading(), findsOneWidget);
    });

    testWidgets('fades the reading in while it grows', (tester) async {
      await pumpMoving(tester);
      _MovingPlug.current!.switchTo(on: false);
      await tester.pumpAndSettle();

      _MovingPlug.current!.switchTo(on: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      expect(labelOpacity(tester), inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(labelOpacity(tester), 1);
    });

    Color border(WidgetTester tester) =>
        ((tester.widget<Material>(
                  find
                      .descendant(
                        of: _named('_PlugPill'),
                        matching: find.byType(Material),
                      )
                      .first,
                )).shape!
                as RoundedRectangleBorder)
            .side
            .color;

    /// The ink of the icon, which the label shares. While the icon cross-fades
    /// there are two: the outgoing one keeps the colour it left with, so the
    /// incoming one (built last) is the one that follows the tint.
    Color ink(WidgetTester tester) => tester
        .widget<Icon>(
          find
              .descendant(of: _named('_PlugPill'), matching: find.byType(Icon))
              .last,
        )
        .color!;

    testWidgets('moves the ink and the border over a tint, not in one frame', (
      tester,
    ) async {
      await pumpMoving(tester);
      final onBorder = border(tester);
      final onInk = ink(tester);
      _MovingPlug.current!.switchTo(on: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final betweenBorder = border(tester);
      final betweenInk = ink(tester);
      await tester.pumpAndSettle();
      final offBorder = border(tester);
      final offInk = ink(tester);

      expect(offBorder, isNot(onBorder));
      expect(betweenBorder, isNot(onBorder));
      expect(betweenBorder, isNot(offBorder));
      expect(offInk, isNot(onInk));
      expect(betweenInk, isNot(onInk));
      expect(betweenInk, isNot(offInk));
    });

    testWidgets('locking the button dims the icon over the same tint as the '
        'border, not in one frame', (tester) async {
      double iconAlpha() => tester
          .widget<Icon>(
            find.descendant(
              of: _named('_PlugPill'),
              matching: find.byType(Icon),
            ),
          )
          .color!
          .a;

      await pump(
        tester,
        extra: [smartPlugsProvider.overrideWith(_MovingPlug.new)],
      );
      expect(iconAlpha(), 1);

      // A print starts: the plug cannot be switched any more.
      await pump(
        tester,
        state: 'RUNNING',
        settled: false,
        extra: [smartPlugsProvider.overrideWith(_MovingPlug.new)],
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final between = iconAlpha();
      // A running print has a bar that never settles: wait out the tint.
      await tester.pump(const Duration(milliseconds: 600));

      expect(iconAlpha(), lessThan(1));
      expect(between, lessThan(1));
      expect(between, greaterThan(iconAlpha()));
    });

    testWidgets('a reading that arrives while the label grows in keeps '
        'rolling when the growth ends', (tester) async {
      await pumpMoving(tester);
      _MovingPlug.current!.switchTo(on: false);
      await tester.pumpAndSettle();

      _MovingPlug.current!.switchTo(on: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      _MovingPlug.current!.put(47);
      await tester.pump();
      // The growth ends at 450 ms, the roll at 550: in between, the roll
      // must still be the one that began.
      await tester.pump(const Duration(milliseconds: 380));

      expect(
        tester.widget<Text>(find.text(pl.powerWatts(47))).textSpan,
        isA<TextSpan>(),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('is instant where animations are off', (tester) async {
      await pumpMoving(tester, reduceMotion: true);

      _MovingPlug.current!.switchTo(on: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      final oneFrameBorder = border(tester);
      final oneFrameInk = ink(tester);

      expect(reading(), findsNothing);
      expect(find.byIcon(Icons.power), findsNothing);
      expect(find.byIcon(Icons.power_off), findsOneWidget);
      await tester.pumpAndSettle();
      expect(oneFrameBorder, border(tester), reason: 'no step on the way');
      expect(oneFrameInk, ink(tester), reason: 'no step on the way');
    });

    testWidgets('a plug that was off when the card appeared grows its first '
        'reading in, not snaps', (tester) async {
      await pump(
        tester,
        extra: [
          smartPlugsProvider.overrideWith(() => _MovingPlug()..startOff = true),
        ],
      );
      final off = pillWidth(tester);

      _MovingPlug.current!.switchTo(on: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final between = pillWidth(tester);
      await tester.pumpAndSettle();
      final on = pillWidth(tester);

      expect(between, greaterThan(off));
      expect(between, lessThan(on));
    });

    testWidgets('a plug that is off from the first frame has no reading', (
      tester,
    ) async {
      await pump(
        tester,
        extra: [
          smartPlugsProvider.overrideWith(() => _MovingPlug()..startOff = true),
        ],
      );

      expect(
        find.descendant(of: _named('_PlugPill'), matching: find.byType(Text)),
        findsNothing,
      );
      expect(find.byIcon(Icons.power_off), findsOneWidget);
    });
  });

  group('the AMS tile moving', () {
    /// The demo's tray list with slot 0 at [remain] per cent, [trayNow] feeding.
    Map<String, dynamic> ams(int remain, {int trayNow = 2}) {
      final list = jsonDecode(jsonEncode(_x2dData()['ams'])) as List<dynamic>;
      ((list.first as Map)['tray'] as List).first['remain'] = remain;
      return {'ams': list, 'tray_now': trayNow};
    }

    PrinterWithStatus at(int remain, {int trayNow = 2}) =>
        _x2d(patch: ams(remain, trayNow: trayNow));

    Finder firstTile() => _named('_CompactSlotTile').first;

    double barNow(WidgetTester tester) => tester
        .widget<LinearProgressIndicator>(
          find
              .descendant(
                of: firstTile(),
                matching: find.byType(LinearProgressIndicator),
              )
              .first,
        )
        .value!;

    Color edgeNow(WidgetTester tester) {
      for (final e
          in find
              .descendant(of: firstTile(), matching: find.byType(CustomPaint))
              .evaluate()) {
        final painter = (e.widget as CustomPaint).painter;
        if (painter.runtimeType.toString() == '_SwatchPainter') {
          return (painter! as dynamic).edge as Color;
        }
      }
      throw StateError('no swatch painter');
    }

    testWidgets('rolls only the digit that changed, and the bar glides', (
      tester,
    ) async {
      await pump(tester, item: at(80));
      expect(barNow(tester), closeTo(0.8, 1e-9));

      await pump(tester, item: at(40), settled: false);
      await tester.pump(const Duration(milliseconds: 150));

      final text = tester.widget<Text>(find.text('40%'));
      expect(text.textSpan, isA<TextSpan>(), reason: 'rolling');
      expect(barNow(tester), inExclusiveRange(0.4, 0.8));
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.text('40%')).data, '40%');
      expect(barNow(tester), closeTo(0.4, 1e-9));
    });

    testWidgets('the edge moves to the slot that takes over over a tint', (
      tester,
    ) async {
      await pump(tester, item: at(80, trayNow: 0));
      final active = edgeNow(tester);
      await pump(tester, item: at(80, trayNow: 2), settled: false);
      await tester.pump(const Duration(milliseconds: 150));
      final between = edgeNow(tester);
      await tester.pumpAndSettle();
      final idle = edgeNow(tester);

      expect(idle, isNot(active));
      expect(between, isNot(active));
      expect(between, isNot(idle));
    });

    testWidgets('the outline thickens and thins over the same tint as its '
        'colour, not in one frame', (tester) async {
      double strokeNow() {
        for (final e
            in find
                .descendant(of: firstTile(), matching: find.byType(CustomPaint))
                .evaluate()) {
          final painter = (e.widget as CustomPaint).painter;
          if (painter.runtimeType.toString() == '_SwatchPainter') {
            return (painter! as dynamic).stroke as double;
          }
        }
        throw StateError('no swatch painter');
      }

      await pump(tester, item: at(80, trayNow: 2));
      final thin = strokeNow();
      await pump(tester, item: at(80, trayNow: 0), settled: false);
      await tester.pump(const Duration(milliseconds: 150));
      final between = strokeNow();
      await tester.pumpAndSettle();
      final thick = strokeNow();

      expect(thick, greaterThan(thin));
      expect(between, inExclusiveRange(thin, thick));

      await pump(tester, item: at(80, trayNow: 2), settled: false);
      await tester.pump(const Duration(milliseconds: 150));
      expect(strokeNow(), inExclusiveRange(thin, thick), reason: 'and back');
      await tester.pumpAndSettle();
      expect(strokeNow(), thin);
    });

    testWidgets('is instant where animations are off', (tester) async {
      // What the slot looks like once it is not the active one, settled.
      await pump(tester, item: at(40, trayNow: 2), reduceMotion: true);
      final idle = edgeNow(tester);

      await pump(tester, item: at(80, trayNow: 0), reduceMotion: true);
      final active = edgeNow(tester);
      expect(active, isNot(idle));
      await pump(
        tester,
        item: at(40, trayNow: 2),
        settled: false,
        reduceMotion: true,
      );
      await tester.pump(const Duration(milliseconds: 1));

      expect(tester.widget<Text>(find.text('40%')).data, '40%');
      expect(barNow(tester), closeTo(0.4, 1e-9));
      expect(edgeNow(tester), idle, reason: 'not a step on the way there');
    });

    test('a look is compared by value, so a frame that changes none of its '
        'colours hands the tween an end it already has', () {
      const black = Color(0xFF000000);
      const white = Color(0xFFFFFFFF);
      SlotTileLook look({
        Color? fill = const Color(0xFF112233),
        Color edge = const Color(0xFF00FF00),
        Color swatchInk = const Color(0xFFFFFFFF),
        Color ink = const Color(0xFFEEEEEE),
        Color caption = const Color(0xFFDDDDDD),
        Color bar = const Color(0xFF00FF00),
        double stroke = 1,
      }) => SlotTileLook(
        fill: fill,
        edge: edge,
        swatchInk: swatchInk,
        ink: ink,
        caption: caption,
        bar: bar,
        stroke: stroke,
      );

      expect(look(), look());
      expect(look().hashCode, look().hashCode);
      // Each of the seven fields is part of what a look is.
      final others = <SlotTileLook>[
        look(fill: const Color(0xFF999999)),
        look(fill: null),
        look(edge: const Color(0xFF999999)),
        look(swatchInk: const Color(0xFF999999)),
        look(ink: const Color(0xFF999999)),
        look(caption: const Color(0xFF999999)),
        look(bar: const Color(0xFF999999)),
        look(stroke: 2),
      ];
      for (final other in others) {
        expect(look(), isNot(other));
        expect(look().hashCode, isNot(other.hashCode));
      }

      // And each one moves between two looks, and nothing else does.
      final to = SlotTileLook(
        fill: null,
        edge: black,
        swatchInk: black,
        ink: black,
        caption: black,
        bar: black,
        stroke: 3,
      );
      final from = SlotTileLook(
        fill: white,
        edge: white,
        swatchInk: white,
        ink: white,
        caption: white,
        bar: white,
        stroke: 1,
      );
      expect(SlotTileLook.lerp(from, to, 0), from);
      final end = SlotTileLook.lerp(from, to, 1);
      expect([
        end.edge,
        end.swatchInk,
        end.ink,
        end.caption,
        end.bar,
      ], everyElement(black));
      // A colour fading to none ends fully transparent (the tween itself hands
      // over its end value at 1, which is null).
      expect(end.fill!.a, 0);
      expect(end.stroke, 3);
      final half = SlotTileLook.lerp(from, to, 0.5);
      for (final colour in [
        half.fill,
        half.edge,
        half.swatchInk,
        half.ink,
        half.caption,
        half.bar,
      ]) {
        expect(colour, isNot(white));
        expect(colour, isNot(black));
      }
      expect(half.stroke, 2);
    });

    testWidgets('the caption of a slot that goes empty fades to the dimmed '
        'colour, not snaps', (tester) async {
      PrinterWithStatus emptied() {
        final patch = ams(80);
        final tray =
            (((patch['ams']! as List).first as Map)['tray'] as List).first
                as Map;
        // No material and the printer's "nothing in the slot" state.
        tray['tray_type'] = '';
        tray['state'] = 10;
        tray.remove('exists');
        return _x2d(patch: patch);
      }

      // An emptied tray reads as one of the two empty captions.
      Color caption() => tester
          .widget<Text>(
            find.descendant(
              of: firstTile(),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Text &&
                    (w.data == pl.traySlotEmpty ||
                        w.data == pl.traySlotUnconfigured),
              ),
            ),
          )
          .style!
          .color!;

      await pump(tester, item: emptied(), view: AmsView.tiles);
      final dimmed = caption();
      await pump(tester, item: at(80), view: AmsView.tiles);
      // The percent shares the caption's ink while the slot is loaded.
      final bright = tester.widget<Text>(find.text('80%')).style!.color!;
      await pump(tester, item: emptied(), settled: false, view: AmsView.tiles);
      await tester.pump(const Duration(milliseconds: 150));
      final between = caption();
      await tester.pumpAndSettle();

      expect(between, isNot(dimmed));
      expect(between, isNot(bright), reason: 'already on its way');
      expect(caption(), dimmed);
    });

    testWidgets('does not play on the first build', (tester) async {
      await pump(tester, item: at(80), settled: false);

      expect(tester.widget<Text>(find.text('80%')).data, '80%');
      expect(barNow(tester), closeTo(0.8, 1e-9));
      await tester.pumpAndSettle();
    });
  });

  group('the fan cells moving', () {
    Future<void> openFans(
      WidgetTester tester,
      _LiveHandle handle, {
      bool reduceMotion = false,
    }) async {
      await pump(
        tester,
        reduceMotion: reduceMotion,
        extra: [
          printerStatusesProvider.overrideWith(
            () => _Live({1: _x2d().status!}, handle),
          ),
        ],
      );
      await tester.tap(byLogId('printer.fans'));
      await tester.pumpAndSettle();
    }

    // The fixture's aux fan runs at 40%.
    void setAux(_LiveHandle handle, int speed) => handle.put(
      PrinterStatus.fromJson(_x2dData(patch: {'big_fan1_speed': speed})),
    );

    testWidgets('rolls the digit that changed, then settles to a plain '
        'text', (tester) async {
      final handle = _LiveHandle();
      await openFans(tester, handle);
      expect(tester.widget<Text>(find.text('40%')).textSpan, isNull);

      setAux(handle, 45);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      expect(tester.widget<Text>(find.text('45%')).textSpan, isA<TextSpan>());
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.text('45%')).data, '45%');
    });

    testWidgets('a fan that stops moves its ink over a tint', (tester) async {
      final handle = _LiveHandle();
      await openFans(tester, handle);
      Color ink() => tester
          .widget<Text>(
            find.descendant(
              of: byLogId('printer.fan_aux'),
              matching: find.textContaining('%'),
            ),
          )
          .style!
          .color!;
      final running = ink();

      setAux(handle, 0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final between = ink();
      await tester.pumpAndSettle();
      final stopped = ink();

      expect(stopped, isNot(running));
      expect(between, isNot(running));
      expect(between, isNot(stopped));
    });

    testWidgets('is instant where animations are off', (tester) async {
      Color ink(WidgetTester tester) => tester
          .widget<Text>(
            find.descendant(
              of: byLogId('printer.fan_aux'),
              matching: find.textContaining('%'),
            ),
          )
          .style!
          .color!;

      final handle = _LiveHandle();
      await openFans(tester, handle, reduceMotion: true);
      final running = ink(tester);

      setAux(handle, 0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1));
      final oneFrame = ink(tester);
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Text>(
              find.descendant(
                of: byLogId('printer.fan_aux'),
                matching: find.text('0%'),
              ),
            )
            .data,
        '0%',
      );
      expect(oneFrame, isNot(running));
      expect(oneFrame, ink(tester), reason: 'not a step on the way there');
    });
  });

  group('the sections that come and go', () {
    PrinterWithStatus printing() => _x2d(
      state: 'RUNNING',
      patch: {'progress': 34.0, 'total_layers': 183, 'layer_num': 16},
    );

    Finder strip() => _named('_DensePrintStrip');

    testWidgets('a print strip grows in with the card below it moving down', (
      tester,
    ) async {
      await pump(tester);
      expect(strip(), findsNothing);
      final idleHeight = tester.getSize(find.byType(PrinterCard)).height;

      await pump(tester, item: printing(), settled: false);
      await tester.pump(const Duration(milliseconds: 150));
      final between = tester.getSize(find.byType(PrinterCard)).height;
      await tester.pumpAndSettle();
      final full = tester.getSize(find.byType(PrinterCard)).height;

      expect(strip(), findsOneWidget);
      expect(between, greaterThan(idleHeight));
      expect(between, lessThan(full));
    });

    testWidgets('a print that ends fades and shrinks with its last name on '
        'screen, then is gone', (tester) async {
      await pump(tester, item: printing());
      final full = tester.getSize(find.byType(PrinterCard)).height;
      final name = tester
          .widget<Text>(
            find.descendant(of: strip(), matching: find.byType(Text)).first,
          )
          .data!;

      await pump(tester, settled: false);
      await tester.pump(const Duration(milliseconds: 150));

      expect(strip(), findsOneWidget, reason: 'still leaving');
      expect(
        find.descendant(of: strip(), matching: find.text(name)),
        findsOneWidget,
        reason: 'with the name it had',
      );
      expect(
        tester
            .widget<FadeTransition>(
              find
                  .ancestor(of: strip(), matching: find.byType(FadeTransition))
                  .first,
            )
            .opacity
            .value,
        inExclusiveRange(0, 1),
      );
      expect(tester.getSize(find.byType(PrinterCard)).height, lessThan(full));
      await tester.pumpAndSettle();
      expect(strip(), findsNothing);
    });

    testWidgets('hiding a section half-way in does not snap it in place', (
      tester,
    ) async {
      double lift() => tester
          .widget<Transform>(
            find.ancestor(of: strip(), matching: find.byType(Transform)).first,
          )
          .transform
          .getTranslation()
          .y;

      await pump(tester);
      await pump(tester, item: printing(), settled: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final arriving = lift();
      expect(arriving, greaterThan(0));

      await pump(tester, settled: false);
      await tester.pump();

      expect(lift(), closeTo(arriving, 1.0));
      await tester.pumpAndSettle();
    });

    testWidgets('a section that is leaving takes no taps and says nothing to '
        'a reader', (tester) async {
      await pump(tester, item: printing());
      await pump(tester, settled: false);
      await tester.pump(const Duration(milliseconds: 150));

      expect(
        tester
            .widget<IgnorePointer>(
              find
                  .ancestor(of: strip(), matching: find.byType(IgnorePointer))
                  .first,
            )
            .ignoring,
        isTrue,
      );
      expect(
        tester
            .widget<ExcludeSemantics>(
              find
                  .ancestor(
                    of: strip(),
                    matching: find.byType(ExcludeSemantics),
                  )
                  .first,
            )
            .excluding,
        isTrue,
      );
      await tester.pumpAndSettle();
    });

    testWidgets('is instant where animations are off', (tester) async {
      await pump(tester, item: printing(), reduceMotion: true);
      final full = tester.getSize(find.byType(PrinterCard)).height;
      await pump(tester, reduceMotion: true);

      await pump(tester, item: printing(), settled: false, reduceMotion: true);
      await tester.pump(const Duration(milliseconds: 1));
      expect(strip(), findsOneWidget);
      expect(tester.getSize(find.byType(PrinterCard)).height, full);
      expect(
        tester
            .widget<FadeTransition>(
              find
                  .ancestor(of: strip(), matching: find.byType(FadeTransition))
                  .first,
            )
            .opacity
            .value,
        1,
      );

      await pump(tester, settled: false, reduceMotion: true);
      await tester.pump(const Duration(milliseconds: 1));
      expect(strip(), findsNothing);
    });

    testWidgets('animations turned off while a section is on its way let it '
        'arrive at once', (tester) async {
      await pump(tester, item: printing());
      final full = tester.getSize(find.byType(PrinterCard)).height;
      await pump(tester);

      await pump(tester, item: printing(), settled: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.getSize(find.byType(PrinterCard)).height, lessThan(full));

      await pump(tester, item: printing(), settled: false, reduceMotion: true);
      await tester.pump();

      expect(tester.getSize(find.byType(PrinterCard)).height, full);
      await tester.pumpAndSettle();
    });

    testWidgets(
      'animations turned off while a section is on its way out let it '
      'go at once',
      (tester) async {
        await pump(tester);
        final idle = tester.getSize(find.byType(PrinterCard)).height;
        await pump(tester, item: printing());

        await pump(tester, settled: false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(strip(), findsOneWidget, reason: 'still leaving');

        await pump(tester, settled: false, reduceMotion: true);
        await tester.pump();

        expect(strip(), findsNothing);
        expect(tester.getSize(find.byType(PrinterCard)).height, idle);
        await tester.pumpAndSettle();
      },
    );

    testWidgets('a section keeps its animation when the status goes missing '
        'under it and the widgets around it come and go', (tester) async {
      await pump(tester, item: printing());
      final full = tester.getSize(find.byType(PrinterCard)).height;

      // A frame with no status at all, inside the offline debounce: the card
      // still shows what it had, minus what needs a status, and the sections
      // between those widgets must be the same ones.
      await pump(
        tester,
        item: const PrinterWithStatus(
          printer: Printer(id: 1, name: 'X2D Workshop', model: 'X2D'),
        ),
        settled: false,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(strip(), findsOneWidget, reason: 'on its way out, not gone');
      expect(tester.getSize(find.byType(PrinterCard)).height, lessThan(full));
      await tester.pumpAndSettle();
    });

    testWidgets('a card that is built printing shows the strip at once', (
      tester,
    ) async {
      await pump(tester, item: printing(), settled: false);

      expect(strip(), findsOneWidget);
      expect(
        tester
            .widget<SizeTransition>(
              find
                  .ancestor(of: strip(), matching: find.byType(SizeTransition))
                  .first,
            )
            .sizeFactor
            .value,
        1,
      );
      expect(
        tester
            .widget<FadeTransition>(
              find
                  .ancestor(of: strip(), matching: find.byType(FadeTransition))
                  .first,
            )
            .opacity
            .value,
        1,
      );
      await tester.pumpAndSettle();
    });
  });

  group('moving at a large text size', () {
    for (final scale in testTextScales) {
      testWidgets('the plug, a section and the AMS tiles lay out all through '
          'the change at $scale', (tester) async {
        Future<void> frame(PrinterWithStatus item) async {
          await pump(
            tester,
            item: item,
            scale: scale,
            size: const Size(360, 3200),
            settled: false,
            extra: [smartPlugsProvider.overrideWith(_MovingPlug.new)],
          );
          for (var ms = 0; ms <= 450; ms += 75) {
            await tester.pump(const Duration(milliseconds: 75));
            expect(tester.takeException(), isNull, reason: '$ms ms in');
          }
        }

        await frame(_x2d());
        _MovingPlug.current!.switchTo(on: false);
        await frame(
          _x2d(
            state: 'RUNNING',
            patch: {'progress': 34.0, 'total_layers': 183, 'layer_num': 16},
          ),
        );
        _MovingPlug.current!.switchTo(on: true, watts: 218);
        await frame(_x2d());
        await tester.pumpAndSettle();
      });
    }
  });
}
