import 'package:bambuddy_mobile/core/api/server_version_service.dart';
import 'package:bambuddy_mobile/core/models/available_filament.dart';
import 'package:bambuddy_mobile/core/models/filament_requirement.dart';
import 'package:bambuddy_mobile/core/models/plate_list.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/models/queue_item.dart';
import 'package:bambuddy_mobile/core/settings/print_options.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:bambuddy_mobile/features/queue/queue_edit_screen.dart';
import 'package:bambuddy_mobile/features/queue/queue_providers.dart';
import 'package:bambuddy_mobile/features/slicer/slice_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

/// Shared rig for the print-form widget tests — [QueueEditScreen] in both modes.
///
/// One screen serves create and edit, and every test of it needs the same four
/// things: a repository whose writes can be read back, the overrides that keep
/// the form off the network, mock preferences for the remembered print options,
/// and a draft to open it with. Two files spelled all of that out separately
/// until the nozzle-rack picker needed one more override, which is the point at
/// which two copies start answering differently.

/// The labels the form is rendered with — `plApp` forces Polish, so a finder
/// asking for one reads it from here rather than repeating the translation.

/// Body of the last write the form sent, captured before the mock answers.
///
/// Asserting on it beats matching in the adapter: a mismatch then reads as
/// "these keys differ", not as an unexplained connection error.
RequestLog? _sent;

/// The body of the last request that carried one.
///
/// Picked by "has a body" rather than by position: the repository probes
/// `/updates/version` with a GET before every write, so the last request is
/// never the one a form test is asking about.
Map<String, dynamic>? get capturedBody {
  final written = _sent?.requests.where((r) => r.data != null);
  return written == null || written.isEmpty
      ? null
      : written.last.data as Map<String, dynamic>?;
}

/// Every request the form's repository sent, oldest first.
List<RequestOptions> get sentRequests => _sent?.requests ?? const [];

/// Preferences the form reads its remembered print options from, and writes
/// them back to. Valid from [setUpQueueForm] onwards.
late SharedPreferences queueFormPrefs;

/// Call from `setUp`: forgets the previous body and hands out empty
/// preferences, so a remembered option cannot leak from one test into the next.
Future<void> setUpQueueForm() async {
  _sent = null;
  SharedPreferences.setMockInitialValues({});
  queueFormPrefs = await SharedPreferences.getInstance();
}

/// What the form has saved for the next job.
PrintOptions storedPrintOptions() =>
    SettingsRepository(queueFormPrefs).loadPrintOptions();

/// The default target: a dual-nozzle model, so the nozzle-offset option is on
/// screen. A single-nozzle job hides it, which would silently narrow half the
/// assertions here.
const printerX2D = Printer(id: 1, name: 'X2D-3DP', model: 'X2D');

/// A nozzle-rack machine, for the rack picker. Same id as [printerX2D] so a
/// draft naming printer 1 works with either.
const printerH2C = Printer(id: 1, name: 'H2C-1', model: 'H2C');

/// [triState] is the server generation the whole screen talks to — the
/// repository reads it from the version endpoint exactly as it does in
/// production, so the form and the request body cannot disagree about what the
/// server can store.
///
/// [createStatus] is what `POST /queue/` answers; 0 is no answer at all, a
/// dropped connection.
QueueRepository queueFormRepo({
  required bool triState,
  int createStatus = 200,
}) {
  final dio = testDio();
  _sent = captureRequests(dio);
  mockServer(dio)
    ..onGet(
      '/api/v1/updates/version',
      (server) => server.reply(200, {
        'version': triState ? '1.2.5.1' : '0.2.4.9',
        'repo': 'maziggy/bambuddy',
      }),
    )
    ..onPost('/api/v1/queue/', (server) {
      if (createStatus == 0) {
        server.throws(
          0,
          DioException.connectionError(
            requestOptions: RequestOptions(path: '/api/v1/queue/'),
            reason: 'dropped',
          ),
        );
        return;
      }
      server.reply(
        createStatus,
        createStatus == 200 ? null : {'detail': 'Printer not found'},
      );
    }, data: Matchers.any)
    ..onPatch(
      '/api/v1/queue/5',
      (server) => server.reply(200, null),
      data: Matchers.any,
    );
  return QueueRepository(dio, ServerVersionService(dio));
}

/// What each printer reports live, for the mapping the form works out on
/// save; a printer missing from the map reports nothing.
class _LivePrinters extends PrintersRepository {
  _LivePrinters(this._status, this._rack) : super(Dio());

  final Map<int, PrinterStatus> _status;
  final List<NozzleRackSlot>? _rack;

  /// The review gate's probe lists printers; none leaves the gate at no.
  @override
  Future<List<Printer>> fetchPrinters() async => const [];

  @override
  Future<PrinterStatus?> fetchStatus(int printerId) async {
    final status = _status[printerId];
    if (_rack == null) return status;
    return PrinterStatus(
      id: printerId,
      ams: status?.ams ?? const [],
      nozzleRack: _rack,
    );
  }

  @override
  Future<SlotInventory> fetchInventoryRemain(int printerId) async =>
      (grams: const <int, double>{}, spools: const <int, SlotSpool>{});
}

/// The print form, wired to answers instead of a server.
///
/// Every knob stands in for one thing the screen asks the network for, and each
/// default is what the ordinary install answers — so a test names only what it
/// is actually about:
///
/// - [triState]: `false` is an older server (or a probe that has not answered),
///   `true` is bambuddy 1.2.5+, which can store `auto` on the calibrations.
/// - [snippets]: `AppSettings.gcode_snippets`, the printer models the server has
///   auto-print G-code for. Empty is the ordinary install, where the injection
///   checkbox has nothing to offer and stays off screen.
/// - [plates]: `GET /archives/{id}/plates`. The default is what every server
///   answers for a single-plate file — and what a server without the route
///   answers for anything — so the plate section stays hidden unless asked for.
/// - [live]: each printer's status, which the form matches the filament
///   mapping against on save. Empty is a printer that reports no loaded slot,
///   and then no mapping is sent at all.
/// - [requirements] and [nozzleRack]: the filament groups a plate declares and
///   the rack a printer reports. Both empty is every job on every printer
///   without a rack, and everything at all on a server that predates them.
Widget queueFormScreen(
  QueueItem item, {
  QueueScheduleType schedule = QueueScheduleType.asap,
  QueueEditMode mode = QueueEditMode.create,
  bool triState = false,
  Set<String> snippets = const {},
  PlateList plates = PlateList.none,
  List<Printer> printers = const [printerX2D],
  List<FilamentRequirement> requirements = const [],
  Map<int, PrinterStatus> live = const {},
  List<NozzleRackSlot>? nozzleRack,
  List<AvailableFilament> availableFilaments = const [],
  int createStatus = 200,
  Duration? platesDelay,
  List<Override> extra = const [],
  double textScale = 1,
}) => ProviderScope(
  retry: neverRetry,
  overrides: layerOverrides([
    noServerProfileOverride,
    ...queueFormOverrides(
      triState: triState,
      snippets: snippets,
      plates: plates,
      printers: printers,
      requirements: requirements,
      live: live,
      nozzleRack: nozzleRack,
      availableFilaments: availableFilaments,
      createStatus: createStatus,
      platesDelay: platesDelay,
    ),
  ], extra),
  child: plApp(
    QueueEditScreen(item: item, mode: mode, initialSchedule: schedule),
    builder: textScaled(textScale),
  ),
);

/// The overrides that keep the print form off the network, for a test that
/// reaches it through another screen. Same knobs as [queueFormScreen]; call
/// [setUpQueueForm] first, the form reads its remembered options from there.
/// [asked] collects the keys the plate list and the filament requirements were
/// read with — which source, which plate.
List<Override> queueFormOverrides({
  bool triState = false,
  Set<String> snippets = const {},
  PlateList plates = PlateList.none,
  List<Printer> printers = const [printerX2D],
  List<FilamentRequirement> requirements = const [],
  Map<int, PrinterStatus> live = const {},
  List<NozzleRackSlot>? nozzleRack,
  List<AvailableFilament> availableFilaments = const [],
  int createStatus = 200,
  Duration? platesDelay,
  List<Object>? asked,
}) => [
  queueRepositoryProvider.overrideWithValue(
    queueFormRepo(triState: triState, createStatus: createStatus),
  ),
  printerListProvider.overrideWith((ref) async => printers),
  sharedPreferencesProvider.overrideWithValue(queueFormPrefs),
  triStateCalibrationProvider.overrideWithValue(AsyncData(triState)),
  gcodeSnippetModelsProvider.overrideWithValue(AsyncValue.data(snippets)),
  plateListProvider.overrideWith((ref, arg) async {
    asked?.add(arg);
    if (platesDelay != null) await Future<void>.delayed(platesDelay);
    return plates;
  }),
  printRequirementsProvider.overrideWith((ref, arg) async {
    asked?.add(arg);
    return requirements;
  }),
  printersRepositoryProvider.overrideWithValue(_LivePrinters(live, nozzleRack)),
  availableFilamentsProvider.overrideWith((ref, arg) => availableFilaments),
];

/// A reprint draft of an archive, sliced for [model].
QueueItem archiveDraft({
  bool manualStart = false,
  int? plateId,
  int? printerId = 1,
  String model = 'X2D',
}) => QueueItem.draft(
  archiveId: 77,
  name: 'cube.3mf',
  printerId: printerId,
  slicedForModel: model,
  plateId: plateId,
  manualStart: manualStart,
);

/// Presses the one action of the form, whichever mode it is in.
Future<void> submitQueueForm(WidgetTester tester, {bool edit = false}) async {
  await tester.tap(
    find.widgetWithText(
      FilledButton,
      edit ? pl.queueEditSave : pl.queueCreateSubmit,
    ),
  );
  await tester.pumpAndSettle();
}

/// Opens a folded section of the form by its header's diagnostic id; the print
/// options and preheat start closed.
Future<void> openQueueFormSection(WidgetTester tester, String id) async {
  await tester.ensureVisible(byLogId(id));
  await tester.tap(byLogId(id));
  await tester.pumpAndSettle();
}

/// Opens the printer select of the Target section by its arrow: the field is
/// filterable, so a tap on the text only focuses it.
Future<void> openQueueFormPrinterSelect(WidgetTester tester) async {
  final arrow = find.descendant(
    of: byLogId('queue_edit.printer_select'),
    matching: find.byIcon(Icons.arrow_drop_down),
  );
  await tester.ensureVisible(arrow);
  await tester.tap(arrow);
  await tester.pumpAndSettle();
}
