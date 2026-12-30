import 'package:app_util/app_util.dart';
import 'package:dio/dio.dart';

import '../core/api/api_exceptions.dart';
import '../core/api/dio_json.dart';
import '../core/api/endpoints.dart';
import '../core/api/observed_capability.dart';
import '../core/api/server_version.dart';
import '../core/api/server_version_service.dart';
import '../core/models/available_filament.dart';
import '../core/models/inventory_filament.dart';
import '../core/models/liveview_camera.dart';
import '../core/models/plate_check.dart';
import '../core/models/printer.dart';
import '../core/models/printer_create.dart';
import '../core/models/printer_diagnostic.dart';
import '../core/models/printer_status.dart';
import '../core/models/wled_config.dart';

/// Why creating a printer failed — mapped to a localized message in the UI.
/// Kept separate from [AppErrorCode] because the create flow needs the server's
/// response body (`detail.code`), which the generic [mapDioException] discards.
enum CreatePrinterFailure {
  connectionFailed,

  /// An OctoPrint that answered but did not accept the key.
  octoprintKeyRejected,

  /// An OctoPrint that took the key, which lacks permissions
  /// ([CreatePrinterException.missing]).
  octoprintPermissions,
  duplicateSerial,
  forbidden,
  generic,
}

/// Thrown by [PrintersRepository.createPrinter]. Auth (401) still bubbles as an
/// [AuthException] so the app redirects to setup as usual.
class CreatePrinterException implements Exception {
  const CreatePrinterException(this.reason, {this.missing = const []});

  final CreatePrinterFailure reason;

  /// The permissions an OctoPrint key lacks, as the server names them.
  final List<String> missing;

  @override
  String toString() => 'CreatePrinterException($reason)';
}

/// Printer with status (status may be unavailable independently from the list —
/// e.g., printer offline or single endpoint down).
class PrinterWithStatus {
  const PrinterWithStatus({required this.printer, this.status});

  final Printer printer;
  final PrinterStatus? status;
}

/// REST data source for printers. M2 will add WebSocket merging — this path
/// remains as backfill on resume and fallback.
/// A slot's bound spool as the mapping names it.
typedef SlotSpool = ({String? name, String? colorName});

/// [PrintersRepository.fetchInventoryRemain]'s answer.
typedef SlotInventory = ({Map<int, double> grams, Map<int, SlotSpool> spools});

class PrintersRepository {
  PrintersRepository(this._dio, [this._serverVersion]);

  final Dio _dio;

  /// Answers [wledCapability] until a printer row has.
  final ServerVersionService? _serverVersion;

  /// Whether the server keeps a WLED mapping per printer (#1528). Every row
  /// carries `wled_config` from then on, null or not, so the listing the
  /// dashboard makes anyway settles it.
  late final wledCapability = ObservedCapability(
    ServerFeature.wled,
    _serverVersion,
  );

  /// Whether a printer can be something other than a Bambu (`provider`, Printbuddy).
  /// Every row of a server that has it carries the key; a Bambuddy's rows never do.
  late final printerProvidersCapability = ObservedCapability(
    ServerFeature.printerProviders,
    _serverVersion,
  );

  /// Whether the server holds the jobs of a user without
  /// `queue:start_unreviewed` for review (#1620). Every daily of the cycle
  /// reports `1.2.6b1`, so no version can answer, and nothing on the queue
  /// routes changed shape. `wear_cost_per_hour` (#694) landed on every printer
  /// row the day after #1620 was merged, so a row carrying it proves the
  /// gate. A row without it reads as no gate, which is wrong only for the day
  /// between the two, where the refusal still reaches the user as a sentence.
  ///
  /// Probed, because the queue screen that reads it never lists printers
  /// itself. No printer to read (an empty fleet, no `printers:read`) leaves it
  /// unobserved, so the gate reads no until a later listing carries a row.
  late final reviewGateCapability = ObservedCapability.unversioned(
    whenUnknown: false,
    probe: fetchPrinters,
  );

  Future<List<Printer>> fetchPrinters() async {
    final body = await guard(() async {
      final res = await _dio.get<List<dynamic>>(Endpoints.printers);
      return res.data ?? const [];
    });
    reviewGateCapability.observeKey(body.firstOrNull, 'wear_cost_per_hour');
    wledCapability.observeKey(body.firstOrNull, 'wled_config');
    // Any row: a server that has providers sends the key on every one, and a
    // list that mixes shapes (the demo's) must not be settled by its first.
    if (body.isNotEmpty) {
      printerProvidersCapability.observe(
        present: body.any((r) => r is Map && r.containsKey('provider')),
      );
    }
    return parseJsonList(body, Printer.fromJson);
  }

  /// Auth must bubble up (UI redirects to config); others degrade to
  /// "status unavailable" card instead of breaking dashboard.
  Future<PrinterStatus?> fetchStatus(int printerId) => guardOrNull(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      Endpoints.printerStatus(printerId),
    );
    final body = res.data;
    return body == null ? null : PrinterStatus.fromJson(body);
  });

  /// Whether `camera:view_own` lets this account watch [printerId] now.
  Future<bool> cameraAccess(int printerId) => guard(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      Endpoints.cameraAccess(printerId),
    );
    return res.data?['allowed'] == true;
  });

  /// What the inventory knows of [printerId]'s slots
  /// ([Endpoints.printerInventoryRemain]), by global tray id: grams left on
  /// each bound spool that is loaded, and the bound spool's name and colour
  /// for every binding (`slot_materials`). Empty on any failure short of a
  /// lost session, a 403 included — it only orders and names slots, as the
  /// web's query.
  Future<SlotInventory> fetchInventoryRemain(int printerId) async =>
      slotInventoryFrom(await fetchInventoryRemainBody(printerId));

  /// The body [fetchInventoryRemain] parses, null where it has nothing to say.
  Future<Map<String, dynamic>?> fetchInventoryRemainBody(int printerId) =>
      guardOrNullAllowingForbidden(() async {
        final res = await _dio.get<Map<String, dynamic>>(
          Endpoints.printerInventoryRemain(printerId),
        );
        return res.data;
      });

  static SlotInventory slotInventoryFrom(Map<String, dynamic>? body) {
    final grams = <int, double>{};
    if (body?['inventory_remain_g'] case final Map<String, dynamic> raw) {
      for (final MapEntry(:key, :value) in raw.entries) {
        final id = int.tryParse(key);
        final g = toDoubleOrNull(value);
        if (id != null && g != null) grams[id] = g;
      }
    }
    final spools = <int, SlotSpool>{};
    if (body?['slot_materials'] case final List<dynamic> slots) {
      for (final slot in slots.whereType<Map<String, dynamic>>()) {
        final id = toIntOrNull(slot['global_tray_id']);
        final spool = slot['spool'];
        if (id == null || spool is! Map<String, dynamic>) continue;
        // Brand, material, subtype — the web's `spoolDisplayName`.
        final name = [
          for (final k in const ['brand', 'material', 'subtype'])
            if (toStringOrNull(spool[k]) case final part? when part.isNotEmpty)
              part,
        ].join(' ');
        spools[id] = (
          name: name.isEmpty ? null : name,
          colorName: toStringOrNull(spool['color_name'])?.trim(),
        );
      }
    }
    return (grams: grams, spools: spools);
  }

  /// Filaments loaded on active printers of [model] (optionally filtered by
  /// [location]) — options for model-based filament overrides. Degrades to an
  /// empty list on failure (the override UI just shows no alternatives).
  Future<List<AvailableFilament>> fetchAvailableFilaments(
    String model, {
    String? location,
  }) => guard(() async {
    final res = await _dio.get<List<dynamic>>(
      Endpoints.printersAvailableFilaments,
      queryParameters: <String, dynamic>{
        'model': model,
        if (location != null && location.isNotEmpty) 'location': location,
      },
    );
    return AvailableFilament.parseList(res.data ?? const []);
  });

  /// The inventory's colours for a filament override. Asked only where the
  /// server switched them on, so only of a server that has the route.
  Future<List<InventoryFilament>> fetchInventoryFilaments() => guard(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      Endpoints.printersInventoryFilaments,
    );
    return parseJsonList(res.data?['filaments'], InventoryFilament.fromJson);
  });

  /// Add a printer (`POST /printers/`). The server verifies the MQTT connection
  /// before persisting, so a bad access code / unreachable IP surfaces here as
  /// [CreatePrinterFailure.connectionFailed] and nothing is created.
  ///
  /// Not routed through [guard]: the failure reason lives in the response body
  /// (`detail.code` / message), which [mapDioException] drops. Auth (401) is
  /// re-mapped so it bubbles as an [AuthException] like every other call.
  Future<Printer> createPrinter(PrinterCreate data) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        Endpoints.printers,
        data: data.toJson(),
      );
      final body = res.data;
      if (body == null) {
        throw const CreatePrinterException(CreatePrinterFailure.generic);
      }
      return Printer.fromJson(body);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401) throw mapDioException(e);
      if (status == 403) {
        throw const CreatePrinterException(CreatePrinterFailure.forbidden);
      }
      if (status == 400) throw _classify400(e.response?.data);
      throw const CreatePrinterException(CreatePrinterFailure.generic);
    }
  }

  /// Run a pre-save connection diagnostic (`POST /printers/diagnostic`). Returns
  /// the full result (individual checks can be "fail"/"warn" while the call
  /// itself succeeds). Serial/access code are optional — supplying both also
  /// probes the MQTT credentials.
  /// `PATCH /printers/{id}` — needs `printers:update`, which no API key holds.
  Future<Printer> updatePrinter(int id, PrinterUpdate data) => guard(() async {
    final res = await _dio.patch<Map<String, dynamic>>(
      Endpoints.printer(id),
      data: data.toJson(),
    );
    return Printer.fromJson(res.data!);
  });

  /// Saves only the detection camera settings given (#3870), as the web does.
  /// Offered where `Printer.servesDetectionCamera`: an older server takes the
  /// keys and drops them.
  Future<Printer> saveDetectionCamera(
    int printerId, {
    LiveviewCamera? camera,
    bool? atPrintStart,
  }) => guard(() async {
    final res = await _dio.patch<Map<String, dynamic>>(
      Endpoints.printer(printerId),
      data: {
        PrinterKey.detectionCamera: ?camera?.wire,
        PrinterKey.detectionCameraAtPrintStart: ?atPrintStart,
      },
    );
    return Printer.fromJson(res.data!);
  });

  /// Offered, like [savePlateArea], where `Printer.servesPlateCheck`.
  Future<Printer> setPlateCheck(int printerId, {required bool enabled}) =>
      _patchPlate(printerId, {PrinterKey.plateDetectionEnabled: enabled});

  /// Saves the area for [camera], the one the check read
  /// ([PlateCheck.camera]): the BirdsEye has its own.
  Future<Printer> savePlateArea(
    int printerId,
    PlateArea area, {
    LiveviewCamera? camera,
  }) => _patchPlate(printerId, {
    camera == LiveviewCamera.birdseye
        ? PrinterKey.plateDetectionRoiBirdseye
        : PrinterKey.plateDetectionRoi: area
        .toJson(),
  });

  Future<Printer> _patchPlate(int printerId, Map<String, Object> body) =>
      guard(() async {
        final res = await _dio.patch<Map<String, dynamic>>(
          Endpoints.printer(printerId),
          data: body,
        );
        return Printer.fromJson(res.data!);
      });

  /// Longer than the app's own 15 s: the server waits up to 10 s for a frame and
  /// then compares it with every saved picture.
  static final _plateCapture = Options(
    receiveTimeout: const Duration(seconds: 45),
  );

  /// Compares the plate as it is now with the saved pictures. A 503 is a server
  /// without image analysis.
  Future<PlateCheck> checkPlate(int printerId) => guard(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      Endpoints.plateCheck(printerId),
      queryParameters: {'include_debug_image': true},
      options: _plateCapture,
    );
    return PlateCheck.fromJson(res.data!);
  });

  /// Saves what the camera sees now as a picture of the empty plate. False when
  /// none was saved, which the server answers with a 200 and, in English, why.
  Future<bool> addPlateReference(int printerId) => guard(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      Endpoints.plateCalibrate(printerId),
      options: _plateCapture,
    );
    return res.data?['success'] == true;
  });

  Future<PlateReferences> fetchPlateReferences(int printerId) =>
      guard(() async {
        final res = await _dio.get<Map<String, dynamic>>(
          Endpoints.plateReferences(printerId),
        );
        return PlateReferences.fromJson(res.data!);
      });

  /// An empty [label] takes the name away.
  Future<void> renamePlateReference(int printerId, int index, String label) =>
      guard(
        () => _dio.put<void>(
          Endpoints.plateReference(printerId, index),
          queryParameters: {'label': label},
        ),
      );

  Future<void> deletePlateReference(int printerId, int index) => guard(
    () => _dio.delete<void>(Endpoints.plateReference(printerId, index)),
  );

  /// Replaces [printerId]'s WLED mapping, sending nothing else, as the web
  /// does. A 422 is a URL the server refuses (credentials, a scheme other than
  /// http(s), a cloud metadata address) or an enabled mapping without one.
  ///
  /// An older server answers 200 and drops the field; a reply without
  /// `wled_config` says so, closes [wledCapability] and throws rather than
  /// report a save that did not happen.
  Future<Printer> saveWledConfig(int printerId, WledConfig config) async {
    final body = await guardKeepingDetail(() async {
      final res = await _dio.patch<Map<String, dynamic>>(
        Endpoints.printer(printerId),
        data: {'wled_config': config.toJson()},
      );
      return res.data ?? const <String, dynamic>{};
    });
    if (wledCapability.observeKey(body, 'wled_config') != true) {
      throw const ApiException(
        AppErrorCode.malformedResponse,
        detail: 'wled_config was not stored',
      );
    }
    return Printer.fromJson(body);
  }

  /// WLED's own presets at [baseUrl], which need not be saved yet. A 502 is a
  /// WLED that did not answer, or answered with something else.
  Future<List<WledPreset>> fetchWledPresets(int printerId, String baseUrl) =>
      guardKeepingDetail(() async {
        final res = await _dio.post<List<dynamic>>(
          Endpoints.printerWledPresets(printerId),
          data: {'base_url': baseUrl},
        );
        return [
          for (final row in res.data ?? const [])
            if (row is Map<String, dynamic>)
              if (toIntOrNull(row['id']) case final id?)
                (id: id, name: toStringOrNull(row['name']) ?? '$id'),
        ];
      });

  /// The controller's name and firmware version; a 502 if it does not answer.
  Future<WledConnectionInfo> testWledConnection(
    int printerId,
    String baseUrl,
  ) => guardKeepingDetail(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      Endpoints.printerWledTestConnection(printerId),
      data: {'base_url': baseUrl},
    );
    final body = res.data ?? const <String, dynamic>{};
    return (
      name: toStringOrNull(body['name']),
      version: toStringOrNull(body['version']),
    );
  });

  /// Switches WLED to [presetId] now. The server's next status change takes it
  /// back to the mapped preset, so a test leaves nothing behind.
  Future<void> testWledPreset(int printerId, String baseUrl, int presetId) =>
      guardKeepingDetail(
        () => _dio.post<dynamic>(
          Endpoints.printerWledTestPreset(printerId),
          data: {'base_url': baseUrl, 'preset_id': presetId},
        ),
      );

  Future<PrinterDiagnosticResult> diagnose({
    required String ipAddress,
    String? serialNumber,
    String? accessCode,
  }) => guard(() async {
    return _dio.postObject(
      Endpoints.printersDiagnostic,
      PrinterDiagnosticResult.fromJson,
      data: {
        'ip_address': ipAddress,
        if (serialNumber != null && serialNumber.isNotEmpty)
          'serial_number': serialNumber,
        if (accessCode != null && accessCode.isNotEmpty)
          'access_code': accessCode,
      },
    );
  });

  /// Map a 400 body to a failure reason. FastAPI sends either
  /// `{detail: {code, message}}` (connection test) or `{detail: "…"}` (plain
  /// string, e.g. duplicate serial).
  CreatePrinterException _classify400(dynamic body) {
    final detail = body is Map ? body['detail'] : null;
    if (detail is Map && detail['code'] == 'octoprint_api_key_invalid') {
      return const CreatePrinterException(
        CreatePrinterFailure.octoprintKeyRejected,
      );
    }
    if (detail is Map && detail['code'] == 'octoprint_permissions_missing') {
      final names = detail['missing_permissions'];
      return CreatePrinterException(
        CreatePrinterFailure.octoprintPermissions,
        missing: [if (names is List) ...names.whereType<String>()],
      );
    }
    if (detail is Map && detail['code'] == 'printer_connection_failed') {
      return const CreatePrinterException(
        CreatePrinterFailure.connectionFailed,
      );
    }
    if (detail is String && detail.toLowerCase().contains('serial number')) {
      return const CreatePrinterException(CreatePrinterFailure.duplicateSerial);
    }
    return const CreatePrinterException(CreatePrinterFailure.generic);
  }

  /// List and statuses fetched in parallel.
  Future<List<PrinterWithStatus>> fetchAll() async {
    final printers = await fetchPrinters();
    final statuses = await Future.wait(printers.map((p) => fetchStatus(p.id)));
    return [
      for (var i = 0; i < printers.length; i++)
        PrinterWithStatus(printer: printers[i], status: statuses[i]),
    ];
  }
}
