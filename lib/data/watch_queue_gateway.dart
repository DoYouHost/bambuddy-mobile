import 'package:app_util/app_util.dart';
import 'package:dio/dio.dart';

import '../core/ams/color_names.dart';
import '../core/ams/filament_mapping.dart';
import '../core/api/api_exceptions.dart';
import '../core/api/endpoints.dart';
import '../core/api/server_version_service.dart';
import '../core/format/filament_colour.dart';
import '../core/models/ams_filament_preset.dart';
import '../core/models/archive.dart';
import '../core/models/current_user.dart';
import '../core/models/filament_requirement.dart';
import '../core/models/printer_status.dart';
import '../core/models/queue_access.dart';
import '../core/models/queue_item.dart';
import '../core/settings/server_profile.dart';
import '../core/settings/server_settings.dart';
import '../core/watch/wear_queue_op.dart';
import 'account_repository.dart';
import 'ams_slot_config_repository.dart';
import 'printer_commands_repository.dart';
import 'printers_repository.dart';
import 'queue_repository.dart';
import 'server_settings_repository.dart';
import 'slicer_repository.dart';

// Private fields behind named parameters, which cannot start with `_`.
// ignore_for_file: prefer_initializing_formals

/// The watch's queue, built from the server by whoever holds the connection:
/// the phone for the relay, the watch itself over REST. Both answer the same
/// maps, so the watch has one reader.
///
/// Rows are cut down to [_itemKeys]: a relay message is limited to about
/// 100 kB, and a full queue row is several kilobytes.
class WatchQueueGateway {
  WatchQueueGateway(
    this._dio, {
    required AuthMode? Function() authMode,
    ServerVersionService? serverVersion,
    bool demo = false,
  }) : _authMode = authMode,
       _demo = demo,
       _queue = QueueRepository(_dio, serverVersion),
       _printers = PrintersRepository(_dio, serverVersion);

  final Dio _dio;
  final AuthMode? Function() _authMode;
  final bool _demo;
  final QueueRepository _queue;
  final PrintersRepository _printers;

  /// Everything the screens read from a queue row.
  static const _itemKeys = {
    'id',
    'position',
    'status',
    'printer_id',
    'printer_name',
    'archive_id',
    'library_file_id',
    'archive_name',
    'library_file_name',
    'archive_deleted',
    'cleanup_library_after_dispatch',
    'print_time_seconds',
    'manual_start',
    'created_by_id',
    'plate_id',
    'target_model',
    'sliced_for_model',
    'variants',
    'ams_mapping',
    'nozzle_rack_choice',
    'completed_at',
    'created_at',
  };

  Future<Map<String, dynamic>> run(
    WearQueueOp op,
    Map<String, dynamic> args,
  ) async {
    int arg(String key) =>
        toIntOrNull(args[key]) ?? (throw const FormatException('bad-request'));
    List<int> ints(Object? value) => value is List
        ? [for (final v in value) toIntOrNull(v) ?? -1]
        : const [];
    switch (op) {
      case WearQueueOp.list:
        return _list();
      case WearQueueOp.history:
        return _history(arg('limit'));
      case WearQueueOp.mapping:
        return _mapping(arg('itemId'), arg('printerId'));
      case WearQueueOp.reorder:
        final ids = ints(args['ids']);
        await _queue.reorder([
          for (final (i, id) in ids.indexed) (id: id, position: i + 1),
        ]);
      case WearQueueOp.start:
        await _start(
          arg('itemId'),
          toIntOrNull(args['printerId']),
          args['mapping'] == null ? null : ints(args['mapping']),
        );
      case WearQueueOp.saveMapping:
        await _queue.setAmsMapping(arg('itemId'), ints(args['mapping']));
      case WearQueueOp.cancel:
        await _queue.cancel(arg('itemId'));
      case WearQueueOp.stop:
        await _queue.stop(arg('itemId'));
      case WearQueueOp.delete:
        return {'deleted': await _queue.delete(arg('itemId'))};
      case WearQueueOp.duplicate:
        final result = await _queue.duplicate([arg('itemId')]);
        return {'created': result.created.length, 'skipped': result.skipped};
      case WearQueueOp.resumePrinter:
        final result = await _queue.resumeAfterFailure(arg('printerId'));
        return {'restored': result.restored};
      case WearQueueOp.resumeModel:
        final model = args['model'];
        if (model is! String || model.isEmpty) {
          throw const FormatException('bad-request');
        }
        await _queue.resumeModelAfterFailure(model);
      case WearQueueOp.clearHistory:
        return _clearHistory();
      case WearQueueOp.rereadAms:
        await PrinterCommandsRepository(_dio).refreshStatus(arg('printerId'));
    }
    return const {};
  }

  /// Kept once read: it is asked on every poll and does not change under one
  /// connection often enough to pay a request each time.
  CurrentUser? _me;

  /// As the phone's `currentUserProvider`: no identity behind an anonymous
  /// session, and one that cannot be read is unknown, not restricted.
  Future<CurrentUser?> _currentUser() async {
    if (_me != null) return _me;
    if (_authMode() == AuthMode.none && !_demo) return null;
    try {
      return _me = await AccountRepository(_dio).me();
    } on AppApiException {
      return null;
    }
  }

  /// A server setting, off when the settings cannot be read, as every
  /// `serverGate` on the phone.
  Future<Map<String, dynamic>> _settings() async {
    try {
      return await ServerSettingsRepository(_dio).fetch();
    } on AppApiException {
      return const {};
    }
  }

  bool? _plateGate;

  /// Whether the server holds a start until the plate is cleared. A read that
  /// fails keeps what is known, as the phone's settings do; null while nothing
  /// is, which is not a "no".
  Future<bool?> plateGate() async {
    var settings = await _settings();
    // The phone's order: a session without `settings:read` reads the UI
    // preferences.
    if (!settings.containsKey('require_plate_clear')) {
      settings = await ServerSettingsRepository(_dio).fetchUiPreferences();
    }
    if (settings.containsKey('require_plate_clear')) {
      _plateGate = settings.settingBool('require_plate_clear');
    }
    return _plateGate;
  }

  /// [plateGate] for a fleet's raw statuses, asked only where a printer waits
  /// for its plate: the one case that has something to show, and a fleet poll
  /// is too frequent to pay a request for nothing.
  Future<bool?> plateGateFor(Iterable<bool?> awaiting) async =>
      awaiting.any((a) => a ?? false) ? await plateGate() : null;

  Future<bool> _reviewGate() async {
    final gate = _printers.reviewGateCapability;
    if (gate.observedAnswer == null) {
      try {
        await _printers.fetchPrinters();
      } on AppApiException {
        // Unobserved reads as no gate; the server refuses on its own.
      }
    }
    return gate.supported;
  }

  /// The raw rows of one status, so they can be passed on cut down rather than
  /// re-encoded from the models.
  Future<List<Map<String, dynamic>>> _rows(String status) async {
    final res = await guard(
      () => _dio.get<List<dynamic>>(
        Endpoints.queue,
        queryParameters: {'status': status},
      ),
    );
    return (res.data ?? const []).whereType<Map<String, dynamic>>().toList();
  }

  static Map<String, dynamic> _trim(Map<String, dynamic> row) => {
    for (final e in row.entries)
      if (_itemKeys.contains(e.key) && e.value != null) e.key: e.value,
  };

  Future<Map<String, dynamic>> _list() async {
    final lists = await Future.wait([_rows('pending'), _rows('printing')]);
    // A row that starts printing between the two answers comes back in both;
    // the `printing` one is the fresher.
    final byId = {for (final row in lists.expand((l) => l)) row['id']: row};
    final rows = byId.values.toList();
    final items = parseJsonList(rows, QueueItem.fromJson);

    final me = await _currentUser();
    final authMode = _authMode();
    // Only a session that could be held for review pays for the probe.
    final awaiting =
        queueAwaitingReview(reviewGate: true, me: me) && await _reviewGate();
    final mayResume = me?.can(Permissions.queueUpdateAll) ?? true;
    var blocked = const <GateBlockedPrinter>[];
    if (mayResume) {
      try {
        blocked = gateBlockedPrinters(
          await _queue.fetch(status: 'skipped'),
          fallbackName: (id) => '#$id',
        );
      } on AppApiException {
        // The banner is an extra over a list that is otherwise fine.
      }
    }
    final models = mayResume
        ? gateBlockedModels(items)
        : const <GateBlockedModel>[];
    final mayDuplicate =
        (me?.can(Permissions.queueCreate) ?? true) &&
        await _queue.duplicateCapability.supported;
    final plate = await plateGate();

    return {
      'items': [for (final row in rows) _trim(row)],
      'startable': [
        for (final i in items)
          if (mayStartQueuedJob(
            createdById: i.createdById,
            printerId: i.printerId,
            awaitingReview: awaiting,
            authMode: authMode,
            me: me,
          ))
            i.id,
      ],
      'claims': [
        for (final i in items)
          if (queueStartClaims(
            createdById: i.createdById,
            authMode: authMode,
            me: me,
          ))
            i.id,
      ],
      'mayDuplicate': mayDuplicate,
      'awaitingReview': awaiting,
      'plateGate': plate ?? false,
      'blocked': [
        for (final p in blocked)
          {'printerId': p.printerId, 'name': p.name, 'skipped': p.skipped},
      ],
      'blockedModels': [
        for (final m in models) {'model': m.model, 'waiting': m.waiting},
      ],
    };
  }

  /// The newest [limit] finished jobs, with which of them this session may
  /// remove and whether it may clear the lot.
  Future<Map<String, dynamic>> _history(int limit) async {
    final page = await _queue.fetchHistoryPage(
      sortBy: 'date',
      reverse: false,
      limit: limit,
    );
    var items = page.items;
    if (!page.serverOrdered) {
      // An older server sends everything unsorted: newest first by when each
      // finished, else was queued (`historyItems` on the web).
      int millis(QueueItem i) =>
          (i.completedAt ?? i.createdAt)?.millisecondsSinceEpoch ?? 0;
      items = [...items]..sort((a, b) => millis(b) - millis(a));
    }
    final me = await _currentUser();
    final shown = items.take(limit).toList();
    return {
      'items': [
        for (final i in shown)
          {
            'id': i.id,
            'position': i.position,
            'status': i.status,
            'printer_name': ?i.printerName,
            'archive_name': ?i.archiveName,
            'library_file_name': ?i.libraryFileName,
          },
      ],
      'total': page.total,
      'removable': [
        for (final i in shown)
          if (canModifyOwned(
            me,
            all: Permissions.queueDeleteAll,
            own: Permissions.queueDeleteOwn,
            createdById: i.createdById,
          ))
            i.id,
      ],
      'mayClear': me?.can(Permissions.queueDeleteAll) ?? true,
    };
  }

  /// [QueueRepository.clearHistory] needs to know first whether the server has
  /// the one-request route. Asked here because without that answer it deletes
  /// only the rows it is handed — on a fresh connection, none or one page.
  Future<Map<String, dynamic>> _clearHistory() async {
    final page = await _queue.fetchHistoryPage(
      sortBy: 'date',
      reverse: false,
      limit: 1,
    );
    // An older server's page is the whole history, which is what it needs.
    final result = await _queue.clearHistory(
      page.serverOrdered ? const [] : page.items,
    );
    return {'cleared': result.cleared, 'kept': result.kept};
  }

  Future<Map<String, dynamic>> _itemRow(int itemId) async {
    final res = await guard(
      () => _dio.get<Map<String, dynamic>>(Endpoints.queueItem(itemId)),
    );
    return res.data ?? (throw const ApiException(AppErrorCode.badResponse));
  }

  /// The phone's `startQueueItem` after its questions: a job with alternatives
  /// or one the start claims is released as it stands, any other is put on
  /// [printerId] first. Read fresh, so a refused start restores what the row
  /// holds now.
  Future<void> _start(int itemId, int? printerId, List<int>? mapping) async {
    final item = QueueItem.fromJson(await _itemRow(itemId));
    final asItStands =
        item.isCrossModel ||
        printerId == null ||
        queueStartClaims(
          createdById: item.createdById,
          authMode: _authMode(),
          me: await _currentUser(),
        );
    if (asItStands) return _queue.start(itemId);
    await _queue.startOnPrinter(item, printerId, amsMapping: mapping);
  }

  /// Everything the mapping screen matches from, raw where the watch parses it.
  Future<Map<String, dynamic>> _mapping(int itemId, int printerId) async {
    final row = await _itemRow(itemId);
    final item = QueueItem.fromJson(row);
    final sourceId = item.archiveId ?? item.libraryFileId;
    final requirementsBody = sourceId == null
        ? const <String, dynamic>{}
        : await SlicerRepository(_dio).filamentRequirementsBody(
            id: sourceId,
            isArchive: item.archiveId != null,
            plateId: item.plateId ?? 1,
            fullSlots: false,
          );
    final statusRes = await guardOrNull(
      () => _dio.get<Map<String, dynamic>>(Endpoints.printerStatus(printerId)),
    );
    final status = statusRes?.data;
    final settings = await _settings();
    final requirements = FilamentRequirement.parseList(requirementsBody);
    final loaded = buildLoadedFilaments(
      status == null ? null : PrinterStatus.fromJson(status),
    );
    return {
      'item': _trim(row),
      'requirements': requirementsBody,
      'status': ?status,
      'remain': ?await _printers.fetchInventoryRemainBody(printerId),
      'preferLowest': settings.settingBool('prefer_lowest_filament'),
      'filamentPolicies': ?(await _currentUser())?.filamentPolicies
          ?.map((p) => p.toJson())
          .toList(),
      'slicerMapping': ?await _slicerMapping(item.archiveId, printerId),
      'filamentNames': await _filamentNames({
        for (final r in requirements) ?r.trayInfoIdx,
      }),
      'colors': await _colorNames({
        for (final r in requirements) ?r.color,
        for (final f in loaded) f.color,
      }),
    };
  }

  /// The slicer's own mapping, only for the printer it was resolved against
  /// (`resolveArchiveSlicerAmsMapping`).
  Future<List<int>?> _slicerMapping(int? archiveId, int printerId) async {
    if (archiveId == null) return null;
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        Endpoints.archive(archiveId),
      );
      final body = res.data;
      final saved = body == null
          ? null
          : Archive.fromJson(body).slicerAmsMapping;
      return saved?.printerId == printerId ? saved!.mapping : null;
    } on DioException {
      return null;
    }
  }

  /// Names for [ids] alone — the whole tables would not fit a relay message.
  Future<Map<String, String>> _filamentNames(Set<String> ids) async {
    if (ids.isEmpty) return const {};
    final presets = AmsSlotConfigRepository(_dio);
    final builtin = await presets.builtinFilaments().catchError(
      (Object _) => <AmsFilamentPreset>[],
    );
    final cloud = await presets.cloudFilamentNames();
    final all = {
      for (final f in builtin)
        if (f.id.isNotEmpty) f.id: f.name,
      ...cloud,
    };
    return {for (final id in ids) id: ?all[id]};
  }

  /// The catalogue cut to [hexes], in the shape [ColorCatalog.fromJson] reads.
  Future<Map<String, dynamic>> _colorNames(Set<String> hexes) async {
    final catalog = await AmsSlotConfigRepository(
      _dio,
    ).colorCatalog().catchError((Object _) => ColorCatalog.empty);
    final wanted = {for (final hex in hexes) ?sixHexDigits(hex)?.toLowerCase()};
    return {
      'colors': {
        for (final e in catalog.byHex.entries)
          if (wanted.contains(e.key)) e.key: e.value,
      },
      'by_material': {
        for (final e in catalog.byMaterial.entries)
          if (wanted.contains(e.key.split('|').last)) e.key: e.value,
      },
    };
  }
}
