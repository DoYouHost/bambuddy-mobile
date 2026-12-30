import 'dart:async';
import 'dart:convert';
import 'dart:math' show max, min;
import 'dart:ui' show Tristate;

import 'package:bambuddy_mobile/core/ams/slot_addressing.dart';
import 'package:bambuddy_mobile/features/camera/camera_pane.dart';
import 'package:bambuddy_mobile/core/models/ams_filament_preset.dart';
import 'package:bambuddy_mobile/features/dashboard/ams_slot_config_providers.dart';
import 'package:bambuddy_mobile/core/ams/color_names.dart';
import 'package:bambuddy_mobile/core/ams/slot_configuration.dart';
import 'package:bambuddy_mobile/core/models/k_profile.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/data/ams_slot_config_repository.dart';
import 'package:bambuddy_mobile/core/models/firmware.dart';
import 'package:bambuddy_mobile/core/models/heater_history.dart';
import 'package:bambuddy_mobile/data/heater_history_repository.dart';
import 'package:clock/clock.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:dio/dio.dart';
import 'package:bambuddy_mobile/core/models/ai_detection.dart';
import 'package:bambuddy_mobile/core/models/next_pause.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/demo/demo_backend.dart';
import 'package:bambuddy_mobile/core/format/duration_format.dart';
import 'package:bambuddy_mobile/features/dashboard/widgets/pause_marker.dart';
import 'package:bambuddy_mobile/core/models/drying_plan.dart';
import 'package:bambuddy_mobile/core/models/external_slot.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/printers/nozzle_rack.dart';
import 'package:bambuddy_mobile/core/models/scheduled_drying.dart';
import 'package:bambuddy_mobile/core/models/smart_plug.dart';
import 'package:bambuddy_mobile/core/notifications/hms_catalog.dart';
import 'package:bambuddy_mobile/core/printers/bed_jog.dart';
import 'package:bambuddy_mobile/features/dashboard/add_printer_screen.dart';
import 'package:bambuddy_mobile/features/dashboard/temp_glyph.dart';
import 'package:bambuddy_mobile/features/dashboard/temp_readings.dart';
import 'package:bambuddy_mobile/core/printers/hms_readback.dart';
import 'package:bambuddy_mobile/features/dashboard/controls_providers.dart'
    hide SlotConfigOutcome;
import 'package:bambuddy_mobile/features/dashboard/external_slot_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/firmware_providers.dart';
import 'package:bambuddy_mobile/core/settings/ams_view.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/data/smart_plugs_repository.dart';
import 'package:bambuddy_mobile/core/api/media_auth.dart';
import 'package:bambuddy_mobile/core/api/action_outcome.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/data/inventory_source.dart';
import 'package:bambuddy_mobile/data/printer_commands_repository.dart';
import 'package:bambuddy_mobile/data/scheduled_drying_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/camera/camera_view.dart';
import 'package:bambuddy_mobile/features/dashboard/smart_plugs_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/widgets/ams_history_sheet.dart';
import 'package:bambuddy_mobile/features/dashboard/widgets/heater_history_sheet.dart';
import 'package:bambuddy_mobile/features/dashboard/widgets/ams_slot_config_sheet.dart';
import 'package:bambuddy_mobile/features/common/filament_dot.dart';
import 'package:bambuddy_mobile/features/dashboard/widgets/printer_card.dart';
import 'package:bambuddy_mobile/l10n/app_localizations.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:bambuddy_mobile/router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:http_mock_adapter/http_mock_adapter.dart' show Matchers;
import 'package:go_router/go_router.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';
import '../../hms_samples.dart';

/// Filament runout as the server reports it on the `print_error` channel — the
/// fault the panel exists for.
const _runout = HmsError(
  code: '0x8004',
  attr: 0x03008004,
  module: 3,
  severity: 3,
  fullCode: '03008004',
);

/// The same fault with the buttons Bambu's catalog lists for it.
const _runoutWithActions = HmsError(
  code: '0x8004',
  attr: 0x03008004,
  module: 3,
  severity: 3,
  fullCode: '03008004',
  jobId: '746795586',
  actions: ['RESUME_PRINTING', 'STOP_PRINTING'],
);

/// The slot sheet reads the inventory to offer spools; these tests care about
/// the printer-side actions above that list, so it stays empty and offline.
FixedInventory _emptyInventory() => FixedInventory(InventoryState());

/// A stocked shelf, for the half of the sheet that offers spools.
FixedInventory _stockedInventory() => FixedInventory(
  InventoryState(
    spools: [
      Spool(id: 14, material: 'PLA', subtype: 'Basic', brand: 'Anycubic'),
      Spool(id: 13, material: 'PLA', subtype: 'Matte', brand: 'Bambu'),
      Spool(
        id: 31,
        material: 'PETG',
        subtype: 'Translucent',
        brand: 'Smart Print',
      ),
    ],
  ),
);

const _assignedSpool = Spool(
  id: 42,
  material: 'PLA',
  subtype: 'Basic',
  brand: 'Bambu Lab',
  labelWeight: 1000,
);

/// A shelf with a spool pinned to the slot the sheet opens on (X1C, AMS 1,
/// first slot), so the "currently in this slot" row has something to show.
FixedInventory _assignedInventory() => FixedInventory(
  InventoryState(
    spools: [_assignedSpool],
    assignments: [
      SpoolAssignment(
        spoolId: 42,
        printerId: 1,
        amsId: 0,
        trayId: 0,
        printerName: 'X2D-3DP',
      ),
    ],
  ),
);

/// A part-used spool in the fixture's PLA slot (AMS 0, tray 3) and another on
/// the left side of the external holder.
FixedInventory _weighedInventory() => FixedInventory(
  InventoryState(
    spools: [
      Spool(id: 1, material: 'PLA', labelWeight: 1000, weightUsed: 898),
      Spool(id: 2, material: 'TPU', labelWeight: 500, weightUsed: 250),
    ],
    assignments: [
      SpoolAssignment(spoolId: 1, printerId: 1, amsId: 0, trayId: 3),
      SpoolAssignment(spoolId: 2, printerId: 1, amsId: 255, trayId: 0),
    ],
  ),
);

/// A spool whose counter says it is empty, in the slot the AMS reads at 66%.
FixedInventory _spentInventory() => FixedInventory(
  InventoryState(
    // 0.4 g left: 0% and "0 g" both, without being exactly zero.
    spools: [
      Spool(id: 1, material: 'PLA', labelWeight: 1000, weightUsed: 999.6),
    ],
    assignments: [
      SpoolAssignment(spoolId: 1, printerId: 1, amsId: 0, trayId: 3),
    ],
  ),
);

/// The tagged spool on the shelf and a different one pinned to the same slot,
/// for which of the two the slot shows.
FixedInventory _pinnedOverTagInventory() => FixedInventory(
  InventoryState(
    spools: [
      _assignedSpool,
      Spool(
        id: 21,
        material: 'PLA',
        subtype: 'Basic',
        brand: 'Bambu',
        tagUid: 'a1b2c3d4e5f60708',
      ),
    ],
    assignments: [
      SpoolAssignment(spoolId: 42, printerId: 1, amsId: 0, trayId: 0),
    ],
    // What `/spoolman/spools/linked` says of a tagged spool.
    linkedTags: const {'A1B2C3D4E5F60708': LinkedSpool(id: 21)},
  ),
);

/// A shelf that already holds the spool whose tag sits in the slot, so the
/// sheet must offer to pick it rather than to create a second row for it.
FixedInventory _taggedInventory() => FixedInventory(
  InventoryState(
    spools: [
      Spool(
        id: 21,
        material: 'PLA',
        subtype: 'Basic',
        brand: 'Bambu',
        tagUid: 'a1b2c3d4e5f60708',
      ),
    ],
    // What `/spoolman/spools/linked` says of it, read in Spoolman mode.
    linkedTags: const {'A1B2C3D4E5F60708': LinkedSpool(id: 21)},
  ),
);

/// Records the registration the sheet asks for, so a test can tell the button
/// fired the right slot triple rather than merely being tappable.
class _RecordingInventory extends InventoryNotifier {
  static final calls = <String>[];

  @override
  Future<InventoryState> build() async => InventoryState();

  @override
  Future<int?> createSpoolFromSlot(int printerId, int amsId, int trayId) async {
    calls.add('$printerId:$amsId:$trayId');
    return 99;
  }
}

/// Records assignments; [reload] holds a refresh, which then brings the spool
/// the scan is about.
class _AssigningInventory extends InventoryNotifier {
  _AssigningInventory(this._first);

  final InventoryState _first;
  final assigned = <int>[];
  Completer<void>? reload;

  @override
  Future<InventoryState> build() async => _first;

  @override
  Future<void> refresh({bool askBackend = false}) async {
    await reload?.future;
    state = AsyncData(InventoryState(spools: const [_assignedSpool]));
  }

  @override
  Future<SlotConfigOutcome> assignSpool(
    SpoolAssignmentDraft draft, {
    SpoolAssignment? from,
  }) async {
    assigned.add(draft.spoolId);
    return SlotConfigOutcome.configured;
  }
}

/// Refuses the registration with a staged failure, so each refusal can be
/// checked by the words it leaves in front of the user. The exception is a
/// static because the override takes a constructor, not an instance.
class _RefusingInventory extends InventoryNotifier {
  static AppApiException failure = const ApiException(
    AppErrorCode.badResponse,
    statusCode: 500,
  );

  @override
  Future<InventoryState> build() async => InventoryState();

  @override
  Future<int?> createSpoolFromSlot(int printerId, int amsId, int trayId) async {
    throw failure;
  }
}

/// Scheduled drying without a server: the listing a card reads, the schedules
/// it writes, and the cancels it sends.
///
/// [supported] is what an older server answers by 404 and a current one by
/// listing at all — the sheet's "later" modes hang off it, so both sides are
/// staged rather than derived from a version.
class _StubScheduledDrying extends ScheduledDryingRepository {
  _StubScheduledDrying({
    List<ScheduledDrying> rows = const [],
    this.supported = true,
    this.refuseCreate = false,
  }) : rows = [...rows],
       super(Dio()) {
    schedulingCapability.observe(present: supported);
  }

  final List<ScheduledDrying> rows;
  final bool supported;

  /// Answers a schedule the way a session without `printers:control` is
  /// answered: a 403, recorded on the latch as the real repository does.
  final bool refuseCreate;

  /// Held to answer a schedule late.
  Completer<void>? createGate;

  final List<ScheduledDrying> created = [];
  final List<int> cancelled = [];
  int listCalls = 0;

  @override
  Future<List<ScheduledDrying>> list({int? printerId}) async {
    listCalls++;
    return [...rows];
  }

  @override
  Future<ScheduledDrying> create({
    required int printerId,
    required int amsId,
    required int temp,
    required int durationHours,
    String filament = '',
    bool rotateTray = false,
    DateTime? startAfter,
  }) async {
    await createGate?.future;
    if (refuseCreate) {
      schedulingCapability.observeRefusal();
      throw const AuthException(AppErrorCode.forbidden);
    }
    final row = ScheduledDrying(
      id: 100 + created.length,
      printerId: printerId,
      amsId: amsId,
      temp: temp,
      durationHours: durationHours,
      filament: filament,
      rotateTray: rotateTray,
      status: 'pending',
      startAfter: startAfter,
    );
    created.add(row);
    rows.add(row);
    return row;
  }

  @override
  Future<void> cancel(int id) async {
    cancelled.add(id);
    rows.removeWhere((row) => row.id == id);
  }
}

/// A plug with fixed state; records [control] calls (no network/timer),
/// so tests can check the "cut power mid-print" block and confirmation.
class _StubSmartPlugsNotifier extends SmartPlugsNotifier {
  _StubSmartPlugsNotifier(this._fixed);

  final SmartPlugsState _fixed;
  final List<({int id, SmartPlugAction action})> calls = [];

  @override
  SmartPlugsState build() => _fixed;

  @override
  Future<ActionOutcome> control(int plugId, SmartPlugAction action) async {
    calls.add((id: plugId, action: action));
    return ActionOutcome.ok;
  }
}

/// Printer 1 with an assigned, powered-on "Szafa" plug (42W).
SmartPlugsState _plugState() => SmartPlugsState(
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

Widget _cardWithPlugs(PrinterWithStatus item, SmartPlugsNotifier stub) =>
    ProviderScope(
      retry: neverRetry,
      overrides: [
        fakeServerProfileOverride(),
        mediaAuthOverride(),
        inertFirmwareOverride,
        inertTotalPrintHoursOverride,
        inertChamberMaxOverride,
        ...inertCompactAmsOverrides,
        inertFilamentNamesOverride,
        ...inertHistorySupportOverrides,
        smartPlugsProvider.overrideWith(() => stub),
        aiDetectionOverride(),
      ],
      child: plApp(
        Scaffold(
          body: SingleChildScrollView(child: PrinterCard(item: item)),
        ),
      ),
    );

/// Heater history without a network: the card is only responsible for
/// opening the sheet — what the sheet draws from the data is checked in
/// `heater_history_sheet_test.dart`.
class _EmptyHeaterHistory extends HeaterHistoryRepository {
  _EmptyHeaterHistory() : super(Dio());

  @override
  Future<HeaterHistory> fetch(
    int printerId, {
    int hours = 24,
    List<String> kinds = const [],
  }) async => const HeaterHistory(printerId: 3, series: []);
}

/// Wraps the tree in a ProviderScope — the card now contains an interactive
/// controls bar (`_ControlsActions`, ConsumerWidget), so every render of a
/// card with a status needs a scope. Profile = no auth, media credential
/// stubbed.
///
/// [media] is a parameter rather than something [extra] can add: the first
/// override of a provider is the one the scope uses, so a second one for the
/// same provider is silently ignored.
/// A temperature tile's pictogram, by what it draws: the tile has no text name.
Finder _glyph(TempKind kind) =>
    find.byWidgetPredicate((w) => w is TempGlyph && w.kind == kind);

Widget _scope(
  Widget child, {
  List<Override> extra = const [],
  InventoryBackend? backend = InventoryBackend.native,
  bool apiKeySession = false,
  MediaAuth media = const MediaAuth(queryToken: 'tok'),
  TextScaler? textScaler,
}) => ProviderScope(
  retry: neverRetry,
  overrides: layerOverrides([
    fakeServerProfileOverride(
      authMode: apiKeySession ? AuthMode.apiKey : AuthMode.none,
    ),
    if (backend == null)
      // The server has not said yet.
      inventoryBackendProvider.overrideWith(
        (ref) => Completer<InventoryBackend>().future,
      )
    else
      inventoryBackendOverride(backend),
    mediaAuthProvider.overrideWith((ref) async => media),
    ...inertPrinterCardOverrides,
  ], extra),
  // On the app, not on the card: a sheet is a route above the card and would
  // otherwise open at 100 %.
  child: plApp(
    child,
    builder: textScaler == null
        ? null
        : (context, app) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: textScaler),
            child: app!,
          ),
  ),
);

Widget _cardWithProviders(
  PrinterWithStatus item, {
  List<Override> extra = const [],
  MediaAuth media = const MediaAuth(queryToken: 'tok'),
}) => _scope(
  Scaffold(
    body: SingleChildScrollView(child: PrinterCard(item: item)),
  ),
  extra: extra,
  media: media,
);

/// A stable scope with a swappable item (same card key → State reuse,
/// i.e. didUpdateWidget) — for OFFLINE debounce tests.
///
/// [inTouchSince] is what the dashboard passes from the statuses store: when
/// the line to the server last came up. `null` means the caller tracks no
/// contact at all.
Widget _cardSwap(
  ValueNotifier<PrinterWithStatus> item, {
  DateTime? inTouchSince,
}) => ProviderScope(
  retry: neverRetry,
  overrides: [
    fakeServerProfileOverride(),
    mediaAuthOverride(),
    ...inertPrinterCardOverrides,
  ],
  child: plApp(
    Scaffold(
      body: ValueListenableBuilder<PrinterWithStatus>(
        valueListenable: item,
        builder: (_, it, _) => PrinterCard(
          key: const ValueKey('card'),
          item: it,
          inTouchSince: inTouchSince,
        ),
      ),
    ),
  ),
);

/// Fixed pumps for a card or a sheet to finish moving: the card animates for
/// ever, so `pumpAndSettle` never returns.
Future<void> _settleCard(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

/// Opens the sheet of the first slot holding PLA on an expanded card.
Future<void> _openPlaSlot(WidgetTester tester) async {
  final row = find
      .byWidgetPredicate(
        (w) =>
            w is Semantics &&
            (w.properties.identifier ?? '') == 'printer.ams_slot@PLA',
      )
      .first;
  await tester.ensureVisible(row);
  await tester.tap(row);
  await _settleCard(tester);
}

void main() {
  testWidgets('card renders name, progress and temperatures from fixture', (
    tester,
  ) async {
    final item = PrinterWithStatus(
      printer: const Printer(id: 1, name: 'X1C Warsztat'),
      status: PrinterStatus.fromJson(
        readFixture('printer_status_printing.json') as Map<String, dynamic>,
      ),
    );

    await tester.pumpWidget(_cardWithProviders(item));

    expect(find.text('X1C Warsztat'), findsOneWidget);
    expect(find.text('RUNNING'), findsOneWidget);
    expect(find.text('benchy.3mf'), findsOneWidget);
    expect(find.textContaining('43%'), findsOneWidget);
    expect(find.textContaining('87/203'), findsOneWidget);
    expect(find.textContaining(pl.remaining('2h 17min')), findsOneWidget);
    // Temperature tile: the pictogram names the sensor, the value is text.
    expect(_glyph(TempKind.nozzle), findsOneWidget);
    expect(find.text('220°'), findsOneWidget);
    expect(_glyph(TempKind.bed), findsOneWidget);
    expect(find.text('60°'), findsOneWidget);
    // The print's progress, and the bar of every temperature tile (each has
    // one arrow for its setpoint).
    final tiles = find.byIcon(Icons.arrow_forward).evaluate().length;
    expect(tiles, greaterThanOrEqualTo(2));
    expect(find.byType(LinearProgressIndicator), findsNWidgets(tiles + 1));
  });

  testWidgets('pause and stop split the row between them, half each', (
    tester,
  ) async {
    final item = PrinterWithStatus(
      printer: const Printer(id: 1, name: 'X1C Warsztat'),
      status: PrinterStatus.fromJson(
        readFixture('printer_status_printing.json') as Map<String, dynamic>,
      ),
    );
    await tester.pumpWidget(_cardWithProviders(item));

    Rect buttonOf(String label) => tester.getRect(
      find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first,
    );
    final grid = tester.getRect(find.byType(ContentGrid));
    final pause = buttonOf(pl.ctrlPause);
    final stop = buttonOf(pl.ctrlStop);

    expect(pause.left, closeTo(grid.left, 0.5));
    expect(stop.right, closeTo(grid.right, 0.5));
    expect(pause.width, closeTo(stop.width, 0.5));
  });

  testWidgets('controls bar: fans, speed and light from fixture', (
    tester,
  ) async {
    final item = PrinterWithStatus(
      printer: const Printer(id: 1, name: 'X1C Warsztat'),
      status: PrinterStatus.fromJson(
        readFixture('printer_status_printing.json') as Map<String, dynamic>,
      ),
    );

    await tester.pumpWidget(_cardWithProviders(item));

    // Always visible: light (toggle row), pause/stop.
    expect(find.text(pl.ctrlLight), findsOneWidget);
    // Air-duct mode 0 = cooling: the chamber's drawing is the snowflake one.
    expect(
      tester.widget<TempGlyph>(_glyph(TempKind.chamber)).airductIsHeating,
      isFalse,
    );
    expect(find.text(pl.ctrlPause), findsOneWidget);
    expect(find.text(pl.ctrlStop), findsOneWidget);

    // Fans and speed are now under "Details" — expand to see them.
    await tester.ensureVisible(find.text(pl.detailsShow));
    await tester.tap(find.text(pl.detailsShow));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('53%'), findsOneWidget); // part fan
    expect(find.text('73%'), findsOneWidget); // auxiliary
    expect(find.text('60%'), findsOneWidget); // chamber
    expect(find.text(pl.speedStandard), findsOneWidget); // speed (level 2)
  });

  testWidgets('the light row is a washed box with the row radius', (
    tester,
  ) async {
    final item = PrinterWithStatus(
      printer: const Printer(id: 1, name: 'X1C Warsztat'),
      status: PrinterStatus.fromJson(
        readFixture('printer_status_printing.json') as Map<String, dynamic>,
      ),
    );
    await tester.pumpWidget(_cardWithProviders(item));

    final box =
        tester
                .widget<Container>(
                  find
                      .descendant(
                        of: byLogId('controls.light'),
                        matching: find.byType(Container),
                      )
                      .first,
                )
                .decoration!
            as BoxDecoration;
    final t = DashTokens.of(tester.element(byLogId('controls.light')));
    expect(box.borderRadius, BorderRadius.circular(DashRadius.xl));
    expect(box.color, t.accentGreen.withValues(alpha: DashAlpha.faint));
  });

  testWidgets('controls bar does not render without control data', (
    tester,
  ) async {
    final item = PrinterWithStatus(
      printer: const Printer(id: 9, name: 'A1'),
      status: const PrinterStatus(id: 9, connected: true, state: 'IDLE'),
    );

    await tester.pumpWidget(_cardWithProviders(item));

    // No fan/speed/light fields → no "%" chips.
    expect(find.textContaining('%'), findsNothing);
  });

  testWidgets('temperature tiles: current/target pairing, target 0 hidden, '
      'numbered nozzle, unknown key', (tester) async {
    final item = PrinterWithStatus(
      printer: const Printer(id: 3, name: 'X2D'),
      status: const PrinterStatus(
        id: 3,
        connected: true,
        state: 'RUNNING',
        temperatures: {
          'bed': 70,
          'bed_target': 70,
          'nozzle': 244,
          'nozzle_target': 245,
          'nozzle_2': 47,
          'nozzle_2_target': 0,
          'chamber': 30,
          'unknownthing': 12,
        },
      ),
    );

    await tester.pumpWidget(_cardWithProviders(item));

    // Current value large; target inside the ring (dash when no target).
    expect(_glyph(TempKind.bed), findsOneWidget);
    // Bed: current 70 and target 70 → two "70°" texts (value + gauge center).
    expect(find.text('70°'), findsNWidgets(2));
    // Two heads: the plain key is the left one.
    expect(find.text(pl.extruderLeftShort), findsOneWidget);
    expect(find.text('244°'), findsOneWidget); // nozzle current
    expect(find.text('245°'), findsOneWidget); // nozzle target in ring
    // Target = 0 → dash in ring, current value visible.
    expect(find.text(pl.extruderRightShort), findsOneWidget);
    expect(find.text('47°'), findsOneWidget);
    // No target.
    expect(_glyph(TempKind.chamber), findsOneWidget);
    expect(find.text('30°'), findsOneWidget);
    // Unknown key stays raw (uppercase as label).
    expect(find.text('UNKNOWNTHING'), findsOneWidget);
    expect(find.text('12°'), findsOneWidget);
  });

  Widget historyCard({List<Override> extra = const []}) => _cardWithProviders(
    const PrinterWithStatus(
      printer: Printer(id: 3, name: 'X2D'),
      status: PrinterStatus(
        id: 3,
        connected: true,
        state: 'IDLE',
        temperatures: {'nozzle': 244, 'bed': 70},
      ),
    ),
    extra: [
      heaterHistoryRepositoryProvider.overrideWithValue(_EmptyHeaterHistory()),
      ...extra,
    ],
  );

  group('the target slider of a sheet', () {
    Future<void> openNozzle(WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(historyCard());
      await tester.pumpAndSettle();
      await tester.tap(_glyph(TempKind.nozzle));
      await tester.pumpAndSettle();
    }

    double thumb(WidgetTester tester) =>
        tester.widget<Slider>(find.byType(Slider)).value;

    testWidgets('glides to a preset instead of jumping', (tester) async {
      await openNozzle(tester);
      final before = thumb(tester);

      await tester.tap(byLogId('temperature.preset').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      final mid = thumb(tester);
      await tester.pumpAndSettle();
      final end = thumb(tester);

      expect(end, isNot(before), reason: 'the preset moved it');
      expect(mid, isNot(before), reason: 'already on its way');
      expect(mid, isNot(end), reason: 'not there yet');
    });

    testWidgets('jumps where animations are off', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await openNozzle(tester);
      final before = thumb(tester);

      await tester.tap(byLogId('temperature.preset').last);
      await tester.pump();
      await tester.pump();

      final jumped = thumb(tester);
      expect(jumped, isNot(before));
      await tester.pumpAndSettle();
      expect(thumb(tester), jumped, reason: 'it was already there');
    });

    testWidgets('follows a finger at once, with no glide behind it', (
      tester,
    ) async {
      await openNozzle(tester);
      final slider = byLogId('temperature.slider');
      final box = tester.getRect(slider);
      final before = thumb(tester);

      final gesture = await tester.startGesture(box.center);
      await gesture.moveBy(Offset(box.width * 0.2, 0));
      await tester.pump();
      final during = thumb(tester);
      await tester.pump(const Duration(milliseconds: 16));

      expect(during, isNot(before), reason: 'the thumb left where it was');
      expect(thumb(tester), closeTo(during, 1.0), reason: 'and is not gliding');
      await gesture.up();
      await tester.pumpAndSettle();
    });
  });

  for (final scale in testTextScales) {
    testWidgets('the setting tab\'s controls are 48 dp and named at text scale '
        '$scale', (tester) async {
      tester.view.physicalSize = const Size(360, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: historyCard(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(_glyph(TempKind.nozzle));
      await tester.pumpAndSettle();

      final controls = {
        for (final id in ['step_down', 'step_up', 'off', 'set'])
          'temperature.$id': byLogId('temperature.$id'),
        for (final (i, chip) in byLogId(
          'temperature.preset',
        ).evaluate().indexed)
          'preset $i': find.byWidget(chip.widget),
      };
      for (final MapEntry(:key, :value) in controls.entries) {
        final size = tester.getSize(value);
        expect(size.width, greaterThanOrEqualTo(48), reason: key);
        expect(size.height, greaterThanOrEqualTo(48), reason: key);
      }
      // A preset pill is as wide as its label, not the sheet.
      for (final chip in byLogId('temperature.preset').evaluate()) {
        expect(tester.getSize(find.byWidget(chip.widget)).width, lessThan(100));
      }
      // A minus and a plus say nothing on their own.
      expect(
        tester.getSemantics(byLogId('temperature.step_down')).label,
        pl.stepLower('1°C'),
      );
      expect(
        tester.getSemantics(byLogId('temperature.step_up')).label,
        pl.stepRaise('1°C'),
      );
      handle.dispose();
    });
  }

  testWidgets('a temperature that fails with an unexpected error unlocks the '
      'sheet, and still reports it', (tester) async {
    final commands = RecordingCommands()..error = StateError('unreadable');
    await tester.pumpWidget(
      historyCard(
        extra: [printerCommandsRepositoryProvider.overrideWithValue(commands)],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(_glyph(TempKind.nozzle));
    await tester.pumpAndSettle();

    final errors = await tapCapturingErrors(
      tester,
      byLogId('temperature.off'),
      animated: true,
    );

    expect(commands.calls, ['nozzle:3:0:0']);
    expect(errors.single, isA<StateError>());
    expect(
      find.descendant(
        of: byLogId('temperature.set'),
        matching: find.byType(DashSpinner),
      ),
      findsNothing,
      reason: 'the sheet is not left waiting for a write that is not coming',
    );
  });

  group('the movement sheet with the camera', () {
    Future<void> openMovement(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _cardWithProviders(
          const PrinterWithStatus(
            printer: Printer(id: 3, name: 'X2D'),
            status: PrinterStatus(id: 3, connected: true, state: 'IDLE'),
          ),
          extra: [cameraTokenProvider.overrideWith((ref) async => 'tok')],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(byLogId('printer.details_toggle'));
      await tester.pumpAndSettle();
      await tester.tap(byLogId('printer.move'));
      await tester.pumpAndSettle();
    }

    testWidgets('shows the head above the buttons it is moved with', (
      tester,
    ) async {
      await openMovement(tester, const Size(411, 900));

      final picture = tester.getRect(find.byType(CameraPane));
      expect(picture.height, closeTo(picture.width * 9 / 16, 0.5));
      expect(
        picture.bottom,
        lessThan(tester.getRect(find.byTooltip(pl.ctrlMoveAxisPlus('Y'))).top),
      );
    });

    testWidgets('keeps the picture and Home where they are while the controls '
        'scroll under them', (tester) async {
      // Short enough that the controls cannot all be shown.
      await openMovement(tester, const Size(411, 640));
      final controls = find.descendant(
        of: byLogId('sheet.movement'),
        matching: find.byType(SingleChildScrollView),
      );
      final picture = tester.getRect(find.byType(CameraPane));
      final home = tester.getRect(find.text(pl.ctrlMoveHome));
      final up = tester.getRect(find.byTooltip(pl.ctrlMoveAxisPlus('Y')));

      await tester.drag(controls, const Offset(0, -150));
      await tester.pumpAndSettle();

      expect(tester.getRect(find.byType(CameraPane)), picture);
      expect(tester.getRect(find.text(pl.ctrlMoveHome)), home);
      expect(
        tester.getRect(find.byTooltip(pl.ctrlMoveAxisPlus('Y'))).top,
        lessThan(up.top),
        reason: 'the controls did scroll',
      );
    });

    testWidgets('on a phone held sideways the picture leaves the controls '
        'their room', (tester) async {
      await openMovement(tester, const Size(844, 390));

      expect(tester.takeException(), isNull, reason: 'nothing overflows');
      final picture = tester.getRect(find.byType(CameraPane));
      expect(picture.height, lessThanOrEqualTo(390 * 0.35 + 0.5));
      final controls = find.descendant(
        of: byLogId('sheet.movement'),
        matching: find.byType(SingleChildScrollView),
      );
      expect(tester.getSize(controls).height, greaterThan(100));
    });

    testWidgets('the picture opens the full-screen camera', (tester) async {
      await openMovement(tester, const Size(411, 900));

      await tester.tap(byLogId('camera.enlarge'));
      await tester.pumpAndSettle();

      expect(find.byType(CameraView), findsOneWidget);
    });
  });

  group('the movement sheet, when a move fails with an unexpected error', () {
    Future<RecordingCommands> openMovement(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final commands = RecordingCommands();
      await tester.pumpWidget(
        _cardWithProviders(
          const PrinterWithStatus(
            printer: Printer(id: 3, name: 'X2D'),
            status: PrinterStatus(id: 3, connected: true, state: 'IDLE'),
          ),
          extra: [
            printerCommandsRepositoryProvider.overrideWithValue(commands),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(byLogId('printer.details_toggle'));
      await tester.pumpAndSettle();
      await tester.tap(byLogId('printer.move'));
      await tester.pumpAndSettle();
      return commands;
    }

    testWidgets('a jog does not lock the pad, and the error is reported', (
      tester,
    ) async {
      final commands = await openMovement(tester);
      commands.error = StateError('unreadable answer');

      final errors = await tapCapturingErrors(
        tester,
        find.byTooltip(pl.ctrlMoveAxisPlus('Y')),
        animated: true,
      );
      commands
        ..calls.clear()
        ..error = null;
      await tester.tap(find.text(pl.ctrlMoveHome));
      await tester.pump();

      expect(errors.single, isA<StateError>());
      expect(commands.calls, isNotEmpty, reason: 'the next move goes out');
    });

    testWidgets('home does not lock the pad, and the error is reported', (
      tester,
    ) async {
      final commands = await openMovement(tester);
      commands.error = StateError('unreadable answer');

      final errors = await tapCapturingErrors(
        tester,
        find.text(pl.ctrlMoveHome),
        animated: true,
      );
      commands
        ..calls.clear()
        ..error = null;
      await tester.tap(find.byTooltip(pl.ctrlMoveAxisPlus('Y')));
      await tester.pump();

      expect(errors.single, isA<StateError>());
      expect(commands.calls, isNotEmpty, reason: 'the next move goes out');
    });
  });

  testWidgets('a fan speed that fails with an unexpected error unlocks the '
      'sheet, and still reports it', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final commands = RecordingCommands()..error = StateError('unreadable');
    await tester.pumpWidget(
      _cardWithProviders(
        const PrinterWithStatus(
          printer: Printer(id: 3, name: 'X2D'),
          status: PrinterStatus(
            id: 3,
            connected: true,
            state: 'IDLE',
            coolingFanSpeed: 40,
          ),
        ),
        extra: [printerCommandsRepositoryProvider.overrideWithValue(commands)],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(byLogId('printer.details_toggle'));
    await tester.pumpAndSettle();
    await tester.tap(byLogId('printer.fan_part'));
    await tester.pumpAndSettle();

    final errors = await tapCapturingErrors(
      tester,
      byLogId('fan.off'),
      animated: true,
    );

    expect(commands.calls, ['fan:3:part:0']);
    expect(errors.single, isA<StateError>());
    expect(
      find.descendant(
        of: byLogId('fan.set'),
        matching: find.byType(DashSpinner),
      ),
      findsNothing,
    );
  });

  group('a sheet dismissed before its command is answered', () {
    // Everything the three sheets need: a temperature, a fan and a dryer.
    const item = PrinterWithStatus(
      printer: Printer(id: 3, name: 'X2D'),
      status: PrinterStatus(
        id: 3,
        connected: true,
        state: 'IDLE',
        coolingFanSpeed: 40,
        temperatures: {'nozzle': 244, 'bed': 70},
        supportsDrying: true,
        ams: [
          AmsUnit(
            id: 1,
            humidity: 28,
            temp: 24,
            moduleType: 'n3f',
            trays: [AmsTray(id: 0, trayType: 'PLA')],
          ),
        ],
      ),
    );

    for (final (name, opener, send) in [
      ('temperature', () => _glyph(TempKind.nozzle), 'temperature.set'),
      ('fan', () => byLogId('printer.fan_part'), 'fan.off'),
      ('drying', () => byLogId('printer.drying'), 'drying.start'),
    ]) {
      Future<Completer<void>> sendAndDismiss(
        WidgetTester tester, {
        Object? error,
      }) async {
        useLogicalWindow(tester, const Size(800, 1600));
        final held = Completer<void>();
        final commands = RecordingCommands()
          ..gate = held
          ..error = error;
        await tester.pumpWidget(
          _cardWithProviders(
            item,
            extra: [
              printerCommandsRepositoryProvider.overrideWithValue(commands),
              heaterHistoryRepositoryProvider.overrideWithValue(
                _EmptyHeaterHistory(),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(byLogId('printer.details_toggle'));
        await tester.pumpAndSettle();
        await tester.tap(opener());
        await tester.pumpAndSettle();
        await tester.tap(byLogId(send));
        await tester.pump();
        expect(commands.calls, hasLength(1));
        await tester.binding.handlePopRoute();
        await tester.pump();
        return held;
      }

      testWidgets('$name: only the sheet goes, not the page under it', (
        tester,
      ) async {
        final held = await sendAndDismiss(tester);
        await tester.pump(const Duration(milliseconds: 50));
        expect(byLogId(send), findsOneWidget, reason: 'still sliding away');
        held.complete();
        await _settleCard(tester);

        expect(byLogId(send), findsNothing);
        expect(find.byType(PrinterCard), findsOneWidget);
      });

      testWidgets('$name: a refusal is still said', (tester) async {
        final held = await sendAndDismiss(
          tester,
          error: const AuthException(AppErrorCode.forbidden),
        );
        await _settleCard(tester);
        expect(byLogId(send), findsNothing);
        held.complete();
        await _settleCard(tester);

        expect(find.byType(SnackBar), findsOneWidget);
        expect(find.byType(PrinterCard), findsOneWidget);
      });
    }
  });

  testWidgets('the tile opens one sheet with a setting tab and a history tab', (
    tester,
  ) async {
    await tester.pumpWidget(historyCard());
    await tester.pumpAndSettle();

    await tester.tap(_glyph(TempKind.nozzle));
    await tester.pumpAndSettle();

    // Opens on the setting tab.
    expect(find.text(pl.ctrlSet), findsWidgets);
    expect(byLogId('temperature.set'), findsOneWidget);
    expect(byLogId('sheet.heater_history'), findsNothing);

    await tester.tap(byLogId('temperature.tab_history'));
    await tester.pumpAndSettle();

    expect(byLogId('sheet.heater_history'), findsOneWidget);
    expect(byLogId('temperature.set'), findsNothing);
    // The sensor is the tile's own: no switcher between sensors any more.
    expect(find.text(pl.tempBed), findsNothing);
  });

  testWidgets('a tile shows the reading, its setpoint and a bar', (
    tester,
  ) async {
    await tester.pumpWidget(
      _cardWithProviders(
        const PrinterWithStatus(
          printer: Printer(id: 3, name: 'X2D'),
          status: PrinterStatus(
            id: 3,
            connected: true,
            state: 'IDLE',
            temperatures: {'nozzle': 244, 'nozzle_target': 250, 'bed': 70},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('244°'), findsOneWidget);
    expect(find.text('250°'), findsOneWidget); // the setpoint
    expect(find.text('-'), findsOneWidget); // the bed has none
    expect(find.byIcon(Icons.arrow_forward), findsNWidgets(2));
    expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
  });

  testWidgets('a tile that cannot be set opens the history alone', (
    tester,
  ) async {
    // The server refused the control gate: the tile is read-only.
    await tester.pumpWidget(
      historyCard(
        extra: [
          controlRefusedProvider(
            ControlPermission.control,
          ).overrideWithValue(true),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(_glyph(TempKind.nozzle));
    await tester.pumpAndSettle();

    expect(byLogId('sheet.heater_history'), findsOneWidget);
    expect(byLogId('temperature.tab_history'), findsNothing); // nothing to tab
    expect(byLogId('temperature.set'), findsNothing);
  });

  testWidgets('server without heater history: tiles set, with no history tab', (
    tester,
  ) async {
    await tester.pumpWidget(
      historyCard(
        extra: [
          heaterHistorySupportedProvider.overrideWithValue(
            const AsyncData(false),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(_glyph(TempKind.nozzle));
    await tester.pumpAndSettle();

    expect(byLogId('temperature.set'), findsOneWidget);
    expect(byLogId('temperature.tab_history'), findsNothing);
    expect(find.byIcon(Icons.show_chart), findsNothing);
  });

  testWidgets('card without status is one row that says offline', (
    tester,
  ) async {
    const item = PrinterWithStatus(printer: Printer(id: 2, name: 'A1 mini'));

    await tester.pumpWidget(_cardWithProviders(item));

    expect(find.text('A1 mini'), findsOneWidget);
    expect(offlineGlyph, findsOneWidget);
    expect(find.text(pl.statusUnavailable), findsNothing);
    expect(
      find.descendant(
        of: byLogId('sheet.drying'),
        matching: find.byType(LinearProgressIndicator),
      ),
      findsNothing,
    );
  });

  testWidgets(
    'printer disconnected (connected:false) is one row that says offline',
    (tester) async {
      // Despite stale temperatures and RUNNING state from the last known frame
      // (sticky merge), a disconnected printer no longer shows tiles or controls.
      const item = PrinterWithStatus(
        printer: Printer(id: 3, name: 'X1C Hala'),
        status: PrinterStatus(
          id: 3,
          connected: false,
          state: 'RUNNING',
          temperatures: {'nozzle': 210.0, 'bed': 60.0},
        ),
      );

      await tester.pumpWidget(_cardWithProviders(item));

      expect(find.text('X1C Hala'), findsOneWidget);
      expect(offlineGlyph, findsOneWidget);
      expect(find.text('RUNNING'), findsNothing);
      expect(find.text('210°'), findsNothing);
      expect(find.textContaining(pl.detailsShow), findsNothing);
    },
  );

  group('expandable details (AMS)', () {
    /// [tagged] writes an RFID tag onto the first slot of AMS 1. The capture
    /// this fixture comes from has none — the printer runs third-party spools
    /// — and a tag is what the "add to inventory" affordance hangs off.
    /// [trays] patches fields of AMS 1's trays, by index; [trayOrder] then
    /// reports only those trays, in that order. [unit] patches AMS 1 itself,
    /// [top] the status.
    PrinterWithStatus realItem({
      bool tagged = false,
      bool oneHolder = false,
      Map<int, Map<String, Object?>> trays = const {},
      List<int>? trayOrder,
      Map<String, Object?> unit = const {},
      Map<String, Object?> top = const {},
    }) {
      final frame =
          readFixture('ws_printer_status.json') as Map<String, dynamic>;
      final data = Map<String, dynamic>.from(frame['data'] as Map);
      data['id'] = frame['printer_id'];
      if (oneHolder) {
        data['vt_tray'] = [(data['vt_tray'] as List).first];
      }
      // The cover thumbnail (network) is tested separately — we remove it here
      // to isolate the AMS section and not wait for an HTTP request in the test.
      data.remove('cover_url');
      data.addAll(top);
      if (unit.isNotEmpty) {
        final units = List<dynamic>.from(data['ams'] as List);
        units[0] = {...Map<String, dynamic>.from(units.first as Map), ...unit};
        data['ams'] = units;
      }
      if (trays.isNotEmpty) {
        final units = List<dynamic>.from(data['ams'] as List);
        final unit = Map<String, dynamic>.from(units.first as Map);
        final raw = List<dynamic>.from(unit['tray'] as List);
        for (final MapEntry(:key, :value) in trays.entries) {
          raw[key] = {...Map<String, dynamic>.from(raw[key] as Map), ...value};
        }
        unit['tray'] = raw;
        units[0] = unit;
        data['ams'] = units;
      }
      if (trayOrder != null) {
        final units = List<dynamic>.from(data['ams'] as List);
        final unit = Map<String, dynamic>.from(units.first as Map);
        final raw = unit['tray'] as List;
        unit['tray'] = [for (final i in trayOrder) raw[i]];
        units[0] = unit;
        data['ams'] = units;
      }
      if (tagged) {
        final units = List<dynamic>.from(data['ams'] as List);
        final unit = Map<String, dynamic>.from(units.first as Map);
        final trays = List<dynamic>.from(unit['tray'] as List);
        trays[0] = {
          ...Map<String, dynamic>.from(trays.first as Map),
          'tag_uid': 'A1B2C3D4E5F60708',
        };
        unit['tray'] = trays;
        units[0] = unit;
        data['ams'] = units;
      }
      return PrinterWithStatus(
        printer: const Printer(id: 1, name: 'X2D-3DP'),
        status: PrinterStatus.fromJson(data),
      );
    }

    testWidgets('details collapsed by default, expand on tap', (tester) async {
      await tester.pumpWidget(
        _scope(
          Scaffold(
            body: SingleChildScrollView(child: PrinterCard(item: realItem())),
          ),
        ),
      );

      // Collapsed: there's a "Details" toggle, no AMS content.
      expect(find.text(pl.detailsShow), findsOneWidget);
      expect(find.text('AMS-A'), findsNothing);

      // The card is tall — make sure the toggle is visible before tapping.
      await tester.ensureVisible(find.text(pl.detailsShow));
      await tester.tap(find.text(pl.detailsShow));
      // Not pumpAndSettle — the preparing phase has an indeterminate progress
      // bar that animates forever. We only pump the expansion time (200ms).
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // Expanded: AMS, external spool and metadata visible.
      expect(find.text(pl.detailsHide), findsOneWidget);
      expect(find.text('AMS-A'), findsOneWidget);
      expect(find.text(pl.externalSpool.toUpperCase()), findsOneWidget);
      // Filament row: material and remaining amount as separate texts.
      expect(find.text('PLA Basic'), findsWidgets);
      expect(find.text('66%'), findsOneWidget);
      // Connectivity metadata.
      expect(find.textContaining('-59 dBm'), findsOneWidget);
      expect(find.text(pl.doorClosed.toUpperCase()), findsOneWidget);
    });

    group('filament names from the server', () {
      Future<List<String>> pumpWithNames(
        WidgetTester tester, {
        Map<String, String> names = const {},
        bool compact = false,
      }) async {
        final asked = <String>[];
        tester.view.physicalSize = const Size(420, 4000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          _scope(
            Scaffold(
              body: SingleChildScrollView(child: PrinterCard(item: realItem())),
            ),
            extra: [
              filamentNamesProvider.overrideWith((ref, key) {
                asked.add(key);
                return names;
              }),
              amsViewOverride(compact ? AmsView.tiles : AmsView.list),
            ],
          ),
        );
        await tester.pump();
        await tester.tap(find.text(pl.detailsShow));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        return asked;
      }

      testWidgets('a row takes the server name of its filament id', (
        tester,
      ) async {
        await pumpWithNames(
          tester,
          names: {
            'GFG02': 'Bambu PETG HF',
            'GFA00': 'Bambu PLA Basic',
            'GFU01': 'Bambu TPU 95A',
          },
        );

        // Three AMS slots and no sub-brand: PETG, now named.
        expect(find.text('Bambu PETG HF'), findsNWidgets(3));
        // The web puts the server's name before the sub-brand, so the slot
        // reporting "PLA Basic" reads "Bambu PLA Basic", and so does the
        // second external spool that has the same id.
        expect(find.text('Bambu PLA Basic'), findsNWidgets(2));
        expect(find.text('Bambu TPU 95A'), findsOneWidget);
        expect(find.text('PETG'), findsNothing);
      });

      testWidgets('a row keeps the older name where the server gives none', (
        tester,
      ) async {
        await pumpWithNames(tester, names: {'GFA00': 'Bambu PLA Basic'});

        expect(find.text('PETG'), findsNWidgets(3));
        expect(find.text('Bambu PLA Basic'), findsNWidgets(2));
      });

      testWidgets('one request per card asks for the distinct ids, sorted', (
        tester,
      ) async {
        final asked = await pumpWithNames(tester);

        // AMS: GFG02 ×3 and GFA00; external: GFU01 and GFA00.
        expect(asked, ['GFA00,GFG02,GFU01']);
      });

      testWidgets('rows keep their names while a changed set of ids loads', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(420, 4000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final pending = Completer<Map<String, String>>();
        final overrides = [
          filamentNamesProvider.overrideWith(
            (ref, key) => key == 'GFA00,GFG02,GFU01'
                ? {
                    'GFG02': 'Bambu PETG HF',
                    'GFA00': 'Bambu PLA Basic',
                    'GFU01': 'Bambu TPU 95A',
                  }
                : pending.future,
          ),
          amsViewOverride(AmsView.list),
        ];
        Widget card(PrinterWithStatus item) => _scope(
          Scaffold(
            body: SingleChildScrollView(
              child: PrinterCard(key: const ValueKey('card'), item: item),
            ),
          ),
          extra: overrides,
        );

        await tester.pumpWidget(card(realItem()));
        await tester.pump();
        await tester.tap(find.text(pl.detailsShow));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Bambu PETG HF'), findsNWidgets(3));

        // A spool with a new id goes into slot 3: a new key, which has no answer
        // yet. The other two PETG rows must not fall back to "PETG" meanwhile.
        await tester.pumpWidget(
          card(
            realItem(
              trays: {
                2: {'tray_info_idx': 'GFB00'},
              },
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Bambu PETG HF'), findsNWidgets(2));
        expect(find.text('PETG'), findsOneWidget);
        pending.complete(const {});
      });

      testWidgets('the compact tiles neither ask nor use the names', (
        tester,
      ) async {
        final asked = await pumpWithNames(
          tester,
          names: {'GFG02': 'Bambu PETG HF'},
          compact: true,
        );

        expect(asked, isEmpty);
        expect(find.text('Bambu PETG HF'), findsNothing);
        expect(find.text('PETG'), findsWidgets);
      });
    });

    group('compact AMS tiles', () {
      Future<void> pumpCompact(
        WidgetTester tester, {
        double width = 420,
        double scale = 1.0,
        bool compact = true,
        AmsView? view,
        PrinterWithStatus? item,
        List<Override> overrides = const [],
      }) async {
        tester.view.physicalSize = Size(width, 4000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              textScaler: TextScaler.linear(scale),
              size: Size(width, 4000),
            ),
            child: _scope(
              Scaffold(
                body: SingleChildScrollView(
                  child: PrinterCard(item: item ?? realItem()),
                ),
              ),
              extra: [
                amsViewOverride(
                  view ?? (compact ? AmsView.tiles : AmsView.list),
                ),
                ...overrides,
              ],
            ),
          ),
        );
        await tester.pump();
        await tester.tap(find.text(pl.detailsShow));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
      }

      final slots = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            (w.properties.identifier ?? '').startsWith('printer.ams_slot'),
      );
      final heading = find.text(pl.externalSpool.toUpperCase());
      Set<double> rowTops(WidgetTester tester) => {
        for (final e in slots.evaluate())
          tester.getRect(find.byWidget(e.widget)).top.roundToDouble(),
      };

      group('slot name', () {
        // Slot 3 reports the sub-brand "PLA Basic"; the preset saved for it
        // carries the brand and the printer, as bambuddy writes it.
        final presets = {
          (0, 3): const SlotPreset(
            amsId: 0,
            trayId: 3,
            presetId: 'GFSL99',
            presetName: 'Bambu PLA Basic @BBL X1C',
            trayInfoIdx: 'GFA00',
          ),
        };
        final withPreset = [
          slotPresetsProvider(1).overrideWith((ref) async => presets),
        ];

        testWidgets(
          'a tile says the printer\'s short name, not the preset\'s',
          (tester) async {
            await pumpCompact(tester, overrides: withPreset);

            expect(
              find.descendant(of: slots, matching: find.text('PLA Basic')),
              findsOneWidget,
            );
            expect(find.text('Bambu PLA Basic'), findsNothing);
          },
        );

        testWidgets(
          'a tile drops the brand the server wrote into the sub-brand',
          (tester) async {
            await pumpCompact(
              tester,
              item: realItem(
                trays: {
                  3: {'tray_type': 'PLA', 'tray_sub_brands': 'Bambu PLA Matte'},
                },
              ),
            );

            expect(
              find.descendant(of: slots, matching: find.text('PLA Matte')),
              findsOneWidget,
            );
            expect(find.text('Bambu PLA Matte'), findsNothing);
          },
        );

        testWidgets('the detailed row still leads with the preset', (
          tester,
        ) async {
          await pumpCompact(tester, compact: false, overrides: withPreset);

          expect(
            find.descendant(of: slots, matching: find.text('Bambu PLA Basic')),
            findsOneWidget,
          );
        });
      });

      testWidgets('the detailed rows stay the default', (tester) async {
        await pumpCompact(tester, compact: false);

        // One slot per row, so six tops.
        expect(slots, findsNWidgets(6));
        expect(rowTops(tester), hasLength(6));
        expect(heading, findsOneWidget);
      });

      testWidgets('four AMS tiles and two external spools share a row when '
          'they fit, with no heading', (tester) async {
        await pumpCompact(tester);

        expect(slots, findsNWidgets(6));
        expect(rowTops(tester), hasLength(1));
        expect(heading, findsNothing);
        // The slot numbers and the sides stay on the tiles, not only in the
        // AMS header's own side badge.
        for (final badge in [
          '1',
          '2',
          '3',
          '4',
          pl.extruderLeftShort,
          pl.extruderRightShort,
        ]) {
          expect(
            find.descendant(of: slots, matching: find.text(badge)),
            findsOneWidget,
            reason: badge,
          );
        }
      });

      testWidgets('the external group moves, whole, under its heading when it '
          'does not fit', (tester) async {
        await pumpCompact(tester, width: 360);

        expect(slots, findsNWidgets(6));
        final tops = rowTops(tester);
        expect(tops, hasLength(2));
        expect(heading, findsOneWidget);
        // Four tiles above the heading, two below it.
        final headingTop = tester.getRect(heading).top;
        final above = [
          for (final e in slots.evaluate())
            if (tester.getRect(find.byWidget(e.widget)).top < headingTop) e,
        ];
        expect(above, hasLength(4));
      });

      testWidgets('the tile area is the phone minus 100 dp', (tester) async {
        // The layout rule leans on this number; it is read off the real card.
        await pumpCompact(tester, width: 360);

        final area = find.byWidgetPredicate(
          (w) => w.runtimeType.toString() == '_CompactTiles',
        );
        expect(tester.getSize(area).width, 360 - 100);
      });

      testWidgets('six tiles share one row on a 411.43 dp phone and span its '
          'area exactly', (tester) async {
        // 1080 px at 420 dpi: the area is 311.43 dp, 0.57 under six whole slots.
        const phone = 1080 / (420 / 160);
        await pumpCompact(tester, width: phone);

        expect(slots, findsNWidgets(6));
        expect(rowTops(tester), hasLength(1));
        expect(heading, findsNothing);
        final area = tester.getRect(
          find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == '_CompactTiles',
          ),
        );
        final rects = [
          for (final e in slots.evaluate())
            tester.getRect(find.byWidget(e.widget)),
        ]..sort((a, b) => a.left.compareTo(b.left));
        expect(rects.first.left, closeTo(area.left, 0.01));
        expect(rects.last.right, closeTo(area.right, 0.01));
        for (final r in rects) {
          expect(r.width, greaterThanOrEqualTo(48));
        }
      });

      for (final width in [1080 / (420 / 160), 360.0]) {
        for (final scale in testTextScales) {
          testWidgets('the material sits at its swatch\'s centre and clear of '
              'the pill at $width dp, $scale× text', (tester) async {
            await pumpCompact(tester, width: width, scale: scale);

            expect(slots, findsNWidgets(6));
            for (final e in slots.evaluate()) {
              final slot = find.byWidget(e.widget);
              final text = find
                  .descendant(of: slot, matching: find.byType(Text))
                  .first;
              final swatch = tester.getRect(
                find.ancestor(of: text, matching: find.byType(Stack)).first,
              );
              final name = tester.getRect(text);
              final pill = tester.getRect(
                find.descendant(
                  of: slot,
                  matching: find.byWidgetPredicate(
                    (w) => w.runtimeType.toString() == '_SlotPill',
                  ),
                ),
              );
              expect(name.center.dy, closeTo(swatch.center.dy, 0.5));
              expect(name.center.dx, closeTo(swatch.center.dx, 0.5));
              expect(pill.overlaps(name), isFalse, reason: '$pill over $name');
            }
          });
        }
      }

      testWidgets('the filament title sits above the unit header, which sits '
          '8 dp over the tiles', (tester) async {
        await pumpCompact(tester, width: 1080 / (420 / 160));

        final title = tester.getRect(
          find.text(pl.amsSlotFilament.toUpperCase()),
        );
        final header = tester.getRect(
          find
              .ancestor(
                of: find.textContaining('AMS').first,
                matching: find.byType(Wrap),
              )
              .first,
        );
        final tiles = tester.getRect(
          find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == '_CompactTiles',
          ),
        );
        expect(header.top, greaterThanOrEqualTo(title.bottom));
        expect(tiles.top - header.bottom, 8);
      });

      group('the three views', () {
        Set<String> texts(WidgetTester tester) => {
          for (final e
              in find
                  .descendant(of: slots.first, matching: find.byType(Text))
                  .evaluate())
            (e.widget as Text).data ?? '',
        };

        for (final view in AmsView.values) {
          testWidgets('${view.name}: no card has a switch of its own', (
            tester,
          ) async {
            await pumpCompact(tester, view: view);

            expect(byLogId('printer.ams_layout'), findsNothing);
          });
        }

        testWidgets('short tiles are shorter than tiles, and drop only the '
            'colour name', (tester) async {
          await pumpCompact(tester, view: AmsView.tiles);
          final tilesHeight = tester.getSize(slots.first).height;
          final tilesTexts = texts(tester);

          await tester.pumpWidget(const SizedBox());
          await pumpCompact(tester, view: AmsView.short);

          expect(slots, findsNWidgets(6));
          expect(tester.getSize(slots.first).height, lessThan(tilesHeight));
          expect(tilesTexts.difference(texts(tester)), hasLength(1));
        });

        testWidgets('the list stays a list while a card has spools alone', (
          tester,
        ) async {
          await pumpCompact(
            tester,
            view: AmsView.short,
            item: realItem(top: {'ams': const <Object?>[]}),
          );

          // Nothing to switch without an AMS: the spools keep their rows.
          expect(rowTops(tester), hasLength(2));
        });
      });

      testWidgets('external spools are still drawn when the last AMS unit '
          'reports no trays', (tester) async {
        await pumpCompact(tester, item: realItem(unit: {'tray': const []}));

        // Only the two spools: the unit has none to draw, and a dash stands in.
        expect(slots, findsNWidgets(2));
        expect(heading, findsOneWidget);
      });

      testWidgets('with two AMS units the spools ride on the second only', (
        tester,
      ) async {
        final first =
            ((readFixture('ws_printer_status.json') as Map)['data']
                    as Map)['ams']
                as List;
        final second = {
          ...Map<String, dynamic>.from(first.first as Map),
          'id': 1,
        };
        await pumpCompact(
          tester,
          item: realItem(
            top: {
              'ams': [first.first, second],
            },
          ),
        );

        expect(slots, findsNWidgets(10));
        for (final side in [pl.extruderLeftShort, pl.extruderRightShort]) {
          expect(
            find.descendant(of: slots, matching: find.text(side)),
            findsOneWidget,
            reason: side,
          );
        }
        // The spools share the second unit's row, so the first stays at four.
        final tops = rowTops(tester).toList()..sort();
        expect(tops, hasLength(2));
        int tilesAt(double top) => slots
            .evaluate()
            .where(
              (e) =>
                  tester.getRect(find.byWidget(e.widget)).top.roundToDouble() ==
                  top,
            )
            .length;
        expect(tilesAt(tops.first), 4);
        expect(tilesAt(tops.last), 6);
        expect(heading, findsNothing);
        // One quick look for the printer, in the first unit's header.
        expect(byLogId('printer.ams_quick_look'), findsOneWidget);
      });

      group('a rack printer (H3C, P3C)', () {
        // Unit 32 is the AMS 3H, which is what makes a printer a rack printer.
        final rackItem = realItem(unit: {'id': 32});

        testWidgets('is a list where the list is chosen', (tester) async {
          await pumpCompact(tester, item: rackItem, view: AmsView.list);

          expect(slots, findsNWidgets(6));
          expect(rowTops(tester), hasLength(6));
        });

        for (final view in [AmsView.tiles, AmsView.short]) {
          testWidgets('is tiles for ${view.name}, not a row per slot', (
            tester,
          ) async {
            await pumpCompact(tester, item: rackItem, view: view);

            expect(slots, findsNWidgets(6));
            expect(rowTops(tester).length, lessThan(6));
            expect(
              find.byWidgetPredicate(
                (w) => w.runtimeType.toString() == '_CompactSlotTile',
              ),
              findsNWidgets(6),
            );
          });
        }

        testWidgets('badges its input with the number of its hotend', (
          tester,
        ) async {
          // Nine inputs, one per hotend; 250 feeds hotend 5, shown as 6.
          await pumpCompact(
            tester,
            view: AmsView.short,
            item: realItem(
              unit: {'id': 32},
              top: {
                'vt_tray': [
                  for (var id = 247; id <= 255; id++)
                    {
                      'id': id,
                      'tray_type': id == 250 ? 'PA6-CF' : '',
                      'tray_color': id == 250 ? '2FBF5AFF' : '',
                    },
                ],
              },
            ),
          );

          // Beside the AMS tiles where they fit, with no heading; the heading a
          // group gets when it does not fit is "External inputs", never
          // "External spool".
          expect(find.text(pl.externalSpool.toUpperCase()), findsNothing);
          expect(
            find.byWidgetPredicate(
              (w) => w.runtimeType.toString() == '_CompactSlotTile',
            ),
            findsWidgets,
          );
          expect(
            find.descendant(of: slots, matching: find.text('6')),
            findsOneWidget,
            reason: 'the input of hotend 6, as the row badges it',
          );
        });
      });

      testWidgets('a single-nozzle spool is badged with its short name', (
        tester,
      ) async {
        await pumpCompact(
          tester,
          item: realItem(
            oneHolder: true,
            top: {
              'temperatures': {'nozzle': 140.0, 'bed': 70.0},
            },
          ),
        );

        expect(
          find.descendant(
            of: slots,
            matching: find.text(pl.externalSpoolShort),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: slots, matching: find.text(pl.extruderLeftShort)),
          findsNothing,
        );
      });

      for (final scale in testTextScales) {
        for (final width in [360.0, 420.0]) {
          testWidgets('every tile is a 48 dp target and the material fits at '
              '$width dp, text scale $scale', (tester) async {
            await pumpCompact(
              tester,
              width: width,
              scale: scale,
              item: realItem(
                trays: {
                  3: {'tray_sub_brands': 'PLA Basic Matte'},
                },
              ),
            );

            expect(slots, findsNWidgets(6));
            for (final e in slots.evaluate()) {
              final size = tester.getSize(find.byWidget(e.widget));
              expect(size.height, greaterThanOrEqualTo(48));
              expect(size.width, greaterThanOrEqualTo(48 * scale));
            }
            // The material sits above the percent: a swatch too short for two
            // lines pushes it over the line under it.
            final material = tester.getRect(find.text('PLA Basic Matte'));
            final percent = tester.getRect(find.text('66%'));
            expect(material.bottom, lessThanOrEqualTo(percent.top));
            // And under the pill's inner half (8 dp): a swatch too short for the
            // lines centres them up into it.
            final top = tester
                .getRect(
                  find
                      .ancestor(
                        of: find.text('PLA Basic Matte'),
                        matching: slots,
                      )
                      .first,
                )
                .top;
            expect(material.top - top, greaterThanOrEqualTo(8 - 0.01));
          });
        }
      }

      testWidgets('a screen reader hears a loaded slot once and a blank one '
          'in words', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpCompact(
          tester,
          item: realItem(
            trays: {
              // State 9 is a slot the printer reports empty; 11 with no
              // material is a spool it sees but cannot name.
              0: {'tray_type': '', 'tray_sub_brands': '', 'state': 9},
              1: {'tray_type': '', 'tray_sub_brands': '', 'state': 11},
            },
          ),
        );

        SemanticsData dataAround(Finder inner) => tester
            .getSemantics(
              find
                  .ancestor(of: inner, matching: find.byType(MergeSemantics))
                  .first,
            )
            .getSemanticsData();
        String labelAround(Finder inner) => dataAround(inner).label;
        expect('66%'.allMatches(labelAround(find.text('66%'))), hasLength(1));
        // The bar's own "66%" would arrive as the value of the merged node.
        expect(dataAround(find.text('66%')).value, isEmpty);

        final empty = labelAround(find.text(pl.traySlotEmpty));
        expect(empty, isNot(contains('0%')));
        expect(empty, isNot(contains('–')));
        expect(dataAround(find.text(pl.traySlotEmpty)).value, isEmpty);
        final unnamed = labelAround(find.text(pl.traySlotUnconfigured));
        expect(unnamed, isNot(contains('0%')));
        expect(unnamed, isNot(contains('?')));
        semantics.dispose();
      });
    });

    // Three rows of the card overflowed at 200 % text (by 14, 49 and 63 px):
    // the print buttons, the Wi-Fi and door line, and the AMS header. Width,
    // text scale, columns of print buttons, and whether the door shares the
    // Wi-Fi line.
    for (final (scale, columns, doorBesideWifi) in [
      (testTextScales.first, 2, true),
      (testTextScales.last, 1, false),
    ]) {
      testWidgets(
        'the print buttons, the Wi-Fi line and the AMS header hold at '
        'text scale $scale',
        (tester) async {
          tester.view.physicalSize = const Size(411, 3000);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                textScaler: TextScaler.linear(scale),
                size: const Size(411, 3000),
              ),
              child: _scope(
                Scaffold(
                  body: SingleChildScrollView(
                    child: PrinterCard(item: realItem()),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.tap(find.text(pl.detailsShow));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          // An overflow is a FlutterError, which fails the test on its own.

          final pause = tester.getRect(byLogId('controls.pause'));
          final stop = tester.getRect(byLogId('controls.stop'));
          expect(pause.height, greaterThanOrEqualTo(48));
          expect(stop.height, pause.height);
          expect(pause.top == stop.top, columns == 2);

          final wifi = tester.getRect(find.textContaining('dBm'));
          final door = tester.getRect(find.text(pl.doorClosed.toUpperCase()));
          expect(wifi.top == door.top, doorBesideWifi);
          // Side by side they sit at the two ends, not glued: a Wrap is only as
          // wide as its content unless it is given the whole line.
          if (doorBesideWifi) expect(door.left - wifi.right, greaterThan(40));

          // The speed picker and a filament slot's row.
          final slot = find.byWidgetPredicate(
            (w) =>
                w is Semantics &&
                (w.properties.identifier ?? '').startsWith('printer.ams_slot'),
          );
          expect(slot, findsWidgets);
          for (final MapEntry(:key, :value) in {
            'speed': byLogId('controls.speed').first,
            'slot': slot.first,
          }.entries) {
            expect(
              tester.getSize(value).height,
              greaterThanOrEqualTo(48),
              reason: key,
            );
          }

          // The readings open their history and the control the drying sheet:
          // touch targets, however small they paint.
          for (final id in ['printer.ams_meta', 'printer.drying']) {
            for (final e in byLogId(id).evaluate()) {
              final size = tester.getSize(find.byWidget(e.widget));
              expect(size.width, greaterThanOrEqualTo(48), reason: id);
              expect(size.height, greaterThanOrEqualTo(48), reason: id);
            }
          }
          // The chips share one line: a chip that grows to the width it is
          // offered stacks every reading on a line of its own.
          if (scale < testTextScales.last) {
            final tops = {
              for (final id in ['printer.ams_meta', 'printer.drying'])
                for (final e in byLogId(id).evaluate())
                  tester.getRect(find.byWidget(e.widget)).top,
            };
            expect(tops, hasLength(1));
          }
        },
      );
    }

    group('a slot holding a spool the printer cannot name', () {
      for (final scale in testTextScales) {
        testWidgets('reads "?", or the spool assigned to it, at text scale '
            '$scale', (tester) async {
          useLogicalWindow(tester, const Size(360, 3000));
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                textScaler: TextScaler.linear(scale),
                size: const Size(360, 3000),
              ),
              child: _scope(
                Scaffold(
                  body: SingleChildScrollView(
                    child: PrinterCard(
                      // Slot 2 unconfigured, slot 3 unconfigured with a spool
                      // assigned, slot 4 really empty.
                      item: realItem(
                        trays: {
                          1: {
                            'tray_type': '',
                            'tray_color': '',
                            'exists': true,
                          },
                          2: {
                            'tray_type': '',
                            'tray_color': '',
                            'exists': true,
                          },
                          3: {
                            'tray_type': '',
                            'tray_color': '',
                            'exists': false,
                          },
                        },
                      ),
                    ),
                  ),
                ),
                extra: [
                  inventoryProvider.overrideWith(
                    () => FixedInventory(
                      InventoryState(
                        spools: [
                          Spool(
                            id: 7,
                            material: 'PETG',
                            brand: 'Bambu',
                            subtype: 'HF',
                            colorName: 'Blue',
                            rgba: '0178BFFF',
                          ),
                        ],
                        assignments: const [
                          SpoolAssignment(
                            spoolId: 7,
                            printerId: 1,
                            amsId: 0,
                            trayId: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
          await tester.pump();
          await tester.tap(find.text(pl.detailsShow));
          await _settleCard(tester);
          // An overflow is a FlutterError, which fails the test on its own.
          expect(find.text(pl.traySlotUnconfigured), findsOneWidget);
          expect(find.text('?'), findsOneWidget);
          expect(find.text('Bambu PETG HF (Blue)'), findsOneWidget);
          expect(find.text(pl.traySlotEmpty), findsOneWidget);
        });
      }
    });

    group('AMS-HT load (server 1.3.0)', () {
      for (final supported in [true, false]) {
        testWidgets(
          'Load and Unload on an AMS-HT slot: '
          '${supported ? 'sent by its unit id' : 'hidden on an older server'}',
          (tester) async {
            useLogicalWindow(tester, const Size(360, 3000));
            final dio = testDio();
            mockServer(dio).onPost(
              '/api/v1/printers/1/ams/load',
              (server) => server.reply(200, {'success': true}),
              queryParameters: {'tray_id': 128},
            );
            final log = captureRequests(dio);
            await tester.pumpWidget(
              _scope(
                Scaffold(
                  body: SingleChildScrollView(
                    child: PrinterCard(
                      item: realItem(
                        unit: {'id': 128, 'module_type': 'n3s'},
                        trayOrder: [3],
                        top: {'tray_now': 255, 'state': 'IDLE'},
                      ),
                    ),
                  ),
                ),
                extra: [
                  printerCommandsRepositoryProvider.overrideWithValue(
                    PrinterCommandsRepository(dio),
                  ),
                  amsHtLoadProvider.overrideWithValue(AsyncData(supported)),
                ],
              ),
            );

            await tester.pump();
            await tester.tap(find.text(pl.detailsShow));
            await _settleCard(tester);
            await _openPlaSlot(tester);

            if (!supported) {
              expect(byLogId('assign_spool.ams_load'), findsNothing);
              expect(byLogId('assign_spool.ams_unload'), findsNothing);
              return;
            }
            expect(byLogId('assign_spool.ams_unload'), findsOneWidget);
            await tester.tap(byLogId('assign_spool.ams_load'));
            await _settleCard(tester);
            // Replayed by `ams_ht_load_contract_test.dart`.
            expectSentAsRecorded('ams_ht_load', writesOf(log.requests));
          },
        );
      }
    });

    group('external slot names (#3874)', () {
      const feeder = ExternalSlotSetting(
        name: 'Feeder',
        link: 'http://feeder.local/',
      );
      const dryer = ExternalSlotSetting(name: 'Dryer');
      const both = ExternalSlotSettings({254: feeder, 255: dryer});

      Future<RecordingCommands> openCard(
        WidgetTester tester, {
        ExternalSlotSettings stored = const ExternalSlotSettings(),
        bool supported = true,
        bool apiKey = false,
        double scale = 1,
        bool compact = false,
        Object? readError,
      }) async {
        useLogicalWindow(tester, const Size(360, 3000));
        final commands = RecordingCommands()
          ..stored = stored
          ..externalSlotsError = readError;
        await tester.pumpWidget(
          _scope(
            Scaffold(
              body: SingleChildScrollView(
                child: PrinterCard(item: realItem(top: {'state': 'IDLE'})),
              ),
            ),
            apiKeySession: apiKey,
            textScaler: TextScaler.linear(scale),
            extra: [
              printerCommandsRepositoryProvider.overrideWithValue(commands),
              externalSlotsSupportedProvider.overrideWithValue(
                AsyncData(supported),
              ),
              amsViewOverride(compact ? AmsView.tiles : AmsView.list),
            ],
          ),
        );
        await tester.pump();
        await tester.tap(find.text(pl.detailsShow));
        await _settleCard(tester);
        return commands;
      }

      // The icon is part of its row's merged label, not a node of its own.
      Finder hasLinkIcon() =>
          find.bySemanticsLabel(RegExp(RegExp.escape(pl.externalSlotHasLink)));

      Finder field(String id, int index) => find.descendant(
        of: byLogId(id).at(index),
        matching: find.byType(EditableText),
      );

      Finder saveButton() => find.descendant(
        of: byLogId('external_slots.save'),
        matching: find.byType(FilledButton),
      );

      Future<void> openHolder(WidgetTester tester, String material) async {
        final row = find
            .byWidgetPredicate(
              (w) =>
                  w is Semantics &&
                  (w.properties.identifier ?? '') ==
                      'printer.ams_slot@$material',
            )
            .first;
        await tester.ensureVisible(row);
        await tester.tap(row);
        await _settleCard(tester);
      }

      testWidgets('a named input leads its row, with what is in it under it', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await openCard(tester, stored: both);

        expect(find.text('Feeder'), findsOneWidget);
        expect(find.text('Dryer'), findsOneWidget);
        // The material that used to be the title is now the second line.
        expect(find.text('TPU'), findsNothing);
        expect(find.textContaining('TPU · '), findsOneWidget);
        // Only the input with a link says so.
        expect(hasLinkIcon(), findsOneWidget);
        semantics.dispose();
      });

      testWidgets('an input without a name looks as it always did', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await openCard(tester);

        expect(find.text('TPU'), findsOneWidget);
        expect(find.text('Feeder'), findsNothing);
        expect(hasLinkIcon(), findsNothing);
        semantics.dispose();
      });

      testWidgets('naming only one leaves the other row alone', (tester) async {
        await openCard(
          tester,
          stored: const ExternalSlotSettings({255: dryer}),
        );

        expect(find.text('Dryer'), findsOneWidget);
        expect(find.text('TPU'), findsOneWidget);
      });

      testWidgets('a name is read whatever the stored link, and a link that is '
          'not an address is not offered', (tester) async {
        final semantics = tester.ensureSemantics();
        await openCard(
          tester,
          stored: const ExternalSlotSettings({
            254: ExternalSlotSetting(
              name: 'Feeder',
              link: 'javascript:alert(1)',
            ),
          }),
        );

        expect(find.text('Feeder'), findsOneWidget);
        expect(hasLinkIcon(), findsNothing);
        await openHolder(tester, 'TPU');
        expect(byLogId('assign_spool.external_open'), findsNothing);
        expect(byLogId('assign_spool.external_name'), findsOneWidget);
        semantics.dispose();
      });

      for (final (label, supported, apiKey) in [
        ('a server before the route', false, false),
        ('an API-key session', true, true),
      ]) {
        testWidgets('$label has no pencil and no way to name a slot', (
          tester,
        ) async {
          final commands = await openCard(
            tester,
            stored: both,
            supported: supported,
            apiKey: apiKey,
          );

          expect(byLogId('printer.external_slots_edit'), findsNothing);
          await openHolder(tester, 'TPU');
          expect(byLogId('assign_spool.external_name'), findsNothing);
          // A server before the route is never asked; a key still reads.
          expect(
            commands.calls.where((c) => c.startsWith('externalSlots')),
            supported ? isNotEmpty : isEmpty,
          );
          if (supported) {
            expect(find.text('Feeder'), findsWidgets);
            expect(byLogId('assign_spool.external_open'), findsOneWidget);
          }
        });
      }

      testWidgets('the pencil opens every input, filled in, and saves only '
          'what changed', (tester) async {
        final commands = await openCard(tester, stored: both);

        await tester.tap(byLogId('printer.external_slots_edit'));
        await _settleCard(tester);

        expect(byLogId('external_slots.name'), findsNWidgets(2));
        expect(
          tester
              .widget<EditableText>(field('external_slots.name', 0))
              .controller
              .text,
          'Feeder',
        );
        expect(
          tester
              .widget<EditableText>(field('external_slots.link', 0))
              .controller
              .text,
          'http://feeder.local/',
        );

        await tester.enterText(field('external_slots.name', 1), '  Heater ');
        await tester.enterText(
          field('external_slots.link', 1),
          'http://192.168.1.40:8080/',
        );
        await tester.tap(saveButton());
        await _settleCard(tester);

        expect(commands.calls.where((c) => c.startsWith('saveExternalSlot')), [
          'saveExternalSlot:1:255:Heater:http://192.168.1.40:8080/',
        ]);
        // Closed, and the card reads the new name from the server.
        expect(byLogId('sheet.external_slots'), findsNothing);
        expect(
          commands.calls.where((c) => c == 'externalSlots:1'),
          hasLength(2),
        );
        expect(find.text('Heater'), findsOneWidget);
        expect(find.text('Dryer'), findsNothing);
      });

      testWidgets('the writes the editor sends, recorded for the live server', (
        tester,
      ) async {
        useLogicalWindow(tester, const Size(360, 3000));
        final dio = testDio();
        final adapter = mockServer(dio)
          ..onGet(
            '/api/v1/printers/1/external-slots',
            (s) => s.reply(200, {
              '254': {'name': 'Feeder', 'link': 'http://feeder.local/'},
              '255': {'name': 'Dryer', 'link': null},
            }),
          );
        for (final tray in [254, 255]) {
          adapter.onPut(
            '/api/v1/printers/1/external-slots/$tray',
            (s) => s.reply(200, {'name': 'x', 'link': null}),
            data: Matchers.any,
          );
        }
        final log = captureRequests(dio);
        await tester.pumpWidget(
          _scope(
            Scaffold(
              body: SingleChildScrollView(
                child: PrinterCard(item: realItem(top: {'state': 'IDLE'})),
              ),
            ),
            extra: [
              printerCommandsRepositoryProvider.overrideWithValue(
                PrinterCommandsRepository(dio),
              ),
              externalSlotsSupportedProvider.overrideWithValue(
                const AsyncData(true),
              ),
            ],
          ),
        );
        await tester.pump();
        await tester.tap(find.text(pl.detailsShow));
        await _settleCard(tester);
        await tester.tap(byLogId('printer.external_slots_edit'));
        await _settleCard(tester);

        // One input renamed with a new link, the other cleared.
        await tester.enterText(field('external_slots.name', 0), '  Spool box ');
        await tester.enterText(
          field('external_slots.link', 0),
          'http://192.168.1.40:8080/',
        );
        await tester.enterText(field('external_slots.name', 1), '');
        await tester.tap(saveButton());
        await _settleCard(tester);

        // Replayed by `external_slots_contract_test.dart`.
        expectSentAsRecorded('external_slot_save', writesOf(log.requests));
      });

      testWidgets('emptying both fields clears the name', (tester) async {
        final commands = await openCard(tester, stored: both);
        await tester.tap(byLogId('printer.external_slots_edit'));
        await _settleCard(tester);

        await tester.enterText(field('external_slots.name', 0), '');
        await tester.enterText(field('external_slots.link', 0), '');
        await tester.tap(saveButton());
        await _settleCard(tester);

        expect(commands.calls.where((c) => c.startsWith('saveExternalSlot')), [
          'saveExternalSlot:1:254::',
        ]);
        expect(find.text('Feeder'), findsNothing);
        expect(find.text('TPU'), findsOneWidget);
      });

      testWidgets('saving nothing changed sends nothing and closes', (
        tester,
      ) async {
        final commands = await openCard(tester, stored: both);
        await tester.tap(byLogId('printer.external_slots_edit'));
        await _settleCard(tester);

        await tester.tap(saveButton());
        await _settleCard(tester);

        expect(
          commands.calls.where((c) => c.startsWith('saveExternalSlot')),
          isEmpty,
        );
        expect(byLogId('sheet.external_slots'), findsNothing);
      });

      testWidgets('a link that is not an address says so and holds Save back', (
        tester,
      ) async {
        final commands = await openCard(tester, stored: both);
        await tester.tap(byLogId('printer.external_slots_edit'));
        await _settleCard(tester);

        await tester.enterText(field('external_slots.link', 1), 'dryer.local');
        await tester.pump();

        expect(find.text(pl.externalSlotLinkInvalid), findsOneWidget);
        expect(tester.widget<FilledButton>(saveButton()).onPressed, isNull);
        expect(
          commands.calls.where((c) => c.startsWith('saveExternalSlot')),
          isEmpty,
        );

        // Mending it lets go.
        await tester.enterText(
          field('external_slots.link', 1),
          'http://dryer.local',
        );
        await tester.pump();
        expect(find.text(pl.externalSlotLinkInvalid), findsNothing);
        expect(tester.widget<FilledButton>(saveButton()).onPressed, isNotNull);
      });

      testWidgets('a refused link is worded as the link, anything else as a '
          'failed save, and the form stays', (tester) async {
        final commands = await openCard(tester, stored: both);
        await tester.tap(byLogId('printer.external_slots_edit'));
        await _settleCard(tester);
        await tester.enterText(field('external_slots.name', 0), 'Other');

        commands.errors['saveExternalSlot'] = const ApiException(
          AppErrorCode.badResponse,
          statusCode: 422,
        );
        await tester.tap(saveButton());
        await _settleCard(tester);
        expect(find.text(pl.externalSlotSaveFailed), findsOneWidget);
        expect(byLogId('sheet.external_slots'), findsOneWidget);

        commands.errors['saveExternalSlot'] = const ApiException(
          AppErrorCode.badResponse,
          statusCode: 500,
        );
        await tester.tap(saveButton());
        await _settleCard(tester);
        expect(find.text(pl.externalSlotSaveError), findsOneWidget);
        expect(find.text(pl.externalSlotSaveFailed), findsNothing);
        // Usable again, with what was typed.
        expect(tester.widget<FilledButton>(saveButton()).onPressed, isNotNull);
        expect(
          tester
              .widget<EditableText>(field('external_slots.name', 0))
              .controller
              .text,
          'Other',
        );
      });

      testWidgets('a second tap on Save while it is sent sends once', (
        tester,
      ) async {
        final commands = await openCard(tester, stored: both);
        await tester.tap(byLogId('printer.external_slots_edit'));
        await _settleCard(tester);
        await tester.enterText(field('external_slots.name', 0), 'Other');

        final hold = commands.holds['saveExternalSlot'] = Completer<void>();
        await tester.tap(saveButton());
        await tester.pump();
        expect(tester.widget<FilledButton>(saveButton()).onPressed, isNull);
        await tester.tap(saveButton(), warnIfMissed: false);
        hold.complete();
        await _settleCard(tester);

        expect(
          commands.calls.where((c) => c.startsWith('saveExternalSlot')),
          hasLength(1),
        );
      });

      testWidgets(
        'a save in flight keeps the sheet against Back, and closes it '
        'once saved, leaving the screen behind it',
        (tester) async {
          final commands = await openCard(tester, stored: both);
          await tester.tap(byLogId('printer.external_slots_edit'));
          await _settleCard(tester);
          await tester.enterText(field('external_slots.name', 0), 'Other');
          await tester.enterText(field('external_slots.name', 1), 'Heater');

          final hold = commands.holds['saveExternalSlot'] = Completer<void>();
          await tester.tap(saveButton());
          await tester.pump();
          // Back, and the scrim, are refused while the writes are going out.
          await tester.binding.handlePopRoute();
          await _settleCard(tester);
          expect(byLogId('sheet.external_slots'), findsOneWidget);

          hold.complete();
          await _settleCard(tester);
          expect(byLogId('sheet.external_slots'), findsNothing);
          // Both inputs were written, and the card is still there.
          expect(
            commands.calls.where((c) => c.startsWith('saveExternalSlot')),
            hasLength(2),
          );
          expect(find.text(pl.detailsHide), findsOneWidget);
        },
      );

      testWidgets('a field put back after a save that failed part-way, with the '
          'reload failing too, is still sent', (tester) async {
        final commands = await openCard(tester);
        await tester.tap(byLogId('printer.external_slots_edit'));
        await _settleCard(tester);
        await tester.enterText(field('external_slots.name', 0), 'Feeder');
        await tester.enterText(field('external_slots.name', 1), 'Dryer');

        // The first input is saved, the second is not, and the card cannot read
        // what the server holds now.
        commands.failSaveFor.add(255);
        commands.externalSlotsError = const ApiException(
          AppErrorCode.badResponse,
          statusCode: 500,
        );
        await tester.tap(saveButton());
        await _settleCard(tester);
        expect(find.text(pl.externalSlotSaveError), findsOneWidget);
        expect(commands.stored.nameOf(254), 'Feeder');

        // The user takes the first back and saves again.
        commands.failSaveFor.clear();
        await tester.enterText(field('external_slots.name', 0), '');
        await tester.tap(saveButton());
        await _settleCard(tester);

        expect(commands.calls.where((c) => c.startsWith('saveExternalSlot')), [
          'saveExternalSlot:1:254:Feeder:',
          'saveExternalSlot:1:255:Dryer:',
          // 254 is cleared, though the sheet never saw a reload say so.
          'saveExternalSlot:1:254::',
          'saveExternalSlot:1:255:Dryer:',
        ]);
        expect(commands.stored.nameOf(254), isNull);
      });

      testWidgets('a slot sheet opened with nobody watching the names has '
          'them, as the controller opens it', (tester) async {
        useLogicalWindow(tester, const Size(360, 3000));
        final commands = RecordingCommands()..stored = both;
        final item = realItem(top: {'state': 'IDLE'});
        await tester.pumpWidget(
          _scope(
            Scaffold(
              body: Consumer(
                builder: (context, ref, _) => TextButton(
                  onPressed: () => showExternalSlotSheet(
                    context,
                    ref,
                    status: item.status!,
                    nozzleCount: 2,
                    spoolIndex: 0,
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
            extra: [
              printerCommandsRepositoryProvider.overrideWithValue(commands),
              externalSlotsSupportedProvider.overrideWithValue(
                const AsyncData(true),
              ),
            ],
          ),
        );
        await tester.tap(find.text('open'));
        await _settleCard(tester);

        expect(find.textContaining('X2D-3DP · Feeder'), findsOneWidget);
        expect(byLogId('assign_spool.external_open'), findsOneWidget);
      });

      testWidgets('the editor does not draw its fields over names it could not '
          'read', (tester) async {
        final commands = await openCard(
          tester,
          stored: both,
          readError: const ApiException(
            AppErrorCode.badResponse,
            statusCode: 500,
          ),
        );
        // The card falls back to the default labels.
        expect(find.text('Feeder'), findsNothing);

        await tester.tap(byLogId('printer.external_slots_edit'));
        await _settleCard(tester);
        expect(find.text(pl.externalSlotLoadFailed), findsOneWidget);
        expect(byLogId('external_slots.name'), findsNothing);

        commands.externalSlotsError = null;
        await tester.tap(byLogId('external_slots.retry'));
        await _settleCard(tester);
        expect(byLogId('external_slots.name'), findsNWidgets(2));
        expect(
          tester
              .widget<EditableText>(field('external_slots.name', 0))
              .controller
              .text,
          'Feeder',
        );
      });

      testWidgets('the slot sheet carries the name, opens the link and names '
          'that one input', (tester) async {
        final commands = await openCard(tester, stored: both);

        await openHolder(tester, 'TPU');
        expect(find.textContaining('X2D-3DP · Feeder'), findsOneWidget);
        expect(
          find.descendant(
            of: byLogId('assign_spool.external_open'),
            matching: find.text(pl.externalSlotOpen('Feeder')),
          ),
          findsOneWidget,
        );

        await tester.tap(byLogId('assign_spool.external_name'));
        await _settleCard(tester);
        expect(byLogId('sheet.assign_spool'), findsNothing);
        // One input, prefilled, and no heading of its own to tell two apart.
        expect(byLogId('external_slots.name'), findsOneWidget);
        expect(
          tester
              .widget<EditableText>(field('external_slots.name', 0))
              .controller
              .text,
          'Feeder',
        );
        await tester.enterText(field('external_slots.name', 0), 'Spool box');
        await tester.tap(saveButton());
        await _settleCard(tester);
        expect(commands.calls.where((c) => c.startsWith('saveExternalSlot')), [
          'saveExternalSlot:1:254:Spool box:http://feeder.local/',
        ]);
      });

      testWidgets('an input with no link has no Open button', (tester) async {
        await openCard(tester, stored: both);

        // The holder by its name: an AMS slot holds PLA too.
        await tester.ensureVisible(find.text('Dryer'));
        await tester.tap(find.text('Dryer'));
        await _settleCard(tester);
        expect(find.textContaining('X2D-3DP · Dryer'), findsOneWidget);
        expect(byLogId('assign_spool.external_open'), findsNothing);
        expect(byLogId('assign_spool.external_name'), findsOneWidget);
      });

      testWidgets('an AMS slot has neither', (tester) async {
        await openCard(tester, stored: both);

        await _openPlaSlot(tester);
        expect(byLogId('assign_spool.external_open'), findsNothing);
        expect(byLogId('assign_spool.external_name'), findsNothing);
      });

      testWidgets('the compact tiles keep their text, and the sheet of a tile '
          'still has the name', (tester) async {
        await openCard(tester, stored: both, compact: true);

        expect(find.text('Feeder'), findsNothing);
        expect(find.text('Dryer'), findsNothing);
        expect(byLogId('printer.external_slots_edit'), findsNothing);

        await openHolder(tester, 'TPU');
        expect(find.textContaining('X2D-3DP · Feeder'), findsOneWidget);
        expect(byLogId('assign_spool.external_open'), findsOneWidget);
      });

      for (final scale in testTextScales) {
        testWidgets('a name of the longest allowed length fits at '
            '${scale * 100}% text', (tester) async {
          final long = 'A feeder box on the left of the machine, mind it.';
          expect(long.length, lessThanOrEqualTo(externalSlotNameMax));
          await openCard(
            tester,
            scale: scale,
            stored: ExternalSlotSettings({
              254: ExternalSlotSetting(
                name: long,
                link: 'http://feeder.local/',
              ),
              255: dryer,
            }),
          );

          expect(tester.takeException(), isNull);
          expect(find.textContaining('A feeder box'), findsOneWidget);
          await tester.tap(byLogId('printer.external_slots_edit'));
          await _settleCard(tester);
          expect(tester.takeException(), isNull);
        });
      }
    });

    group('drying plan (#3892)', () {
      DryingPlanTray tray(
        int slot, {
        String? material = 'PETG',
        int? temp = 65,
        int? hours = 12,
        String? source = 'studio',
        bool limiting = false,
        bool longest = false,
        bool notLoaded = false,
      }) => DryingPlanTray(
        slot: slot,
        material: material,
        source: source,
        temp: temp,
        hours: hours,
        limiting: limiting,
        longest: longest,
        assignedNotLoaded: notLoaded,
      );

      // Three PETG that want 65 °C for 12 h and a PLA that wants 55 °C for 8:
      // the dryer runs 55 °C, and the PETG will only partly dry.
      DryingPlan mixed({
        int? inletSafeTemp,
        int? temp = 55,
        List<int> pullOut = const [],
      }) => DryingPlan(
        amsId: 0,
        printing: false,
        temp: temp,
        hours: 12,
        filament: 'PLA',
        inletSafeTemp: inletSafeTemp,
        pullOutSlots: pullOut,
        limitingSlots: const [3],
        longestSlots: const [0, 1, 2],
        trays: [
          tray(0, longest: true),
          tray(1, longest: true),
          tray(2, longest: true),
          tray(3, material: 'PLA', temp: 55, hours: 8, limiting: true),
        ],
      );

      const running = {
        'dry_time': 312,
        'dry_status': 2,
        'dry_target_temp': 55,
        'dry_filament': 'PLA',
        'dry_duration_hours': 8,
      };

      Future<RecordingCommands> openSheet(
        WidgetTester tester, {
        DryingPlan? plan,
        Object? error,
        Completer<void>? gate,
        double scale = 1,
        Map<String, Object?> unit = const {},
        List<Override> extra = const [],
        bool supported = true,
        PrinterWithStatus? item,
      }) async {
        useLogicalWindow(tester, const Size(360, 3000));
        final commands = RecordingCommands()
          ..plan = plan
          ..planError = error
          ..planGate = gate;
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              textScaler: TextScaler.linear(scale),
              size: const Size(360, 3000),
            ),
            child: _scope(
              Scaffold(
                body: SingleChildScrollView(
                  child: PrinterCard(
                    item: item ?? realItem(unit: unit, top: {'state': 'IDLE'}),
                  ),
                ),
              ),
              extra: [
                printerCommandsRepositoryProvider.overrideWithValue(commands),
                dryingPlanSupportedProvider.overrideWithValue(
                  AsyncData(supported),
                ),
                ...extra,
              ],
            ),
          ),
        );
        await tester.pump();
        await tester.tap(find.text(pl.detailsShow));
        await _settleCard(tester);
        await tester.tap(byLogId('printer.drying'));
        await _settleCard(tester);
        return commands;
      }

      /// The temperature chip reading [text]: every chip shares one log id.
      Finder dryPreset(String text) => find.descendant(
        of: byLogId('drying.temp_preset'),
        matching: find.text(text),
      );

      String filament(WidgetTester tester) => tester
          .widget<EditableText>(
            find.descendant(
              of: byLogId('drying.filament'),
              matching: find.byType(EditableText),
            ),
          )
          .controller
          .text;

      testWidgets('the dryer\'s slots, the plan\'s note and the pickers it '
          'seeds', (tester) async {
        final commands = await openSheet(tester, plan: mixed());

        expect(commands.calls, contains('dryingPlan:1:0'));
        expect(find.text(pl.ctrlDryDryerSlots.toUpperCase()), findsOneWidget);
        // What Start will run, from the plan.
        expect(find.text('55°C · ${pl.ctrlDryHours(12)}'), findsOneWidget);
        expect(filament(tester), 'PLA');
        expect(find.text('55°'), findsWidgets);
        expect(find.text(pl.ctrlDrySpools(4)), findsOneWidget);
        expect(
          find.text(
            [
              pl.ctrlDryWantsTempSlots('1, 2, 3', 65),
              pl.ctrlDryTimeBy(3, 12, '1, 2, 3'),
            ].join(' · '),
          ),
          findsOneWidget,
        );
      });

      testWidgets('the slots fold into one line and open on a tap', (
        tester,
      ) async {
        await openSheet(tester, plan: mixed());
        expect(byLogId('drying.slot'), findsNothing);

        await tester.tap(byLogId('drying.slots_toggle'));
        await _settleCard(tester);

        expect(byLogId('drying.slot'), findsNWidgets(4));
        // The temperature the plan gives each spool.
        expect(find.text('65°'), findsWidgets);
        await tester.tap(byLogId('drying.slots_toggle'));
        await _settleCard(tester);
        expect(byLogId('drying.slot'), findsNothing);
      });

      testWidgets('a server with no plan gets the sheet it always had', (
        tester,
      ) async {
        await openSheet(tester);

        expect(find.text(pl.ctrlDryDryerSlots.toUpperCase()), findsNothing);
        expect(find.text(pl.ctrlDryPlanFailed), findsNothing);
        expect(byLogId('drying.start'), findsOneWidget);
      });

      testWidgets('a server before the route is never asked', (tester) async {
        final commands = await openSheet(
          tester,
          plan: mixed(),
          supported: false,
        );

        expect(
          commands.calls.where((c) => c.startsWith('dryingPlan')),
          isEmpty,
        );
        expect(find.text(pl.ctrlDryDryerSlots.toUpperCase()), findsNothing);
      });

      testWidgets('a plan that fails says so and keeps the presets', (
        tester,
      ) async {
        await openSheet(tester, error: StateError('boom'));

        expect(find.text(pl.ctrlDryPlanFailed), findsOneWidget);
        expect(filament(tester), 'PETG');
      });

      testWidgets('Start waits for the plan, so a cycle never starts from an '
          'older answer', (tester) async {
        final gate = Completer<void>();
        final commands = await openSheet(tester, plan: mixed(), gate: gate);

        expect(find.text(pl.ctrlDryPlanLoading), findsOneWidget);
        await tester.ensureVisible(byLogId('drying.start'));
        await tester.tap(byLogId('drying.start'), warnIfMissed: false);
        await _settleCard(tester);
        expect(
          commands.calls.where((c) => c.startsWith('dryStart')),
          isEmpty,
          reason: 'the plan is still out',
        );

        gate.complete();
        await _settleCard(tester);
        expect(find.text(pl.ctrlDryPlanLoading), findsNothing);
        await tester.ensureVisible(byLogId('drying.start'));
        await tester.tap(byLogId('drying.start'));
        await _settleCard(tester);
        expect(commands.calls, contains('dryStart:1:0:55:12:PLA'));
      });

      testWidgets('a hand-set temperature outlives a plan that arrives late', (
        tester,
      ) async {
        final gate = Completer<void>();
        final commands = await openSheet(tester, plan: mixed(), gate: gate);

        await tester.ensureVisible(dryPreset('45°'));
        await tester.tap(dryPreset('45°'));
        await _settleCard(tester);
        gate.complete();
        await _settleCard(tester);

        await tester.ensureVisible(byLogId('drying.start'));
        await tester.tap(byLogId('drying.start'));
        await _settleCard(tester);
        // The temperature stays the user's; the hours and the filament, which
        // they did not touch, come from the plan.
        expect(commands.calls, contains('dryStart:1:0:45:12:PLA'));
      });

      testWidgets('the pull-out note starts safe and offers the higher '
          'temperature as an opt-in, and back', (tester) async {
        await openSheet(
          tester,
          plan: mixed(temp: 80, inletSafeTemp: 65, pullOut: [0]),
          unit: {'module_type': 'n3s'},
        );

        expect(byLogId('drying.pull_out'), findsOneWidget);
        expect(find.text(pl.ctrlDryPullOutFirst(80)), findsOneWidget);

        await tester.ensureVisible(byLogId('drying.pull_out'));
        await tester.tap(byLogId('drying.pull_out'));
        await _settleCard(tester);
        expect(find.text(pl.ctrlDryKeepLoaded(65)), findsOneWidget);
        expect(find.text('80°C · ${pl.ctrlDryHours(12)}'), findsOneWidget);

        await tester.ensureVisible(byLogId('drying.keep_loaded'));
        await tester.tap(byLogId('drying.keep_loaded'));
        await _settleCard(tester);
        expect(find.text('65°C · ${pl.ctrlDryHours(12)}'), findsOneWidget);
      });

      testWidgets('the pull-out note offers only what the dryer reaches', (
        tester,
      ) async {
        // An AMS 2 Pro stops at 65 °C: a plan asking more is offered at 65.
        await openSheet(
          tester,
          plan: mixed(temp: 80, inletSafeTemp: 55, pullOut: [0]),
        );

        expect(find.text(pl.ctrlDryPullOutFirst(65)), findsOneWidget);
        expect(find.text(pl.ctrlDryPullOutFirst(80)), findsNothing);
      });

      testWidgets('with nothing above the safe temperature once held to the '
          'dryer, there is no opt-in', (tester) async {
        await openSheet(
          tester,
          plan: mixed(temp: 70, inletSafeTemp: 65, pullOut: [0]),
        );

        expect(byLogId('drying.pull_out'), findsNothing);
        expect(byLogId('drying.keep_loaded'), findsNothing);
      });

      testWidgets('a temperature past a spool is warned about', (tester) async {
        await openSheet(tester, plan: mixed());
        await tester.ensureVisible(dryPreset('65°'));
        await tester.tap(dryPreset('65°'));
        await _settleCard(tester);

        expect(find.text(pl.ctrlDryOverLimit(1, 65, '4')), findsOneWidget);
      });

      testWidgets('a plan with no settings says the preset is used', (
        tester,
      ) async {
        await openSheet(
          tester,
          plan: const DryingPlan(amsId: 0, printing: false),
        );

        expect(find.text(pl.ctrlDryPlanNoSettings), findsOneWidget);
        expect(filament(tester), 'PETG');
      });

      for (final scale in testTextScales) {
        testWidgets('Start stays on screen under the scroll, at text scale '
            '$scale', (tester) async {
          useLogicalWindow(tester, const Size(360, 640));
          final commands = RecordingCommands()..plan = mixed();
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                textScaler: TextScaler.linear(scale),
                size: const Size(360, 640),
              ),
              child: _scope(
                Scaffold(
                  body: SingleChildScrollView(
                    child: PrinterCard(item: realItem(top: {'state': 'IDLE'})),
                  ),
                ),
                extra: [
                  printerCommandsRepositoryProvider.overrideWithValue(commands),
                  dryingPlanSupportedProvider.overrideWithValue(
                    const AsyncData(true),
                  ),
                ],
              ),
            ),
          );
          await tester.pump();
          await tester.ensureVisible(find.text(pl.detailsShow));
          await tester.tap(find.text(pl.detailsShow));
          await _settleCard(tester);
          await tester.ensureVisible(byLogId('printer.drying'));
          await tester.tap(byLogId('printer.drying'));
          await _settleCard(tester);
          await tester.tap(byLogId('drying.slots_toggle'));
          await _settleCard(tester);

          final start = tester.getRect(byLogId('drying.start'));
          expect(start.bottom, lessThanOrEqualTo(640));
          expect(start.height, greaterThanOrEqualTo(48));
          await tester.tap(byLogId('drying.start'));
          await _settleCard(tester);
          expect(commands.calls, contains('dryStart:1:0:55:12:PLA'));
        });
      }

      testWidgets('a slot row opens the slot, where a spool is assigned', (
        tester,
      ) async {
        final item = realItem(top: {'state': 'IDLE'});
        final commands = await openSheet(
          tester,
          plan: mixed(),
          item: item,
          extra: [
            printerStatusesProvider.overrideWith(
              () => FixedStatuses.of([item.status!]),
            ),
          ],
        );
        expect(commands.calls, contains('dryingPlan:1:0'));

        await tester.tap(byLogId('drying.slots_toggle'));
        await _settleCard(tester);
        await tester.ensureVisible(byLogId('drying.slot').first);
        await tester.tap(byLogId('drying.slot').first);
        await _settleCard(tester);

        expect(byLogId('sheet.assign_spool'), findsOneWidget);
      });

      group('rotating the spools', () {
        // Nothing in the tube: every tray out of state 11, and no active slot.
        final free = {
          for (var i = 0; i < 4; i++) i: <String, Object?>{'state': 10},
        };

        PrinterWithStatus freeItem({Map<String, Object?> unit = const {}}) =>
            realItem(
              unit: unit,
              trays: free,
              top: {'state': 'IDLE', 'tray_now': 255},
            );

        testWidgets('the switch is there on an AMS 2 Pro, and what it says '
            'is sent', (tester) async {
          final commands = await openSheet(tester, item: freeItem());

          expect(byLogId('drying.rotate'), findsOneWidget);
          expect(find.text(pl.ctrlDryRotateUnavailable), findsNothing);
          await tester.ensureVisible(byLogId('drying.rotate'));
          await tester.tap(byLogId('drying.rotate'));
          await _settleCard(tester);
          await tester.ensureVisible(byLogId('drying.start'));
          await tester.tap(byLogId('drying.start'));
          await _settleCard(tester);

          expect(
            commands.calls.where((c) => c.startsWith('dryStart')).single,
            endsWith(':rotate'),
          );
        });

        testWidgets('it starts off, and off sends nothing about it', (
          tester,
        ) async {
          final commands = await openSheet(tester, item: freeItem());

          await tester.ensureVisible(byLogId('drying.start'));
          await tester.tap(byLogId('drying.start'));
          await _settleCard(tester);

          expect(
            commands.calls.where((c) => c.startsWith('dryStart')).single,
            isNot(contains('rotate')),
          );
        });

        testWidgets('a slot loaded to the toolhead locks it, with the reason', (
          tester,
        ) async {
          // The fixture's own trays are in the tube (state 11).
          await openSheet(tester);

          expect(find.text(pl.ctrlDryRotateUnavailable), findsOneWidget);
        });

        testWidgets('a switch left on is not sent once a slot has been '
            'loaded', (tester) async {
          final item = freeItem();
          final live = FixedStatuses.of([item.status!]);
          final commands = await openSheet(
            tester,
            item: item,
            extra: [printerStatusesProvider.overrideWith(() => live)],
          );
          await tester.ensureVisible(byLogId('drying.rotate'));
          await tester.tap(byLogId('drying.rotate'));
          await _settleCard(tester);

          // A spool is fed to the toolhead while the sheet is open.
          live.put(
            realItem(
              trays: {
                for (var i = 0; i < 4; i++)
                  i: <String, Object?>{'state': i == 1 ? 11 : 10},
              },
              top: {'state': 'IDLE', 'tray_now': 255},
            ).status!,
          );
          await _settleCard(tester);
          expect(find.text(pl.ctrlDryRotateUnavailable), findsOneWidget);
          await tester.ensureVisible(byLogId('drying.start'));
          await tester.tap(byLogId('drying.start'));
          await _settleCard(tester);

          expect(
            commands.calls.where((c) => c.startsWith('dryStart')).single,
            isNot(contains('rotate')),
          );
        });

        testWidgets('the active slot of the printer locks it too', (
          tester,
        ) async {
          // Slot 2 of this unit is the printer's active tray.
          final item = realItem(
            trays: free,
            top: {'state': 'IDLE', 'tray_now': 2},
          );
          await openSheet(
            tester,
            item: item,
            extra: [
              printerStatusesProvider.overrideWith(
                () => FixedStatuses.of([item.status!]),
              ),
            ],
          );

          expect(find.text(pl.ctrlDryRotateUnavailable), findsOneWidget);
        });

        testWidgets('an AMS 3H cannot turn its spools, so it has no switch', (
          tester,
        ) async {
          await openSheet(
            tester,
            unit: {
              'id': 32,
              'ams_type': 6,
              'module_type': 'n10a',
              'dryer_slots': [2, 3],
            },
          );

          expect(byLogId('drying.rotate'), findsNothing);
        });

        testWidgets('a restart carries it', (tester) async {
          final item = realItem(
            unit: running,
            trays: free,
            top: {'state': 'IDLE', 'tray_now': 255},
          );
          final live = FixedStatuses.of([item.status!]);
          final commands = await openSheet(
            tester,
            item: item,
            extra: [printerStatusesProvider.overrideWith(() => live)],
          );
          await tester.tap(byLogId('drying.change'));
          await _settleCard(tester);
          await tester.ensureVisible(byLogId('drying.rotate'));
          await tester.tap(byLogId('drying.rotate'));
          await _settleCard(tester);

          await tester.tap(byLogId('drying.restart'));
          await tester.pump();
          live.put(
            realItem(
              unit: {'dry_time': 0, 'dry_status': 0},
              trays: free,
              top: {'state': 'IDLE', 'tray_now': 255},
            ).status!,
          );
          await tester.pump(const Duration(seconds: 2));
          await _settleCard(tester);

          expect(
            commands.calls.where((c) => c.startsWith('dryStart')).single,
            endsWith(':rotate'),
          );
        });

        testWidgets('dismissed just before the restart is answered, only the '
            'sheet goes', (tester) async {
          final item = realItem(unit: running, top: {'state': 'IDLE'});
          final live = FixedStatuses.of([item.status!]);
          final commands = await openSheet(
            tester,
            item: item,
            extra: [printerStatusesProvider.overrideWith(() => live)],
          );
          final held = commands.holds['dryStart'] = Completer<void>();
          await tester.tap(byLogId('drying.change'));
          await _settleCard(tester);
          await tester.tap(byLogId('drying.restart'));
          await tester.pump();
          live.put(
            realItem(
              unit: {'dry_time': 0, 'dry_status': 0},
              top: {'state': 'IDLE'},
            ).status!,
          );
          await tester.pump(const Duration(seconds: 2));
          await _settleCard(tester);
          expect(commands.calls.last, startsWith('dryStart'));

          await tester.binding.handlePopRoute();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          expect(byLogId('sheet.drying'), findsOneWidget);
          held.complete();
          await _settleCard(tester);

          expect(byLogId('sheet.drying'), findsNothing);
          expect(find.byType(PrinterCard), findsOneWidget);
        });

        testWidgets('a spool fed to the toolhead during the restart wait '
            'turns the rotation off', (tester) async {
          final item = realItem(
            unit: running,
            trays: free,
            top: {'state': 'IDLE', 'tray_now': 255},
          );
          final live = FixedStatuses.of([item.status!]);
          final commands = await openSheet(
            tester,
            item: item,
            extra: [printerStatusesProvider.overrideWith(() => live)],
          );
          await tester.tap(byLogId('drying.change'));
          await _settleCard(tester);
          await tester.ensureVisible(byLogId('drying.rotate'));
          await tester.tap(byLogId('drying.rotate'));
          await _settleCard(tester);

          await tester.tap(byLogId('drying.restart'));
          await tester.pump();
          // Idle by now, but a slot is in the tube: the firmware would refuse a
          // start that turns the spools.
          live.put(
            realItem(
              unit: {'dry_time': 0, 'dry_status': 0},
              trays: {
                for (var i = 0; i < 4; i++)
                  i: <String, Object?>{'state': i == 0 ? 11 : 10},
              },
              top: {'state': 'IDLE', 'tray_now': 255},
            ).status!,
          );
          await tester.pump(const Duration(seconds: 2));
          await _settleCard(tester);

          expect(
            commands.calls.where((c) => c.startsWith('dryStart')).single,
            isNot(contains('rotate')),
          );
        });

        testWidgets('the request it makes carries rotate_tray', (tester) async {
          useLogicalWindow(tester, const Size(360, 3000));
          final dio = testDio();
          mockServer(dio).onPost(
            '/api/v1/printers/1/drying/start',
            (server) => server.reply(200, {'status': 'drying_started'}),
          );
          final log = captureRequests(dio);
          await tester.pumpWidget(
            _scope(
              Scaffold(
                body: SingleChildScrollView(
                  child: PrinterCard(item: freeItem()),
                ),
              ),
              extra: [
                printerCommandsRepositoryProvider.overrideWithValue(
                  PrinterCommandsRepository(dio),
                ),
                dryingPlanSupportedProvider.overrideWithValue(
                  const AsyncData(false),
                ),
              ],
            ),
          );
          await tester.pump();
          await tester.tap(find.text(pl.detailsShow));
          await _settleCard(tester);
          await tester.tap(byLogId('printer.drying'));
          await _settleCard(tester);
          await tester.ensureVisible(byLogId('drying.rotate'));
          await tester.tap(byLogId('drying.rotate'));
          await _settleCard(tester);
          await tester.ensureVisible(byLogId('drying.start'));
          await tester.tap(byLogId('drying.start'));
          await _settleCard(tester);

          // No dryer in the contract stack can turn spools, so this is not
          // replayed there; `drying_plan_contract_test.dart` checks the server
          // names the parameter.
          expectSentAsRecorded(
            'ams_drying_start_rotate',
            writesOf(log.requests),
          );
        });
      });

      testWidgets('a presets table that lands after the plan does not undo '
          'it', (tester) async {
        final commands = await openSheet(tester, plan: mixed());
        expect(filament(tester), 'PLA');

        // The server's own table arrives late, with a PETG row the sheet's
        // first loaded tray would open on.
        final container = ProviderScope.containerOf(
          tester.element(byLogId('sheet.drying')),
        );
        container.read(serverSettingsProvider.notifier).adopt({
          'drying_presets': jsonEncode({
            'PETG': {'n3f': 60, 'n3s': 60, 'n3f_hours': 9, 'n3s_hours': 9},
          }),
        }, from: container.read(serverSettingsRepositoryProvider));
        await _settleCard(tester);

        await tester.ensureVisible(byLogId('drying.start'));
        await tester.tap(byLogId('drying.start'));
        await _settleCard(tester);
        expect(commands.calls, contains('dryStart:1:0:55:12:PLA'));
      });

      testWidgets('a plan is asked again when the printer starts printing', (
        tester,
      ) async {
        final item = realItem(top: {'state': 'IDLE'});
        final live = FixedStatuses.of([item.status!]);
        final commands = await openSheet(
          tester,
          plan: mixed(),
          item: item,
          extra: [printerStatusesProvider.overrideWith(() => live)],
        );
        expect(
          commands.calls.where((c) => c.startsWith('dryingPlan')),
          hasLength(1),
        );

        live.put(realItem(top: {'state': 'RUNNING'}).status!);
        await _settleCard(tester);

        expect(
          commands.calls.where((c) => c.startsWith('dryingPlan')),
          hasLength(2),
          reason: 'the plan is cooler while it prints',
        );
      });

      testWidgets('an AMS 3H that has not said which slots it heats says so', (
        tester,
      ) async {
        await openSheet(
          tester,
          plan: const DryingPlan(amsId: 32, printing: false, dryerSlots: []),
          unit: {
            'id': 32,
            'ams_type': 6,
            'module_type': 'n10a',
            'dryer_slots': <int>[],
          },
        );

        expect(find.text(pl.ctrlDryDryerSlotsUnknown), findsOneWidget);
        expect(byLogId('drying.slots_toggle'), findsNothing);
        // The ambient slots are not the dryer's: nothing to open on.
        expect(filament(tester), 'PLA');
      });

      group('a running cycle', () {
        testWidgets('shows the time left, its length and the readings', (
          tester,
        ) async {
          await openSheet(tester, plan: mixed(), unit: running);

          expect(
            find.descendant(
              of: byLogId('sheet.drying'),
              matching: find.textContaining(
                pl.ctrlDryLeft('5h 12min'),
                findRichText: true,
              ),
            ),
            findsOneWidget,
          );
          expect(find.text(pl.ctrlDryOfTotal('8h')), findsOneWidget);
          expect(byLogId('drying.start'), findsNothing);
          expect(byLogId('drying.change'), findsOneWidget);
          expect(byLogId('drying.stop'), findsOneWidget);
          expect(find.text('55°C'), findsWidgets);
        });

        testWidgets('a cycle of unknown length has the time and no bar', (
          tester,
        ) async {
          await openSheet(
            tester,
            unit: {...running, 'dry_duration_hours': null},
          );

          expect(
            find.descendant(
              of: byLogId('sheet.drying'),
              matching: find.byType(LinearProgressIndicator),
            ),
            findsNothing,
          );
          expect(find.text(pl.ctrlDryOfTotal('8h')), findsNothing);
        });

        testWidgets('Stop asks first, and a refusal sends nothing', (
          tester,
        ) async {
          final commands = await openSheet(tester, unit: running);

          await tester.tap(byLogId('drying.stop'));
          await _settleCard(tester);
          expect(find.text(pl.ctrlDryStopTitle), findsOneWidget);
          await tester.tap(find.text(pl.cancel));
          await _settleCard(tester);

          expect(commands.calls.where((c) => c.startsWith('dryStop')), isEmpty);
          expect(byLogId('drying.stop'), findsOneWidget);
        });

        testWidgets('Stop sends once it is confirmed', (tester) async {
          final commands = await openSheet(tester, unit: running);

          await tester.tap(byLogId('drying.stop'));
          await _settleCard(tester);
          await tester.tap(find.text(pl.ctrlStop).last);
          await _settleCard(tester);

          expect(commands.calls, contains('dryStop:1:0'));
        });

        testWidgets('Change opens the pickers over the plan and Back returns', (
          tester,
        ) async {
          final commands = await openSheet(
            tester,
            plan: mixed(),
            unit: running,
          );

          await tester.tap(byLogId('drying.change'));
          await _settleCard(tester);
          expect(byLogId('drying.restart'), findsOneWidget);
          expect(byLogId('drying.start'), findsNothing);
          expect(
            byLogId('drying.start_mode.now'),
            findsNothing,
            reason: 'a restart is always now',
          );
          expect(filament(tester), 'PLA');
          expect(
            commands.calls.where((c) => c.startsWith('dry')),
            isNot(contains(startsWith('dryStop'))),
            reason: 'Change alone stops nothing',
          );

          await tester.tap(byLogId('drying.change_back'));
          await _settleCard(tester);
          expect(byLogId('drying.stop'), findsOneWidget);
        });

        testWidgets('Restart stops, waits for an idle AMS, then starts what '
            'the pickers say', (tester) async {
          final item = realItem(unit: running, top: {'state': 'IDLE'});
          final live = FixedStatuses.of([item.status!]);
          final commands = await openSheet(
            tester,
            plan: mixed(),
            item: item,
            extra: [printerStatusesProvider.overrideWith(() => live)],
          );
          await tester.tap(byLogId('drying.change'));
          await _settleCard(tester);
          await tester.tap(dryPreset('45°'));
          await _settleCard(tester);

          await tester.tap(byLogId('drying.restart'));
          await tester.pump();
          expect(commands.calls, contains('dryStop:1:0'));
          expect(
            commands.calls.where((c) => c.startsWith('dryStart')),
            isEmpty,
            reason: 'the old cycle is still winding down',
          );

          // The AMS reports idle a few seconds later.
          await tester.pump(const Duration(seconds: 3));
          live.put(
            realItem(
              unit: {'dry_time': 0, 'dry_status': 0},
              top: {'state': 'IDLE'},
            ).status!,
          );
          await tester.pump(const Duration(seconds: 2));
          await _settleCard(tester);

          expect(commands.calls, contains('dryStart:1:0:45:12:PLA'));
        });

        testWidgets('a restart still starts the new cycle when the sheet is '
            'closed under it', (tester) async {
          final item = realItem(unit: running, top: {'state': 'IDLE'});
          final live = FixedStatuses.of([item.status!]);
          final commands = await openSheet(
            tester,
            plan: mixed(),
            item: item,
            extra: [printerStatusesProvider.overrideWith(() => live)],
          );
          await tester.tap(byLogId('drying.change'));
          await _settleCard(tester);
          await tester.tap(byLogId('drying.restart'));
          await tester.pump();

          // The user dismisses the sheet while the old cycle winds down.
          await tester.tapAt(const Offset(180, 20));
          await _settleCard(tester);
          expect(byLogId('sheet.drying'), findsNothing);

          live.put(
            realItem(
              unit: {'dry_time': 0, 'dry_status': 0},
              top: {'state': 'IDLE'},
            ).status!,
          );
          await tester.pump(const Duration(seconds: 2));
          await _settleCard(tester);

          expect(
            commands.calls.where((c) => c.startsWith('dryStart')),
            hasLength(1),
            reason: 'stopped and never restarted would leave the dryer cold',
          );
        });

        testWidgets('a restart is not started on the server the app moved to '
            'meanwhile', (tester) async {
          final item = realItem(unit: running, top: {'state': 'IDLE'});
          final live = FixedStatuses.of([item.status!]);
          final profile = SwitchableProfile.at('http://a.lan');
          final commands = await openSheet(
            tester,
            plan: mixed(),
            item: item,
            extra: [
              printerStatusesProvider.overrideWith(() => live),
              serverProfileProvider.overrideWith(() => profile),
            ],
          );
          await tester.tap(byLogId('drying.change'));
          await _settleCard(tester);
          await tester.tap(byLogId('drying.restart'));
          await tester.pump();
          await tester.tapAt(const Offset(180, 20));
          await _settleCard(tester);

          profile.moveTo('http://b.lan');
          // Its printer 1 has an AMS too, and an idle one.
          live.put(
            realItem(
              unit: {'dry_time': 0, 'dry_status': 0},
              top: {'state': 'IDLE'},
            ).status!,
          );
          await tester.pump(const Duration(seconds: 2));
          await _settleCard(tester);

          expect(commands.calls, contains('dryStop:1:0'));
          expect(
            commands.calls.where((c) => c.startsWith('dryStart')),
            isEmpty,
          );
          expect(find.text(pl.ctrlDryRestartNotIdle), findsOneWidget);
        });

        testWidgets('dismissed just before the wait runs out, the refused '
            'restart is said on the card', (tester) async {
          final item = realItem(unit: running, top: {'state': 'IDLE'});
          final commands = await openSheet(
            tester,
            item: item,
            extra: [
              printerStatusesProvider.overrideWith(
                () => FixedStatuses.of([item.status!]),
              ),
            ],
          );
          await tester.tap(byLogId('drying.change'));
          await _settleCard(tester);
          await tester.tap(byLogId('drying.restart'));
          await tester.pump();
          // The last of the 15 polls, one a second, comes at 14 s.
          await tester.pump(const Duration(milliseconds: 13900));
          await tester.binding.handlePopRoute();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          expect(byLogId('sheet.drying'), findsOneWidget);
          await tester.pump(const Duration(milliseconds: 50));
          await _settleCard(tester);

          expect(byLogId('sheet.drying'), findsNothing);
          expect(find.text(pl.ctrlDryRestartNotIdle), findsOneWidget);
          expect(
            commands.calls.where((c) => c.startsWith('dryStart')),
            isEmpty,
          );
        });

        testWidgets('a slot cannot be opened while a restart is out', (
          tester,
        ) async {
          final item = realItem(unit: running, top: {'state': 'IDLE'});
          final live = FixedStatuses.of([item.status!]);
          await openSheet(
            tester,
            plan: mixed(),
            item: item,
            extra: [printerStatusesProvider.overrideWith(() => live)],
          );
          await tester.tap(byLogId('drying.change'));
          await _settleCard(tester);
          await tester.tap(byLogId('drying.slots_toggle'));
          await _settleCard(tester);

          await tester.tap(byLogId('drying.restart'));
          await tester.pump();
          await tester.ensureVisible(byLogId('drying.slot').first);
          await tester.tap(byLogId('drying.slot').first, warnIfMissed: false);
          await tester.pump(const Duration(milliseconds: 300));

          expect(byLogId('sheet.assign_spool'), findsNothing);
          await tester.pump(const Duration(seconds: 20));
        });

        testWidgets('a cycle that ends under the Change view turns it back '
            'into a start', (tester) async {
          final item = realItem(unit: running, top: {'state': 'IDLE'});
          final live = FixedStatuses.of([item.status!]);
          await openSheet(
            tester,
            plan: mixed(),
            item: item,
            extra: [printerStatusesProvider.overrideWith(() => live)],
          );
          await tester.tap(byLogId('drying.change'));
          await _settleCard(tester);
          expect(byLogId('drying.restart'), findsOneWidget);

          live.put(
            realItem(
              unit: {'dry_time': 0, 'dry_status': 0},
              top: {'state': 'IDLE'},
            ).status!,
          );
          await _settleCard(tester);

          expect(byLogId('drying.restart'), findsNothing);
          expect(byLogId('drying.start'), findsOneWidget);
        });

        testWidgets('Back after a refused restart takes its warning away', (
          tester,
        ) async {
          final item = realItem(unit: running, top: {'state': 'IDLE'});
          final live = FixedStatuses.of([item.status!]);
          await openSheet(
            tester,
            plan: mixed(),
            item: item,
            extra: [printerStatusesProvider.overrideWith(() => live)],
          );
          await tester.tap(byLogId('drying.change'));
          await _settleCard(tester);
          await tester.tap(byLogId('drying.restart'));
          await tester.pump();
          // The AMS stops heating but spends the wait cooling (phase 3): not
          // drying any more, and not idle either.
          live.put(
            realItem(
              unit: {'dry_time': 0, 'dry_status': 3},
              top: {'state': 'IDLE'},
            ).status!,
          );
          await tester.pump(const Duration(seconds: 20));
          expect(find.text(pl.ctrlDryRestartNotIdle), findsOneWidget);
          expect(byLogId('drying.restart'), findsOneWidget);

          await tester.tap(byLogId('drying.change_back'));
          await _settleCard(tester);

          expect(byLogId('drying.start'), findsOneWidget);
          expect(find.text(pl.ctrlDryRestartNotIdle), findsNothing);
        });

        testWidgets('a refused restart is over once the AMS reaches idle', (
          tester,
        ) async {
          final item = realItem(unit: running, top: {'state': 'IDLE'});
          final live = FixedStatuses.of([item.status!]);
          await openSheet(
            tester,
            plan: mixed(),
            item: item,
            extra: [printerStatusesProvider.overrideWith(() => live)],
          );
          await tester.tap(byLogId('drying.change'));
          await _settleCard(tester);
          await tester.tap(byLogId('drying.restart'));
          await tester.pump();
          live.put(
            realItem(
              unit: {'dry_time': 0, 'dry_status': 3},
              top: {'state': 'IDLE'},
            ).status!,
          );
          await tester.pump(const Duration(seconds: 20));
          expect(find.text(pl.ctrlDryRestartNotIdle), findsOneWidget);

          // Cooling ends after the wait gave up.
          live.put(
            realItem(
              unit: {'dry_time': 0, 'dry_status': 0},
              top: {'state': 'IDLE'},
            ).status!,
          );
          await _settleCard(tester);

          expect(find.text(pl.ctrlDryRestartNotIdle), findsNothing);
          expect(byLogId('drying.restart'), findsNothing);
          expect(byLogId('drying.start'), findsOneWidget);
        });

        testWidgets(
          'a printer missing from the reports does not read as an idle '
          'dryer',
          (tester) async {
            // Opened on an idle unit, so the opening state is the idle one.
            final idle = realItem(
              unit: {'dry_time': 0, 'dry_status': 0},
              top: {'state': 'IDLE'},
            );
            final live = FixedStatuses.of([idle.status!]);
            await openSheet(
              tester,
              plan: mixed(),
              item: idle,
              extra: [printerStatusesProvider.overrideWith(() => live)],
            );
            // Another client starts a cycle; the user changes it and restarts.
            live.put(realItem(unit: running, top: {'state': 'IDLE'}).status!);
            await _settleCard(tester);
            await tester.tap(byLogId('drying.change'));
            await _settleCard(tester);
            await tester.tap(byLogId('drying.restart'));
            await tester.pump();
            live.put(
              realItem(
                unit: {'dry_time': 0, 'dry_status': 3},
                top: {'state': 'IDLE'},
              ).status!,
            );
            await tester.pump(const Duration(seconds: 20));
            expect(find.text(pl.ctrlDryRestartNotIdle), findsOneWidget);

            live.report(const {});
            await _settleCard(tester);

            expect(find.text(pl.ctrlDryRestartNotIdle), findsOneWidget);
          },
        );

        testWidgets('a cycle with a length of zero hours draws no bar', (
          tester,
        ) async {
          await openSheet(
            tester,
            plan: mixed(),
            unit: {...running, 'dry_duration_hours': 0, 'dry_time': 0},
          );

          expect(tester.takeException(), isNull);
          expect(
            find.descendant(
              of: byLogId('sheet.drying'),
              matching: find.byType(LinearProgressIndicator),
            ),
            findsNothing,
          );
        });

        testWidgets('a cycle that starts again after one ended under Change '
            'is shown running, not as settings', (tester) async {
          final item = realItem(unit: running, top: {'state': 'IDLE'});
          final live = FixedStatuses.of([item.status!]);
          await openSheet(
            tester,
            plan: mixed(),
            item: item,
            extra: [printerStatusesProvider.overrideWith(() => live)],
          );
          await tester.tap(byLogId('drying.change'));
          await _settleCard(tester);

          live.put(
            realItem(
              unit: {'dry_time': 0, 'dry_status': 0},
              top: {'state': 'IDLE'},
            ).status!,
          );
          await _settleCard(tester);
          expect(byLogId('drying.start'), findsOneWidget);

          // Auto-drying (or the printer's screen) starts another.
          live.put(realItem(unit: running, top: {'state': 'IDLE'}).status!);
          await _settleCard(tester);

          expect(byLogId('drying.stop'), findsOneWidget);
          expect(byLogId('drying.restart'), findsNothing);
        });

        testWidgets('a restart gives up after fifteen checks, not sixteen '
            'seconds', (tester) async {
          final commands = await openSheet(
            tester,
            plan: mixed(),
            unit: running,
          );
          await tester.tap(byLogId('drying.change'));
          await _settleCard(tester);

          await tester.tap(byLogId('drying.restart'));
          await tester.pump(const Duration(seconds: 14, milliseconds: 500));

          expect(find.text(pl.ctrlDryRestartNotIdle), findsOneWidget);
          expect(
            commands.calls.where((c) => c.startsWith('dryStart')),
            isEmpty,
          );
        });

        testWidgets('Restart does not start the new cycle while the AMS is '
            'still winding down', (tester) async {
          final commands = await openSheet(
            tester,
            plan: mixed(),
            unit: running,
          );
          await tester.tap(byLogId('drying.change'));
          await _settleCard(tester);

          await tester.tap(byLogId('drying.restart'));
          await tester.pump(const Duration(seconds: 20));

          expect(commands.calls, contains('dryStop:1:0'));
          expect(
            commands.calls.where((c) => c.startsWith('dryStart')),
            isEmpty,
          );
          expect(find.text(pl.ctrlDryRestartNotIdle), findsOneWidget);
          // Still the settings, so the user can try again.
          expect(byLogId('drying.restart'), findsOneWidget);
        });
      });
    });

    group('H3C', () {
      // The AMS 3H as the server reports it, over AMS 1 of the fixture.
      const dryer = {
        'id': 32,
        'ams_type': 6,
        'module_type': 'n10a',
        'dryer_slots': [2, 3],
        'dryer_humidity': 12,
        'dryer_temp': 55.4,
      };
      Finder slotFlames() => find.descendant(
        of: find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              (w.properties.identifier ?? '').startsWith('printer.ams_slot'),
        ),
        matching: find.byIcon(Icons.local_fire_department),
      );
      Finder controlText(String text) => find.descendant(
        of: byLogId('printer.drying'),
        matching: find.text(text),
      );

      Future<void> pumpAt(
        WidgetTester tester,
        double scale,
        PrinterWithStatus item, {
        bool expand = true,
        List<Override> extra = const [],
      }) async {
        useLogicalWindow(tester, const Size(360, 3000));
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              textScaler: TextScaler.linear(scale),
              size: const Size(360, 3000),
            ),
            child: _scope(
              Scaffold(
                body: SingleChildScrollView(child: PrinterCard(item: item)),
              ),
              extra: extra,
            ),
          ),
        );
        await tester.pump();
        if (!expand) return;
        await tester.tap(find.text(pl.detailsShow));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
      }

      for (final scale in testTextScales) {
        testWidgets('the drying control carries the dryer readings at text '
            'scale $scale', (tester) async {
          await pumpAt(tester, scale, realItem(unit: dryer));
          // An overflow is a FlutterError, which fails the test on its own.

          expect(controlText('${pl.ctrlDry} · 12% · 55°'), findsOneWidget);
          expect(byLogId('printer.ams_dryer'), findsNothing);
          expect(find.text('AMS 3H'), findsOneWidget);
          // The unit's own readings stay beside it.
          expect(find.text('28%'), findsOneWidget);
          final control = tester.getSize(byLogId('printer.drying'));
          expect(control.height, greaterThanOrEqualTo(48));
          // The two slots in the dryer, nothing else.
          expect(slotFlames(), findsNWidgets(2));
        });
      }

      testWidgets('the slot marks are orange through the whole cycle, grey '
          'when idle', (tester) async {
        Color ink() => tester.widget<Icon>(slotFlames().first).color!;
        // Cooling: no countdown left, still a running cycle.
        await pumpAt(
          tester,
          1.0,
          realItem(unit: {...dryer, 'dry_time': 0, 'dry_status': 3}),
        );
        final t = DashTokens.of(tester.element(slotFlames().first));
        expect(ink(), t.accentOrangeInk);

        // The same card, still expanded, with the next frame's unit.
        await pumpAt(
          tester,
          1.0,
          realItem(unit: {...dryer, 'dry_time': 0, 'dry_status': 0}),
          expand: false,
        );
        expect(ink(), t.textTertiary);
      });

      testWidgets('a reading the server left out is left out', (tester) async {
        await pumpAt(
          tester,
          1.0,
          realItem(unit: {...dryer, 'dryer_humidity': null}),
        );
        expect(controlText('${pl.ctrlDry} · 55°'), findsOneWidget);

        await pumpAt(
          tester,
          1.0,
          realItem(
            unit: {...dryer, 'dryer_humidity': null, 'dryer_temp': null},
          ),
          expand: false,
        );
        expect(controlText(pl.ctrlDry), findsOneWidget);
        expect(slotFlames(), findsNWidgets(2));
      });

      testWidgets('starting a drying cycle sends what the server replays', (
        tester,
      ) async {
        useLogicalWindow(tester, const Size(360, 3000));
        final dio = testDio();
        mockServer(dio).onPost(
          '/api/v1/printers/1/drying/start',
          (server) => server.reply(200, {'status': 'drying_started'}),
        );
        final log = captureRequests(dio);
        await tester.pumpWidget(
          _scope(
            Scaffold(
              body: SingleChildScrollView(
                child: PrinterCard(item: realItem(unit: dryer)),
              ),
            ),
            extra: [
              printerCommandsRepositoryProvider.overrideWithValue(
                PrinterCommandsRepository(dio),
              ),
            ],
          ),
        );

        await tester.pump();
        await tester.tap(find.text(pl.detailsShow));
        await _settleCard(tester);

        await tester.tap(byLogId('printer.drying'));
        await _settleCard(tester);
        await tester.ensureVisible(byLogId('drying.start'));
        await tester.tap(byLogId('drying.start'));
        await _settleCard(tester);

        // Replayed on an H3C by `h3c_contract_test.dart`.
        expectSentAsRecorded('ams3h_drying_start', writesOf(log.requests));
      });

      for (final scale in testTextScales) {
        testWidgets('the drying sheet names the dryer slots and opens on their '
            'filament at text scale $scale', (tester) async {
          await pumpAt(
            tester,
            scale,
            // Slot 1 holds PETG, but only slots 2 and 4 dry: slot 2 is empty,
            // slot 4 holds the fixture's PLA.
            realItem(
              unit: {
                ...dryer,
                'dryer_slots': [1, 3],
              },
              trays: {
                1: {'tray_type': ''},
              },
              top: {'state': 'IDLE'},
            ),
          );
          await tester.tap(byLogId('printer.drying'));
          await _settleCard(tester);
          expect(find.text(pl.dryAms3hSlots(2, 4)), findsOneWidget);
          final combo = find.descendant(
            of: byLogId('drying.filament'),
            matching: find.byType(EditableText),
          );
          expect(tester.widget<EditableText>(combo).controller.text, 'PLA');
        });
      }

      testWidgets('a regular AMS opens drying on its first filament', (
        tester,
      ) async {
        await pumpAt(tester, 1.0, realItem(top: {'state': 'IDLE'}));
        await tester.tap(byLogId('printer.drying'));
        await _settleCard(tester);
        final combo = find.descendant(
          of: byLogId('drying.filament'),
          matching: find.byType(EditableText),
        );
        expect(tester.widget<EditableText>(combo).controller.text, 'PETG');
        expect(find.textContaining('AMS 3H'), findsNothing);
      });

      for (final (status, expected) in [(200, 'unload'), (409, 'load409')]) {
        testWidgets('the AMS 3H snackbar after $expected', (tester) async {
          useLogicalWindow(tester, const Size(360, 3000));
          final dio = testDio();
          mockServer(dio)
            ..onPost(
              '/api/v1/printers/1/ams/load',
              (server) => server.reply(status, {'detail': 'no filament'}),
              queryParameters: {'tray_id': 31},
            )
            ..onPost(
              '/api/v1/printers/1/ams/unload',
              (server) => server.reply(status, {'success': true}),
              queryParameters: {'tray_id': 31},
            );
          await tester.pumpWidget(
            _scope(
              Scaffold(
                body: SingleChildScrollView(
                  child: PrinterCard(
                    item: realItem(
                      unit: dryer,
                      top: {'tray_now': 255, 'state': 'IDLE'},
                    ),
                  ),
                ),
              ),
              extra: [
                printerCommandsRepositoryProvider.overrideWithValue(
                  PrinterCommandsRepository(dio),
                ),
              ],
            ),
          );

          await tester.pump();
          await tester.tap(find.text(pl.detailsShow));
          await _settleCard(tester);
          await _openPlaSlot(tester);
          await tester.tap(
            byLogId(
              expected == 'unload'
                  ? 'assign_spool.ams_unload'
                  : 'assign_spool.ams_load',
            ),
          );
          await _settleCard(tester);

          expect(
            find.text(
              expected == 'unload'
                  ? pl.amsUnloadAms3h(4)
                  : pl.amsLoadAms3hEmpty(4),
            ),
            findsOneWidget,
          );
          if (expected == 'unload') {
            // Still there after the usual four seconds.
            await tester.pump(const Duration(seconds: 5));
            await tester.pump(const Duration(seconds: 1));
            expect(find.text(pl.amsUnloadAms3h(4)), findsOneWidget);
          }
        });
      }

      testWidgets('names the nozzle on the toolhead by its rack position', (
        tester,
      ) async {
        await pumpAt(
          tester,
          1.0,
          realItem(
            unit: dryer,
            top: {
              'temperatures': {'nozzle': 215.0, 'nozzle_target': 220.0},
              'nozzle_rack': [
                {'id': 0, 'addr_id': 4, 'nozzle_diameter': '0.4'},
              ],
            },
          ),
          expand: false,
        );
        // The mounted nozzle's rack position is the mark beside its pictogram.
        expect(
          find.descendant(
            of: byLogId('printer.temperature_nozzle'),
            matching: find.text('5'),
          ),
          findsOneWidget,
        );
      });

      for (final (action, recording) in [
        ('assign_spool.ams_load', 'ams3h_load'),
        ('assign_spool.ams_unload', 'ams3h_unload'),
      ]) {
        testWidgets('$action on an AMS 3H slot sends what the server replays', (
          tester,
        ) async {
          useLogicalWindow(tester, const Size(360, 3000));
          final dio = testDio();
          mockServer(dio)
            ..onPost(
              '/api/v1/printers/1/ams/load',
              (server) => server.reply(200, {'success': true}),
              queryParameters: {'tray_id': 31},
            )
            ..onPost(
              '/api/v1/printers/1/ams/unload',
              (server) => server.reply(200, {'success': true}),
              queryParameters: {'tray_id': 31},
            );
          final log = captureRequests(dio);
          await tester.pumpWidget(
            _scope(
              Scaffold(
                body: SingleChildScrollView(
                  child: PrinterCard(
                    item: realItem(
                      unit: dryer,
                      top: {'tray_now': 255, 'state': 'IDLE'},
                    ),
                  ),
                ),
              ),
              extra: [
                printerCommandsRepositoryProvider.overrideWithValue(
                  PrinterCommandsRepository(dio),
                ),
              ],
            ),
          );

          await tester.pump();
          await tester.tap(find.text(pl.detailsShow));
          await _settleCard(tester);
          // Slot 4 of the AMS 3H, the fixture's one PLA: global 28 + 3.
          await _openPlaSlot(tester);
          await tester.tap(byLogId(action));
          await _settleCard(tester);

          // Replayed on an H3C by `h3c_contract_test.dart`.
          expectSentAsRecorded(recording, writesOf(log.requests));
        });
      }

      // Unload All of an AMS 3H (#3531): under the slots, only while a slot has
      // its filament in the hotend, on a server that has the route.
      final unloadAllGate = ams3hUnloadAllProvider.overrideWithValue(
        const AsyncData(true),
      );
      final idle = {'state': 'IDLE'};
      Finder unloadAll() => byLogId('printer.ams3h_unload_all');
      bool unloadAllEnabled(WidgetTester tester) =>
          tester
              .widget<ButtonStyleButton>(
                find.descendant(
                  of: unloadAll(),
                  matching: find.byWidgetPredicate(
                    (w) => w is ButtonStyleButton,
                  ),
                ),
              )
              .onPressed !=
          null;

      for (final scale in testTextScales) {
        testWidgets('Unload all sits under the slots at text scale $scale', (
          tester,
        ) async {
          await pumpAt(
            tester,
            scale,
            realItem(unit: dryer, top: idle),
            extra: [unloadAllGate],
          );

          expect(find.text(pl.amsUnloadAll), findsOneWidget);
          expect(tester.getSize(unloadAll()).height, greaterThanOrEqualTo(48));
          expect(unloadAllEnabled(tester), isTrue);
        });
      }

      // Each case in a test of its own: a scope cannot change its overrides.
      for (final (why, build, extra)
          in <(String, PrinterWithStatus Function(), List<Override>)>[
            (
              // State 26 is the inlet, not the hotend.
              'no slot has its filament in a hotend',
              () => realItem(
                unit: dryer,
                top: idle,
                trays: {
                  for (var i = 0; i < 4; i++) i: {'state': 26},
                },
              ),
              [unloadAllGate],
            ),
            (
              'the server predates the route',
              () => realItem(unit: dryer, top: idle),
              [],
            ),
            (
              'the key may not drive the printer',
              () => realItem(unit: dryer, top: idle),
              [
                unloadAllGate,
                controlRefusedProvider(
                  ControlPermission.control,
                ).overrideWithValue(true),
              ],
            ),
            (
              // State 27 on a regular AMS is not an AMS 3H slot in its hotend.
              'the unit is a regular AMS',
              () => realItem(top: idle),
              [unloadAllGate],
            ),
          ]) {
        testWidgets('Unload all is not offered when $why', (tester) async {
          await pumpAt(tester, 1.0, build(), extra: extra);
          await tester.pump(const Duration(seconds: 1));

          expect(unloadAll(), findsNothing);
        });
      }

      testWidgets('Unload all waits while a print runs', (tester) async {
        await pumpAt(
          tester,
          1.0,
          realItem(unit: dryer, top: {'state': 'RUNNING'}),
          extra: [unloadAllGate],
        );

        expect(unloadAll(), findsOneWidget);
        expect(unloadAllEnabled(tester), isFalse);
      });

      testWidgets('Unload all stays available on a paused print', (
        tester,
      ) async {
        await pumpAt(
          tester,
          1.0,
          realItem(unit: dryer, top: {'state': 'PAUSE'}),
          extra: [unloadAllGate],
        );

        expect(unloadAllEnabled(tester), isTrue);
      });

      testWidgets(
        'Unload all locks when the printer drops off, before the card '
        'goes offline',
        (tester) async {
          useLogicalWindow(tester, const Size(360, 3000));
          Widget card(PrinterWithStatus item) => _scope(
            Scaffold(
              body: SingleChildScrollView(child: PrinterCard(item: item)),
            ),
            extra: [unloadAllGate],
          );
          await tester.pumpWidget(card(realItem(unit: dryer, top: idle)));
          await tester.pump();
          await tester.tap(find.text(pl.detailsShow));
          await _settleCard(tester);
          expect(unloadAllEnabled(tester), isTrue);

          // The frame that says the printer is gone, inside the debounce.
          await tester.pumpWidget(
            card(realItem(unit: dryer, top: {...idle, 'connected': false})),
          );
          await tester.pump();

          expect(unloadAll(), findsOneWidget);
          expect(unloadAllEnabled(tester), isFalse);
        },
      );

      testWidgets(
        'a slot sheet opened as the printer drops off locks Load, Unload '
        'and the RFID re-read',
        (tester) async {
          useLogicalWindow(tester, const Size(360, 3000));
          Widget card(PrinterWithStatus item) => _scope(
            Scaffold(
              body: SingleChildScrollView(child: PrinterCard(item: item)),
            ),
          );
          bool enabled(String id) =>
              tester
                  .widget<ButtonStyleButton>(
                    find.descendant(
                      of: byLogId(id),
                      matching: find.byWidgetPredicate(
                        (w) => w is ButtonStyleButton,
                      ),
                    ),
                  )
                  .onPressed !=
              null;

          await tester.pumpWidget(card(realItem(unit: dryer, top: idle)));
          await tester.pump();
          await tester.tap(find.text(pl.detailsShow));
          await _settleCard(tester);
          // The frame that says the printer is gone, inside the debounce.
          await tester.pumpWidget(
            card(realItem(unit: dryer, top: {...idle, 'connected': false})),
          );
          await tester.pump();
          await _openPlaSlot(tester);

          expect(enabled('assign_spool.ams_load'), isFalse);
          expect(enabled('assign_spool.ams_unload'), isFalse);
          expect(enabled('assign_spool.rfid_reread'), isFalse);
        },
      );

      testWidgets('assigning from the slot sheet says an offline printer gets '
          'the settings later', (tester) async {
        useLogicalWindow(tester, const Size(360, 3000));
        final dio = testDio();
        final server = mockServer(dio)
          ..onGet(
            '/api/v1/inventory/spools',
            (s) => s.reply(200, [
              {'id': 7, 'material': 'PLA', 'brand': 'Loose'},
            ]),
            queryParameters: {'include_archived': true},
          )
          ..onGet('/api/v1/inventory/assignments', (s) => s.reply(200, []));
        server.onPost(
          '/api/v1/inventory/assignments',
          (s) =>
              s.reply(200, {'pending_config': true, 'printer_offline': true}),
          data: Matchers.any,
        );
        await tester.pumpWidget(
          _scope(
            Scaffold(
              body: SingleChildScrollView(
                child: PrinterCard(
                  item: realItem(unit: dryer, top: idle),
                ),
              ),
            ),
            extra: [
              inventorySourceProvider.overrideWith(
                (ref) => NativeInventorySource(dio),
              ),
              printerCommandsRepositoryProvider.overrideWithValue(
                RecordingCommands(),
              ),
            ],
          ),
        );
        await tester.pump();
        await tester.tap(find.text(pl.detailsShow));
        await _settleCard(tester);
        await _openPlaSlot(tester);

        final option = byLogId('assign_spool.option@PLA');
        await tester.ensureVisible(option);
        await tester.tap(option);
        await _settleCard(tester);

        expect(
          find.text(pl.inventorySpoolAssignedWaitsPrinter),
          findsOneWidget,
        );
      });

      testWidgets('Unload all asks first, and a cancel sends nothing', (
        tester,
      ) async {
        useLogicalWindow(tester, const Size(360, 3000));
        final dio = testDio();
        final log = captureRequests(dio);
        await tester.pumpWidget(
          _scope(
            Scaffold(
              body: SingleChildScrollView(
                child: PrinterCard(
                  item: realItem(unit: dryer, top: idle),
                ),
              ),
            ),
            extra: [
              unloadAllGate,
              printerCommandsRepositoryProvider.overrideWithValue(
                PrinterCommandsRepository(dio),
              ),
            ],
          ),
        );
        await tester.pump();
        await tester.tap(find.text(pl.detailsShow));
        await _settleCard(tester);

        await tester.ensureVisible(unloadAll());
        await tester.tap(unloadAll());
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text(pl.amsUnloadAllTitle), findsOneWidget);
        await tester.tap(byLogId('printer.ams3h_unload_all_confirm.cancel'));
        await tester.pump(const Duration(milliseconds: 400));

        expect(log.requests, isEmpty);
        expect(find.text(pl.amsUnloadAllTitle), findsNothing);
      });

      testWidgets(
        'Unload all words the 409 of slots that were unloaded since',
        (tester) async {
          useLogicalWindow(tester, const Size(360, 3000));
          final dio = testDio();
          mockServer(dio).onPost(
            '/api/v1/printers/1/ams/unload-all',
            (server) =>
                server.reply(409, {'detail': 'No AMS 3H slot is loaded'}),
          );
          await tester.pumpWidget(
            _scope(
              Scaffold(
                body: SingleChildScrollView(
                  child: PrinterCard(
                    item: realItem(unit: dryer, top: idle),
                  ),
                ),
              ),
              extra: [
                unloadAllGate,
                printerCommandsRepositoryProvider.overrideWithValue(
                  PrinterCommandsRepository(dio),
                ),
              ],
            ),
          );
          await tester.pump();
          await tester.tap(find.text(pl.detailsShow));
          await _settleCard(tester);

          await tester.ensureVisible(unloadAll());
          await tester.tap(unloadAll());
          await tester.pump(const Duration(milliseconds: 400));
          await tester.tap(byLogId('printer.ams3h_unload_all_confirm.confirm'));
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pump(const Duration(milliseconds: 400));

          expect(find.text(pl.amsUnloadAllNoneLoaded), findsOneWidget);
        },
      );

      testWidgets('Unload all sends what the server replays, once, and says '
          'what to do next', (tester) async {
        useLogicalWindow(tester, const Size(360, 3000));
        final dio = testDio();
        mockServer(dio).onPost(
          '/api/v1/printers/1/ams/unload-all',
          (server) => server.reply(200, {
            'success': true,
            'message': 'x',
            'count': 2,
          }, delay: const Duration(seconds: 1)),
        );
        final log = captureRequests(dio);
        await tester.pumpWidget(
          _scope(
            Scaffold(
              body: SingleChildScrollView(
                child: PrinterCard(
                  item: realItem(unit: dryer, top: idle),
                ),
              ),
            ),
            extra: [
              unloadAllGate,
              printerCommandsRepositoryProvider.overrideWithValue(
                PrinterCommandsRepository(dio),
              ),
            ],
          ),
        );
        await tester.pump();
        await tester.tap(find.text(pl.detailsShow));
        await _settleCard(tester);

        await tester.ensureVisible(unloadAll());
        await tester.tap(unloadAll());
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(byLogId('printer.ams3h_unload_all_confirm.confirm'));
        await tester.pump(const Duration(milliseconds: 400));
        // In the air: the button is locked, so a second tap cannot send again.
        expect(unloadAllEnabled(tester), isFalse);
        await tester.pump(const Duration(seconds: 2));
        await tester.pump(const Duration(milliseconds: 400));

        // Replayed on an H3C by `h3c_contract_test.dart`.
        expectSentAsRecorded('ams3h_unload_all', writesOf(log.requests));
        expect(find.text(pl.amsUnloadAllStarted('AMS 3H')), findsOneWidget);
        // Still there after the usual four seconds: the next step is by hand.
        await tester.pump(const Duration(seconds: 5));
        expect(find.text(pl.amsUnloadAllStarted('AMS 3H')), findsOneWidget);
      });

      // The P3C's AMS 3P (#3737): state 27 on every slot, so only `in_hotend`
      // says which is loaded, and only a server that sends it takes the slot
      // commands.
      const ams3p = {'id': 33, 'ams_type': 7, 'module_type': 'n11a'};
      PrinterWithStatus p3c({required bool? inHotend}) => realItem(
        unit: ams3p,
        top: {'tray_now': 255, 'state': 'IDLE'},
        trays: {
          for (var i = 0; i < 4; i++)
            i: {
              'state': ams3hTrayInHotend,
              if (inHotend != null) 'in_hotend': inHotend && i == 3,
            },
        },
      );

      Future<RequestLog> openP3cSlot(
        WidgetTester tester,
        PrinterWithStatus item, {
        int status = 200,
      }) async {
        useLogicalWindow(tester, const Size(360, 3000));
        final dio = testDio();
        mockServer(dio)
          ..onPost(
            '/api/v1/printers/1/ams/load',
            (server) => server.reply(status, {'detail': 'no filament'}),
            queryParameters: {'tray_id': 40},
          )
          ..onPost(
            '/api/v1/printers/1/ams/unload',
            (server) => server.reply(status, {'success': true}),
            queryParameters: {'tray_id': 40},
          );
        final log = captureRequests(dio);
        await tester.pumpWidget(
          _scope(
            Scaffold(
              body: SingleChildScrollView(child: PrinterCard(item: item)),
            ),
            extra: [
              printerCommandsRepositoryProvider.overrideWithValue(
                PrinterCommandsRepository(dio),
              ),
            ],
          ),
        );
        await tester.pump();
        await tester.tap(find.text(pl.detailsShow));
        await _settleCard(tester);
        await _openPlaSlot(tester);
        return log;
      }

      for (final (action, status, expected, recording) in [
        ('assign_spool.ams_load', 200, () => pl.amsLoadStarted, 'ams3p_load'),
        (
          'assign_spool.ams_unload',
          200,
          () => pl.amsUnloadStarted,
          'ams3p_unload',
        ),
        ('assign_spool.ams_load', 409, () => pl.amsLoadAms3pEmpty(4), null),
      ]) {
        testWidgets('$action on an AMS 3P slot, answered $status', (
          tester,
        ) async {
          final log = await openP3cSlot(
            tester,
            p3c(inHotend: true),
            status: status,
          );
          await tester.tap(byLogId(action));
          await _settleCard(tester);

          // Slot 4 of the AMS 3P: global 37 + 3. Replayed on a P3C by
          // `p3c_contract_test.dart`.
          expect(writesOf(log.requests).single.query, {'tray_id': 40});
          if (recording != null) {
            expectSentAsRecorded(recording, writesOf(log.requests));
          }
          expect(find.text(expected()), findsOneWidget);
        });
      }

      testWidgets('an AMS 3P from a server without in_hotend offers no Load '
          'or Unload', (tester) async {
        await openP3cSlot(tester, p3c(inHotend: null));

        expect(byLogId('assign_spool.ams_load'), findsNothing);
        expect(byLogId('assign_spool.ams_unload'), findsNothing);
        expect(byLogId('assign_spool.rfid_reread'), findsOneWidget);
      });

      for (final (why, inHotend, offered) in [
        ('a slot is in its hotend', true, true),
        ('no slot is', false, false),
        ('the server sends no in_hotend, whatever the state', null, false),
      ]) {
        testWidgets('AMS 3P Unload all when $why', (tester) async {
          await pumpAt(
            tester,
            1.0,
            p3c(inHotend: inHotend),
            extra: [unloadAllGate],
          );

          expect(unloadAll(), offered ? findsOneWidget : findsNothing);
        });
      }

      testWidgets('AMS 3P Unload all names the AMS 3P', (tester) async {
        await pumpAt(tester, 1.0, p3c(inHotend: true), extra: [unloadAllGate]);
        await tester.ensureVisible(unloadAll());
        await tester.tap(unloadAll());
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text(pl.amsUnloadAllMessage('AMS 3P')), findsOneWidget);
      });

      // The demo's P3C is the widest case: seven slots, one in its hotend, and
      // seven docks in the rack.
      for (final scale in testTextScales) {
        for (final compact in [false, true]) {
          testWidgets('a full P3C card fits at text scale $scale, '
              '${compact ? 'compact' : 'detailed'}', (tester) async {
            final item = PrinterWithStatus(
              printer: const Printer(id: 1, name: 'P3C', model: 'P3C'),
              status: PrinterStatus.fromJson({
                ...DemoBackend.fresh().statusData(8),
                'id': 1,
              }),
            );
            await pumpAt(
              tester,
              scale,
              item,
              extra: [
                unloadAllGate,
                amsViewOverride(compact ? AmsView.tiles : AmsView.list),
              ],
            );
            await tester.pump(const Duration(seconds: 1));

            // An overflow is a FlutterError, which fails the test on its own.
            expect(tester.takeException(), isNull);
            expect(find.textContaining('AMS 3P'), findsWidgets);
            expect(unloadAll(), findsOneWidget);
          });
        }
      }

      testWidgets('without the drying control a chip shows the readings', (
        tester,
      ) async {
        await pumpAt(
          tester,
          1.0,
          realItem(unit: dryer, top: {'supports_drying': false}),
        );
        expect(byLogId('printer.drying'), findsNothing);
        expect(
          find.descendant(
            of: byLogId('printer.ams_dryer'),
            matching: find.text('12% · 55°'),
          ),
          findsOneWidget,
        );
      });

      testWidgets('an older server, or any other AMS, shows no dryer', (
        tester,
      ) async {
        await pumpAt(tester, 1.0, realItem());
        expect(byLogId('printer.ams_dryer'), findsNothing);
        expect(slotFlames(), findsNothing);
        expect(controlText(pl.ctrlDry), findsOneWidget);
      });

      // Nine inputs, one per hotend; 250 feeds hotend 5, shown as 6.
      List<Map<String, Object?>> inputs({int? loaded}) => [
        for (var id = 247; id <= 255; id++)
          {
            'id': id,
            'tray_type': id == loaded ? 'PA6-CF' : '',
            'tray_color': id == loaded ? '2FBF5AFF' : '',
          },
      ];

      for (final scale in testTextScales) {
        testWidgets('a rack printer lists only its loaded input, by hotend, '
            'at text scale $scale', (tester) async {
          await pumpAt(
            tester,
            scale,
            realItem(unit: dryer, top: {'vt_tray': inputs(loaded: 250)}),
          );
          expect(find.text(pl.externalInputs.toUpperCase()), findsOneWidget);
          expect(find.text(pl.externalSpool.toUpperCase()), findsNothing);
          expect(find.text('PA6-CF'), findsOneWidget);
          expect(find.text('6'), findsOneWidget);
          expect(find.text(pl.traySlotEmpty), findsNothing);
        });
      }

      testWidgets('a rack printer with no input loaded says so in one line', (
        tester,
      ) async {
        await pumpAt(
          tester,
          1.0,
          realItem(unit: dryer, top: {'vt_tray': inputs()}),
        );
        expect(find.text(pl.externalInputsEmpty(9)), findsOneWidget);
        expect(find.text(pl.traySlotEmpty), findsNothing);
      });

      testWidgets('the pencil of a rack printer names every input it reports, '
          'in the web\'s order, not only the loaded one', (tester) async {
        useLogicalWindow(tester, const Size(360, 3000));
        await tester.pumpWidget(
          _scope(
            Scaffold(
              body: SingleChildScrollView(
                child: PrinterCard(
                  item: realItem(
                    unit: dryer,
                    top: {'vt_tray': inputs(loaded: 250)},
                  ),
                ),
              ),
            ),
            extra: [
              printerCommandsRepositoryProvider.overrideWithValue(
                RecordingCommands(),
              ),
              externalSlotsSupportedProvider.overrideWithValue(
                const AsyncData(true),
              ),
            ],
          ),
        );
        await tester.pump();
        await tester.tap(find.text(pl.detailsShow));
        await _settleCard(tester);

        await tester.tap(byLogId('printer.external_slots_edit'));
        await _settleCard(tester);

        String hint(int index) => tester
            .widget<TextField>(
              find.descendant(
                of: byLogId('external_slots.name').at(index),
                matching: find.byType(TextField),
              ),
            )
            .decoration!
            .hintText!;
        expect(byLogId('external_slots.name'), findsNWidgets(9));
        expect(hint(0), rackExternalLabel(255));
        expect(hint(8), rackExternalLabel(247));
      });

      testWidgets('a rack printer with no input loaded still has its pencil, '
          'to name the inputs it reports', (tester) async {
        useLogicalWindow(tester, const Size(360, 3000));
        await tester.pumpWidget(
          _scope(
            Scaffold(
              body: SingleChildScrollView(
                child: PrinterCard(
                  item: realItem(unit: dryer, top: {'vt_tray': inputs()}),
                ),
              ),
            ),
            extra: [
              printerCommandsRepositoryProvider.overrideWithValue(
                RecordingCommands(),
              ),
              externalSlotsSupportedProvider.overrideWithValue(
                const AsyncData(true),
              ),
            ],
          ),
        );
        await tester.pump();
        await tester.tap(find.text(pl.detailsShow));
        await _settleCard(tester);
        expect(find.text(pl.externalInputsEmpty(9)), findsOneWidget);

        await tester.tap(byLogId('printer.external_slots_edit'));
        await _settleCard(tester);

        expect(byLogId('external_slots.name'), findsNWidgets(9));
      });

      testWidgets('an empty input with a spool assigned keeps its row', (
        tester,
      ) async {
        useLogicalWindow(tester, const Size(360, 3000));
        // Input 251, Ext-5, is tray 6 under unit 255.
        await tester.pumpWidget(
          _scope(
            Scaffold(
              body: SingleChildScrollView(
                child: PrinterCard(
                  item: realItem(unit: dryer, top: {'vt_tray': inputs()}),
                ),
              ),
            ),
            extra: [
              inventoryProvider.overrideWith(
                () => FixedInventory(
                  InventoryState(
                    spools: [Spool(id: 7, material: 'PETG')],
                    assignments: const [
                      SpoolAssignment(
                        spoolId: 7,
                        printerId: 1,
                        amsId: 255,
                        trayId: 6,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
        await tester.pump();
        await tester.tap(find.text(pl.detailsShow));
        await _settleCard(tester);
        expect(find.text(pl.externalInputsEmpty(9)), findsNothing);
        // The input's badge, its hotend number.
        expect(find.text('5'), findsOneWidget);
      });

      // The rack from the server's H3C capture: slot 6's hotend on the
      // toolhead (id 0, addr_id 6), its dock id 22 absent.
      List<Map<String, Object?>> h3cRack() => [
        {'id': 0, 'nozzle_diameter': '0.6', 'addr_id': 6},
        for (var i = 0; i < 9; i++)
          if (i != 6)
            {
              'id': 16 + i,
              'nozzle_diameter': '0.4',
              'filament_color': 'DE4343FF',
              'addr_id': i,
            },
      ];

      // The card is one merged semantics node, so the chips are read by the
      // label each one gives.
      Finder chipLabelled(Pattern label) => find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            w.excludeSemantics &&
            label.allMatches(w.properties.label ?? '').isNotEmpty &&
            (label is! String || w.properties.label == label),
      );

      for (final scale in testTextScales) {
        testWidgets('the H3C rack draws nine positions, the mounted one named, '
            'at text scale $scale', (tester) async {
          await pumpAt(
            tester,
            scale,
            realItem(unit: dryer, top: {'nozzle_rack': h3cRack()}),
          );
          expect(find.text(pl.nozzleRack.toUpperCase()), findsOneWidget);
          for (var n = 1; n <= 9; n++) {
            expect(find.text('$n'), findsWidgets, reason: 'position $n');
          }
          expect(
            chipLabelled(
              '${pl.nozzleRackPosition(7, '0.6')}, ${pl.nozzleRackMounted}',
            ),
            findsOneWidget,
          );
          expect(chipLabelled(RegExp(pl.nozzleRackMounted)), findsOneWidget);
        });
      }

      // The rack with what nozzle 17 (position 2) reports about itself.
      List<Map<String, Object?>> figuredRack({Map<String, Object?>? extra}) => [
        for (final n in h3cRack())
          if (n['id'] == 17)
            {
              ...n,
              'nozzle_type': 'HS01',
              'wear': 8,
              'print_time_s': 90061,
              'stat': 0,
              'max_temp': 280,
              'serial_number': '0K00A91C3X002',
              'filament_type': 'PLA',
              ...?extra,
            }
          else
            n,
      ];

      Future<void> tapPosition(WidgetTester tester, int n) async {
        await tester.tap(
          find.descendant(
            of: chipLabelled(pl.nozzleRackPosition(n, '0.4')),
            matching: find.byType(InkWell),
          ),
        );
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      // Top to bottom of the sheet: where each row's label sits.
      List<String> sheetLabels(WidgetTester tester) {
        final labels = [
          pl.nozzleLabelDiameter,
          pl.nozzleLabelType,
          pl.nozzleLabelFlow,
          pl.nozzleLabelStatus,
          pl.nozzleLabelWear,
          pl.nozzleLabelPrintTime,
          pl.nozzleLabelMaxTemp,
          pl.nozzleLabelSerial,
          pl.nozzleLabelFilament,
        ];
        final shown = [
          for (final l in labels)
            if (find.text(l).evaluate().isNotEmpty) l,
        ];
        shown.sort(
          (a, b) => tester
              .getTopLeft(find.text(a))
              .dy
              .compareTo(tester.getTopLeft(find.text(b)).dy),
        );
        return shown;
      }

      for (final scale in testTextScales) {
        testWidgets('a rack chip opens the nozzle\'s figures, in the web\'s '
            'order, at text scale $scale', (tester) async {
          await pumpAt(
            tester,
            scale,
            realItem(unit: dryer, top: {'nozzle_rack': figuredRack()}),
          );
          await tapPosition(tester, 2);

          expect(find.text(pl.nozzleSheetTitle(2)), findsOneWidget);
          expect(find.text(pl.nozzleDiameterValue('0.4')), findsOneWidget);
          expect(find.text(pl.nozzleMaterialHardened), findsOneWidget);
          expect(find.text(pl.nozzleFlowStandard), findsOneWidget);
          expect(find.text(pl.nozzleStatusDocked), findsOneWidget);
          expect(find.text(pl.nozzleWearValue(8)), findsOneWidget);
          // 90061 s is 25 h 1 min.
          expect(find.text(formatMinutes(pl, 1501)), findsOneWidget);
          expect(find.text(pl.nozzleMaxTempValue(280)), findsOneWidget);
          expect(find.text('0K00A91C3X002'), findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(FittedSheetSurface),
              matching: find.text('PLA'),
            ),
            findsOneWidget,
          );
          expect(sheetLabels(tester), [
            pl.nozzleLabelDiameter,
            pl.nozzleLabelType,
            pl.nozzleLabelFlow,
            pl.nozzleLabelStatus,
            pl.nozzleLabelWear,
            pl.nozzleLabelPrintTime,
            pl.nozzleLabelMaxTemp,
            pl.nozzleLabelSerial,
            pl.nozzleLabelFilament,
          ]);
        });
      }

      testWidgets('a TPU nozzle is named by its flow', (tester) async {
        await pumpAt(
          tester,
          1.0,
          realItem(
            unit: dryer,
            top: {
              'nozzle_rack': figuredRack(extra: {'nozzle_type': 'HT01'}),
            },
          ),
        );
        await tapPosition(tester, 2);

        expect(find.text(pl.nozzleFlowTpu285), findsOneWidget);
      });

      for (final scale in testTextScales) {
        testWidgets('every value sits against the right edge of its row, at '
            'text scale $scale', (tester) async {
          await pumpAt(
            tester,
            scale,
            realItem(unit: dryer, top: {'nozzle_rack': figuredRack()}),
          );
          await tapPosition(tester, 2);

          final right = tester.getRect(find.byType(NozzleFigures)).right;
          for (final value in [
            pl.nozzleWearValue(8),
            formatMinutes(pl, 1501),
            pl.nozzleStatusDocked,
            pl.nozzleMaxTempValue(280),
          ]) {
            expect(
              tester.getRect(find.text(value)).right,
              closeTo(right, 0.5),
              reason: value,
            );
          }
        });
      }

      testWidgets('a long value may use more than half the row when its label '
          'is short, at 200% text', (tester) async {
        await pumpAt(
          tester,
          2,
          realItem(unit: dryer, top: {'nozzle_rack': figuredRack()}),
        );
        await tapPosition(tester, 2);

        final row = tester.getRect(find.byType(NozzleFigures)).width;
        expect(
          tester.getRect(find.text('0K00A91C3X002')).width,
          greaterThan(row / 2),
          reason: 'two flexible children would cap it at half the row',
        );
      });

      testWidgets(
        'a filament colour with no name sits against the row\'s end',
        (tester) async {
          await pumpAt(
            tester,
            1,
            realItem(
              unit: dryer,
              top: {
                'nozzle_rack': figuredRack(extra: {'filament_type': ''}),
              },
            ),
          );
          await tapPosition(tester, 2);

          final right = tester.getRect(find.byType(NozzleFigures)).right;
          final dot = find.descendant(
            of: find.byType(NozzleFigures),
            matching: find.byType(FilamentDot),
          );
          expect(dot, findsOneWidget);
          expect(tester.getRect(dot).right, closeTo(right, 0.5));
        },
      );

      for (final name in [
        'PLA Matte Silk Dual Colour',
        // A first word wider than the room beside the dot.
        'Polycarbonate-Translucent-Green',
      ]) {
        testWidgets('a wrapping filament name "$name" keeps the dot on its '
            'first line, at 200% text', (tester) async {
          await pumpAt(
            tester,
            2,
            realItem(
              unit: dryer,
              top: {
                'nozzle_rack': figuredRack(extra: {'filament_type': name}),
              },
            ),
          );
          await tapPosition(tester, 2);

          final dot = find.descendant(
            of: find.byType(NozzleFigures),
            matching: find.byType(FilamentDot),
          );
          final value = find.descendant(
            of: find.byType(NozzleFigures),
            matching: find.text(name),
          );
          final paragraph = tester.renderObject<RenderParagraph>(value);
          final line = paragraph.getFullHeightForCaret(
            const TextPosition(offset: 0),
          );
          // More than one line, or the test proves nothing.
          expect(paragraph.size.height, greaterThan(line * 1.5));
          // The dot is on the name's first line, not stranded above it.
          final top = tester.getTopLeft(value).dy;
          expect(tester.getCenter(dot).dy, greaterThan(top));
          expect(tester.getCenter(dot).dy, lessThan(top + line));
        });
      }

      for (final scale in testTextScales) {
        testWidgets('a lone colour dot is centred on a line of text, at text '
            'scale $scale', (tester) async {
          await pumpAt(
            tester,
            scale,
            realItem(
              unit: dryer,
              top: {
                'nozzle_rack': figuredRack(extra: {'filament_type': ''}),
              },
            ),
          );
          await tapPosition(tester, 2);

          final dot = find.descendant(
            of: find.byType(NozzleFigures),
            matching: find.byType(FilamentDot),
          );
          // One line of the row's text: the wear value is a single body line.
          final line = tester.getSize(find.text(pl.nozzleWearValue(8))).height;
          final rowTop = tester
              .getTopLeft(find.text(pl.nozzleLabelFilament))
              .dy;
          // A dot left at the top of its row is half a line above this.
          expect(tester.getCenter(dot).dy, closeTo(rowTop + line / 2, 2));
        });
      }

      testWidgets('a nozzle that reports no print time shows no such row, '
          'and none shows zero hours', (tester) async {
        await pumpAt(
          tester,
          1,
          realItem(
            unit: dryer,
            top: {
              'nozzle_rack': figuredRack(extra: {'print_time_s': null}),
            },
          ),
        );
        await tapPosition(tester, 2);

        expect(find.text(pl.nozzleSheetTitle(2)), findsOneWidget);
        expect(find.text(pl.nozzleLabelPrintTime), findsNothing);
        expect(find.text(pl.nozzleLabelWear), findsOneWidget);
      });

      testWidgets('the nozzle on the toolhead says so, and a nozzle that has '
          'printed for no time shows zero, not a missing row', (tester) async {
        await pumpAt(
          tester,
          1,
          realItem(
            unit: dryer,
            top: {
              'nozzle_rack': [
                for (final n in figuredRack())
                  if (n['id'] == 0) {...n, 'print_time_s': 0} else n,
              ],
            },
          ),
        );
        await tester.tap(
          find.descendant(
            of: chipLabelled(
              '${pl.nozzleRackPosition(7, '0.6')}, ${pl.nozzleRackMounted}',
            ),
            matching: find.byType(InkWell),
          ),
        );
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }

        expect(find.text(pl.nozzleSheetTitle(7)), findsOneWidget);
        expect(find.text(pl.nozzleStatusMounted), findsOneWidget);
        expect(find.text(pl.nozzleStatusDocked), findsNothing);
        expect(find.text(pl.nozzleLabelPrintTime), findsOneWidget);
        expect(find.text(pl.durationSeconds(0)), findsOneWidget);
      });

      testWidgets('an empty dock is not a button', (tester) async {
        await pumpAt(
          tester,
          1,
          realItem(
            unit: dryer,
            top: {
              'nozzle_rack': [
                for (final n in h3cRack())
                  if (n['id'] == 23)
                    {
                      'id': 23,
                      'nozzle_diameter': '',
                      'nozzle_type': '',
                      'addr_id': 7,
                    }
                  else
                    n,
              ],
            },
          ),
        );

        expect(byLogId('printer.rack_nozzle'), findsNWidgets(8));
      });

      testWidgets('a screen reader can open a nozzle: the node has a tap', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pumpAt(
          tester,
          1,
          realItem(unit: dryer, top: {'nozzle_rack': figuredRack()}),
        );

        final node = tester.getSemantics(
          chipLabelled(pl.nozzleRackPosition(2, '0.4')),
        );
        expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
        handle.dispose();
      });

      for (final scale in testTextScales) {
        testWidgets('nine positions sit 5 over 4, both rows centred, at text '
            'scale $scale', (tester) async {
          await pumpAt(
            tester,
            scale,
            realItem(unit: dryer, top: {'nozzle_rack': h3cRack()}),
          );
          // An overflow is a FlutterError, which fails the test on its own.
          // "Position n: " — the label up to the diameter.
          Rect at(int n) => tester.getRect(
            chipLabelled(
              RegExp(
                '^${RegExp.escape(pl.nozzleRackPosition(n, '@').split('@').first)}',
              ),
            ),
          );
          final top = [for (var n = 1; n <= 5; n++) at(n)];
          final bottom = [for (var n = 6; n <= 9; n++) at(n)];
          expect(top.map((r) => r.top).toSet(), hasLength(1));
          expect(bottom.map((r) => r.top).toSet(), hasLength(1));
          expect(bottom.first.top, greaterThan(top.first.bottom));
          // Centred: the four start half a step in from the five, and the two
          // rows share a centre line.
          expect(bottom.first.left, greaterThan(top.first.left));
          expect(bottom.first.left, lessThan(top[1].left));
          final topMid = (top.first.left + top.last.right) / 2;
          final bottomMid = (bottom.first.left + bottom.last.right) / 2;
          expect((topMid - bottomMid).abs(), lessThan(1));
        });
      }

      testWidgets('an H2C rack draws six, none ringed without addr_id', (
        tester,
      ) async {
        await pumpAt(
          tester,
          1.0,
          realItem(
            top: {
              'nozzle_rack': [
                {'id': 0, 'nozzle_diameter': '0.4'},
                {'id': 1, 'nozzle_diameter': '0.4'},
                for (final id in [16, 18, 19, 20, 21])
                  {'id': id, 'nozzle_diameter': '0.4'},
              ],
            },
          ),
        );
        expect(chipLabelled(pl.nozzleRackPositionEmpty(2)), findsOneWidget);
        expect(chipLabelled(pl.nozzleRackPosition(6, '0.4')), findsOneWidget);
        expect(chipLabelled(pl.nozzleRackPosition(7, '0.4')), findsNothing);
        expect(chipLabelled(RegExp(pl.nozzleRackMounted)), findsNothing);
      });

      testWidgets('a printer without a rack shows none', (tester) async {
        await pumpAt(
          tester,
          1.0,
          realItem(
            top: {
              'nozzle_rack': [
                {'id': 0, 'nozzle_diameter': '0.4'},
                {'id': 1, 'nozzle_diameter': '0.4'},
              ],
            },
          ),
        );
        expect(find.text(pl.nozzleRack.toUpperCase()), findsNothing);
      });

      testWidgets("a rack printer's input opens its sheet without load", (
        tester,
      ) async {
        await pumpAt(
          tester,
          1.0,
          // 254 is a holder side elsewhere, the one input load would reach.
          realItem(unit: dryer, top: {'vt_tray': inputs(loaded: 254)}),
        );
        await tester.tap(find.text('PA6-CF'));
        await _settleCard(tester);
        // The web keeps assigning and configuring; load and unload go.
        expect(find.textContaining('Ext-2'), findsWidgets);
        expect(byLogId('assign_spool.ams_load'), findsNothing);
        expect(byLogId('assign_spool.ams_unload'), findsNothing);
        expect(byLogId('assign_spool.configure'), findsOneWidget);
      });
    });

    for (final scale in testTextScales) {
      testWidgets('the door reading holds on a 360 dp phone at text scale '
          '$scale', (tester) async {
        // At 2.0 the Polish closed-door label beside its icon was 1.6 px wider
        // than the card; it now wraps onto a second line.
        useLogicalWindow(tester, const Size(360, 3000));
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              textScaler: TextScaler.linear(scale),
              size: const Size(360, 3000),
            ),
            child: _scope(
              Scaffold(
                body: SingleChildScrollView(
                  child: PrinterCard(item: realItem()),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.tap(find.text(pl.detailsShow));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        // An overflow is a FlutterError, which fails the test on its own.

        final label = pl.doorClosed.toUpperCase();
        final door = tester.renderObject<RenderParagraph>(find.text(label));
        final lines = {
          for (final box in door.getBoxesForSelection(
            TextSelection(baseOffset: 0, extentOffset: label.length),
          ))
            box.top,
        };
        expect(lines, hasLength(scale == testTextScales.last ? 2 : 1));
      });
    }

    testWidgets(
      'a slot with a fill shows its level as a ring round the swatch',
      (tester) async {
        tester.view.physicalSize = const Size(411, 3000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          _scope(
            Scaffold(
              body: SingleChildScrollView(child: PrinterCard(item: realItem())),
            ),
          ),
        );
        await tester.pump();
        await tester.tap(find.text(pl.detailsShow));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        final row = find.ancestor(
          of: find.text('PLA Basic'),
          matching: find.byType(InkWell),
        );
        final ring = tester.widget<CircularProgressIndicator>(
          find.descendant(
            of: row.first,
            matching: find.byType(CircularProgressIndicator),
          ),
        );
        expect(ring.value, 0.66);
      },
    );

    testWidgets('a lone 254 holder on a two-nozzle printer is the left one', (
      tester,
    ) async {
      // The server can hold a single `vt_tray` until `vir_slot` arrives; the
      // web labels by the id alone (`PrintersPage.tsx`), where the app used to
      // call the only holder the right one.
      await tester.pumpWidget(
        _scope(
          Scaffold(
            body: SingleChildScrollView(
              child: PrinterCard(item: realItem(oneHolder: true)),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.ensureVisible(find.text(pl.detailsShow));
      await tester.tap(find.text(pl.detailsShow));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final slots = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            (w.properties.identifier ?? '').startsWith('printer.ams_slot'),
      );
      expect(
        find.descendant(of: slots, matching: find.text(pl.extruderLeftShort)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: slots, matching: find.text(pl.extruderRightShort)),
        findsNothing,
      );
    });

    testWidgets('a slot with a spool reads its fill from the spool', (
      tester,
    ) async {
      // The AMS reports 66% for the PLA in slot 4, but only a tagged Bambu
      // spool gives it anything to measure — without one it says 100% for
      // ever (issue #5). The spool's own weight is what the web shows.
      await tester.pumpWidget(
        _scope(
          Scaffold(
            body: SingleChildScrollView(child: PrinterCard(item: realItem())),
          ),
          extra: [inventoryProvider.overrideWith(_weighedInventory)],
        ),
      );
      await tester.pump();
      await tester.ensureVisible(find.text(pl.detailsShow));
      await tester.tap(find.text(pl.detailsShow));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('10%'), findsOneWidget);
      expect(find.text('102\u00A0g'), findsOneWidget);
      expect(find.text('66%'), findsNothing);
      // The holder reports no fill of its own, so it had nothing to show
      // until a spool sat on it.
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('250\u00A0g'), findsOneWidget);
    });

    group('a slot row names what is in the slot (#64)', () {
      Finder slots() => find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            (w.properties.identifier ?? '').startsWith('printer.ams_slot'),
      );

      Future<void> expand(WidgetTester tester) async {
        await tester.pump();
        await tester.ensureVisible(find.text(pl.detailsShow));
        await tester.tap(find.text(pl.detailsShow));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
      }

      testWidgets('an assigned spool gives its name and the colour written on '
          'it, even with no weight to read', (tester) async {
        // No label weight: the fill stays the AMS's 66%, and the spool must
        // still name the slot.
        FixedInventory named() => FixedInventory(
          InventoryState(
            spools: [
              Spool(
                id: 1,
                material: 'PLA',
                subtype: 'Matte',
                brand: 'eSun',
                colorName: 'Warm White',
              ),
            ],
            assignments: [
              SpoolAssignment(spoolId: 1, printerId: 1, amsId: 0, trayId: 3),
            ],
          ),
        );
        await tester.pumpWidget(
          _scope(
            Scaffold(
              body: SingleChildScrollView(child: PrinterCard(item: realItem())),
            ),
            extra: [inventoryProvider.overrideWith(named)],
          ),
        );
        await expand(tester);

        final row = find.ancestor(
          of: find.text('eSun PLA Matte'),
          matching: slots(),
        );
        expect(row, findsOneWidget);
        expect(find.text('66%'), findsOneWidget);
        for (final text in ['Warm White', '4']) {
          expect(
            find.descendant(of: row, matching: find.text(text)),
            findsOneWidget,
            reason: text,
          );
        }
        // The spool's name wins over the printer's preset name.
        expect(find.text('PLA Basic'), findsNothing);
      });

      testWidgets('a bare slot is named by its material, its colour below', (
        tester,
      ) async {
        await tester.pumpWidget(
          _scope(
            Scaffold(
              body: SingleChildScrollView(child: PrinterCard(item: realItem())),
            ),
            extra: [inventoryProvider.overrideWith(_emptyInventory)],
          ),
        );
        await expand(tester);

        // Slot 1: generic white PETG, no preset name, no spool.
        final row = find.ancestor(of: find.text('1'), matching: slots());
        expect(
          find.descendant(of: row, matching: find.text(pl.colorFamilyWhite)),
          findsOneWidget,
        );
        expect(
          find.descendant(of: row, matching: find.text('PETG')),
          findsOneWidget,
        );
      });

      group('a saved preset', () {
        FixedInventory eSun() => FixedInventory(
          InventoryState(
            spools: [
              Spool(
                id: 1,
                material: 'PLA',
                subtype: 'Matte',
                brand: 'eSun',
                colorName: 'Warm White',
              ),
            ],
            assignments: [
              SpoolAssignment(spoolId: 1, printerId: 1, amsId: 0, trayId: 3),
            ],
          ),
        );

        Future<void> pumpWith(
          WidgetTester tester,
          Map<(int, int), SlotPreset> presets, {
          FixedInventory Function() inventory = _emptyInventory,
        }) async {
          await tester.pumpWidget(
            _scope(
              Scaffold(
                body: SingleChildScrollView(
                  child: PrinterCard(item: realItem()),
                ),
              ),
              extra: [
                inventoryProvider.overrideWith(inventory),
                slotPresetsProvider(1).overrideWith((ref) async => presets),
              ],
            ),
          );
          await expand(tester);
        }

        testWidgets('names the slot, and the spool it pushed out gets a line '
            'of its own', (tester) async {
          await pumpWith(tester, {
            (0, 3): const SlotPreset(
              amsId: 0,
              trayId: 3,
              presetId: 'GFSL99',
              presetName: 'Generic PLA @BBL X1C',
              trayInfoIdx: 'GFA00',
            ),
          }, inventory: eSun);

          final row = find.ancestor(
            of: find.text('Generic PLA'),
            matching: slots(),
          );
          expect(row, findsOneWidget, reason: 'the printer suffix is cut');
          for (final text in ['Warm White', 'eSun PLA Matte']) {
            expect(
              find.descendant(of: row, matching: find.text(text)),
              findsOneWidget,
              reason: text,
            );
          }
          expect(find.text('PLA Basic'), findsNothing);
        });

        testWidgets('is ignored once the slot was reconfigured elsewhere', (
          tester,
        ) async {
          // Recorded with a user preset's id; the printer now reports Bambu's.
          await pumpWith(tester, {
            (0, 3): const SlotPreset(
              amsId: 0,
              trayId: 3,
              presetId: 'local_7',
              presetName: 'Overture PLA Matte',
              trayInfoIdx: 'P4d5e6f7',
            ),
          });

          expect(find.text('Overture PLA Matte'), findsNothing);
          expect(find.text('PLA Basic'), findsOneWidget);
        });

        testWidgets('that names the spool already is not said twice', (
          tester,
        ) async {
          await pumpWith(tester, {
            (0, 3): const SlotPreset(
              amsId: 0,
              trayId: 3,
              presetId: 'local_7',
              presetName: 'eSun PLA matte',
              trayInfoIdx: 'GFA00',
            ),
          }, inventory: eSun);

          expect(find.text('eSun PLA matte'), findsOneWidget);
          expect(find.text('eSun PLA Matte'), findsNothing);
        });

        testWidgets('names the external holder by its own unit and side', (
          tester,
        ) async {
          // The TPU spool is `vt_tray` 254, side 0 of unit 255.
          await pumpWith(tester, {
            (255, 0): const SlotPreset(
              amsId: 255,
              trayId: 0,
              presetId: 'GFSU99',
              presetName: 'Generic TPU',
              trayInfoIdx: 'GFU01',
            ),
          });

          expect(find.text('Generic TPU'), findsOneWidget);
        });
      });

      testWidgets('a translucent spool is painted as the colour its number '
          'was inked against', (tester) async {
        // Translucent blue over a dark card is dark, over a light one light;
        // the number must be judged on what the circle really shows.
        await tester.pumpWidget(
          _scope(
            Scaffold(
              body: SingleChildScrollView(
                child: PrinterCard(
                  item: realItem(
                    trays: {
                      0: {'tray_color': '0086D680'},
                    },
                  ),
                ),
              ),
            ),
            extra: [inventoryProvider.overrideWith(_emptyInventory)],
          ),
        );
        await expand(tester);

        final number = find.descendant(of: slots(), matching: find.text('1'));
        final ink = tester.widget<Text>(number).style!.color!;
        final circle = tester
            .widgetList<Container>(
              find.ancestor(of: number, matching: find.byType(Container)),
            )
            .map((c) => c.decoration)
            .whereType<BoxDecoration>()
            .firstWhere((d) => d.shape == BoxShape.circle);
        final painted = circle.color!;
        expect(painted.a, 1.0, reason: 'the circle shows one colour');
        double contrast(Color a, Color b) {
          final (x, y) = (a.computeLuminance(), b.computeLuminance());
          return (max(x, y) + 0.05) / (min(x, y) + 0.05);
        }

        expect(contrast(ink, painted), greaterThanOrEqualTo(4.5));
      });

      // White, the Bambu green the old ink rule left at 2.9:1, a translucent
      // blue and the fixture's black — the swatches a slot number must read on.
      const colours = {
        0: {'tray_color': 'FFFFFFFF'},
        1: {'tray_color': '00AE42FF'},
        2: {'tray_color': '0086D680'},
      };
      for (final scale in testTextScales) {
        testWidgets('white, green, translucent and black slots hold on a '
            '360 dp phone at text scale $scale', (tester) async {
          useLogicalWindow(tester, const Size(360, 3000));
          await tester.pumpWidget(
            _scope(
              Scaffold(
                body: SingleChildScrollView(
                  child: PrinterCard(item: realItem(trays: colours)),
                ),
              ),
              extra: [inventoryProvider.overrideWith(_emptyInventory)],
              textScaler: TextScaler.linear(scale),
            ),
          );
          await expand(tester);
          // An overflow is a FlutterError, which fails the test on its own.

          double contrast(Color a, Color b) {
            final (x, y) = (a.computeLuminance(), b.computeLuminance());
            return (max(x, y) + 0.05) / (min(x, y) + 0.05);
          }

          for (final number in ['1', '2', '3', '4']) {
            final text = find.descendant(
              of: slots(),
              matching: find.text(number),
            );
            final ink = tester.widget<Text>(text).style!.color!;
            final painted = tester
                .widgetList<Container>(
                  find.ancestor(of: text, matching: find.byType(Container)),
                )
                .map((c) => c.decoration)
                .whereType<BoxDecoration>()
                .firstWhere((d) => d.shape == BoxShape.circle)
                .color!;
            expect(
              contrast(ink, painted),
              greaterThanOrEqualTo(4.5),
              reason: 'slot $number',
            );

            final row = find.ancestor(of: text, matching: slots());
            expect(
              tester.getSize(row).height,
              greaterThanOrEqualTo(48),
              reason: 'slot $number',
            );
            // The name: the first line of the row's text column.
            final name = tester
                .widgetList<Text>(
                  find.descendant(of: row, matching: find.byType(Text)),
                )
                .firstWhere((t) => t.data != number);
            final paragraph = tester.renderObject<RenderParagraph>(
              find.byWidget(name),
            );
            final lines = {
              for (final box in paragraph.getBoxesForSelection(
                TextSelection(baseOffset: 0, extentOffset: name.data!.length),
              ))
                box.top,
            };
            expect(lines, hasLength(1), reason: 'slot $number name');
          }
        });
      }

      testWidgets('a slot configured from the card is named after the '
          'preset it was given, once the printer reports it', (tester) async {
        final repo = _SlotPresetRepo();
        Widget card(PrinterWithStatus item) => _scope(
          Scaffold(
            body: SingleChildScrollView(child: PrinterCard(item: item)),
          ),
          extra: [
            inventoryProvider.overrideWith(_emptyInventory),
            amsSlotConfigRepositoryProvider.overrideWithValue(repo),
            colorCatalogProvider.overrideWith((ref) async => const []),
          ],
        );

        await tester.pumpWidget(card(realItem()));
        await expand(tester);
        expect(find.text('Generic PLA'), findsNothing);

        await tester.ensureVisible(slots().first);
        await tester.tap(slots().first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.text(pl.amsSlotConfigure));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        final preset = find.descendant(
          of: find.byType(AmsSlotConfigSheet),
          matching: find.text('Generic PLA'),
        );
        await tester.ensureVisible(preset);
        await tester.pump();
        await tester.tap(preset);
        await tester.pump();
        await tester.tap(find.text(pl.amsSlotConfigApply));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        final written = repo.written!;
        expect(repo.saved.keys, [(0, 0)]);
        // The printer's push after the configure: the filament id it was given,
        // and no name of its own — the case the saved preset is for.
        await tester.pumpWidget(
          card(
            realItem(
              trays: {
                0: {
                  'tray_type': written.trayType,
                  'tray_info_idx': written.trayInfoIdx,
                  'tray_sub_brands': '',
                },
              },
            ),
          ),
        );
        await tester.pump();

        final row = find.ancestor(of: find.text('1'), matching: slots());
        expect(
          find.descendant(of: row, matching: find.text('Generic PLA')),
          findsOneWidget,
        );
      });

      group('a unit that reports its trays partly or out of order', () {
        testWidgets('names, fills and loads slot 3 when only slot 3 is '
            'reported', (tester) async {
          // `amsHelpers.ts::trayForSlot`: the tray id is the slot, not its
          // place in the report.
          FixedInventory atSlot3() => FixedInventory(
            InventoryState(
              spools: [
                Spool(
                  id: 1,
                  material: 'PETG',
                  brand: 'eSun',
                  labelWeight: 1000,
                  weightUsed: 500,
                ),
              ],
              assignments: [
                SpoolAssignment(spoolId: 1, printerId: 1, amsId: 0, trayId: 2),
              ],
            ),
          );
          final commands = RecordingCommands();
          final item = realItem(trayOrder: [2]);
          // Idle: a printing card does not offer the load.
          final idle = PrinterStatus(
            id: item.printer.id,
            connected: true,
            state: 'IDLE',
          ).mergedWith(item.status!);
          await tester.pumpWidget(
            _scope(
              Scaffold(
                body: SingleChildScrollView(
                  child: PrinterCard(
                    item: PrinterWithStatus(
                      printer: item.printer,
                      status: idle,
                    ),
                  ),
                ),
              ),
              extra: [
                printerCommandsRepositoryProvider.overrideWithValue(commands),
                inventoryProvider.overrideWith(atSlot3),
                slotPresetsProvider(1).overrideWith(
                  (ref) async => {
                    (0, 2): const SlotPreset(
                      amsId: 0,
                      trayId: 2,
                      presetId: 'GFSG99',
                      presetName: 'Generic PETG',
                      trayInfoIdx: 'GFG02',
                    ),
                  },
                ),
              ],
            ),
          );
          await expand(tester);

          final row = find.ancestor(of: find.text('3'), matching: slots());
          expect(row, findsOneWidget);
          expect(
            find.descendant(of: slots(), matching: find.text('1')),
            findsNothing,
          );
          for (final text in ['Generic PETG', 'eSun PETG', '50%']) {
            expect(
              find.descendant(of: row, matching: find.text(text)),
              findsOneWidget,
              reason: text,
            );
          }

          await tester.ensureVisible(row);
          await tester.tap(row);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          await tester.tap(find.text(pl.amsLoad));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          expect(commands.calls, ['amsLoad:1:2:-']);
        });

        testWidgets('lists trays reported out of order in slot order', (
          tester,
        ) async {
          // Reported as slot 2, then slot 1: white is slot 1, yellow slot 2.
          await tester.pumpWidget(
            _scope(
              Scaffold(
                body: SingleChildScrollView(
                  child: PrinterCard(item: realItem(trayOrder: [1, 0])),
                ),
              ),
              extra: [inventoryProvider.overrideWith(_emptyInventory)],
            ),
          );
          await expand(tester);

          Finder rowOf(String number) =>
              find.ancestor(of: find.text(number), matching: slots());
          expect(
            tester.getRect(rowOf('1')).top,
            lessThan(tester.getRect(rowOf('2')).top),
          );
          expect(
            find.descendant(
              of: rowOf('1'),
              matching: find.text(pl.colorFamilyWhite),
            ),
            findsOneWidget,
          );
        });
      });

      testWidgets('the slot number is inked against its colour', (
        tester,
      ) async {
        await tester.pumpWidget(
          _scope(
            Scaffold(
              body: SingleChildScrollView(child: PrinterCard(item: realItem())),
            ),
            extra: [inventoryProvider.overrideWith(_emptyInventory)],
          ),
        );
        await expand(tester);

        Color? inkOf(String number) => tester
            .widget<Text>(
              find.descendant(of: slots(), matching: find.text(number)),
            )
            .style
            ?.color;
        expect(inkOf('1'), Colors.black, reason: 'white spool');
        expect(inkOf('4'), Colors.white, reason: 'black spool');
        // Pink F55A74: black reads 6.6:1, white 3.2:1. estimateBrightnessForColor
        // still calls it dark and inks it white.
        expect(inkOf('3'), Colors.black, reason: 'pink spool');
      });

      for (final scale in testTextScales) {
        testWidgets('a long name stays on one line on a 360 dp phone at text '
            'scale $scale', (tester) async {
          FixedInventory long() => FixedInventory(
            InventoryState(
              spools: [
                Spool(
                  id: 1,
                  material: 'PLA',
                  subtype: 'Silk Dual Colour',
                  brand: 'Polymaker PolyTerra',
                  colorName: 'Galaxy Midnight Black',
                  labelWeight: 1000,
                  weightUsed: 188,
                ),
              ],
              assignments: [
                SpoolAssignment(spoolId: 1, printerId: 1, amsId: 0, trayId: 3),
              ],
            ),
          );
          useLogicalWindow(tester, const Size(360, 3000));
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                textScaler: TextScaler.linear(scale),
                size: const Size(360, 3000),
              ),
              child: _scope(
                Scaffold(
                  body: SingleChildScrollView(
                    child: PrinterCard(item: realItem()),
                  ),
                ),
                extra: [inventoryProvider.overrideWith(long)],
              ),
            ),
          );
          await expand(tester);
          // An overflow is a FlutterError, which fails the test on its own.

          const name = 'Polymaker PolyTerra PLA Silk Dual Colour';
          final row = find.ancestor(of: find.text(name), matching: slots());
          final rowRect = tester.getRect(row);
          expect(rowRect.height, greaterThanOrEqualTo(48));
          final title = tester.renderObject<RenderParagraph>(find.text(name));
          final lines = {
            for (final box in title.getBoxesForSelection(
              const TextSelection(baseOffset: 0, extentOffset: name.length),
            ))
              box.top,
          };
          expect(lines, hasLength(1), reason: 'the name never wraps');
          for (final text in ['Galaxy Midnight Black', '81%', '812\u00A0g']) {
            final rect = tester.getRect(
              find.descendant(of: row, matching: find.text(text)),
            );
            expect(rect.right, lessThanOrEqualTo(rowRect.right), reason: text);
          }
        });
      }
    });

    testWidgets('a spool at 0 g the AMS still sees shows only the AMS fill', (
      tester,
    ) async {
      // Server #676: the counter ran past the spool while filament is still
      // in the slot. The fill falls back to the AMS's 66%, and "66% · 0 g"
      // would say two opposite things.
      await tester.pumpWidget(
        _scope(
          Scaffold(
            body: SingleChildScrollView(child: PrinterCard(item: realItem())),
          ),
          extra: [inventoryProvider.overrideWith(_spentInventory)],
        ),
      );
      await tester.pump();
      await tester.ensureVisible(find.text(pl.detailsShow));
      await tester.tap(find.text(pl.detailsShow));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('66%'), findsOneWidget);
      expect(find.textContaining('0\u00A0g'), findsNothing);
    });

    testWidgets(
      'no AMS data, but idle printer → details toggle with movement',
      (tester) async {
        final item = PrinterWithStatus(
          printer: const Printer(id: 9, name: 'A1'),
          status: const PrinterStatus(id: 9, connected: true, state: 'IDLE'),
        );

        await tester.pumpWidget(_cardWithProviders(item));

        // An idle printer offers axis movement, so the "Details" toggle
        // appears even without AMS/fan data.
        expect(find.text(pl.detailsShow), findsOneWidget);

        await tester.ensureVisible(find.text(pl.detailsShow));
        await tester.tap(find.text(pl.detailsShow));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        // Expanded: axis movement tile.
        expect(find.text(pl.ctrlMove), findsOneWidget);
      },
    );

    testWidgets(
      'without access to AMS history, readings stop being clickable',
      (tester) async {
        /// AMS humidity and temperature are normal readings — when the server
        /// refuses history (403 for a narrow key), they stay on screen, losing
        /// only the tap, which could only end in an error.
        Future<Iterable<InkWell>> metaTaps(WidgetTester tester) async {
          await tester.ensureVisible(find.text(pl.detailsShow));
          await tester.tap(find.text(pl.detailsShow));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 250));
          return tester.widgetList<InkWell>(
            find.descendant(
              of: byLogId('printer.ams_meta'),
              matching: find.byType(InkWell),
            ),
          );
        }

        await tester.pumpWidget(
          _scope(
            Scaffold(
              body: SingleChildScrollView(child: PrinterCard(item: realItem())),
            ),
            extra: [
              amsHistorySupportedProvider.overrideWithValue(
                const AsyncData(false),
              ),
            ],
          ),
        );

        final taps = await metaTaps(tester);
        expect(taps, isNotEmpty);
        expect(taps.every((w) => w.onTap == null), isTrue);
        expect(find.textContaining('%'), findsWidgets); // readings remain
      },
    );

    /// Taps the first filament row of AMS 1 and waits out the sheet's own
    /// transition. Separate from [openSlotSheet] so a test can reopen the sheet
    /// on the same tree, which is the only way to see state a first tap left
    /// behind.
    Future<void> tapSlotRow(WidgetTester tester) async {
      // The row's identifier carries the material it shows (`…@PETG`), so match
      // on the control's own name and take the first slot of AMS 1.
      final slotRow = find
          .byWidgetPredicate(
            (w) =>
                w is Semantics &&
                (w.properties.identifier ?? '').startsWith('printer.ams_slot'),
          )
          .first;
      await tester.ensureVisible(slotRow);
      await tester.tap(slotRow);
      // Not pumpAndSettle: a printing card animates an indeterminate progress
      // bar forever, so only the sheet's own transition is waited out.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    /// Opens the sheet behind the second slot of AMS 1 and hands back the
    /// commands it sent. [state] decides whether the printer is mid-job.
    Future<RecordingCommands> openSlotSheet(
      WidgetTester tester, {
      required String state,
      RecordingCommands? withCommands,
      bool stocked = false,
      bool tagged = false,
      InventoryNotifier Function()? inventory,
      InventoryBackend? backend = InventoryBackend.native,
      bool apiKeySession = false,
      FilaSwitch? filaSwitch,
      Map<int, ExtruderSlot>? extruderSlots,
      List<Override> extra = const [],
    }) async {
      final item = realItem(tagged: tagged);
      final status = PrinterStatus(
        id: item.printer.id,
        connected: true,
        state: state,
        filaSwitch: filaSwitch,
        extruderSlots: extruderSlots,
      ).mergedWith(item.status!);
      final commands = withCommands ?? RecordingCommands();

      await tester.pumpWidget(
        _scope(
          Scaffold(
            body: SingleChildScrollView(
              child: PrinterCard(
                item: PrinterWithStatus(printer: item.printer, status: status),
              ),
            ),
          ),
          extra: [
            printerCommandsRepositoryProvider.overrideWithValue(commands),
            inventoryProvider.overrideWith(
              inventory ?? (stocked ? _stockedInventory : _emptyInventory),
            ),
            ...extra,
          ],
          backend: backend,
          apiKeySession: apiKeySession,
        ),
      );

      await tester.ensureVisible(find.text(pl.detailsShow));
      await tester.tap(find.text(pl.detailsShow));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      await tapSlotRow(tester);
      return commands;
    }

    testWidgets('a refused tag re-read takes only its own button away', (
      tester,
    ) async {
      // `printers:ams_rfid` is a permission of its own: being refused it says
      // nothing about whether this key may load filament, so load and unload
      // have to survive.
      final commands = RecordingCommands()
        ..errors['amsRfid'] = const AuthException(AppErrorCode.forbidden);
      await openSlotSheet(tester, state: 'IDLE', withCommands: commands);

      await tester.tap(find.text(pl.amsRfidReread));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(commands.calls, ['amsRfid:1:0:0']);

      await tapSlotRow(tester);
      expect(find.text(pl.amsRfidReread), findsNothing);
      expect(find.text(pl.amsLoad), findsOneWidget);
      expect(find.text(pl.amsUnload), findsOneWidget);
    });

    testWidgets('a second tap before the next frame does not reach the closing '
        'sheet', (tester) async {
      final commands = await openSlotSheet(tester, state: 'IDLE');

      await tester.tap(byLogId('assign_spool.ams_unload'));
      await tester.tap(byLogId('assign_spool.ams_unload'), warnIfMissed: false);
      await _settleCard(tester);

      expect(commands.calls, ['amsUnload:1:0']);
      expect(find.byType(PrinterCard), findsOneWidget);
    });

    testWidgets('the app gone before the printer answers is not an error', (
      tester,
    ) async {
      final held = Completer<void>();
      await openSlotSheet(
        tester,
        state: 'IDLE',
        withCommands: RecordingCommands()..gate = held,
      );
      await tester.tap(byLogId('assign_spool.ams_unload'));
      await _settleCard(tester);

      await tester.pumpWidget(const SizedBox());
      held.complete();
      await tester.pump();

      expect(tester.takeException(), isNull);
    });

    group('a slot sheet dismissed while the spool is looked up', () {
      Future<void> dismiss(WidgetTester tester) async {
        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(byLogId('sheet.assign_spool'), findsOneWidget);
      }

      testWidgets('a scan assigns nothing', (tester) async {
        final inventory = _AssigningInventory(InventoryState())
          ..reload = Completer<void>();
        await openSlotSheet(tester, state: 'IDLE', inventory: () => inventory);
        await tester.ensureVisible(byLogId('assign_spool.scan'));
        await tester.pump();
        await tester.tap(byLogId('assign_spool.scan'));
        // Answered before the scanner builds: it would need a camera.
        tester
            .state<NavigatorState>(find.byType(Navigator).first)
            .pop(_assignedSpool.id);
        await _settleCard(tester);
        await dismiss(tester);
        inventory.reload!.complete();
        await _settleCard(tester);

        expect(inventory.assigned, isEmpty);
        expect(find.byType(PrinterCard), findsOneWidget);
      });

      testWidgets('a scan with the sheet still open assigns the spool', (
        tester,
      ) async {
        final inventory = _AssigningInventory(InventoryState());
        await openSlotSheet(tester, state: 'IDLE', inventory: () => inventory);
        await tester.ensureVisible(byLogId('assign_spool.scan'));
        await tester.pump();
        await tester.tap(byLogId('assign_spool.scan'));
        tester
            .state<NavigatorState>(find.byType(Navigator).first)
            .pop(_assignedSpool.id);
        await _settleCard(tester);

        expect(inventory.assigned, [_assignedSpool.id]);
        expect(byLogId('sheet.assign_spool'), findsNothing);
        expect(find.byType(PrinterCard), findsOneWidget);
      });

      testWidgets('no question about moving the spool is asked', (
        tester,
      ) async {
        useLogicalWindow(tester, const Size(800, 1600));
        final names = Completer<ExternalSlotSettings>();
        final inventory = _AssigningInventory(
          InventoryState(
            spools: const [_assignedSpool],
            assignments: const [
              SpoolAssignment(spoolId: 42, printerId: 9, amsId: 255, trayId: 0),
            ],
          ),
        );
        await openSlotSheet(
          tester,
          state: 'IDLE',
          inventory: () => inventory,
          extra: [externalSlotsProvider(9).overrideWith((ref) => names.future)],
        );
        final option = byLogId('assign_spool.option@PLA');
        await tester.ensureVisible(option);
        await tester.pump();
        await tester.tap(option);
        await tester.pump();
        await dismiss(tester);
        names.complete(const ExternalSlotSettings());
        await _settleCard(tester);

        expect(find.text(pl.inventoryReassignTitle), findsNothing);
        expect(inventory.assigned, isEmpty);
        expect(find.byType(PrinterCard), findsOneWidget);
      });
    });

    testWidgets('slot sheet loads the slot by its global tray number', (
      tester,
    ) async {
      final commands = await openSlotSheet(tester, state: 'IDLE');

      expect(find.text(pl.amsLoad), findsOneWidget);
      expect(find.text(pl.amsRfidReread), findsOneWidget);

      await tester.tap(find.text(pl.amsLoad));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // AMS unit 0, first slot → global tray 0, not the local slot id.
      expect(commands.calls, ['amsLoad:1:0:-']);
    });

    testWidgets('slot sheet unloads the slot it names, not the printer', (
      tester,
    ) async {
      // `tray_now` is one value for a printer with two hotends, so an
      // unaddressed unload empties whichever of them that field happens to name.
      final commands = await openSlotSheet(tester, state: 'IDLE');

      await tester.tap(find.text(pl.amsUnload));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(commands.calls, ['amsUnload:1:0']);
    });

    testWidgets('a Filament Track Switch asks which nozzle to feed', (
      tester,
    ) async {
      // With one fitted the AMS is bound to a switch inlet rather than to a
      // hotend, so the firmware cannot derive the target and drops a load that
      // does not name one.
      final commands = await openSlotSheet(
        tester,
        state: 'IDLE',
        filaSwitch: const FilaSwitch(installed: true, ready: true),
      );

      await tester.tap(find.text(pl.amsLoad));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(commands.calls, isEmpty, reason: 'nothing goes out unanswered');
      expect(find.text(pl.extruderLeft), findsOneWidget);

      await tester.tap(find.text(pl.extruderLeft));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(commands.calls, ['amsLoad:1:0:1']);
    });

    testWidgets('the right nozzle is sent as 0, not dropped as falsy', (
      tester,
    ) async {
      final commands = await openSlotSheet(
        tester,
        state: 'IDLE',
        filaSwitch: const FilaSwitch(installed: true, ready: true),
      );

      await tester.tap(find.text(pl.amsLoad));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text(pl.extruderRight));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(commands.calls, ['amsLoad:1:0:0']);
    });

    testWidgets('a nozzle already fed from this slot cannot be picked again', (
      tester,
    ) async {
      final commands = await openSlotSheet(
        tester,
        state: 'IDLE',
        filaSwitch: const FilaSwitch(installed: true, ready: true),
        // Ids here are local: AMS 0, first slot — the row the sheet opened on.
        extruderSlots: const {
          0: ExtruderSlot(amsId: 0, slotId: 0, hasFilament: true),
        },
      );

      await tester.tap(find.text(pl.amsLoad));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(
        find.text('${pl.extruderRight} — ${pl.amsFeedAlreadyLoaded}'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(commands.calls, isEmpty);
      expect(
        find.text(pl.extruderLeft),
        findsOneWidget,
        reason: 'the other hotend is still a valid answer',
      );
    });

    testWidgets('a switch nobody has set up refuses the load with a reason', (
      tester,
    ) async {
      // Until every AMS is bound to an inlet the switch routes nothing, and the
      // firmware drops the command whatever hotend it names — which is silence,
      // not an error the user could act on.
      final commands = await openSlotSheet(
        tester,
        state: 'IDLE',
        filaSwitch: const FilaSwitch(installed: true),
      );

      await tester.tap(find.text(pl.amsLoad));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(commands.calls, isEmpty);
      expect(
        find.textContaining(pl.sliceFilamentNumbered('Track Switch')),
        findsOneWidget,
      );
      expect(find.text(pl.extruderLeft), findsNothing);
    });

    testWidgets('each external spool is offered its own nozzle size', (
      tester,
    ) async {
      // The external holder is keyed under unit 255, which no
      // `ams_extruder_map` mentions — reading it as extruder 0 handed Ext-L
      // the right-hand nozzle's size, and that size is what the slot
      // configuration writes and queries the calibration table by.
      final frame =
          readFixture('ws_printer_status.json') as Map<String, dynamic>;
      final data = Map<String, dynamic>.from(frame['data'] as Map);
      data['id'] = frame['printer_id'];
      data.remove('cover_url');
      data['nozzles'] = const [
        {'nozzle_diameter': '0.4'},
        {'nozzle_diameter': '0.8'},
      ];

      await tester.pumpWidget(
        _scope(
          Scaffold(
            body: SingleChildScrollView(
              child: PrinterCard(
                item: PrinterWithStatus(
                  printer: const Printer(id: 1, name: 'X2D-3DP'),
                  status: PrinterStatus.fromJson(data),
                ),
              ),
            ),
          ),
          extra: [inventoryProvider.overrideWith(_emptyInventory)],
        ),
      );

      await tester.ensureVisible(find.text(pl.detailsShow));
      await tester.tap(find.text(pl.detailsShow));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // The TPU spool is `vt_tray` 254 — Ext-L, extruder 1.
      final row = find
          .byWidgetPredicate(
            (w) =>
                w is Semantics &&
                (w.properties.identifier ?? '') == 'printer.ams_slot@TPU',
          )
          .first;
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text(pl.amsSlotConfigure));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final sheet = tester.widget<AmsSlotConfigSheet>(
        find.byType(AmsSlotConfigSheet),
      );
      expect(sheet.target.amsId, 255);
      expect(sheet.target.trayId, 0, reason: 'Ext-L is tray 0');
      expect(sheet.target.extruderId, 1);
      expect(sheet.target.nozzleDiameter, '0.8');
    });

    testWidgets('a rack AMS slot is configured on its own hotend', (
      tester,
    ) async {
      // The toolhead wears a 0.4; slot 4 feeds hotend 4, a 0.6 high flow. The
      // size picks the calibration table and travels with the write (#3828).
      final frame =
          readFixture('ws_printer_status.json') as Map<String, dynamic>;
      final data = Map<String, dynamic>.from(frame['data'] as Map);
      data['id'] = frame['printer_id'];
      data.remove('cover_url');
      data['nozzles'] = const [
        {'nozzle_diameter': '0.4', 'nozzle_type': 'HS01'},
        {'nozzle_diameter': '0.4', 'nozzle_type': 'HS01'},
      ];
      data['ams'] = [
        {
          'id': 32,
          'ams_type': 6,
          'tray': [
            for (var i = 0; i < 9; i++)
              {
                'id': i,
                'tray_type': i == 3 ? 'ASA' : '',
                'remain': -1,
                if (i == 3) 'cali_idx': 4,
                if (i == 3) 'k': 0.025,
              },
          ],
        },
      ];
      data['vt_tray'] = const <Object>[];
      data['nozzle_rack'] = const [
        {'id': 19, 'nozzle_diameter': '0.6', 'nozzle_type': 'HH01'},
      ];

      await tester.pumpWidget(
        _scope(
          Scaffold(
            body: SingleChildScrollView(
              child: PrinterCard(
                item: PrinterWithStatus(
                  printer: const Printer(id: 1, name: 'H3C'),
                  status: PrinterStatus.fromJson(data),
                ),
              ),
            ),
          ),
          extra: [inventoryProvider.overrideWith(_emptyInventory)],
        ),
      );

      await tester.ensureVisible(find.text(pl.detailsShow));
      await tester.tap(find.text(pl.detailsShow));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final row = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            (w.properties.identifier ?? '') == 'printer.ams_slot@ASA',
      );
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text(pl.amsSlotConfigure));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final sheet = tester.widget<AmsSlotConfigSheet>(
        find.byType(AmsSlotConfigSheet),
      );
      expect(sheet.target.trayId, 3);
      expect(sheet.target.currentCaliIdx, 4);
      expect(sheet.target.currentK, 0.025);
      expect(sheet.target.nozzleDiameter, '0.6');
      expect(sheet.target.nozzleFlow, NozzleFlow.highFlow);
      expect(sheet.target.rackHotend!.position, 3);
      expect(sheet.target.rackHotend!.nozzle!.id, 19);
    });

    testWidgets('a switch-bound AMS is configured on the nozzle it rests on', (
      tester,
    ) async {
      // With a Filament Track Switch fitted every AMS reports 0xE, so
      // `ams_extruder_map` is empty and the unit gets no left/right badge — but
      // its inlet still says which calibration table the slot belongs to.
      final frame =
          readFixture('ws_printer_status.json') as Map<String, dynamic>;
      final data = Map<String, dynamic>.from(frame['data'] as Map);
      data['id'] = frame['printer_id'];
      data.remove('cover_url');
      data['ams_extruder_map'] = const <String, int>{};
      data['ams_switch_inlet'] = const {'0': 'A'};
      data['nozzles'] = const [
        {'nozzle_diameter': '0.4'},
        {'nozzle_diameter': '0.8'},
      ];

      await tester.pumpWidget(
        _scope(
          Scaffold(
            body: SingleChildScrollView(
              child: PrinterCard(
                item: PrinterWithStatus(
                  printer: const Printer(id: 1, name: 'H2C'),
                  status: PrinterStatus.fromJson(data),
                ),
              ),
            ),
          ),
          extra: [inventoryProvider.overrideWith(_emptyInventory)],
        ),
      );

      await tester.ensureVisible(find.text(pl.detailsShow));
      await tester.tap(find.text(pl.detailsShow));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // The AMS header names no side: the switch moves the unit between both.
      expect(find.widgetWithText(Tooltip, pl.extruderLeftShort), findsNothing);
      expect(find.widgetWithText(Tooltip, pl.extruderRightShort), findsNothing);

      final row = find
          .byWidgetPredicate(
            (w) =>
                w is Semantics &&
                (w.properties.identifier ?? '') == 'printer.ams_slot@PETG',
          )
          .first;
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.text(pl.amsSlotConfigure));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final sheet = tester.widget<AmsSlotConfigSheet>(
        find.byType(AmsSlotConfigSheet),
      );
      expect(sheet.target.extruderId, 1, reason: 'inlet A rests on the left');
      expect(sheet.target.nozzleDiameter, '0.8');
    });

    testWidgets('a printing printer keeps the filament actions unreachable', (
      tester,
    ) async {
      final commands = await openSlotSheet(tester, state: 'RUNNING');

      expect(find.text(pl.amsActionsWhilePrinting), findsOneWidget);
      await tester.tap(find.text(pl.amsLoad));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(commands.calls, isEmpty);
    });

    testWidgets('a paused job still lets the filament be changed', (
      tester,
    ) async {
      // Swapping a spool that ran out is what a pause is for.
      final commands = await openSlotSheet(tester, state: 'PAUSE');

      expect(find.text(pl.amsActionsWhilePrinting), findsNothing);
      await tester.tap(find.text(pl.amsLoad));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(commands.calls, ['amsLoad:1:0:-']);
    });

    /// Brings a widget into view inside the assign sheet's own scroll view.
    /// The sheet builds its rows lazily, so anything past the first screenful
    /// is not in the tree at all until it is scrolled to.
    Future<void> reveal(WidgetTester tester, Finder finder) async {
      if (finder.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          finder,
          120,
          scrollable: find
              .descendant(
                of: find.byType(DraggableScrollableSheet),
                matching: find.byType(Scrollable),
              )
              .first,
        );
      }
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('the spool list can be searched', (tester) async {
      // A shelf of a hundred spools is not something to scroll through while
      // standing at the printer.
      await openSlotSheet(tester, state: 'IDLE', stocked: true);
      await reveal(tester, find.byType(TextField));

      await tester.enterText(find.byType(TextField), 'petg');
      await tester.pumpAndSettle();

      // The count is the assertion the other two are gone: a list that builds
      // its rows lazily has no element for an off-screen one either, so
      // `findsNothing` alone would pass whether they were filtered or scrolled
      // past.
      expect(find.byType(ListTile), findsOneWidget);
      expect(find.text('Smart Print PETG Translucent'), findsOneWidget);
    });

    testWidgets('a search matching nothing does not read as an empty shelf', (
      tester,
    ) async {
      // Both states show no rows, and only one of them is fixed by clearing
      // the field.
      await openSlotSheet(tester, state: 'IDLE', stocked: true);
      await reveal(tester, find.byType(TextField));

      await tester.enterText(find.byType(TextField), 'nylon');
      await tester.pumpAndSettle();

      expect(find.textContaining('Brak wyników'), findsOneWidget);
      expect(find.text(pl.inventoryEmpty), findsNothing);
    });

    testWidgets('an empty shelf still says so', (tester) async {
      await openSlotSheet(tester, state: 'IDLE');
      await reveal(tester, find.text(pl.inventoryEmpty));

      expect(find.text(pl.inventoryEmpty), findsOneWidget);
      expect(find.textContaining('Brak wyników'), findsNothing);
    });

    /// The card behind a router, for the one action that leaves the dashboard.
    /// The real [rootNavigatorKey] is handed to it, because that is the key
    /// `openSpoolInInventory` reaches the root navigator through. Both screens
    /// are tabs of one shell, as in the app: with two root pages instead,
    /// go_router 18 replaces the page after the card is pushed and buries it.
    Widget routedCard() {
      final item = realItem();
      // Idle, like [openSlotSheet]: a printing card animates its progress bar
      // forever and nothing in this test would ever settle.
      final idle = PrinterWithStatus(
        printer: item.printer,
        status: const PrinterStatus(
          id: 1,
          connected: true,
          state: 'IDLE',
        ).mergedWith(item.status!),
      );
      final router = GoRouter(
        navigatorKey: rootNavigatorKey,
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (_, _, shell) => shell,
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/',
                    builder: (_, _) => Scaffold(
                      body: SingleChildScrollView(
                        child: PrinterCard(item: idle),
                      ),
                    ),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/inventory',
                    builder: (_, _) => const Scaffold(body: Text('FILAMENTY')),
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      return ProviderScope(
        retry: neverRetry,
        overrides: [
          fakeServerProfileOverride(),
          mediaAuthOverride(),
          ...inertPrinterCardOverrides,
          inventoryBackendOverride(),
          inventoryProvider.overrideWith(_assignedInventory),
          // The spool card fetches its usage on open; the repository behind it
          // has no server here and this test is about arriving, not about what
          // the card then loads.
          spoolUsageProvider(
            _assignedSpool.id,
          ).overrideWith((ref) async => const <SpoolUsageEntry>[]),
        ],
        child: plRouterApp(router),
      );
    }

    testWidgets('the pinned spool leads to its card on Filaments', (
      tester,
    ) async {
      // The row names a spool and sits next to one that assigns; pressing it
      // has to go somewhere, and everything else about that spool is in the
      // Filaments tab.
      await tester.pumpWidget(routedCard());
      await tester.pump();

      await tester.ensureVisible(find.text(pl.detailsShow));
      await tester.tap(find.text(pl.detailsShow));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tapSlotRow(tester);

      final row = find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            (w.properties.identifier ?? '').startsWith('assign_spool.current'),
      );
      await reveal(tester, row);
      await tester.tap(row);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Landed on the tab, with the spool's own card over it.
      expect(find.text('FILAMENTY'), findsOneWidget);
      expect(find.text('#42'), findsOneWidget);
      expect(find.text(pl.inventoryAssignTitle), findsNothing);
    });

    /// The registration button, by the name it carries in the diagnostic log.
    Finder registerButton() => byLogId('assign_spool.add_to_inventory');

    testWidgets('a tagged slot the shelf does not know offers to register it', (
      tester,
    ) async {
      await openSlotSheet(tester, state: 'IDLE', tagged: true);
      await reveal(tester, registerButton());

      expect(registerButton(), findsOneWidget);
      expect(find.text(pl.inventoryFromSlot), findsOneWidget);
    });

    testWidgets('an untagged slot never offers it', (tester) async {
      // Without a tag the server refuses: the slot has no identity to re-link
      // to, so every confirm would mint another row.
      await openSlotSheet(tester, state: 'IDLE');

      expect(registerButton(), findsNothing);
    });

    group('a tagged slot in Spoolman mode', () {
      // The server binds such a spool by its tag at every AMS sync and charges
      // usage to it first; the web offers no assign or unassign there.

      // These ids carry the material after an `@`.
      Finder control(String id) => find.byWidgetPredicate(
        (w) => w is Semantics && (w.properties.identifier ?? '').startsWith(id),
      );

      testWidgets('shows the spool its tag is bound to, and no picker', (
        tester,
      ) async {
        await openSlotSheet(
          tester,
          state: 'IDLE',
          tagged: true,
          inventory: _taggedInventory,
          backend: InventoryBackend.spoolman,
        );

        expect(control('assign_spool.current'), findsOneWidget);
        expect(control('assign_spool.unassign'), findsNothing);
        expect(control('assign_spool.option'), findsNothing);
        expect(find.text(pl.inventoryAssignPick), findsNothing);
        await reveal(tester, find.text(pl.inventoryTagBound));
        expect(find.text(pl.inventoryTagBound), findsOneWidget);
      });

      testWidgets('a slot assignment outranks the tag, as the web', (
        tester,
      ) async {
        // PrintersPage #1457: the assignment is the user's explicit act, and
        // the AMS sync writes the tag's spool into it anyway.
        await openSlotSheet(
          tester,
          state: 'IDLE',
          tagged: true,
          inventory: _pinnedOverTagInventory,
          backend: InventoryBackend.spoolman,
        );

        final current = control('assign_spool.current');
        expect(
          find.descendant(
            of: current,
            matching: find.textContaining('Bambu Lab'),
          ),
          findsOneWidget,
        );
        expect(control('assign_spool.unassign'), findsNothing);
        // The reason would sit at the very end of a lazy list: scrolled to,
        // so its absence is not merely its not being built yet.
        await scrollSheetDown(tester);
        expect(find.text(pl.inventoryTagBound), findsNothing);
      });

      testWidgets('an unknown tag still lets a spool be picked', (
        tester,
      ) async {
        // No spool carries the tag (auto-add off): the server then charges
        // usage to the slot assignment, and the app has no Link to offer.
        await openSlotSheet(
          tester,
          state: 'IDLE',
          tagged: true,
          inventory: _stockedInventory,
          backend: InventoryBackend.spoolman,
        );

        await reveal(tester, find.text(pl.inventoryAssignPick));
        expect(find.text(pl.inventoryAssignPick), findsOneWidget);
        expect(find.text(pl.inventoryTagBound), findsNothing);
      });

      testWidgets('the built-in inventory still lets it be picked', (
        tester,
      ) async {
        await openSlotSheet(
          tester,
          state: 'IDLE',
          tagged: true,
          inventory: _taggedInventory,
        );

        expect(control('assign_spool.current'), findsNothing);
        await reveal(tester, find.text(pl.inventoryAssignPick));
        expect(find.text(pl.inventoryAssignPick), findsOneWidget);
        expect(find.text(pl.inventoryTagBound), findsNothing);
      });

      testWidgets('an untagged slot is still assigned by hand', (tester) async {
        await openSlotSheet(
          tester,
          state: 'IDLE',
          inventory: _taggedInventory,
          backend: InventoryBackend.spoolman,
        );

        await reveal(tester, find.text(pl.inventoryAssignPick));
        expect(find.text(pl.inventoryAssignPick), findsOneWidget);
        expect(find.text(pl.inventoryTagBound), findsNothing);
      });
    });

    testWidgets('a tag already on a spool is picked, not registered again', (
      tester,
    ) async {
      // The route creates unconditionally. The spool is in the list below —
      // that is where this tag gets back onto the slot.
      await openSlotSheet(
        tester,
        state: 'IDLE',
        tagged: true,
        inventory: _taggedInventory,
      );

      expect(registerButton(), findsNothing);
    });

    testWidgets(
      'an API key against Spoolman is not offered what it cannot do',
      (tester) async {
        // Spoolman's from-slot route is gated on `filaments:update`, which sits
        // outside the API-key scope allowlist — a keyed session gets 403 there
        // whatever its scopes.
        await openSlotSheet(
          tester,
          state: 'IDLE',
          tagged: true,
          apiKeySession: true,
          backend: InventoryBackend.spoolman,
        );

        expect(registerButton(), findsNothing);
      },
    );

    testWidgets('the same key on the native inventory keeps the button', (
      tester,
    ) async {
      // Only the pair is refused: `inventory:update` maps to the
      // `can_manage_inventory` scope, so a key can register a slot natively.
      await openSlotSheet(
        tester,
        state: 'IDLE',
        tagged: true,
        apiKeySession: true,
      );
      await reveal(tester, registerButton());

      expect(registerButton(), findsOneWidget);
    });

    testWidgets('the key keeps the button while the backend is unknown', (
      tester,
    ) async {
      // The server's own rule (`inventory_mode.py`) reads an unknown mode as
      // the built-in inventory; hiding it would lock a native key out for as
      // long as the answer is missing.
      await openSlotSheet(
        tester,
        state: 'IDLE',
        tagged: true,
        apiKeySession: true,
        backend: null,
      );
      await reveal(tester, registerButton());

      expect(registerButton(), findsOneWidget);
    });

    testWidgets('registering sends the slot the sheet was opened on', (
      tester,
    ) async {
      _RecordingInventory.calls.clear();
      await openSlotSheet(
        tester,
        state: 'IDLE',
        tagged: true,
        inventory: _RecordingInventory.new,
      );
      await reveal(tester, registerButton());

      await tester.tap(registerButton());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(_RecordingInventory.calls, ['1:0:0']);
      expect(find.text(pl.inventoryFromSlotDone), findsOneWidget);
    });

    /// Registers with [failure] staged, and comes back once the sheet has
    /// closed and the snack it left behind has been drawn.
    Future<void> registerRefused(
      WidgetTester tester,
      AppApiException failure,
    ) async {
      _RefusingInventory.failure = failure;
      await openSlotSheet(
        tester,
        state: 'IDLE',
        tagged: true,
        inventory: _RefusingInventory.new,
      );
      await reveal(tester, registerButton());

      await tester.tap(registerButton());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('a bare 404 is read as a server too old for the route', (
      tester,
    ) async {
      // FastAPI's own "Not Found" for a route that is not there at all.
      await registerRefused(
        tester,
        const ApiException(
          AppErrorCode.badResponse,
          statusCode: 404,
          detail: 'Not Found',
        ),
      );

      expect(find.text(pl.inventoryFromSlotUnsupported), findsOneWidget);
    });

    testWidgets("the route's own 404 is read as the printer being away", (
      tester,
    ) async {
      await registerRefused(
        tester,
        const ApiException(
          AppErrorCode.badResponse,
          statusCode: 404,
          detail: 'Printer not connected or no state available',
        ),
      );

      expect(find.text(pl.inventoryFromSlotOffline), findsOneWidget);
    });

    testWidgets('a 400 says the slot stopped reporting a tag', (tester) async {
      // Both of the route's 400s mean the same thing to the user: what the
      // sheet was drawn from is no longer what the printer sees.
      await registerRefused(
        tester,
        const ApiException(
          AppErrorCode.badResponse,
          statusCode: 400,
          detail: 'Slot has no RFID tag',
        ),
      );

      expect(find.text(pl.inventoryFromSlotNoTag), findsOneWidget);
    });

    testWidgets('a refusal keeps the permission the server named', (
      tester,
    ) async {
      // 403 is exactly what the shared wording exists for: which permission is
      // missing lives only in what the server wrote.
      await registerRefused(
        tester,
        const AuthException(
          AppErrorCode.forbidden,
          detail: 'Missing permission: inventory:update',
        ),
      );

      expect(
        find.text(
          pl.errForbiddenDetail('Missing permission: inventory:update'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the scanner sits beside the search', (tester) async {
      await openSlotSheet(tester, state: 'IDLE', stocked: true);
      await reveal(tester, find.byType(TextField));

      expect(byLogId('assign_spool.scan'), findsOneWidget);
    });
  });

  group('camera preview', () {
    testWidgets('connected printer: camera button opens preview', (
      tester,
    ) async {
      final item = PrinterWithStatus(
        printer: const Printer(id: 1, name: 'X1C Warsztat'),
        status: const PrinterStatus(id: 1, connected: true, state: 'IDLE'),
      );

      await tester.pumpWidget(_cardWithProviders(item));

      final camBtn = find.byIcon(Icons.videocam_outlined);
      expect(camBtn, findsOneWidget);

      await tester.tap(camBtn);
      // We only pump the route transition (~300ms) — not settle, because
      // the MJPEG stream makes a network request and the spinner spins forever.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(CameraView), findsOneWidget);
    });

    testWidgets('disconnected printer: no camera button', (tester) async {
      const item = PrinterWithStatus(printer: Printer(id: 2, name: 'A1 mini'));

      await tester.pumpWidget(_cardWithProviders(item));

      expect(find.byIcon(Icons.videocam_outlined), findsNothing);
    });
  });

  group('smart plug', () {
    testWidgets('plug on: plug icon, power in tooltip, no name', (
      tester,
    ) async {
      final item = PrinterWithStatus(
        printer: const Printer(id: 1, name: 'X1C'),
        status: const PrinterStatus(id: 1, connected: true, state: 'IDLE'),
      );

      await tester.pumpWidget(
        _cardWithPlugs(item, _StubSmartPlugsNotifier(_plugState())),
      );

      // Just the plug symbol; power and name don't clutter the header.
      expect(find.byIcon(Icons.power), findsOneWidget);
      expect(find.byTooltip('42\u00A0W'), findsOneWidget); // power in tooltip
      expect(find.text('42\u00A0W'), findsNothing); // not as visible text
      expect(find.text('Szafa'), findsNothing);
      expect(find.byType(Switch), findsNothing);
    });

    testWidgets('during print the button is grayed out (no action)', (
      tester,
    ) async {
      final stub = _StubSmartPlugsNotifier(_plugState());
      final item = PrinterWithStatus(
        printer: const Printer(id: 1, name: 'X1C'),
        status: const PrinterStatus(
          id: 1,
          connected: true,
          state: 'RUNNING',
          progress: 50,
          remainingTime: 60,
        ),
      );

      await tester.pumpWidget(_cardWithPlugs(item, stub));

      // Power button disabled (onPressed == null) — cannot be tapped.
      final btn = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.power),
      );
      expect(btn.onPressed, isNull);

      await tester.ensureVisible(find.byIcon(Icons.power));
      await tester.tap(find.byIcon(Icons.power), warnIfMissed: false);
      await tester.pump();

      expect(stub.calls, isEmpty); // power NOT changed
    });

    testWidgets('monitor-only MQTT plug: reading stays, button is dead', (
      tester,
    ) async {
      // The server refuses to switch an MQTT plug (400), so offering the button
      // would only produce an error the app can predict.
      final stub = _StubSmartPlugsNotifier(
        SmartPlugsState(
          plugs: const [
            SmartPlug(
              id: 10,
              name: 'Licznik',
              plugType: 'mqtt',
              printerId: 1,
              enabled: true,
              mqttPowerTopic: 'tele/x1c/SENSOR',
            ),
          ],
          statuses: {
            10: SmartPlugStatus(
              state: 'ON',
              reachable: true,
              energy: const SmartPlugEnergy(power: 42),
            ),
          },
        ),
      );
      final item = PrinterWithStatus(
        printer: const Printer(id: 1, name: 'X1C'),
        status: const PrinterStatus(id: 1, connected: true, state: 'IDLE'),
      );

      await tester.pumpWidget(_cardWithPlugs(item, stub));

      expect(
        find.byTooltip('42\u00A0W · ${pl.smartPlugMonitorOnly}'),
        findsOneWidget,
      );
      final btn = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.power),
      );
      expect(btn.onPressed, isNull);

      await tester.ensureVisible(find.byIcon(Icons.power));
      await tester.tap(find.byIcon(Icons.power), warnIfMissed: false);
      await tester.pump();

      expect(stub.calls, isEmpty);
    });

    testWidgets(
      'outside a print, turning off requires confirmation, then sends off',
      (tester) async {
        final stub = _StubSmartPlugsNotifier(_plugState());
        final item = PrinterWithStatus(
          printer: const Printer(id: 1, name: 'X1C'),
          status: const PrinterStatus(id: 1, connected: true, state: 'IDLE'),
        );

        await tester.pumpWidget(_cardWithPlugs(item, stub));
        await tester.ensureVisible(find.byIcon(Icons.power));
        await tester.tap(find.byIcon(Icons.power));
        await tester.pumpAndSettle();

        // Confirmation dialog — without it nothing is sent.
        expect(find.text(pl.smartPlugOffConfirmTitle), findsOneWidget);
        expect(stub.calls, isEmpty);

        await tester.tap(find.text(pl.smartPlugTurnOff));
        await tester.pump();

        expect(stub.calls, hasLength(1));
        expect(stub.calls.single.id, 10);
        expect(stub.calls.single.action, SmartPlugAction.off);
      },
    );

    testWidgets(
      'a print that starts while the question is up keeps the power',
      (tester) async {
        final stub = _StubSmartPlugsNotifier(
          SmartPlugsState(
            plugs: const [
              SmartPlug(id: 10, name: 'Szafa', printerId: 1, enabled: true),
            ],
            statuses: {10: SmartPlugStatus(state: 'ON', reachable: true)},
          ),
        );
        PrinterWithStatus item(String state) => PrinterWithStatus(
          printer: const Printer(id: 1, name: 'X1C'),
          status: PrinterStatus(
            id: 1,
            connected: true,
            state: state,
            progress: 10,
            remainingTime: 30,
          ),
        );
        await tester.pumpWidget(_cardWithPlugs(item('IDLE'), stub));
        await tester.tap(find.byIcon(Icons.power));
        await tester.pumpAndSettle();

        await tester.pumpWidget(_cardWithPlugs(item('RUNNING'), stub));
        await tester.pump();
        await tester.tap(find.text(pl.smartPlugTurnOff));
        await tester.pumpAndSettle();

        expect(stub.calls, isEmpty);
        expect(find.text(pl.smartPlugCantPowerOff), findsOneWidget);
      },
    );

    testWidgets('offline plug (disconnected printer) remains controllable', (
      tester,
    ) async {
      // The card collapses to OFFLINE, but the plug chip remains — it's the
      // only way to turn ON power and wake the machine.
      final stub = _StubSmartPlugsNotifier(
        SmartPlugsState(
          plugs: const [
            SmartPlug(id: 10, name: 'Szafa', printerId: 2, enabled: true),
          ],
          statuses: {10: SmartPlugStatus(state: 'OFF', reachable: true)},
        ),
      );
      final item = PrinterWithStatus(
        printer: const Printer(id: 2, name: 'A1 mini'),
        status: const PrinterStatus(id: 2, connected: false),
      );

      await tester.pumpWidget(_cardWithPlugs(item, stub));

      expect(offlineGlyph, findsOneWidget);
      // Plug off → crossed-out plug icon, button active (controllable).
      final btn = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.power_off),
      );
      expect(btn.onPressed, isNotNull);

      await tester.tap(find.byIcon(Icons.power_off));
      await tester.pumpAndSettle();

      // Turning on also requires confirmation — without it nothing is sent.
      expect(find.text(pl.smartPlugOnConfirmTitle), findsOneWidget);
      expect(stub.calls, isEmpty);

      await tester.tap(find.text(pl.smartPlugTurnOn));
      await tester.pump();
      expect(stub.calls.single.action, SmartPlugAction.on);
    });
  });

  group('edit entry', () {
    const offline = PrinterWithStatus(
      printer: Printer(id: 1, name: 'X1 Carbon'),
    );
    Widget card() => const Scaffold(
      body: SingleChildScrollView(child: PrinterCard(item: offline)),
    );

    testWidgets('a long press on the name opens the edit form', (tester) async {
      await tester.pumpWidget(_scope(card()));
      await tester.pumpAndSettle();

      await tester.longPress(find.text('X1 Carbon'));
      await tester.pumpAndSettle();

      expect(find.byType(AddPrinterScreen), findsOneWidget);
    });

    testWidgets('an API-key session is offered no edit at all', (tester) async {
      // The server refuses every key `printers:update`, whatever its scopes.
      await tester.pumpWidget(_scope(card(), apiKeySession: true));
      await tester.pumpAndSettle();

      expect(byLogId('printer.edit'), findsNothing);
      await tester.longPress(find.text('X1 Carbon'), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(AddPrinterScreen), findsNothing);
    });
  });

  group('OFFLINE debounce (no flashing after the power is cut)', () {
    // `model` is carried through a disconnect, so the details toggle stays on
    // the full layout — which is how these tests tell the two layouts apart.
    const onlineStatus = PrinterStatus(
      id: 1,
      connected: true,
      state: 'IDLE',
      model: 'X1C',
    );
    final connected = PrinterWithStatus(
      printer: const Printer(id: 1, name: 'X1C'),
      status: onlineStatus,
    );
    final off = PrinterWithStatus(
      printer: const Printer(id: 1, name: 'X1C'),
      status: const PrinterStatus(id: 1, connected: false, state: 'IDLE'),
    );
    // What the card is really handed when the printer drops: the frame goes
    // through `mergedWith`, which blanks the live state of an unreachable
    // printer — so the header has no state string left and falls back to the
    // "offline" label while the body is still on screen.
    final merged = PrinterWithStatus(
      printer: const Printer(id: 1, name: 'X1C'),
      status: const PrinterStatus(
        id: 1,
        connected: false,
      ).mergedWith(onlineStatus),
    );

    /// A line that has been up long enough for a second frame to contradict
    /// the first — the steady state the debounce was written for.
    DateTime steadyContact() => clock.now().subtract(const Duration(hours: 1));

    testWidgets('a disconnect collapses the card only after the grace period', (
      tester,
    ) async {
      final item = ValueNotifier<PrinterWithStatus>(connected);
      addTearDown(item.dispose);

      await tester.pumpWidget(_cardSwap(item, inTouchSince: steadyContact()));
      expect(offlineGlyph, findsNothing);

      item.value = off;
      await tester.pump(); // didUpdateWidget → timer starts, no collapse yet
      expect(offlineGlyph, findsNothing);

      await tester.pump(const Duration(seconds: 16)); // past the grace period
      expect(offlineGlyph, findsOneWidget);
    });

    testWidgets(
      'a connected blip inside the grace window does NOT collapse it',
      (tester) async {
        final item = ValueNotifier<PrinterWithStatus>(connected);
        addTearDown(item.dispose);

        await tester.pumpWidget(_cardSwap(item, inTouchSince: steadyContact()));

        item.value = off;
        await tester.pump();
        await tester.pump(
          const Duration(seconds: 5),
        ); // inside the grace period
        item.value = connected; // bambuddy reports online again → reset
        await tester.pump();
        await tester.pump(const Duration(seconds: 16));

        expect(offlineGlyph, findsNothing); // never collapsed
      },
    );

    testWidgets('a printer with nothing to report keeps its grace period', (
      tester,
    ) async {
      // An idle printer is silent by design: bambuddy drops a WS broadcast
      // whose status_key is unchanged, and the poll lane skips an ingest that
      // carries nothing new. Silence is therefore no evidence about the
      // printer — only the line matters, and the line is up.
      final item = ValueNotifier<PrinterWithStatus>(connected);
      addTearDown(item.dispose);

      await tester.pumpWidget(_cardSwap(item, inTouchSince: steadyContact()));
      await tester.pump(const Duration(seconds: 30)); // not a frame in sight

      item.value = merged;
      await tester.pump();
      expect(
        find.text(pl.detailsShow),
        findsOneWidget,
      ); // debounced, not collapsed
      await tester.pump(const Duration(seconds: 16));
      expect(find.text(pl.detailsShow), findsNothing);
    });

    testWidgets('a disconnect on a line that just came up collapses at once', (
      tester,
    ) async {
      // The everyday case: the app spent the night in the background with the
      // socket closed and polling stopped, the printer was switched off in the
      // meantime, and the first frame after the resume says so. Nothing can
      // contradict a frame that arrived with the line, so there is no reason to
      // hold the layout up for another 15 seconds.
      final item = ValueNotifier<PrinterWithStatus>(connected);
      addTearDown(item.dispose);

      await tester.pumpWidget(_cardSwap(item, inTouchSince: clock.now()));
      item.value = merged;
      await tester.pump();

      expect(offlineGlyph, findsOneWidget);
      expect(find.text(pl.detailsShow), findsNothing);
    });

    testWidgets('a printer the roster carries with no status at all is offline', (
      tester,
    ) async {
      // Not the same as a frame whose `connected` is missing: here there is no
      // status to read at all, so the card knows nothing about the printer and
      // says so, the way it always has.
      await tester.pumpWidget(
        _cardWithProviders(
          const PrinterWithStatus(printer: Printer(id: 1, name: 'X1C')),
        ),
      );

      expect(offlineGlyph, findsOneWidget);
      expect(find.text(pl.detailsShow), findsNothing);
    });

    testWidgets('a frame that never mentions the connection leaves the card be', (
      tester,
    ) async {
      // An older server, or a payload carrying a subset of the fields. Read as
      // "offline" it would collapse a printer that may well be printing, so it
      // is read as what it is: no news.
      final item = ValueNotifier<PrinterWithStatus>(connected);
      addTearDown(item.dispose);

      await tester.pumpWidget(_cardSwap(item, inTouchSince: steadyContact()));
      item.value = const PrinterWithStatus(
        printer: Printer(id: 1, name: 'X1C'),
        status: PrinterStatus(id: 1, state: 'RUNNING', model: 'X1C'),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 30));

      expect(offlineGlyph, findsNothing);
      expect(find.text(pl.detailsShow), findsOneWidget);
    });

    testWidgets('inside the grace window the header already reads as offline', (
      tester,
    ) async {
      final item = ValueNotifier<PrinterWithStatus>(connected);
      addTearDown(item.dispose);

      await tester.pumpWidget(_cardSwap(item, inTouchSince: steadyContact()));
      item.value = merged;
      await tester.pump();

      // The body is still up (the collapse waits out the grace period), so the
      // header is the only thing saying the printer is unreachable — it must
      // not say it in the colour that means "connected".
      final chip = tester.widget<Text>(find.text(pl.statusOffline));
      final scheme = Theme.of(
        tester.element(find.text(pl.statusOffline)),
      ).colorScheme;
      expect(chip.style?.color, scheme.error);

      // Proof that this was the full layout and not the collapsed one: the
      // details toggle is on screen here and gone once the card collapses.
      expect(find.text(pl.detailsShow), findsOneWidget);
      await tester.pump(const Duration(seconds: 16));
      expect(find.text(pl.detailsShow), findsNothing);
    });
  });

  /// The cover's [NetworkImage], unwrapped from the [ResizeImage] the card
  /// puts around it to cap the decode resolution.
  NetworkImage coverSource(WidgetTester tester) {
    final image = tester.widget<Image>(
      find.byKey(const ValueKey('cover_network')),
    );
    final provider = image.image;
    return (provider is ResizeImage ? provider.imageProvider : provider)
        as NetworkImage;
  }

  group('_CoverThumbnail', () {
    testWidgets('printer with coverUrl: shows Image when token available', (
      tester,
    ) async {
      final item = PrinterWithStatus(
        printer: const Printer(id: 1, name: 'X1C Warsztat'),
        status: const PrinterStatus(
          id: 1,
          connected: true,
          progress: 43,
          remainingTime: 137,
          coverUrl: '/api/v1/printers/1/cover',
        ),
      );

      await tester.pumpWidget(_cardWithProviders(item));
      // Waiting for FutureProvider to resolve.
      await tester.pumpAndSettle();

      // We attempt to load the cover (network image), not the placeholder.
      expect(find.byKey(const ValueKey('cover_network')), findsOneWidget);
      expect(
        coverSource(tester).url,
        '$fakeServerBaseUrl/api/v1/printers/1/cover?token=tok',
      );
    });

    testWidgets('the next print does not ask for the last one\'s cover', (
      tester,
    ) async {
      Future<String> address(String print) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          _cardWithProviders(
            PrinterWithStatus(
              printer: const Printer(id: 1, name: 'X1C Warsztat'),
              status: PrinterStatus(
                id: 1,
                connected: true,
                state: 'RUNNING',
                currentPrint: print,
                coverUrl: '/api/v1/printers/1/cover',
              ),
            ),
          ),
        );
        // Not settled: a running print never holds still.
        await tester.pump();
        await tester.pump();
        return coverSource(tester).url;
      }

      expect(await address('Vase'), isNot(await address('Benchy')));
    });

    testWidgets('an API key signs the cover with a header, not a token', (
      tester,
    ) async {
      // The media routes refuse a token minted by an API key (it names no
      // principal), so the credential has to reach them as a header instead —
      // and an `Image.network` is the only place the app can attach one.
      final item = PrinterWithStatus(
        printer: const Printer(id: 1, name: 'X1C Warsztat'),
        status: const PrinterStatus(
          id: 1,
          connected: true,
          progress: 43,
          remainingTime: 137,
          coverUrl: '/api/v1/printers/1/cover',
        ),
      );

      await tester.pumpWidget(
        _cardWithProviders(
          item,
          media: const MediaAuth(headers: {'X-API-Key': 'bb_key'}),
        ),
      );
      await tester.pumpAndSettle();

      final source = coverSource(tester);
      expect(source.url, '$fakeServerBaseUrl/api/v1/printers/1/cover');
      expect(source.headers, {'X-API-Key': 'bb_key'});
    });

    testWidgets(
      'printer without coverUrl: shows placeholder, no network image',
      (tester) async {
        final item = PrinterWithStatus(
          printer: const Printer(id: 2, name: 'A1 mini'),
          status: const PrinterStatus(
            id: 2,
            connected: true,
            progress: 60,
            remainingTime: 90,
            // coverUrl omitted → null
          ),
        );

        await tester.pumpWidget(_cardWithProviders(item));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('cover_placeholder')), findsOneWidget);
        expect(find.byKey(const ValueKey('cover_network')), findsNothing);
      },
    );

    testWidgets('calibration: placeholder instead of (stale) cover', (
      tester,
    ) async {
      final item = PrinterWithStatus(
        printer: const Printer(id: 3, name: 'X2D'),
        status: const PrinterStatus(
          id: 3,
          connected: true,
          state: 'RUNNING',
          progress: 14,
          remainingTime: 39,
          gcodeFile: 'auto_cali_for_user_param.gcode',
          // the previous print's cover must not show
          coverUrl: '/api/v1/printers/3/cover',
        ),
      );

      await tester.pumpWidget(_cardWithProviders(item));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('cover_placeholder')), findsOneWidget);
      expect(find.byKey(const ValueKey('cover_network')), findsNothing);
    });
  });

  group('firmware under printer name', () {
    Widget cardWithFirmware(FirmwareUpdateInfo info) => ProviderScope(
      retry: neverRetry,
      overrides: [
        fakeServerProfileOverride(),
        mediaAuthOverride(),
        ...inertDashboardPollOverrides,
        ...inertCompactAmsOverrides,
        printerFirmwareProvider(1).overrideWithValue(info),
      ],
      child: plApp(
        Scaffold(
          body: SingleChildScrollView(
            child: PrinterCard(
              item: const PrinterWithStatus(
                printer: Printer(id: 1, name: 'X2D'),
                status: PrinterStatus(id: 1, connected: true),
              ),
            ),
          ),
        ),
      ),
    );

    testWidgets('update available: "current → latest" + update icon', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardWithFirmware(
          const FirmwareUpdateInfo(
            printerId: 1,
            currentVersion: '01.02.03',
            latestVersion: '01.02.05',
            updateAvailable: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('01.02.03 → 01.02.05'), findsOneWidget);
      expect(find.byIcon(Icons.system_update), findsOneWidget);
    });

    testWidgets('up to date: version only, no update icon', (tester) async {
      await tester.pumpWidget(
        cardWithFirmware(
          const FirmwareUpdateInfo(
            printerId: 1,
            currentVersion: '01.02.03',
            latestVersion: '01.02.03',
            updateAvailable: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('01.02.03'), findsOneWidget);
      // Up to date: mono line only, no update icon.
      expect(find.byIcon(Icons.system_update), findsNothing);
    });

    testWidgets('no firmware data: no line (does not crash the card)', (
      tester,
    ) async {
      await pumpPhone(
        tester,
        const Scaffold(
          body: PrinterCard(
            item: PrinterWithStatus(
              printer: Printer(id: 1, name: 'X2D'),
              status: PrinterStatus(id: 1, connected: true),
            ),
          ),
        ),
        overrides: layerOverrides([
          fakeServerProfileOverride(),
          mediaAuthOverride(),
          ...inertDashboardPollOverrides,
          inertFirmwareOverride, // returns null
          inertTotalPrintHoursOverride,
          inertChamberMaxOverride,
          ...inertCompactAmsOverrides,
          inertFilamentNamesOverride,
        ], inertHistorySupportOverrides),
      );
      await tester.pumpAndSettle();

      expect(find.text('X2D'), findsOneWidget); // card survives
      expect(find.byIcon(Icons.system_update), findsNothing);
      expect(find.byIcon(Icons.memory), findsNothing);
    });
  });

  group('a hotend\'s own figures in its temperature sheet', () {
    // The H2D: `nozzle_2` is the right head (id 0), the plain `nozzle` the left
    // (id 1), and each reports what it knows about itself in `nozzle_rack`.
    PrinterWithStatus h2d(List<NozzleRackSlot>? rack) => PrinterWithStatus(
      printer: const Printer(id: 1, name: 'H2D'),
      status: PrinterStatus(
        id: 1,
        model: 'H2D',
        connected: true,
        state: 'IDLE',
        temperatures: const {
          'nozzle': 24,
          'nozzle_target': 0,
          'nozzle_2': 25,
          'nozzle_2_target': 0,
          'bed': 24,
        },
        nozzleRack: rack,
      ),
    );

    const right = NozzleRackSlot(
      id: 0,
      nozzleType: 'HS01',
      nozzleDiameter: '0.6',
      wear: 18,
      printTimeS: 7320,
      maxTemp: 300,
      serialNumber: 'RIGHT-SN',
    );
    const left = NozzleRackSlot(
      id: 1,
      nozzleType: 'HH01',
      nozzleDiameter: '0.4',
      printTimeS: 3661,
    );

    // The card behind the sheet repeats labels such as the nozzle's name.
    Finder inSheet(Finder f) =>
        find.descendant(of: find.byType(FittedSheetSurface), matching: f);

    Future<void> openTile(
      WidgetTester tester,
      String id,
      PrinterWithStatus item, {
      double scale = 1,
    }) async {
      tester.view.physicalSize = const Size(411, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _scope(
          Scaffold(
            body: SingleChildScrollView(child: PrinterCard(item: item)),
          ),
          textScaler: TextScaler.linear(scale),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(byLogId(id));
      await tester.pumpAndSettle();
    }

    for (final scale in testTextScales) {
      testWidgets('the right head\'s sheet shows its own nozzle, at text scale '
          '$scale', (tester) async {
        await openTile(
          tester,
          'printer.temperature_nozzle_2',
          h2d(const [right, left]),
          scale: scale,
        );

        expect(
          inSheet(find.text(pl.nozzleSectionTitle.toUpperCase())),
          findsOneWidget,
        );
        expect(
          inSheet(find.text(pl.nozzleDiameterValue('0.6'))),
          findsOneWidget,
        );
        expect(inSheet(find.text(pl.nozzleFlowStandard)), findsOneWidget);
        expect(inSheet(find.text(pl.nozzleWearValue(18))), findsOneWidget);
        expect(inSheet(find.text(formatMinutes(pl, 122))), findsOneWidget);
        // The hotend's section is the short one: no serial, rating or status.
        expect(inSheet(find.text('RIGHT-SN')), findsNothing);
        expect(inSheet(find.text(pl.nozzleMaxTempValue(300))), findsNothing);
      });
    }

    testWidgets('the left head\'s sheet shows the left nozzle, without a wear '
        'row it did not report', (tester) async {
      await openTile(
        tester,
        'printer.temperature_nozzle',
        h2d(const [right, left]),
      );

      expect(inSheet(find.text(pl.nozzleDiameterValue('0.4'))), findsOneWidget);
      expect(inSheet(find.text(pl.nozzleFlowHigh)), findsOneWidget);
      expect(inSheet(find.text(formatMinutes(pl, 61))), findsOneWidget);
      expect(inSheet(find.text(pl.nozzleLabelWear)), findsNothing);
      expect(inSheet(find.text(pl.nozzleDiameterValue('0.6'))), findsNothing);
    });

    testWidgets('a frame without nozzle_2 yet still gives the left head its '
        'own figures, not the right one\'s', (tester) async {
      await openTile(
        tester,
        'printer.temperature_nozzle',
        PrinterWithStatus(
          printer: const Printer(id: 1, name: 'H2D'),
          status: const PrinterStatus(
            id: 1,
            model: 'H2D',
            connected: true,
            state: 'IDLE',
            temperatures: {'nozzle': 24, 'nozzle_target': 0, 'bed': 24},
            nozzleRack: [right, left],
          ),
        ),
      );

      expect(inSheet(find.text(pl.nozzleDiameterValue('0.4'))), findsOneWidget);
      expect(inSheet(find.text(pl.nozzleDiameterValue('0.6'))), findsNothing);
      // The same head throughout: the sheet that shows the left nozzle is the
      // one that offers to make it the active extruder.
      expect(inSheet(find.text(pl.ctrlActivate)), findsOneWidget);
    });

    testWidgets('a single-nozzle printer keeps its one nozzle\'s figures', (
      tester,
    ) async {
      await openTile(
        tester,
        'printer.temperature_nozzle',
        PrinterWithStatus(
          printer: const Printer(id: 1, name: 'H2C'),
          status: const PrinterStatus(
            id: 1,
            connected: true,
            state: 'IDLE',
            temperatures: {'nozzle': 24, 'nozzle_target': 0, 'bed': 24},
            nozzleRack: [right],
          ),
        ),
      );

      expect(inSheet(find.text(pl.nozzleDiameterValue('0.6'))), findsOneWidget);
    });

    testWidgets('a printer that reports no nozzle figures has no section', (
      tester,
    ) async {
      await openTile(tester, 'printer.temperature_nozzle_2', h2d(null));

      expect(
        inSheet(find.text(pl.nozzleSectionTitle.toUpperCase())),
        findsNothing,
      );
    });

    testWidgets('a head whose entry is an empty placeholder has no section', (
      tester,
    ) async {
      await openTile(
        tester,
        'printer.temperature_nozzle_2',
        h2d(const [NozzleRackSlot(id: 0), left]),
      );

      expect(
        inSheet(find.text(pl.nozzleSectionTitle.toUpperCase())),
        findsNothing,
      );
    });

    testWidgets('the bed\'s sheet has no nozzle section', (tester) async {
      await openTile(
        tester,
        'printer.temperature_bed',
        h2d(const [right, left]),
      );

      expect(
        inSheet(find.text(pl.nozzleSectionTitle.toUpperCase())),
        findsNothing,
      );
    });
  });

  group('report log identifiers', () {
    /// Shared card widgets (sensor tile, sheet buttons, presets) used to tag
    /// themselves **internally**, so each of them went to the log as
    /// `temperature.*`: tapping "Turn off" in the temperature sheet reported
    /// identically to "Set", and from three nozzle tiles it wasn't clear which
    /// the user touched. This is the same class as shifted confirmation-dialog
    /// ids — the log claims the user did something other than what they did.
    testWidgets('every sensor has its own tile identifier', (tester) async {
      await tester.pumpWidget(
        _cardWithProviders(
          const PrinterWithStatus(
            printer: Printer(id: 1, name: 'X2D'),
            status: PrinterStatus(
              id: 1,
              connected: true,
              temperatures: {'nozzle': 220, 'nozzle_2': 39, 'bed': 55},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final ids = identifiersIn(tester).toSet();
      expect(
        ids,
        containsAll(<String>{
          'printer.temperature_nozzle',
          'printer.temperature_nozzle_2',
          'printer.temperature_bed',
        }),
      );
    });

    testWidgets(
      'a chamber target above the ceiling still read is applied as it is',
      (tester) async {
        // The ceiling reads 60 until the server version lands; a sheet opened
        // before that used to clamp the printer's 65 °C to 60 and send it.
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final commands = RecordingCommands();
        await tester.pumpWidget(
          _cardWithProviders(
            const PrinterWithStatus(
              printer: Printer(id: 1, name: 'H2D'),
              status: PrinterStatus(
                id: 1,
                model: 'H2D',
                supportsChamberHeater: true,
                connected: true,
                state: 'IDLE',
                // Heating: on a cooling flap the sheet locks the target.
                airductMode: 1,
                temperatures: {'chamber': 40, 'chamber_target': 65},
              ),
            ),
            extra: [
              printerCommandsRepositoryProvider.overrideWithValue(commands),
            ],
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          byLogId('printer.temperature_chamber'),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
        await tester.tap(byLogId('temperature.set'));
        await tester.pumpAndSettle();

        expect(commands.calls, ['chamber:1:65']);
      },
    );

    // As the web, the server's word decides (`supports_chamber_heater ===
    // true`), whatever the model is called.
    for (final (model, heater) in [
      ('X1E', true),
      ('H2D', false),
      ('H2D', null),
    ]) {
      testWidgets('the chamber of a $model the server says $heater of', (
        tester,
      ) async {
        useLogicalWindow(tester, const Size(360, 3000));
        final dio = testDio();
        mockServer(dio).onPost(
          '/api/v1/printers/1/temperature/chamber',
          (server) => server.reply(200, {'success': true}),
          queryParameters: {'target': 45},
        );
        final log = captureRequests(dio);
        await tester.pumpWidget(
          _cardWithProviders(
            PrinterWithStatus(
              printer: Printer(id: 1, name: model),
              status: PrinterStatus(
                id: 1,
                model: model,
                supportsChamberHeater: heater,
                connected: true,
                state: 'IDLE',
                temperatures: const {'chamber': 30, 'chamber_target': 45},
              ),
            ),
            extra: [
              printerCommandsRepositoryProvider.overrideWithValue(
                PrinterCommandsRepository(dio),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          byLogId('printer.temperature_chamber'),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();

        if (heater != true) {
          expect(byLogId('temperature.set'), findsNothing);
          return;
        }
        await tester.tap(byLogId('temperature.set'));
        await tester.pumpAndSettle();
        // Replayed on an X1E by `chamber_heater_contract_test.dart`.
        expectSentAsRecorded('chamber_target', writesOf(log.requests));
      });
    }

    testWidgets('"turn off" and "set" in the sheet are two different names', (
      tester,
    ) async {
      await tester.pumpWidget(
        _cardWithProviders(
          const PrinterWithStatus(
            printer: Printer(id: 1, name: 'X2D'),
            status: PrinterStatus(
              id: 1,
              connected: true,
              state: 'IDLE',
              temperatures: {'nozzle': 220, 'nozzle_target': 220},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the tile by its own identifier — the same thing
      // the probe will write to the log.
      await tester.tap(
        byLogId('printer.temperature_nozzle'),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();

      final ids = identifiersIn(tester).toSet();
      expect(ids, containsAll(<String>{'temperature.off', 'temperature.set'}));
      expect(ids, isNot(contains('temperature.apply')));
    });
  });

  group('the sheets at large text', () {
    const idle = PrinterWithStatus(
      printer: Printer(id: 1, name: 'H2D'),
      status: PrinterStatus(
        id: 1,
        model: 'H2D',
        supportsChamberHeater: true,
        connected: true,
        state: 'IDLE',
        airductMode: 1,
        temperatures: {'chamber': 40, 'chamber_target': 65},
      ),
    );

    Future<void> pumpAt(WidgetTester tester, double scale) async {
      tester.view.physicalSize = const Size(411, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _scope(
          const Scaffold(
            body: SingleChildScrollView(child: PrinterCard(item: idle)),
          ),
          textScaler: TextScaler.linear(scale),
        ),
      );
      await tester.pumpAndSettle();
    }

    for (final scale in testTextScales) {
      testWidgets('the air-duct switch stays inside the temperature sheet at '
          'text $scale', (tester) async {
        await pumpAt(tester, scale);
        await tester.tap(
          byLogId('printer.temperature_chamber'),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final toggle = tester.getRect(byLogId('controls.airduct'));
        final label = tester.getRect(find.text(pl.ctrlAirduct));
        expect(toggle.right, lessThanOrEqualTo(411));
        expect(
          toggle.top >= label.bottom || toggle.left >= label.right,
          isTrue,
          reason: 'beside the label or under it, never over it',
        );
        if (toggle.top >= label.bottom) {
          expect(
            toggle.width,
            greaterThan(300),
            reason: 'under the label it spans the sheet, not hugging the left',
          );
        }
      });

      // Not a text-size test (it pumps its own card at the default size), so one
      // of the runs is enough.
      if (scale == testTextScales.first) {
        testWidgets('a chamber target held by the cooling duct takes no '
            'keyboard focus', (tester) async {
          tester.view.physicalSize = const Size(411, 2400);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            _scope(
              Scaffold(
                body: SingleChildScrollView(
                  child: PrinterCard(
                    item: PrinterWithStatus(
                      printer: idle.printer,
                      status: PrinterStatus(
                        id: 1,
                        model: 'H2D',
                        supportsChamberHeater: true,
                        connected: true,
                        state: 'IDLE',
                        airductMode: 0,
                        temperatures: const {
                          'chamber': 40,
                          'chamber_target': 0,
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(
            byLogId('printer.temperature_chamber'),
            warnIfMissed: false,
          );
          await tester.pumpAndSettle();

          final step = find.descendant(
            of: byLogId('temperature.step_up'),
            matching: find.byType(Icon),
          );
          expect(Focus.of(tester.element(step)).canRequestFocus, isFalse);
        });
      }

      testWidgets('the movement sheet rows hold at text $scale', (
        tester,
      ) async {
        await pumpAt(tester, scale);
        await tester.tap(byLogId('printer.details_toggle'));
        await tester.pumpAndSettle();
        await tester.tap(byLogId('printer.move'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(CameraPane), findsOneWidget);
        expect(byLogId('movement.step_preset'), findsWidgets);
        final chips = [
          for (final chip in byLogId('movement.step_preset').evaluate())
            tester.getRect(find.byWidget(chip.widget)),
        ];
        for (final chip in chips) {
          expect(chip.right, lessThan(411));
        }
        // Under their label the chips share the full width evenly.
        if (chips.first.left < 40) {
          expect(chips.last.right, greaterThan(411 - 40));
          for (final chip in chips) {
            expect(chip.width, closeTo(chips.first.width, 0.5));
          }
        }
        Rect button(String text) => tester.getRect(
          find
              .ancestor(of: find.text(text), matching: find.byType(InkWell))
              .first,
        );
        final up = button(pl.ctrlMoveZUp);
        final down = button(pl.ctrlMoveZDown);
        expect(down.right, lessThan(411));
        if (dashLargeTextScale < scale) {
          expect(down.left, greaterThan(up.right), reason: 'jogs side by side');
          if (up.left < 40) {
            expect(down.right, greaterThan(411 - 40));
            expect(down.width, closeTo(up.width, 0.5));
          }
        } else {
          // Beside the pad, one under the other, so the camera, the step, the
          // pad and the extruder fit one screen.
          final pad = tester.getRect(find.byTooltip(pl.ctrlMoveAxisPlus('X')));
          expect(up.left, greaterThan(pad.right), reason: 'Z beside the pad');
          expect(down.top, greaterThan(up.bottom), reason: 'jogs stacked');
          expect(down.width, closeTo(up.width, 0.5));
        }
      });
    }
  });

  group('HMS error panel', () {
    // The panel resolves codes through the real catalog asset, in the same
    // language the card is rendered in — a stub resolver would test nothing
    // about what a user sees.
    setUpAll(() => HmsCatalog.instance.load(const Locale('pl')));

    PrinterWithStatus itemWith(List<HmsError> errors) => PrinterWithStatus(
      printer: const Printer(id: 9, name: 'X2D Warsztat'),
      status: PrinterStatus(
        id: 9,
        connected: true,
        state: 'RUNNING',
        progress: 40,
        hmsErrors: errors,
      ),
    );

    testWidgets('an uncataloged code renders nothing, not a fatal fault', (
      tester,
    ) async {
      // The 2026-07-29 report: healthy X2D, red card. Module 5 and the severity
      // the server derives from part_id used to compose "Krytyczny · płyta
      // główna" for a code the catalog does not have.
      await tester.pumpWidget(
        _cardWithProviders(
          itemWith(const [
            HmsError(code: '0x20070', attr: 83887616, module: 5, severity: 1),
          ]),
        ),
      );

      expect(find.text('Aktywne błędy'), findsNothing);
      expect(find.textContaining('0500-0600'), findsNothing);
      expect(find.textContaining('Krytyczny'), findsNothing);
      expect(find.textContaining('płyta główna'), findsNothing);
      // The rest of the card is untouched — hiding the code is not a blackout.
      expect(find.text('X2D Warsztat'), findsOneWidget);
      expect(find.text('RUNNING'), findsOneWidget);
    });

    testWidgets('an hms[] fault reads in the server words the alert uses', (
      tester,
    ) async {
      // The Polish table has no word for an hms[] code, so the card, the alert,
      // the watch and the home widget must all fall back to the same sentence.
      await tester.pumpWidget(
        _cardWithProviders(itemWith([hmsX2dChamberHeater.fault])),
      );
      await tester.tap(find.text(pl.hmsErrorsCount(1)));
      await tester.pumpAndSettle();

      expect(find.text(hmsX2dChamberHeater.description!), findsOneWidget);
      expect(find.text('0300-9100-0001-000A'), findsOneWidget);
    });

    testWidgets('a print error is announced by count and opens on a tap', (
      tester,
    ) async {
      await tester.pumpWidget(_cardWithProviders(itemWith(const [_runout])));

      // Collapsed: the count, and nothing that would push the print progress
      // off a phone screen.
      expect(find.text(pl.hmsErrorsCount(1)), findsOneWidget);
      expect(find.textContaining('Skończył się filament'), findsNothing);

      await tester.tap(find.text(pl.hmsErrorsCount(1)));
      await tester.pumpAndSettle();

      expect(find.textContaining('Skończył się filament'), findsOneWidget);
      expect(find.text('0300-8004'), findsOneWidget);
      expect(find.text(pl.hmsDismissAll), findsOneWidget);
    });

    testWidgets('a mixed list counts and shows only the codes it can name', (
      tester,
    ) async {
      await tester.pumpWidget(
        _cardWithProviders(
          itemWith(const [
            HmsError(code: '0x20070', attr: 83887616, module: 5, severity: 1),
            _runout,
          ]),
        ),
      );

      expect(find.text(pl.hmsErrorsCount(1)), findsOneWidget);
      await tester.tap(find.text(pl.hmsErrorsCount(1)));
      await tester.pumpAndSettle();

      expect(find.text('0300-8004'), findsOneWidget);
      expect(find.textContaining('0500-0600'), findsNothing);
    });

    testWidgets('only the actions the server can send get a button', (
      tester,
    ) async {
      await tester.pumpWidget(
        _cardWithProviders(
          itemWith(const [
            HmsError(
              code: '0x8004',
              attr: 0x03008004,
              module: 3,
              severity: 3,
              fullCode: '03008004',
              // CHECK_ASSISTANT reaches the server's no-op branch: the printer's
              // own screen owns it, so a button here would publish nothing.
              actions: ['RESUME_PRINTING', 'CHECK_ASSISTANT', 'STOP_PRINTING'],
            ),
          ]),
        ),
      );
      await tester.tap(find.text(pl.hmsErrorsCount(1)));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(FilledButton, pl.ctrlResume), findsOneWidget);
      expect(find.widgetWithText(FilledButton, pl.ctrlStop), findsOneWidget);
      expect(find.textContaining('Asystent'), findsNothing);
    });

    for (final scale in testTextScales) {
      testWidgets('the folded fault panel is its header target, edge to edge, '
          'at text scale $scale', (tester) async {
        tester.view.physicalSize = const Size(411, 3000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              textScaler: TextScaler.linear(scale),
              size: const Size(411, 3000),
            ),
            child: _cardWithProviders(itemWith(const [_runoutWithActions])),
          ),
        );
        await tester.pumpAndSettle();

        final header = byLogId('printer.hms_expand').first;
        final panel = find
            .ancestor(
              of: header,
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Container &&
                    w.decoration is BoxDecoration &&
                    (w.decoration! as BoxDecoration).border != null,
              ),
            )
            .first;
        // Inside the 1 dp border, nothing of the panel is outside the target.
        expect(tester.getRect(header), tester.getRect(panel).deflate(1));
        expect(tester.getSize(header).height, greaterThanOrEqualTo(48));
        final content = tester.getRect(
          find.descendant(of: header, matching: find.byType(Row)).first,
        );
        expect(
          content.top - tester.getRect(header).top,
          greaterThanOrEqualTo(DashSpace.xs),
        );

        // A tap on the top edge, where the old padding used to swallow it.
        await tester.tapAt(
          tester.getRect(panel).topCenter + const Offset(0, 3),
        );
        await tester.pumpAndSettle();
        expect(find.text(pl.hmsDismissAll), findsOneWidget);
      });
    }

    for (final scale in testTextScales) {
      testWidgets('the fault panel is made of 48 dp targets at text scale '
          '$scale', (tester) async {
        tester.view.physicalSize = const Size(411, 3000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              textScaler: TextScaler.linear(scale),
              size: const Size(411, 3000),
            ),
            child: _cardWithProviders(itemWith(const [_runoutWithActions])),
          ),
        );
        await tester.tap(find.text(pl.hmsErrorsCount(1)));
        await tester.pumpAndSettle();

        // The header that folds the panel, the wiki link and the action buttons.
        final targets = {
          'header': byLogId('printer.hms_expand').first,
          'wiki link': byLogId('printer.open_url').first,
          'resume': find.widgetWithText(FilledButton, pl.ctrlResume),
        };
        for (final MapEntry(:key, :value) in targets.entries) {
          expect(
            tester.getSize(value).height,
            greaterThanOrEqualTo(48),
            reason: key,
          );
        }
      });
    }

    // The buttons share the tile's width evenly instead of sitting at their own
    // width against the left edge: side by side while the widest label fits its
    // half, one under the other when it does not.
    for (final (scale, columns) in [(1.0, 2), (2.0, 1)]) {
      testWidgets('the fault buttons share the width in $columns column(s) at '
          'text scale $scale', (tester) async {
        tester.view.physicalSize = const Size(411, 3000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              textScaler: TextScaler.linear(scale),
              size: const Size(411, 3000),
            ),
            child: _cardWithProviders(itemWith(const [_runoutWithActions])),
          ),
        );
        await tester.tap(find.text(pl.hmsErrorsCount(1)));
        await tester.pumpAndSettle();

        final resume = tester.getRect(
          find.widgetWithText(FilledButton, pl.ctrlResume),
        );
        final stop = tester.getRect(
          find.widgetWithText(FilledButton, pl.hmsActionStopPrinting),
        );
        expect(stop.width, closeTo(resume.width, 0.5));
        expect(stop.top == resume.top, columns == 2);
        if (columns == 2) {
          expect(stop.left - resume.right, 8); // DashSpace.sm
        } else {
          // Stacked, each takes the whole width of the tile.
          expect(stop.left, resume.left);
          expect(resume.width, greaterThan(250));
        }
      });
    }

    testWidgets('a lone fault button takes the whole width of the tile', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(411, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const single = HmsError(
        code: '0x7777',
        attr: 0x03007777,
        module: 3,
        severity: 3,
        fullCode: '03007777',
        jobId: '1',
        // A short label, so two columns would fit: the cap is what widens it.
        actions: ['RESUME_PRINTING'],
        // Uncatalogued faults are shown only with a sentence of their own.
        description: 'Short fault with one action.',
      );
      await tester.pumpWidget(_cardWithProviders(itemWith(const [single])));
      await tester.tap(find.text(pl.hmsErrorsCount(1)));
      await tester.pumpAndSettle();

      // Half a row of room is not a reason to leave it at half the width.
      expect(tester.getSize(find.byType(FilledButton)).width, greaterThan(250));
    });

    testWidgets('an action sends the full code verbatim, with its job id', (
      tester,
    ) async {
      final commands = RecordingCommands();
      await tester.pumpWidget(
        _cardWithProviders(
          itemWith(const [_runoutWithActions]),
          extra: [
            printerCommandsRepositoryProvider.overrideWithValue(commands),
          ],
        ),
      );
      await tester.tap(find.text(pl.hmsErrorsCount(1)));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, pl.ctrlResume));
      await tester.pumpAndSettle();

      expect(commands.calls, [
        'hmsAction:9:03008004:RESUME_PRINTING:746795586',
      ]);
    });

    testWidgets('stopping the print is confirmed before anything is sent', (
      tester,
    ) async {
      final commands = RecordingCommands();
      await tester.pumpWidget(
        _cardWithProviders(
          itemWith(const [_runoutWithActions]),
          extra: [
            printerCommandsRepositoryProvider.overrideWithValue(commands),
          ],
        ),
      );
      await tester.tap(find.text(pl.hmsErrorsCount(1)));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, pl.ctrlStop));
      await tester.pumpAndSettle();

      // The dialog names the printer, and nothing has been sent yet.
      expect(find.textContaining('X2D Warsztat'), findsWidgets);
      expect(commands.calls, isEmpty);

      await tester.tap(find.text(pl.cancel));
      await tester.pumpAndSettle();
      expect(commands.calls, isEmpty);
    });

    testWidgets('dismiss-all clears the printer, not one error', (
      tester,
    ) async {
      final commands = RecordingCommands();
      final readBack = StatusReadBack([const PrinterStatus(id: 9)]);
      await tester.pumpWidget(
        _cardWithProviders(
          itemWith(const [_runoutWithActions]),
          extra: [
            printerCommandsRepositoryProvider.overrideWithValue(commands),
            printersRepositoryProvider.overrideWithValue(readBack),
          ],
        ),
      );
      await tester.tap(find.text(pl.hmsErrorsCount(1)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.hmsDismissAll));
      await tester.pump();
      // The read-back waits on timers that settling does not advance.
      await tester.pump(hmsRecheckEvery * hmsRecheckAttempts);
      await tester.pumpAndSettle();

      expect(commands.calls, ['hmsClear:9']);
    });

    testWidgets('dismiss-all says the printer still reports a fault that '
        'came back', (tester) async {
      final readBack = StatusReadBack([
        PrinterStatus(id: 9, connected: true, hmsErrors: [_runoutWithActions]),
      ]);
      await tester.pumpWidget(
        _cardWithProviders(
          itemWith(const [_runoutWithActions]),
          extra: [
            printerCommandsRepositoryProvider.overrideWithValue(
              RecordingCommands(),
            ),
            printersRepositoryProvider.overrideWithValue(readBack),
          ],
        ),
      );
      await tester.tap(find.text(pl.hmsErrorsCount(1)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.hmsDismissAll));
      await tester.pump();
      // The read-back waits on timers that settling does not advance.
      await tester.pump(hmsRecheckEvery * hmsRecheckAttempts);
      await tester.pumpAndSettle();

      expect(find.text(pl.hmsStillReported(1)), findsOneWidget);
      expect(find.text(pl.hmsDismissed), findsNothing);
    });

    testWidgets('a long description is cut to two lines until tapped', (
      tester,
    ) async {
      // Bambu's prose runs past 100 characters; this one takes four lines at
      // phone width. Three faults each spending that many lines is how the card
      // ran off the screen.
      const wordy = HmsError(
        code: '0x9999',
        attr: 0x03009999,
        module: 3,
        severity: 3,
        fullCode: '03009999',
        description:
            'Wordy fault. The nozzle is clogged and the printer cannot continue: '
            'clean the nozzle and the extruder gears, check the filament path for '
            'a break, then confirm on the printer screen before resuming the job.',
      );
      // A phone: on the default 800 dp window the text fits in two lines and
      // there is nothing to expand.
      tester.view.physicalSize = const Size(411, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_cardWithProviders(itemWith(const [wordy])));
      await tester.tap(find.text(pl.hmsErrorsCount(1)));
      await tester.pumpAndSettle();

      final description = find.textContaining('Wordy fault');
      expect(tester.widget<Text>(description).maxLines, 2);
      // The cut text is the button, and a 48 dp one.
      expect(
        tester.getSize(byLogId('printer.hms_description').first).height,
        greaterThanOrEqualTo(48),
      );

      await tester.tap(description);
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(description).maxLines, isNull);
    });

    testWidgets('a description that fits is not a button', (tester) async {
      // Nothing to expand, so no touch target of its own to add height for.
      await tester.pumpWidget(_cardWithProviders(itemWith(const [_runout])));
      await tester.tap(find.text(pl.hmsErrorsCount(1)));
      await tester.pumpAndSettle();

      expect(byLogId('printer.hms_description'), findsNothing);
    });

    testWidgets('the description no longer names the button below it', (
      tester,
    ) async {
      // Bambu writes for its own dialog: "…or select 'Resume' to resume the
      // print job", with a Resume button right there. The app draws that button
      // from the fault's actions, so the sentence was the button said twice.
      await tester.pumpWidget(_cardWithProviders(itemWith(const [_runout])));
      await tester.tap(find.text(pl.hmsErrorsCount(1)));
      await tester.pumpAndSettle();

      expect(find.textContaining("wybierz 'Wznów'"), findsNothing);
      expect(find.textContaining('Wznów”'), findsNothing);
    });

    testWidgets('a blank full code offers no buttons either', (tester) async {
      // The server's own default for the field is `""`, which would otherwise
      // pass the null check and post an empty code the route rejects with 422.
      final blank = HmsError.fromJson(const {
        'code': '0x8004',
        'attr': 0x03008004,
        'full_code': '',
        'actions': ['RESUME_PRINTING'],
      });
      await tester.pumpWidget(_cardWithProviders(itemWith([blank])));
      await tester.tap(find.text(pl.hmsErrorsCount(1)));
      await tester.pumpAndSettle();

      expect(find.textContaining('Skończył się filament'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, pl.ctrlResume), findsNothing);
    });

    testWidgets('feedback survives the fault clearing under the card', (
      tester,
    ) async {
      // The command succeeds, the next status frame drops the fault, and the
      // card that would have shown the snackbar is gone by then — the user
      // still has to be told it went through.
      final commands = RecordingCommands();
      final item = ValueNotifier<PrinterWithStatus>(
        itemWith(const [_runoutWithActions]),
      );
      addTearDown(item.dispose);
      await tester.pumpWidget(
        _scope(
          Scaffold(
            body: ValueListenableBuilder<PrinterWithStatus>(
              valueListenable: item,
              builder: (_, it, _) =>
                  SingleChildScrollView(child: PrinterCard(item: it)),
            ),
          ),
          extra: [
            printerCommandsRepositoryProvider.overrideWithValue(commands),
          ],
        ),
      );
      await tester.tap(find.text(pl.hmsErrorsCount(1)));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, pl.ctrlResume));
      item.value = itemWith(const []); // the fault clears mid-command
      await tester.pumpAndSettle();

      expect(commands.calls, hasLength(1));
      expect(find.text(pl.hmsActionSent), findsOneWidget);
    });

    testWidgets('a server too old to send full_code offers no buttons', (
      tester,
    ) async {
      // Pre-0.2.4.8: the fault is named (short-code lookup) but there is no
      // identifier the firmware would match a command against, and a guessed
      // one is dropped without a word.
      await tester.pumpWidget(
        _cardWithProviders(
          itemWith(const [
            HmsError(
              code: '0x8004',
              attr: 0x03008004,
              module: 3,
              severity: 3,
              actions: ['RESUME_PRINTING'],
            ),
          ]),
        ),
      );
      await tester.tap(find.text(pl.hmsErrorsCount(1)));
      await tester.pumpAndSettle();

      expect(find.textContaining('Skończył się filament'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, pl.ctrlResume), findsNothing);
    });
  });

  group('plate-clear gate on an unreachable printer', () {
    // How every print ends with Auto Power Off: the job finished, bambuddy cut
    // the power at the plug, and the plate is still flagged dirty. The gate is
    // bambuddy's own flag, so acknowledging it needs nothing from the machine.
    const awaitingOffline = PrinterWithStatus(
      printer: Printer(id: 4, name: 'X2D-3DP'),
      status: PrinterStatus(id: 4, connected: false, awaitingPlateClear: true),
    );
    const awaitingOnline = PrinterWithStatus(
      printer: Printer(id: 5, name: 'A1 mini'),
      status: PrinterStatus(
        id: 5,
        connected: true,
        state: 'FINISH',
        awaitingPlateClear: true,
      ),
    );

    Widget cards(
      RecordingCommands commands, {
      List<PrinterWithStatus> items = const [awaitingOffline],
    }) => _scope(
      Scaffold(
        body: SingleChildScrollView(
          child: Column(
            children: [for (final item in items) PrinterCard(item: item)],
          ),
        ),
      ),
      extra: [
        requirePlateClearProvider.overrideWithValue(AsyncValue.data(true)),
        printerCommandsRepositoryProvider.overrideWithValue(commands),
        inertStatusesOverride,
      ],
    );

    testWidgets('the offline card still offers the acknowledgement', (
      tester,
    ) async {
      final commands = RecordingCommands();
      await tester.pumpWidget(cards(commands));
      await tester.pumpAndSettle();

      expect(offlineGlyph, findsOneWidget);
      expect(find.text(pl.plateClearBadge), findsOneWidget);

      await tester.tap(find.byTooltip(pl.plateClearAction));
      await tester.pumpAndSettle();

      expect(commands.calls, ['clearPlate:4']);
      expect(find.text(pl.plateClearedSnack), findsOneWidget);
    });

    testWidgets(
      'an old server\'s refusal is explained, then the button stands down',
      (tester) async {
        // Pre-#2864 the route answered 400 "Printer not connected". Nothing in a
        // response says which contract the server serves and the version cannot
        // tell (every 1.2.6 daily build reports 1.2.6b1), so the refusal itself
        // is the answer: the offline button withdraws, the online one does not.
        final commands = RecordingCommands()
          ..errors['clearPlate'] = const ApiException(
            AppErrorCode.badResponse,
            statusCode: 400,
            detail: 'Printer not connected',
          );
        await tester.pumpWidget(
          cards(commands, items: const [awaitingOffline, awaitingOnline]),
        );
        await tester.pumpAndSettle();

        expect(find.byTooltip(pl.plateClearAction), findsNWidgets(2));

        await tester.tap(find.byTooltip(pl.plateClearAction).first);
        await tester.pumpAndSettle();

        expect(commands.calls, ['clearPlate:4']);
        expect(find.text(pl.plateClearNeedsOnline), findsOneWidget);
        // The reachable printer keeps it: that half worked on every server.
        expect(find.text(pl.plateClearBadge), findsOneWidget);
        expect(find.byTooltip(pl.plateClearAction), findsOneWidget);
      },
    );

    testWidgets('a refusal that lands after the card is gone still counts', (
      tester,
    ) async {
      // The window this closes: the answer comes back when the banner is no
      // longer in the tree — the printer reconnected and the card swapped
      // layout, or the dashboard was left. Reaching for `ref` there throws
      // ("Cannot use ref after the widget was disposed"), so the latch is read
      // out before the request, and the observation outlives the widget.
      final held = Completer<void>();
      final commands = RecordingCommands()
        ..holds['clearPlate'] = held
        ..errors['clearPlate'] = const ApiException(
          AppErrorCode.badResponse,
          statusCode: 400,
          detail: 'Printer not connected',
        );
      final onScreen = ValueNotifier<bool>(true);
      addTearDown(onScreen.dispose);

      // One stable scope — the container is the app's and never goes away; what
      // goes away is the card.
      await tester.pumpWidget(
        _scope(
          Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: onScreen,
              builder: (_, visible, _) => visible
                  ? const PrinterCard(item: awaitingOffline)
                  : const SizedBox.shrink(),
            ),
          ),
          extra: [
            requirePlateClearProvider.overrideWithValue(AsyncValue.data(true)),
            printerCommandsRepositoryProvider.overrideWithValue(commands),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(pl.plateClearAction));
      await tester.pump();

      onScreen.value = false;
      await tester.pump();
      held.complete();
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      // The latch still flipped: the card comes back without the button.
      onScreen.value = true;
      await tester.pumpAndSettle();
      expect(offlineGlyph, findsOneWidget);
      expect(find.byTooltip(pl.plateClearAction), findsNothing);
    });

    testWidgets(
      'nothing is offered while the scheduler does not gate on the plate',
      (tester) async {
        final commands = RecordingCommands();
        await tester.pumpWidget(
          _cardWithProviders(
            awaitingOffline,
            extra: [
              requirePlateClearProvider.overrideWithValue(
                AsyncValue.data(false),
              ),
              printerCommandsRepositoryProvider.overrideWithValue(commands),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(offlineGlyph, findsOneWidget);
        expect(find.text(pl.plateClearBadge), findsNothing);
      },
    );

    // The server raises the flag at every print end and lets the printer's own
    // policy (#2860) decide whether anything waits on it, so the button has to
    // follow the printer first and the app setting only where it has none.
    PrinterWithStatus withOverride(bool? override) => PrinterWithStatus(
      printer: Printer(id: 4, name: 'X2D-3DP', requirePlateClear: override),
      status: awaitingOffline.status,
    );

    for (final (setting, override, offered) in [
      (false, true, true),
      (true, false, false),
      (true, null, true),
      (false, null, false),
    ]) {
      testWidgets(
        'setting $setting with the printer saying $override offers it: $offered',
        (tester) async {
          await tester.pumpWidget(
            _cardWithProviders(
              withOverride(override),
              extra: [
                requirePlateClearProvider.overrideWithValue(
                  AsyncValue.data(setting),
                ),
                printerCommandsRepositoryProvider.overrideWithValue(
                  RecordingCommands(),
                ),
              ],
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.text(pl.plateClearBadge),
            offered ? findsOneWidget : findsNothing,
          );
        },
      );
    }
  });

  group('scheduled drying', () {
    /// A printer whose AMS 1 is an AMS 2 Pro — the module type is what decides
    /// whether the dry chip, and with it the schedule, is offered at all.
    PrinterWithStatus dryable({int dryTime = 0, bool stalled = false}) =>
        PrinterWithStatus(
          printer: const Printer(id: 3, name: 'X2D'),
          status: PrinterStatus(
            id: 3,
            connected: true,
            state: 'IDLE',
            supportsDrying: true,
            ams: [
              AmsUnit(
                id: 1,
                humidity: 28,
                temp: 24,
                moduleType: 'n3f',
                dryTime: dryTime,
                dryCountdownStalled: stalled,
                trays: const [AmsTray(id: 0, trayType: 'PLA')],
              ),
            ],
          ),
        );

    ScheduledDrying pending({
      int id = 7,
      int amsId = 1,
      String status = 'pending',
      DateTime? startAfter,
      DryingWaitReason? waitingReason,
      String? errorMessage,
    }) => ScheduledDrying(
      id: id,
      printerId: 3,
      amsId: amsId,
      temp: 65,
      durationHours: 8,
      filament: 'PETG',
      rotateTray: false,
      status: status,
      startAfter: startAfter,
      waitingReason: waitingReason,
      errorMessage: errorMessage,
    );

    Future<void> openDetails(WidgetTester tester) async {
      // The drying sheet is taller than the default 800 x 600 dp view.
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.tap(byLogId('printer.details_toggle'));
      await tester.pumpAndSettle();
    }

    Future<void> pumpCard(
      WidgetTester tester,
      _StubScheduledDrying repo, {
      int dryTime = 0,
      bool stalled = false,
    }) async {
      await tester.pumpWidget(
        _cardWithProviders(
          dryable(dryTime: dryTime, stalled: stalled),
          extra: [scheduledDryingRepositoryProvider.overrideWithValue(repo)],
        ),
      );
      await tester.pumpAndSettle();
      await openDetails(tester);
    }

    testWidgets('a pending run says when it starts, under its AMS', (
      tester,
    ) async {
      final repo = _StubScheduledDrying(
        rows: [pending(startAfter: DateTime(2026, 9, 4, 21, 30))],
      );

      await pumpCard(tester, repo);

      // The instant itself is formatted by the shared date/time helper, whose
      // 12/24-hour choice follows the device — so the assertion is on the
      // sentence that says a time was named at all, not on its spelling.
      expect(find.textContaining('Suszenie:'), findsOneWidget);
      expect(find.text(pl.ctrlDryScheduledAsap), findsNothing);
    });

    testWidgets('a run with no time says it is waiting for the printer', (
      tester,
    ) async {
      final repo = _StubScheduledDrying(rows: [pending()]);

      await pumpCard(tester, repo);

      expect(find.text(pl.ctrlDryScheduledAsap), findsOneWidget);
    });

    testWidgets('a due run explains what it is waiting for', (tester) async {
      final repo = _StubScheduledDrying(
        rows: [pending(waitingReason: DryingWaitReason.powerRequired)],
      );

      await pumpCard(tester, repo);

      expect(find.text(pl.ctrlDryWaitPower), findsOneWidget);
    });

    /// A reason added by a server newer than this build must not be printed at
    /// the user as its wire identifier.
    testWidgets('a reason this build cannot word is left unsaid', (
      tester,
    ) async {
      final repo = _StubScheduledDrying(
        rows: [pending(waitingReason: DryingWaitReason.unknown)],
      );

      await pumpCard(tester, repo);

      expect(find.text(pl.ctrlDryScheduledAsap), findsOneWidget);
      expect(find.textContaining('unknown'), findsNothing);
    });

    testWidgets('a failed run says why, and offers to be dismissed', (
      tester,
    ) async {
      final repo = _StubScheduledDrying(
        rows: [pending(status: 'failed', errorMessage: 'Firmware too old')],
      );

      await pumpCard(tester, repo);

      expect(
        find.text(pl.ctrlDryScheduleFailed('Firmware too old')),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip(pl.ctrlDryScheduleDismiss));
      await tester.pumpAndSettle();

      expect(repo.cancelled, [7]);
    });

    testWidgets('a run for another AMS is not shown on this one', (
      tester,
    ) async {
      final repo = _StubScheduledDrying(rows: [pending(amsId: 0)]);

      await pumpCard(tester, repo);

      expect(find.textContaining(pl.ctrlDryScheduled), findsNothing);
    });

    testWidgets('cancelling a pending run drops it and re-reads the listing', (
      tester,
    ) async {
      final repo = _StubScheduledDrying(rows: [pending()]);

      await pumpCard(tester, repo);
      expect(repo.listCalls, 1);

      await tester.tap(find.byTooltip(pl.ctrlDryScheduleCancel));
      await tester.pumpAndSettle();

      expect(repo.cancelled, [7]);
      expect(repo.listCalls, 2);
      expect(find.textContaining(pl.ctrlDryScheduled), findsNothing);
    });

    /// The live AMS reports a dispatched run long before anything else would
    /// ask the server again; without the re-read the banner would go on
    /// promising a run that is already going.
    testWidgets('the AMS starting to dry re-reads the listing', (tester) async {
      final repo = _StubScheduledDrying(rows: [pending()]);
      final item = ValueNotifier(dryable());
      addTearDown(item.dispose);

      await tester.pumpWidget(
        _scope(
          Scaffold(
            body: SingleChildScrollView(
              child: ValueListenableBuilder<PrinterWithStatus>(
                valueListenable: item,
                builder: (_, it, _) =>
                    PrinterCard(key: const ValueKey('card'), item: it),
              ),
            ),
          ),
          extra: [scheduledDryingRepositoryProvider.overrideWithValue(repo)],
        ),
      );
      await tester.pumpAndSettle();
      await openDetails(tester);
      expect(repo.listCalls, 1);

      repo.rows.clear(); // the scheduler picked it up
      item.value = dryable(dryTime: 120);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(repo.listCalls, 2);
      expect(find.textContaining(pl.ctrlDryScheduled), findsNothing);
    });

    testWidgets('a parked timer reads as not running, and can be stopped', (
      tester,
    ) async {
      // Server #2896: a start the firmware accepted and never ran keeps its
      // full dry_time forever; the countdown on the chip would be a lie.
      await pumpCard(
        tester,
        _StubScheduledDrying(),
        dryTime: 480,
        stalled: true,
      );

      expect(find.text(pl.ctrlDryNotRunning), findsOneWidget);
      expect(find.byIcon(Icons.local_fire_department), findsNothing);

      await tester.tap(find.text(pl.ctrlDryNotRunning));
      await tester.pumpAndSettle();

      expect(find.text(pl.ctrlDryNotRunningHint), findsOneWidget);
      expect(find.text(pl.ctrlStop), findsOneWidget);
    });

    testWidgets('an older server offers the sheet without the later modes', (
      tester,
    ) async {
      final repo = _StubScheduledDrying(supported: false);

      await pumpCard(tester, repo);
      await tester.tap(find.text(pl.ctrlDry));
      await tester.pumpAndSettle();

      expect(
        find.text(pl.ctrlDryStart),
        findsOneWidget,
      ); // the immediate button
      expect(find.text(pl.ctrlDryStartNow), findsNothing);
      expect(find.text(pl.ctrlDrySchedule), findsNothing);
    });

    testWidgets('a delay is measured from the moment the button is pressed', (
      tester,
    ) async {
      final repo = _StubScheduledDrying();
      final at = DateTime(2026, 9, 3, 20);

      await withClock(Clock.fixed(at), () async {
        await pumpCard(tester, repo);
        await tester.tap(find.text(pl.ctrlDry));
        await tester.pumpAndSettle();

        await tester.tap(find.text(pl.ctrlDryStartAfter));
        await tester.pumpAndSettle();
        await tester.tap(find.text('2h'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(pl.ctrlDrySchedule));
        await tester.pumpAndSettle();
      });

      expect(repo.created, hasLength(1));
      expect(repo.created.single.startAfter, at.add(const Duration(hours: 2)));
      expect(repo.created.single.amsId, 1);
      // The sheet's own filament/temperature pickers travel with it.
      expect(repo.created.single.filament, 'PLA');
      expect(repo.created.single.temp, 45);
      expect(find.text(pl.ctrlDryScheduled), findsOneWidget);
    });

    testWidgets('dismissed just before the schedule is saved, only the sheet '
        'goes', (tester) async {
      final repo = _StubScheduledDrying()..createGate = Completer<void>();

      await pumpCard(tester, repo);
      await tester.tap(find.text(pl.ctrlDry));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.ctrlDryStartAfter));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.ctrlDrySchedule));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(byLogId('sheet.drying'), findsOneWidget);
      repo.createGate!.complete();
      await tester.pumpAndSettle();

      expect(repo.created, hasLength(1));
      expect(byLogId('sheet.drying'), findsNothing);
      expect(find.byType(PrinterCard), findsOneWidget);
    });

    testWidgets('a refused schedule takes the mode away with the picker', (
      tester,
    ) async {
      // The picker vanishes when the 403 lands; a mode left on "later" kept
      // the button saying "Zaplanuj" with nothing above it to say when.
      final repo = _StubScheduledDrying(refuseCreate: true);

      await pumpCard(tester, repo);
      await tester.tap(find.text(pl.ctrlDry));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.ctrlDryStartAfter));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.ctrlDrySchedule));
      await tester.pumpAndSettle();

      expect(find.text(pl.ctrlDryStartAfter), findsNothing);
      expect(find.text(pl.ctrlDrySchedule), findsNothing);
      expect(find.text(pl.ctrlDryStart), findsOneWidget);
    });

    testWidgets('"at time" with nothing picked schedules nothing', (
      tester,
    ) async {
      final repo = _StubScheduledDrying();

      await pumpCard(tester, repo);
      await tester.tap(find.text(pl.ctrlDry));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.ctrlDryStartAt));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.ctrlDrySchedule));
      await tester.pumpAndSettle();

      expect(repo.created, isEmpty);
      // The prompt, not a dryer that started immediately.
      expect(find.text(pl.ctrlDryPickTime), findsWidgets);
    });

    /// Opens the drying sheet on a card whose server answers [settings].
    Future<void> pumpWithSettings(
      WidgetTester tester,
      Map<String, dynamic> settings,
    ) async {
      await tester.pumpWidget(
        _cardWithProviders(
          dryable(),
          extra: [
            scheduledDryingRepositoryProvider.overrideWithValue(
              _StubScheduledDrying(),
            ),
            serverSettingsOverride(settings),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await openDetails(tester);
      await tester.tap(find.text(pl.ctrlDry));
      await tester.pumpAndSettle();
    }

    /// The drying temperatures and durations are the server's, not a table
    /// bundled with the app: a user who set PETG to 70 °C on the web must not
    /// have the phone start — or schedule — a run at 65.
    group('presets come from the server', () {
      testWidgets('a configured table is what the sheet seeds from', (
        tester,
      ) async {
        await pumpWithSettings(tester, const {
          'drying_presets':
              '{"PETG":{"n3f":60,"n3s":72,"n3f_hours":8,'
              '"n3s_hours":6}}',
        });

        // The only filament the server knows is the one the sheet opens on.
        expect(find.text('60°'), findsWidgets);
        expect(find.text(pl.ctrlDryHours(8)), findsWidgets);
      });

      /// The web's own drying popover caps the same way (`maxTemp` there is
      /// 85 for an `n3s` and 65 otherwise), so a table configured for an AMS-HT
      /// does not send an AMS 2 Pro a temperature it cannot hold.
      testWidgets('a preset above what the module can hold is capped', (
        tester,
      ) async {
        await pumpWithSettings(tester, const {
          'drying_presets':
              '{"PETG":{"n3f":70,"n3s":85,"n3f_hours":8,'
              '"n3s_hours":6}}',
        });

        expect(find.text('65°'), findsWidgets);
        expect(find.text('70°'), findsNothing);
      });

      testWidgets('a filament the server dropped is not offered', (
        tester,
      ) async {
        await pumpWithSettings(tester, const {
          'drying_presets':
              '{"PETG":{"n3f":70,"n3s":72,"n3f_hours":8,'
              '"n3s_hours":6}}',
        });

        await tester.tap(byLogId('drying.filament'));
        await tester.pumpAndSettle();

        // Counted through the option tag rather than by text: the AMS row on
        // the card behind the sheet shows its loaded spool's material too.
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Semantics &&
                (w.properties.identifier ?? '').startsWith(
                  'drying.filament_option',
                ),
          ),
          findsOneWidget,
        );
      });

      testWidgets('nothing configured falls back to the bundled table', (
        tester,
      ) async {
        await pumpWithSettings(tester, const {'drying_presets': ''});

        // PLA on an AMS 2 Pro: 45 °C for 12 h, the server's own default.
        expect(find.text('45°'), findsWidgets);
        expect(find.text(pl.ctrlDryHours(12)), findsWidgets);
      });

      testWidgets('settings that could not be read fall back too', (
        tester,
      ) async {
        await pumpWithSettings(tester, const {});

        expect(find.text('45°'), findsWidgets);
        expect(find.text(pl.ctrlDryHours(12)), findsWidgets);
      });

      /// The scheduler dries with the same numbers, so a schedule built from a
      /// stale table would be wrong in exactly the way this reads settings to
      /// avoid.
      testWidgets('a scheduled run carries the server\'s numbers', (
        tester,
      ) async {
        final repo = _StubScheduledDrying();
        await tester.pumpWidget(
          _cardWithProviders(
            dryable(),
            extra: [
              scheduledDryingRepositoryProvider.overrideWithValue(repo),
              serverSettingsOverride(const {
                'drying_presets':
                    '{"PETG":{"n3f":60,"n3s":72,'
                    '"n3f_hours":8,"n3s_hours":6}}',
              }),
            ],
          ),
        );
        await tester.pumpAndSettle();
        await openDetails(tester);
        await tester.tap(find.text(pl.ctrlDry));
        await tester.pumpAndSettle();

        await tester.tap(find.text(pl.ctrlDryStartAfter));
        await tester.pumpAndSettle();
        await tester.tap(find.text(pl.ctrlDrySchedule));
        await tester.pumpAndSettle();

        expect(repo.created.single.temp, 60);
        expect(repo.created.single.durationHours, 8);
        expect(repo.created.single.filament, 'PETG');
      });
    });

    /// The server can start a cycle nobody asked for. Saying so is all the app
    /// does about it — the three settings behind it are `settings:update`,
    /// which an API key can never hold.
    group('the server dries by itself', () {
      testWidgets('ambient drying is named', (tester) async {
        await pumpWithSettings(tester, const {'ambient_drying_enabled': true});

        expect(find.text(pl.ctrlDryAutoIdle), findsOneWidget);
      });

      testWidgets('queue drying is named when ambient is off', (tester) async {
        await pumpWithSettings(tester, const {'queue_drying_enabled': true});

        expect(find.text(pl.ctrlDryAutoQueue), findsOneWidget);
      });

      /// Ambient covers the queue case, so naming both would say it twice.
      testWidgets('both on says the wider of the two', (tester) async {
        await pumpWithSettings(tester, const {
          'ambient_drying_enabled': true,
          'queue_drying_enabled': true,
        });

        expect(find.text(pl.ctrlDryAutoQueue), findsNothing);
        expect(find.text(pl.ctrlDryAutoIdle), findsOneWidget);
      });

      testWidgets('drying during a print is added to the sentence', (
        tester,
      ) async {
        await pumpWithSettings(tester, const {
          'ambient_drying_enabled': true,
          'print_drying_enabled': true,
        });

        expect(
          find.text('${pl.ctrlDryAutoIdle} ${pl.ctrlDryAutoWhilePrinting}'),
          findsOneWidget,
        );
      });

      /// On its own it only widens the two automations above it, so with both
      /// off there is nothing happening to report.
      testWidgets('drying during a print alone says nothing', (tester) async {
        await pumpWithSettings(tester, const {'print_drying_enabled': true});

        expect(find.textContaining('Auto-suszenie'), findsNothing);
      });

      testWidgets('a server that dries nothing by itself stays quiet', (
        tester,
      ) async {
        await pumpWithSettings(tester, const {});

        expect(find.textContaining('Auto-suszenie'), findsNothing);
      });
    });

    /// What a screen reader is told about the sheet, and what the diagnostic log
    /// is told about the same widgets. They travel on one semantics tree, so a
    /// change made for one is checked against the other here.
    group('semantics', () {
      Future<void> openSheet(WidgetTester tester) async {
        await pumpCard(tester, _StubScheduledDrying());
        await tester.tap(find.text(pl.ctrlDry));
        await tester.pumpAndSettle();
      }

      SemanticsNode node(WidgetTester tester, String id) =>
          tester.getSemantics(byLogId(id));

      /// A `Semantics(identifier:)` forms a node *around* the control rather
      /// than on it — the same shape `InteractionProbe` carries an id down
      /// through — so a slider's spoken value sits one level below the tag.
      String valueUnder(WidgetTester tester, String id) {
        var found = '';
        node(tester, id).visitChildren((child) {
          if (child.value.isNotEmpty) found = child.value;
          return found.isEmpty;
        });
        return found;
      }

      testWidgets('the temperature slider reads in degrees, not in percent', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await openSheet(tester);

        expect(valueUnder(tester, 'drying.temp_slider'), '45°');
        handle.dispose();
      });

      /// The editor's ids are the log's vocabulary for both rows; the drying
      /// rows spell them with an underscore, the other sheets with a dot.
      testWidgets('both rows keep their log ids', (tester) async {
        await openSheet(tester);

        for (final row in ['drying.temp', 'drying.hours']) {
          expect(byLogId('${row}_step_down'), findsOneWidget);
          expect(byLogId('${row}_slider'), findsOneWidget);
          expect(byLogId('${row}_step_up'), findsOneWidget);
          expect(byLogId('${row}_preset'), findsWidgets);
        }
      });

      /// The dryer starts at 45 °C, not at zero: the lower end of the range is
      /// the row's own, so minus at 45 stays at 45.
      testWidgets('the temperature step stops at the bottom of its range', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await openSheet(tester);
        expect(valueUnder(tester, 'drying.temp_slider'), '45°');

        await tester.tap(byLogId('drying.temp_step_down'));
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(valueUnder(tester, 'drying.temp_slider'), '45°');
        expect(find.text('44°'), findsNothing);
        handle.dispose();
      });

      testWidgets('the duration slider reads in hours', (tester) async {
        final handle = tester.ensureSemantics();
        await openSheet(tester);

        expect(valueUnder(tester, 'drying.hours_slider'), '12 godz');
        handle.dispose();
      });

      /// The chips say which option is current by their fill alone, so the flag
      /// is the only thing a reader has to go on.
      testWidgets('the chosen start mode is announced as selected', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await openSheet(tester);

        expect(
          node(tester, 'drying.start_mode.now').flagsCollection.isSelected,
          Tristate.isTrue,
        );
        expect(
          node(tester, 'drying.start_mode.delay').flagsCollection.isSelected,
          Tristate.isFalse,
        );

        await tester.tap(find.text(pl.ctrlDryStartAfter));
        await tester.pumpAndSettle();

        expect(
          node(tester, 'drying.start_mode.now').flagsCollection.isSelected,
          Tristate.isFalse,
        );
        expect(
          node(tester, 'drying.start_mode.delay').flagsCollection.isSelected,
          Tristate.isTrue,
        );
        handle.dispose();
      });

      /// The flag rides on the node that takes the tap, so the identifier the
      /// log resolves a press against has to still be on it.
      testWidgets(
        'a chip that announces its state is still named for the log',
        (tester) async {
          final handle = tester.ensureSemantics();
          await openSheet(tester);

          final chip = node(tester, 'drying.start_mode.now');

          expect(chip.identifier, 'drying.start_mode.now');
          expect(
            chip.getSemanticsData().hasAction(SemanticsAction.tap),
            isTrue,
          );
          handle.dispose();
        },
      );
    });

    testWidgets('Now still starts the dryer rather than scheduling it', (
      tester,
    ) async {
      final repo = _StubScheduledDrying();
      final commands = RecordingCommands();

      await tester.pumpWidget(
        _cardWithProviders(
          dryable(),
          extra: [
            scheduledDryingRepositoryProvider.overrideWithValue(repo),
            printerCommandsRepositoryProvider.overrideWithValue(commands),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await openDetails(tester);
      await tester.tap(find.text(pl.ctrlDry));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.ctrlDryStart));
      await tester.pumpAndSettle();

      expect(repo.created, isEmpty);
      expect(commands.calls, contains('dryStart:3:1:45:12:PLA'));
    });
  });

  group('collapsed card', () {
    // The fault icon only appears for a code the catalog can describe, and it
    // resolves through the real asset like the panel does.
    setUpAll(() => HmsCatalog.instance.load(const Locale('pl')));

    final printing = PrinterWithStatus(
      printer: const Printer(id: 1, name: 'X1C Warsztat'),
      status: PrinterStatus.fromJson(
        readFixture('printer_status_printing.json') as Map<String, dynamic>,
      ),
    );

    Widget card(
      PrinterWithStatus item, {
      ValueChanged<bool>? onCollapsedChanged,
      List<Override> extra = const [],
    }) => _scope(
      Scaffold(
        body: SingleChildScrollView(
          child: PrinterCard(
            item: item,
            collapsed: true,
            onCollapsedChanged: onCollapsedChanged ?? (_) {},
          ),
        ),
      ),
      extra: extra,
    );

    testWidgets(
      'a printing card keeps name, status and progress, nothing else',
      (tester) async {
        await tester.pumpWidget(card(printing));

        expect(find.text('X1C Warsztat'), findsOneWidget);
        expect(find.text('RUNNING'), findsOneWidget);
        expect(find.text('43%'), findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expect(find.text('benchy.3mf'), findsNothing);
        expect(_glyph(TempKind.nozzle), findsNothing);
        expect(find.text(pl.detailsShow), findsNothing);
        expect(find.byTooltip(pl.pfmTooltip), findsNothing);
      },
    );

    /// A card the test can toggle through its own button, the way the
    /// dashboard does.
    Future<List<bool>> pumpToggleable(
      WidgetTester tester,
      PrinterWithStatus item,
    ) async {
      var collapsed = true;
      final asked = <bool>[];
      await tester.pumpWidget(
        _scope(
          Scaffold(
            body: SingleChildScrollView(
              child: StatefulBuilder(
                builder: (context, setState) => PrinterCard(
                  item: item,
                  collapsed: collapsed,
                  onCollapsedChanged: (value) {
                    asked.add(value);
                    setState(() => collapsed = value);
                  },
                ),
              ),
            ),
          ),
        ),
      );
      return asked;
    }

    /// Where everything on the card's first line sits. The name's rectangle
    /// covers its font as well: the same string in another size or weight
    /// measures differently.
    Map<String, Rect> firstLine(
      WidgetTester tester, {
      required String name,
      required String chip,
      required String button,
    }) => {
      'glyph': tester.getRect(find.byIcon(Icons.print_outlined)),
      'name': tester.getRect(find.text(name)),
      'chip': tester.getRect(find.text(chip)),
      'button': tester.getRect(find.byTooltip(button)),
    };

    void expectSameLine(Map<String, Rect> before, Map<String, Rect> after) {
      for (final part in before.keys) {
        expect(
          after[part],
          rectMoreOrLessEquals(before[part]!),
          reason: '$part moved when the card was toggled',
        );
      }
    }

    testWidgets('toggling a printing card moves nothing on its first line', (
      tester,
    ) async {
      final asked = await pumpToggleable(tester, printing);
      final collapsed = firstLine(
        tester,
        name: 'X1C Warsztat',
        chip: 'RUNNING',
        button: 'Rozwiń kartę',
      );

      await tester.tap(find.byTooltip(pl.printerCardExpand));
      await tester.pump();

      expect(asked, [false]);
      expect(_glyph(TempKind.nozzle), findsOneWidget);
      expectSameLine(
        collapsed,
        firstLine(
          tester,
          name: 'X1C Warsztat',
          chip: 'RUNNING',
          button: 'Zwiń kartę',
        ),
      );

      await tester.tap(find.byTooltip(pl.printerCardCollapse));
      await tester.pump();

      expect(asked, [false, true]);
      expect(find.text('DYSZA'), findsNothing);
    });

    testWidgets('an offline card is the same row, collapsed or not', (
      tester,
    ) async {
      const offline = PrinterWithStatus(
        printer: Printer(id: 4, name: 'X1C Hala'),
        status: PrinterStatus(id: 4, connected: false),
      );
      final plug = smartPlugsProvider.overrideWith(
        () => _StubSmartPlugsNotifier(
          SmartPlugsState(
            plugs: const [
              SmartPlug(id: 10, name: 'Szafa', printerId: 4, enabled: true),
            ],
            statuses: {10: SmartPlugStatus(state: 'OFF', reachable: true)},
          ),
        ),
      );
      final looks = <List<Rect>>[];
      for (final collapsed in [true, false]) {
        await tester.pumpWidget(
          _scope(
            Scaffold(
              body: SingleChildScrollView(
                child: PrinterCard(
                  item: offline,
                  collapsed: collapsed,
                  onCollapsedChanged: (_) {},
                ),
              ),
            ),
            extra: [plug],
          ),
        );
        await tester.pump();
        expect(find.byTooltip(pl.printerCardExpand), findsNothing);
        expect(find.byTooltip(pl.printerCardCollapse), findsNothing);
        looks.add([
          for (final part in [
            find.byType(PrinterCard),
            find.byIcon(Icons.wifi_off),
            find.text('X1C Hala'),
            byLogId('printer.smart_plug'),
            byLogId('printer.menu'),
          ])
            tester.getRect(part),
        ]);
      }
      expect(looks.first, looks.last);
    });

    testWidgets('a card collapsed before it went offline is collapsed again '
        'once the printer is back', (tester) async {
      final item = ValueNotifier(
        const PrinterWithStatus(
          printer: Printer(id: 4, name: 'X1C Hala'),
          status: PrinterStatus(id: 4, connected: false),
        ),
      );
      addTearDown(item.dispose);
      await tester.pumpWidget(
        _scope(
          Scaffold(
            body: ValueListenableBuilder(
              valueListenable: item,
              builder: (_, it, _) => PrinterCard(
                item: it,
                collapsed: true,
                onCollapsedChanged: (_) {},
              ),
            ),
          ),
        ),
      );
      expect(find.byIcon(Icons.wifi_off), findsOneWidget);

      item.value = const PrinterWithStatus(
        printer: Printer(id: 4, name: 'X1C Hala'),
        status: PrinterStatus(id: 4, connected: true, state: 'IDLE'),
      );
      await tester.pump();

      expect(find.byIcon(Icons.wifi_off), findsNothing);
      expect(find.byTooltip(pl.printerCardExpand), findsOneWidget);
      expect(find.text(pl.detailsShow), findsNothing);
    });

    group('the temperature tiles on a narrow phone', () {
      // The widest readings a tile gets: three-digit nozzles and bed, and the
      // chamber with its air-duct glyph before the digits. Any overflow fails
      // the test on its own; the geometry below is what an overflow-free layout
      // can still get wrong.
      const hot = PrinterWithStatus(
        printer: Printer(id: 1, name: 'X2D', model: 'X2D'),
        status: PrinterStatus(
          id: 1,
          connected: true,
          state: 'IDLE',
          airductMode: 1,
          temperatures: {
            'nozzle': 300,
            'nozzle_target': 300,
            'nozzle_2': 288,
            'nozzle_2_target': 290,
            'bed': 120,
            'bed_target': 120,
            'chamber': 65,
            'chamber_target': 65,
          },
        ),
      );

      // Width, text scale, columns the grid must pick, tile height measured.
      for (final (width, scale, columns, height) in [
        (320.0, testTextScales.first, 2, 102.0),
        (360.0, testTextScales.last, 1, 129.0),
      ]) {
        testWidgets(
          '${width.round()} dp at text scale $scale: $columns column(s), the '
          'digits whole and inside the tile',
          (tester) async {
            tester.view.physicalSize = Size(width, 2400);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);
            await tester.pumpWidget(
              _scope(
                Builder(
                  builder: (context) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: TextScaler.linear(scale)),
                    child: const Scaffold(
                      body: SingleChildScrollView(
                        child: PrinterCard(item: hot),
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            final bars = find.byType(LinearProgressIndicator);
            expect(bars, findsNWidgets(4));
            final tileRects = [
              for (final bar in bars.evaluate())
                tester.getRect(
                  find
                      .ancestor(
                        of: find.byWidget(bar.widget),
                        matching: find.byType(Container),
                      )
                      .first,
                ),
            ];
            // Same width and height everywhere, so a row stays level.
            for (final r in tileRects) {
              expect(r.width, closeTo(tileRects.first.width, 0.5));
              expect(r.height, closeTo(height, 2.0));
            }
            final distinctLefts = {for (final r in tileRects) r.left.round()};
            expect(distinctLefts, hasLength(columns));

            // The digits keep 26 dp times the text scale, and sit in their tile.
            final digitTexts = find.byWidgetPredicate(
              (w) => w is Text && w.style?.fontSize == 26,
            );
            expect(digitTexts, findsNWidgets(4));
            for (final text in digitTexts.evaluate()) {
              final rect = tester.getRect(find.byWidget(text.widget));
              expect(rect.height, closeTo(26 * scale, 0.6));
              final tile = tileRects.firstWhere((r) => r.contains(rect.center));
              expect(rect.left, greaterThanOrEqualTo(tile.left));
              expect(rect.right, lessThanOrEqualTo(tile.right));
              expect(rect.bottom, lessThanOrEqualTo(tile.bottom));
            }

            // The pictogram and its L or R mark share the setpoint's line: each
            // pictogram sits whole inside its tile, and no mark is cut.
            final glyphs = find.byType(TempGlyph);
            expect(glyphs, findsNWidgets(4));
            for (final glyph in glyphs.evaluate()) {
              final rect = tester.getRect(find.byWidget(glyph.widget));
              final tile = tileRects.firstWhere((r) => r.contains(rect.center));
              expect(rect.left, greaterThanOrEqualTo(tile.left));
              expect(rect.right, lessThanOrEqualTo(tile.right));
            }
            final marks = find.byWidgetPredicate(
              (w) =>
                  w is Text &&
                  (w.data == pl.extruderLeftShort ||
                      w.data == pl.extruderRightShort),
            );
            expect(marks, findsNWidgets(2));
            for (final mark in marks.evaluate()) {
              final paragraph = tester.renderObject<RenderParagraph>(
                find.byWidget(mark.widget),
              );
              expect(paragraph.didExceedMaxLines, isFalse);
              expect(paragraph.size.width, greaterThan(0));
            }

            // The air-duct mode is the chamber's drawing, not a glyph before
            // the digits.
            expect(find.byIcon(Icons.local_fire_department), findsNothing);
            expect(find.byIcon(Icons.ac_unit), findsNothing);
          },
        );
      }

      const digits = TextStyle(
        fontFamily: 'JetBrainsMono',
        fontSize: 26,
        fontWeight: FontWeight.w500,
        height: 1.0,
      );
      const setpoint = TextStyle(fontFamily: 'JetBrainsMono', fontSize: 11);

      test('the grid is one column exactly where the digits would not fit', () {
        int columns(double width, double scale) => tempGridColumns(
          width: width,
          digits: digits,
          scaler: TextScaler.linear(scale),
          textDirection: TextDirection.ltr,
        );

        expect(columns(254, 1.0), 2);
        expect(columns(254, 1.3), 2);
        expect(columns(294, 2.0), 1);
        expect(columns(150, 1.0), 1);
      });

      test('the grid is one column where the name and setpoint line would '
          'not fit', () {
        int columns(double lead) => tempGridColumns(
          width: 254,
          digits: digits,
          leads: [lead],
          setpoint: setpoint,
          scaler: TextScaler.noScaling,
          textDirection: TextDirection.ltr,
        );

        expect(columns(20), 2);
        expect(columns(45), 2);
        expect(columns(60), 1);
        expect(columns(120), 1);
      });

      test('three tiles take a row only where the row is allowed and they '
          'fit, then two, then one', () {
        int columns(
          double width,
          double scale, {
          double lead = 20,
          bool row = true,
        }) => tempGridColumns(
          width: width,
          digits: digits,
          leads: [lead],
          setpoint: setpoint,
          scaler: TextScaler.linear(scale),
          textDirection: TextDirection.ltr,
          row: row,
        );

        // A 296 dp card at the default text size holds three.
        expect(columns(296, 1.0), 3);
        // Without the permission the same width gives two.
        expect(columns(296, 1.0, row: false), 2);
        // A larger text size drops the row, a still larger one the grid.
        expect(columns(296, testTextScales.first), 2);
        expect(columns(296, testTextScales.last), 1);
        // A longer first line (a pictogram and a rack position) than a third of
        // the card has room for.
        expect(columns(296, 1.0, lead: 60), 2);
        // A row does not fit a narrow card.
        expect(columns(240, 1.0), 2);
      });

      test('the setpoint arrow is measured at its own size, which the text '
          'scale does not change', () {
        int columns(double width) => tempGridColumns(
          width: width,
          digits: digits,
          leads: [15],
          setpoint: setpoint,
          scaler: TextScaler.linear(smallestTextScale),
          textDirection: TextDirection.ltr,
        );
        final number = TextPainter(
          text: const TextSpan(text: '000°', style: setpoint),
          textDirection: TextDirection.ltr,
          textScaler: TextScaler.linear(smallestTextScale),
        )..layout();
        // The first line of a two-column tile: the lead, the gaps, the 12 dp
        // arrow the Icon draws whatever the scale, and the number.
        final line = 15 + 4 + 12 + 4 + number.width;
        double widthFor(double inner) => (inner + tileChrome) * 2 + 8;
        expect(columns(widthFor(line - 0.5)), 1);
        expect(columns(widthFor(line + 0.5)), 2);
      });
    });

    group('the temperature tiles name a sensor with its pictogram', () {
      PrinterWithStatus card(
        Map<String, double> temps, {
        String model = 'X1C',
        int? airductMode,
      }) => PrinterWithStatus(
        printer: Printer(id: 1, name: model, model: model),
        status: PrinterStatus(
          id: 1,
          connected: true,
          state: 'IDLE',
          airductMode: airductMode,
          temperatures: temps,
        ),
      );
      const idle = {
        'nozzle': 25.0,
        'nozzle_target': 0.0,
        'bed': 24.0,
        'bed_target': 0.0,
        'chamber': 26.0,
        'chamber_target': 0.0,
      };

      Future<void> pumpCard(
        WidgetTester tester,
        PrinterWithStatus item, {
        double width = 412,
        double scale = 1.0,
        Locale? locale,
      }) async {
        tester.view.physicalSize = Size(width, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          _scope(
            Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: Localizations.override(
                  context: context,
                  locale: locale,
                  child: Scaffold(
                    body: SingleChildScrollView(child: PrinterCard(item: item)),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      // The tops and lefts of the tiles, by the diagnostic id each is tagged
      // with.
      List<Rect> tileRects(WidgetTester tester, List<String> ids) => [
        for (final id in ids) tester.getRect(byLogId(id)),
      ];
      const ids = [
        'printer.temperature_nozzle',
        'printer.temperature_bed',
        'printer.temperature_chamber',
      ];

      testWidgets('one nozzle, the bed and the chamber share a row on a wide '
          'phone, each inside the card', (tester) async {
        await pumpCard(tester, card(idle));

        final rects = tileRects(tester, ids);
        expect({for (final r in rects) r.top.round()}, hasLength(1));
        expect({for (final r in rects) r.left.round()}, hasLength(3));
        for (var i = 1; i < rects.length; i++) {
          expect(rects[i - 1].right, lessThanOrEqualTo(rects[i].left + 0.5));
        }
        for (final r in rects) {
          expect(r.height, closeTo(rects.first.height, 0.5));
        }
      });

      testWidgets('a larger text size drops the row to a grid', (tester) async {
        await pumpCard(tester, card(idle), scale: testTextScales.last);

        final rects = tileRects(tester, ids);
        expect({for (final r in rects) r.top.round()}.length, greaterThan(1));
      });

      testWidgets('two heads keep the grid: four tiles never make a row', (
        tester,
      ) async {
        await pumpCard(
          tester,
          card({
            ...idle,
            'nozzle_2': 24.0,
            'nozzle_2_target': 0.0,
          }, model: 'H2D'),
        );

        final rects = tileRects(tester, [
          ...ids,
          'printer.temperature_nozzle_2',
        ]);
        expect({for (final r in rects) r.top.round()}.length, greaterThan(1));
        expect(find.text(pl.extruderLeftShort), findsOneWidget);
        expect(find.text(pl.extruderRightShort), findsOneWidget);
      });

      testWidgets('the heat colour is on the pictogram alone', (tester) async {
        await pumpCard(
          tester,
          card({
            'nozzle': 25.0,
            'nozzle_target': 220.0,
            'bed': 24.0,
            'bed_target': 0.0,
            'chamber': 26.0,
            'chamber_target': 0.0,
          }),
        );

        final t = DashTokens.of(tester.element(find.byType(PrinterCard)));
        final colours = {
          for (final glyph in tester.widgetList<TempGlyph>(
            find.byType(TempGlyph),
          ))
            glyph.kind: glyph.color,
        };
        // Heating is orange, an idle heater blue.
        expect(colours[TempKind.nozzle], t.accentOrangeInk);
        expect(colours[TempKind.bed], t.accentBlueInk);
        // The digits keep the primary ink whatever the heat.
        final digitTexts = find.byWidgetPredicate(
          (w) => w is Text && w.style?.fontSize == 26,
        );
        expect(digitTexts, findsNWidgets(3));
        for (final text in tester.widgetList<Text>(digitTexts)) {
          expect(text.style?.color, t.textPrimary);
        }
      });

      testWidgets('the chamber drawing carries the air-duct mode', (
        tester,
      ) async {
        for (final (mode, heating) in [(1, true), (0, false), (null, null)]) {
          await pumpCard(tester, card(idle, airductMode: mode));
          final chamber = tester
              .widgetList<TempGlyph>(find.byType(TempGlyph))
              .singleWhere((g) => g.kind == TempKind.chamber);
          expect(chamber.airductIsHeating, heating, reason: 'mode $mode');
        }
      });

      testWidgets('a pictogram speaks its name and the duct mode', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pumpCard(tester, card(idle, airductMode: 1));

        expect(find.bySemanticsLabel(pl.tempNozzle), findsOneWidget);
        expect(find.bySemanticsLabel(pl.tempBed), findsOneWidget);
        expect(
          find.bySemanticsLabel(
            '${pl.tempChamber}, ${pl.ctrlAirduct}: ${pl.ctrlAirductHeating}',
          ),
          findsOneWidget,
        );
        // Released here: the harness checks for live handles before teardowns.
        handle.dispose();
      });

      testWidgets('two heads are spoken as Nozzle 1 and Nozzle 2', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pumpCard(
          tester,
          card({
            ...idle,
            'nozzle_2': 24.0,
            'nozzle_2_target': 0.0,
          }, model: 'H2D'),
        );

        expect(
          find.bySemanticsLabel(pl.tempNozzleNumbered('1')),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(pl.tempNozzleNumbered('2')),
          findsOneWidget,
        );
        handle.dispose();
      });

      testWidgets('the sheet of the first of two heads is headed Nozzle 1', (
        tester,
      ) async {
        await pumpCard(
          tester,
          card({
            ...idle,
            'nozzle_2': 24.0,
            'nozzle_2_target': 0.0,
          }, model: 'H2D'),
        );
        await tester.tap(byLogId('printer.temperature_nozzle'));
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.text(pl.tempNozzleNumbered('1')),
          ),
          findsOneWidget,
        );
      });

      testWidgets(
        'a pictogram without a name stays out of the semantics tree',
        (tester) async {
          await tester.pumpWidget(
            const Directionality(
              textDirection: TextDirection.ltr,
              child: MediaQuery(
                data: MediaQueryData(),
                child: TempGlyph(
                  kind: TempKind.nozzle,
                  color: Color(0xFF000000),
                ),
              ),
            ),
          );
          await tester.pump();

          expect(
            tester
                .widget<SvgPicture>(find.byType(SvgPicture))
                .excludeFromSemantics,
            isTrue,
          );
        },
      );

      testWidgets('two heads at the largest text size fit a narrow card', (
        tester,
      ) async {
        await pumpCard(
          tester,
          card({
            ...idle,
            'nozzle_2': 24.0,
            'nozzle_2_target': 0.0,
          }, model: 'X2D'),
          width: 240,
          scale: testTextScales.last,
        );

        // Any overflow fails pumpCard; the marks are still whole.
        expect(find.text(pl.extruderLeftShort), findsOneWidget);
        expect(find.text(pl.extruderRightShort), findsOneWidget);
      });

      testWidgets(
        'the details toggle holds in Czech, whose units take spaces',
        (tester) async {
          await pumpCard(
            tester,
            card({
              ...idle,
              'nozzle_2': 24.0,
              'nozzle_2_target': 0.0,
            }, model: 'X2D'),
            width: 240,
            scale: testTextScales.last,
            locale: const Locale('cs'),
          );

          // Any overflow fails pumpCard; the toggle is still whole.
          expect(
            find.text(lookupAppLocalizations(const Locale('cs')).detailsShow),
            findsOneWidget,
          );
        },
      );

      test('the pictograms and their marks', () {
        expect(
          TempGlyph.assetFor(TempKind.chamber, airductIsHeating: true),
          'assets/icons/temp_chamber_heating.svg',
        );
        expect(
          TempGlyph.assetFor(TempKind.chamber, airductIsHeating: false),
          'assets/icons/temp_chamber_cooling.svg',
        );
        expect(
          TempGlyph.assetFor(TempKind.chamber),
          'assets/icons/temp_chamber.svg',
        );
        // An unknown sensor has no drawing, so it keeps its name as text.
        expect(TempGlyph.assetFor(TempKind.unknown), isNull);

        const left = TempReading(
          kind: TempKind.nozzle,
          raw: 'nozzle',
          actual: 1,
          target: 0,
        );
        const right = TempReading(
          kind: TempKind.nozzle,
          raw: 'nozzle_2',
          index: 2,
          actual: 1,
          target: 0,
        );
        const rack = TempReading(
          kind: TempKind.nozzle,
          raw: 'nozzle',
          rackPosition: 6,
          actual: 1,
          target: 0,
        );
        const bed = TempReading(
          kind: TempKind.bed,
          raw: 'bed',
          actual: 1,
          target: 0,
        );
        String? tag(TempReading r, {required bool dual}) =>
            tempGlyphTag(r, dualNozzle: dual, l10n: pl);
        expect(tag(left, dual: true), pl.extruderLeftShort);
        expect(tag(right, dual: true), pl.extruderRightShort);
        expect(tag(rack, dual: false), '6');
        expect(tag(left, dual: false), isNull);
        expect(tag(bed, dual: true), isNull);
      });
    });

    group('at the largest text size on a 360 dp phone', () {
      // Any overflow fails the test on its own. The test font is wider than
      // Manrope, so a card that fits here fits on a device.
      Future<void> pumpNarrow(
        WidgetTester tester,
        PrinterWithStatus item, {
        required bool collapsed,
        List<Override> extra = const [],
        bool apiKeySession = false,
      }) async {
        tester.view.physicalSize = const Size(360, 2000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          _scope(
            Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(testTextScales.last)),
                child: Scaffold(
                  body: SingleChildScrollView(
                    child: PrinterCard(
                      item: item,
                      collapsed: collapsed,
                      onCollapsedChanged: (_) {},
                    ),
                  ),
                ),
              ),
            ),
            extra: extra,
            apiKeySession: apiKeySession,
          ),
        );
        await tester.pump();
      }

      testWidgets('a printing card drops the percentage, not the layout', (
        tester,
      ) async {
        await pumpNarrow(tester, printing, collapsed: true);

        expect(find.text('43%'), findsNothing);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expect(find.text('X1C Warsztat'), findsOneWidget);
      });

      testWidgets('the chamber light row wraps its label', (tester) async {
        const item = PrinterWithStatus(
          printer: Printer(id: 1, name: 'X1C Warsztat'),
          status: PrinterStatus(id: 1, connected: true, state: 'IDLE'),
        );
        await pumpNarrow(tester, item, collapsed: false);

        expect(find.text(pl.ctrlLight), findsOneWidget);
      });

      testWidgets('an offline card keeps plug and menu on one line', (
        tester,
      ) async {
        const item = PrinterWithStatus(
          printer: Printer(id: 1, name: 'X1C Warsztat'),
          status: PrinterStatus(id: 1, connected: false),
        );
        await pumpNarrow(
          tester,
          item,
          collapsed: false,
          extra: [
            smartPlugsProvider.overrideWith(
              () => _StubSmartPlugsNotifier(_plugState()),
            ),
          ],
        );

        expect(offlineGlyph, findsOneWidget);
        final menu = tester.getCenter(byLogId('printer.menu')).dy;
        expect(tester.getCenter(byLogId('printer.smart_plug')).dy, menu);
        expect(find.byTooltip(pl.printerCardCollapse), findsNothing);
      });

      testWidgets('the name gets the room of a plug that is not there', (
        tester,
      ) async {
        const item = PrinterWithStatus(
          printer: Printer(id: 1, name: 'X1C Warsztat z bardzo długą nazwą'),
          status: PrinterStatus(id: 1, connected: false),
        );
        await pumpNarrow(tester, item, collapsed: false);
        final name = tester.getRect(find.text(item.printer.name));
        final menu = tester.getRect(byLogId('printer.menu'));
        expect(menu.left - name.right, lessThanOrEqualTo(12));
      });

      testWidgets('with no menu the plug stands where the menu would', (
        tester,
      ) async {
        const item = PrinterWithStatus(
          printer: Printer(id: 1, name: 'X1C'),
          status: PrinterStatus(id: 1, connected: false),
        );
        final plug = [
          smartPlugsProvider.overrideWith(
            () => _StubSmartPlugsNotifier(_plugState()),
          ),
        ];
        await pumpNarrow(tester, item, collapsed: false, extra: plug);
        final edge = tester.getRect(byLogId('printer.menu')).right;
        await tester.pumpWidget(const SizedBox.shrink());
        await pumpNarrow(
          tester,
          item,
          collapsed: false,
          extra: plug,
          apiKeySession: true,
        );
        expect(byLogId('printer.menu'), findsNothing);
        expect(tester.getRect(byLogId('printer.smart_plug')).right, edge);
      });

      testWidgets('the name keeps its floor beside the plug and the menu', (
        tester,
      ) async {
        const item = PrinterWithStatus(
          printer: Printer(id: 1, name: 'X1C Warsztat'),
          status: PrinterStatus(id: 1, connected: false),
        );
        await pumpNarrow(
          tester,
          item,
          collapsed: false,
          extra: [
            smartPlugsProvider.overrideWith(
              () => _StubSmartPlugsNotifier(_plugState()),
            ),
          ],
        );

        expect(
          tester.getSize(find.text('X1C Warsztat')).width,
          greaterThanOrEqualTo(48.0),
          reason: 'the floor the header line promises the name',
        );
      });
    });

    testWidgets('a card nobody can toggle offers no button in either look', (
      tester,
    ) async {
      await tester.pumpWidget(_cardWithProviders(printing));

      expect(find.byTooltip(pl.printerCardCollapse), findsNothing);
      expect(find.byTooltip(pl.printerCardExpand), findsNothing);
    });

    testWidgets('a print still preparing shows no percentage', (tester) async {
      const item = PrinterWithStatus(
        printer: Printer(id: 2, name: 'P1S'),
        status: PrinterStatus(
          id: 2,
          connected: true,
          state: 'PREPARE',
          progress: 0,
          stgCurName: 'Auto bed leveling',
        ),
      );
      await tester.pumpWidget(card(item));

      expect(find.text('0%'), findsNothing);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        isNull,
      );
    });

    testWidgets('an idle printer has no progress bar', (tester) async {
      const item = PrinterWithStatus(
        printer: Printer(id: 3, name: 'A1 mini'),
        status: PrinterStatus(id: 3, connected: true, state: 'IDLE'),
      );
      await tester.pumpWidget(card(item));

      expect(find.text('IDLE'), findsOneWidget);
      expect(
        find.descendant(
          of: byLogId('sheet.drying'),
          matching: find.byType(LinearProgressIndicator),
        ),
        findsNothing,
      );
      expect(find.byIcon(Icons.print_outlined), findsOneWidget);
    });

    testWidgets('an offline printer keeps its name and the word offline', (
      tester,
    ) async {
      const item = PrinterWithStatus(
        printer: Printer(id: 4, name: 'X1C Hala'),
        status: PrinterStatus(
          id: 4,
          connected: false,
          state: 'RUNNING',
          progress: 40,
        ),
      );
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(card(item));

      expect(offlineGlyph, findsOneWidget);
      // The glyph is a picture: a reader gets the word.
      expect(find.bySemanticsLabel(pl.notifOfflineTitle), findsOneWidget);
      handle.dispose();
      expect(find.text('RUNNING'), findsNothing);
      expect(
        find.descendant(
          of: byLogId('sheet.drying'),
          matching: find.byType(LinearProgressIndicator),
        ),
        findsNothing,
      );
    });

    testWidgets('an active fault takes the place of the printer glyph', (
      tester,
    ) async {
      final item = PrinterWithStatus(
        printer: const Printer(id: 9, name: 'X2D Warsztat'),
        status: const PrinterStatus(
          id: 9,
          connected: true,
          state: 'PAUSE',
          progress: 40,
          hmsErrors: [_runout],
        ),
      );
      await tester.pumpWidget(card(item));

      expect(find.byTooltip(pl.hmsErrorsCount(1)), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(find.byIcon(Icons.print_outlined), findsNothing);
      expect(find.textContaining('Skończył się filament'), findsNothing);
    });

    group('a plate waiting to be cleared', () {
      List<Override> gate() => [
        requirePlateClearProvider.overrideWithValue(AsyncValue.data(true)),
        inertStatusesOverride,
      ];

      testWidgets('of an offline printer is offered at once', (tester) async {
        const item = PrinterWithStatus(
          printer: Printer(id: 4, name: 'X2D-3DP'),
          status: PrinterStatus(
            id: 4,
            connected: false,
            awaitingPlateClear: true,
          ),
        );
        await tester.pumpWidget(card(item, extra: gate()));
        await tester.pumpAndSettle();

        expect(offlineGlyph, findsOneWidget);
        // No expand button to keep it behind.
        expect(find.byTooltip(pl.plateClearAction), findsOneWidget);
      });

      testWidgets('gives way to a fault when both apply', (tester) async {
        const item = PrinterWithStatus(
          printer: Printer(id: 5, name: 'A1 mini'),
          status: PrinterStatus(
            id: 5,
            connected: true,
            state: 'FINISH',
            awaitingPlateClear: true,
            hmsErrors: [_runout],
          ),
        );
        await tester.pumpWidget(card(item, extra: gate()));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
        expect(find.byIcon(Icons.layers_clear_outlined), findsNothing);
      });

      testWidgets('is not flagged while the server does not gate on it', (
        tester,
      ) async {
        const item = PrinterWithStatus(
          printer: Printer(id: 5, name: 'A1 mini'),
          status: PrinterStatus(
            id: 5,
            connected: true,
            state: 'FINISH',
            awaitingPlateClear: true,
          ),
        );
        await tester.pumpWidget(
          card(
            item,
            extra: [
              requirePlateClearProvider.overrideWithValue(
                AsyncValue.data(false),
              ),
              inertStatusesOverride,
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.print_outlined), findsOneWidget);
      });
    });
  });

  group('Z jog direction (#1334)', () {
    // The model only on the printer row: a status polled over REST has none,
    // which is how the card once read an A1 as bed-on-Z.
    PrinterWithStatus idle(String? model) => PrinterWithStatus(
      printer: Printer(id: 3, name: 'Slinger', model: model),
      status: const PrinterStatus(id: 3, connected: true, state: 'IDLE'),
    );

    testWidgets('the movement button is a 48 dp target', (tester) async {
      await tester.pumpWidget(_cardWithProviders(idle('A1')));
      await tester.pumpAndSettle();
      await tester.tap(byLogId('printer.details_toggle'));
      await tester.pumpAndSettle();

      expect(
        tester.getSize(byLogId('printer.move').first).height,
        greaterThanOrEqualTo(48),
      );
    });

    Future<RecordingCommands> openMovement(
      WidgetTester tester,
      String? model,
      BedJogConvention convention,
    ) async {
      final repo = RecordingCommands();
      await tester.pumpWidget(
        _cardWithProviders(
          idle(model),
          extra: [
            printerCommandsRepositoryProvider.overrideWithValue(repo),
            bedJogConventionProvider.overrideWith((ref) async => convention),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(byLogId('printer.details_toggle'));
      await tester.pumpAndSettle();
      await tester.tap(byLogId('printer.move'));
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('A1 mini on a fixed server: up lifts the toolhead', (
      tester,
    ) async {
      final repo = await openMovement(
        tester,
        'A1 mini',
        BedJogConvention.direct,
      );
      expect(find.text(pl.ctrlMoveZ), findsOneWidget);

      await tester.tap(find.text(pl.ctrlMoveZUp));
      await tester.pumpAndSettle();
      expect(repo.calls, ['bedJog:3:10.0:false']);
    });

    testWidgets('A1 mini on a flipping server keeps the sign it always had', (
      tester,
    ) async {
      final repo = await openMovement(
        tester,
        'A1 mini',
        BedJogConvention.flippedOnA1,
      );

      await tester.tap(find.text(pl.ctrlMoveZUp));
      await tester.pumpAndSettle();
      expect(repo.calls, ['bedJog:3:-10.0:false']);
    });

    testWidgets('A1 mini with the sign unknown: a note, no Z buttons', (
      tester,
    ) async {
      final repo = await openMovement(
        tester,
        'A1 mini',
        BedJogConvention.unknown,
      );

      expect(find.text(pl.ctrlMoveZUnknownDirection), findsOneWidget);
      expect(find.text(pl.ctrlMoveZUp), findsNothing);
      expect(find.text(pl.ctrlMoveZDown), findsNothing);
      expect(repo.calls, isEmpty);
    });

    testWidgets('no model: a note, no Z buttons, whatever the server', (
      tester,
    ) async {
      final repo = await openMovement(tester, null, BedJogConvention.direct);

      expect(find.text(pl.ctrlMoveZNoModel), findsOneWidget);
      expect(find.text(pl.ctrlMoveZUp), findsNothing);
      expect(repo.calls, isEmpty);
    });

    testWidgets('a convention that failed to resolve reads as unknown', (
      tester,
    ) async {
      final repo = RecordingCommands();
      await tester.pumpWidget(
        _cardWithProviders(
          idle('A1'),
          extra: [
            printerCommandsRepositoryProvider.overrideWithValue(repo),
            bedJogConventionProvider.overrideWith(
              (ref) => Future.error(StateError('unexpected')),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(byLogId('printer.details_toggle'));
      await tester.pumpAndSettle();
      await tester.tap(byLogId('printer.move'));
      await tester.pumpAndSettle();

      expect(find.text(pl.ctrlMoveZUnknownDirection), findsOneWidget);
      expect(find.text(pl.ctrlMoveZUp), findsNothing);
      expect(repo.calls, isEmpty);
    });

    testWidgets('X1C: up raises the plate, whatever the server', (
      tester,
    ) async {
      final repo = await openMovement(tester, 'X1C', BedJogConvention.unknown);
      expect(find.text(pl.ctrlMoveZ), findsOneWidget);

      await tester.tap(find.text(pl.ctrlMoveZUp));
      await tester.pumpAndSettle();
      expect(repo.calls, ['bedJog:3:-10.0:false']);
    });
  });

  group('the next pause on the print panel', () {
    PrinterWithStatus printing({NextPause? pause}) => PrinterWithStatus(
      printer: const Printer(id: 1, name: 'X1C'),
      status: PrinterStatus(
        id: 1,
        connected: true,
        state: 'RUNNING',
        progress: 20,
        remainingTime: 80,
        layerNum: 40,
        totalLayers: 200,
        nextPause: pause,
      ),
    );

    Finder tick() => find.byType(PauseTick);

    testWidgets('shows the minutes to it in the meta row and a tick on the '
        'bar', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _cardWithProviders(
          printing(pause: const NextPause(layer: 120, minutes: 40)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(formatMinutes(pl, 40)), findsOneWidget);
      expect(find.byIcon(Icons.pause_circle_outline), findsOneWidget);
      expect(tester.widget<PauseTick>(tick()).fraction, closeTo(0.6, 1e-9));
      // The words are for a screen reader, and merge into the card's own node.
      expect(
        tester.getSemantics(find.byIcon(Icons.pause_circle_outline)).label,
        contains(pl.printPauseA11yIn(formatMinutes(pl, 40), 120)),
      );
      handle.dispose();
    });

    testWidgets('without minutes it names the layer', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _cardWithProviders(printing(pause: const NextPause(layer: 120))),
      );
      await tester.pumpAndSettle();

      expect(find.text(pl.printPauseAtLayer(120)), findsOneWidget);
      expect(
        tester.getSemantics(find.byIcon(Icons.pause_circle_outline)).label,
        contains(pl.printPauseA11yLayer(120)),
      );
      handle.dispose();
    });

    testWidgets('no pause ahead: no item and no tick', (tester) async {
      await tester.pumpWidget(_cardWithProviders(printing()));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.pause_circle_outline), findsNothing);
      expect(tester.widget<PauseTick>(tick()).fraction, isNull);
    });

    testWidgets('a printer still preparing has no tick on its bar', (
      tester,
    ) async {
      await tester.pumpWidget(
        _cardWithProviders(
          const PrinterWithStatus(
            printer: Printer(id: 1, name: 'X1C'),
            status: PrinterStatus(
              id: 1,
              connected: true,
              state: 'RUNNING',
              progress: 0,
              stgCurName: 'Auto bed leveling',
              totalLayers: 200,
              nextPause: NextPause(layer: 50, minutes: 5),
            ),
          ),
        ),
      );
      // Not pumpAndSettle: an indeterminate bar animates for as long as it is
      // there.
      await tester.pump(const Duration(milliseconds: 500));

      expect(tick(), findsNothing, reason: 'the bar has no scale yet');
    });

    testWidgets('the collapsed card leaves the tick out', (tester) async {
      await tester.pumpWidget(
        _scope(
          Scaffold(
            body: SingleChildScrollView(
              child: PrinterCard(
                item: printing(pause: const NextPause(layer: 120, minutes: 40)),
                collapsed: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tick(), findsNothing);
    });
  });

  group('AI failure detection on the print panel', () {
    // The widest row the panel has: time left, ETA, layers, a pause and the
    // detection item.
    const item = PrinterWithStatus(
      printer: Printer(id: 1, name: 'X1C'),
      status: PrinterStatus(
        id: 1,
        connected: true,
        state: 'RUNNING',
        progress: 20,
        remainingTime: 80,
        layerNum: 40,
        totalLayers: 200,
        nextPause: NextPause(layer: 120, minutes: 40),
      ),
    );

    Future<void> pumpCard(
      WidgetTester tester,
      AiDetectionStatus? status, {
      double scale = 1,
    }) async {
      await tester.pumpWidget(
        _scope(
          const Scaffold(
            body: SingleChildScrollView(child: PrinterCard(item: item)),
          ),
          extra: [aiDetectionOverride(status)],
          textScaler: TextScaler.linear(scale),
        ),
      );
      await tester.pumpAndSettle();
    }

    AiDetectionStatus one(AiDetection detection, {Set<int>? monitored}) =>
        AiDetectionStatus(
          enabled: true,
          monitoredPrinters: monitored,
          perPrinter: {1: detection},
        );

    Finder eye() => find.byIcon(Icons.visibility_outlined);
    Finder eyeOff() => find.byIcon(Icons.visibility_off_outlined);

    for (final (cls, label) in [
      (AiDetectionClass.safe, pl.aiDetectionSafe),
      (AiDetectionClass.warning, pl.aiDetectionWarning),
      (AiDetectionClass.failure, pl.aiDetectionFailure),
      (AiDetectionClass.unknown, pl.aiDetectionStarting),
    ]) {
      testWidgets('${cls.name} shows its word beside an eye', (tester) async {
        await pumpCard(tester, one(AiDetection(cls: cls, score: 0.01)));

        expect(find.text(label), findsOneWidget);
        expect(eye(), findsOneWidget);
        expect(eyeOff(), findsNothing);
      });
    }

    testWidgets('a print that is not being checked says so, eye crossed out', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpCard(
        tester,
        one(
          const AiDetection(
            cls: AiDetectionClass.error,
            score: 0,
            error: 'ML API unreachable',
          ),
        ),
      );

      expect(find.text(pl.aiDetectionNotChecking), findsOneWidget);
      expect(eye(), findsNothing);
      expect(
        tester.getSemantics(eyeOff()).label,
        contains(pl.aiDetectionTipError('ML API unreachable')),
      );
      handle.dispose();
    });

    testWidgets('a tap shows the sentence behind the word', (tester) async {
      await pumpCard(
        tester,
        one(
          const AiDetection(
            cls: AiDetectionClass.safe,
            printQuality: 8,
            ratesQuality: true,
          ),
        ),
      );
      final sentence = pl.aiDetectionTipQuality(pl.aiDetectionSafe, 8);
      expect(find.text(sentence), findsNothing);

      await tester.tap(find.text(pl.aiDetectionSafe));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text(sentence), findsOneWidget);
      // Let the tooltip's own timer run out before the test ends.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    });

    testWidgets('nothing without an entry, without detection, or outside the '
        'monitored printers', (tester) async {
      const safe = AiDetection(cls: AiDetectionClass.safe, score: 0);
      for (final status in [
        null,
        const AiDetectionStatus(enabled: true),
        const AiDetectionStatus(enabled: false, perPrinter: {1: safe}),
        one(safe, monitored: {2}),
      ]) {
        await pumpCard(tester, status);
        expect(eye(), findsNothing, reason: '$status');
        expect(find.text(pl.aiDetectionSafe), findsNothing);
      }
    });

    for (final scale in testTextScales) {
      testWidgets('the widest row lays out at ${scale}x text', (tester) async {
        // The longest label of the five, on a 360 dp phone.
        tester.view.physicalSize = const Size(360, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await pumpCard(
          tester,
          one(const AiDetection(cls: AiDetectionClass.error)),
          scale: scale,
        );

        expect(tester.takeException(), isNull);
        expect(find.text(pl.aiDetectionNotChecking), findsOneWidget);
        expect(find.byIcon(Icons.pause_circle_outline), findsOneWidget);
      });
    }
  });
}

/// A server that remembers the presets a slot is given: what the card reads
/// back after the configure sheet saves one.
class _SlotPresetRepo implements AmsSlotConfigRepository {
  SlotConfiguration? written;
  final Map<(int, int), SlotPreset> saved = {};

  @override
  Future<List<AmsFilamentPreset>> cloudFilaments() async => const [];

  @override
  Future<List<AmsFilamentPreset>> localFilaments() async => const [];

  @override
  Future<List<AmsFilamentPreset>> builtinFilaments() async => const [
    AmsFilamentPreset(
      source: AmsPresetSource.builtin,
      id: 'GFL99',
      name: 'Generic PLA',
    ),
  ];

  @override
  Future<Map<String, String>> printerModels() async => const {};

  @override
  Future<List<KProfile>> kProfiles(
    int printerId, {
    required String nozzleDiameter,
  }) async => const [];

  @override
  Future<SlotPreset?> slotPreset(
    int printerId, {
    required int amsId,
    required int trayId,
  }) async => saved[(amsId, trayId)];

  @override
  Future<Map<(int, int), SlotPreset>> slotPresets(int printerId) async =>
      Map.of(saved);

  @override
  Future<ColorCatalog> colorCatalog() async => ColorCatalog.empty;

  @override
  Future<String?> configureSlot(
    int printerId, {
    required int amsId,
    required int trayId,
    required SlotConfiguration configuration,
  }) async {
    written = configuration;
    return null;
  }

  @override
  Future<void> saveSlotPreset(
    int printerId, {
    required int amsId,
    required int trayId,
    required AmsFilamentPreset preset,
    required String presetName,
    String? trayInfoIdx,
  }) async => saved[(amsId, trayId)] = SlotPreset(
    amsId: amsId,
    trayId: trayId,
    presetId: preset.pickerId,
    presetName: presetName,
    trayInfoIdx: trayInfoIdx,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(
    '${invocation.memberName} is not part of this test',
  );
}
