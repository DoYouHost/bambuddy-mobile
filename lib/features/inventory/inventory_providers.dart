import 'dart:async';
import 'package:app_util/app_util.dart';
import 'dart:math';

import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;

import '../../core/kept_for_server.dart';
import '../../core/ams/slot_addressing.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/models/inventory.dart';
import '../../core/models/inventory_bulk.dart';
import '../../core/models/inventory_reference.dart';
import '../../core/models/location_sensor.dart';
import '../../core/models/printer_status.dart';
import '../../core/models/profile_default.dart';
import '../../core/models/spool_preset_override.dart';
import '../../core/models/supplier.dart';
import '../../core/same_server.dart';
import '../../data/inventory_repository.dart';
import '../../data/inventory_source.dart';
import '../../providers.dart';
import '../common/dash_async.dart';

/// Inventory snapshot for the screen: all spools (including archived) plus a map
/// `spoolId → assignment to AMS slot`. Filtering (search / show archived) is done
/// client-side on this list — data changes infrequently, so a single fetch suffices
/// and toggles respond instantly.
class InventoryState {
  InventoryState({
    this.spools = const [],
    this.assignments = const [],
    this.builtInSlots = const [],
    this.linkedTags = const {},
  }) : assignmentBySpool = {for (final a in assignments) a.spoolId: a};

  final List<Spool> spools;

  /// Every slot assignment the backend lists. The server keys a row by the
  /// slot alone, so one spool can sit in several slots — the slot lookups
  /// read this, never [assignmentBySpool].
  final List<SpoolAssignment> assignments;

  /// One row per spool, for the Filaments list's "where is it": the last one
  /// listed when a spool sits in several slots.
  final Map<int, SpoolAssignment> assignmentBySpool;

  /// In Spoolman mode, the built-in inventory's slot assignments, each with
  /// its spool: the web reads a slot's fill from them after Spoolman's own
  /// (`getAssignment` in `PrintersPage.tsx`, fetched whatever the mode). In
  /// built-in mode those are [assignments], and this stays empty.
  final List<SpoolAssignment> builtInSlots;

  /// In Spoolman mode, `GET /spoolman/spools/linked`: the web's first source
  /// of a slot's fill, keyed by tag. Not the shelf: it leaves out archived
  /// spools and keeps a missing net weight null rather than 1000.
  final Map<String, LinkedSpool> linkedTags;

  SpoolAssignment? assignmentFor(int spoolId) => assignmentBySpool[spoolId];

  /// The spool already registered for an RFID tag, or null when the tag is new
  /// to the inventory.
  ///
  /// One field at a time rather than one spool at a time, which is the server's
  /// own order: a `tray_uuid` hit anywhere beats a `tag_uid` hit, because only
  /// the UUID survives the filament being re-spooled onto another core
  /// (`GET /inventory/spools/by-tag`, `backend/app/api/routes/inventory.py`).
  Spool? spoolForTag({String? tagUid, String? trayUuid}) {
    final uuid = normalizeTrayUuid(trayUuid);
    if (uuid.isNotEmpty) {
      for (final s in spools) {
        if (normalizeTrayUuid(s.trayUuid) == uuid) return s;
      }
    }
    final uid = normalizeTagUid(tagUid);
    if (uid.isNotEmpty) {
      for (final s in spools) {
        if (normalizeTagUid(s.tagUid) == uid) return s;
      }
    }
    return null;
  }
}

final inventoryProvider =
    AsyncNotifierProvider.autoDispose<InventoryNotifier, InventoryState>(
      InventoryNotifier.new,
    );

/// Fetches spools and assignments in one pass. Assignments degrade to an empty map
/// if the endpoint fails/is unavailable — the spool list is more important than
/// knowing which slot they occupy. Rebuilds on profile change.
class InventoryNotifier extends AsyncNotifier<InventoryState> {
  @override
  Future<InventoryState> build() async {
    ref.watch(serverProfileProvider);
    ref.watch(inventoryRepositoryProvider);
    return _load();
  }

  Future<InventoryState> _load() async {
    // Held, so a server changed half-way ends this rather than mixing the two.
    final ref = this.ref;
    final repo = ref.read(inventoryRepositoryProvider);
    final spools = await repo.fetchSpools(includeArchived: true);
    ref.read(suppliersRepositoryProvider).observeSpools(spools);
    repo.observeSpools(spools);

    var assignments = const <SpoolAssignment>[];
    try {
      assignments = await repo.fetchAssignments();
    } on Object {
      // Assignments are a bonus — their absence must not break the screen.
    }
    final bySpool = {for (final a in assignments) a.spoolId: a};
    var builtInSlots = const <SpoolAssignment>[];
    var linkedTags = const <String, LinkedSpool>{};
    // Both only feed the fill, and the web runs both queries whatever they
    // answer: a failure, the backend question's included, leaves them empty
    // rather than taking the spool list down.
    try {
      if (await repo.backend() == InventoryBackend.spoolman) {
        final dio = ref.read(apiClientProvider).dio;
        (builtInSlots, linkedTags) = await (
          NativeInventorySource(
            dio,
          ).fetchAssignments().catchError((Object _) => <SpoolAssignment>[]),
          SpoolmanInventorySource(dio).fetchLinkedSpools().catchError(
            (Object _) => <String, LinkedSpool>{},
          ),
        ).wait;
      }
    } on Object {
      // The backend is unknown, so neither query applies yet.
    }

    spools.sort((a, b) {
      // Active before archived; among active, assigned (in AMS or external) before loose.
      if (a.isArchived != b.isArchived) return a.isArchived ? 1 : -1;
      final aLoaded = bySpool.containsKey(a.id);
      final bLoaded = bySpool.containsKey(b.id);
      if (aLoaded != bLoaded) return aLoaded ? -1 : 1;
      // Among assigned: lowest remaining weight first to highlight near-empty ones.
      // Loose spools alphabetically by name.
      if (aLoaded && bLoaded) {
        final byRemaining = a.remainingWeight.compareTo(b.remainingWeight);
        if (byRemaining != 0) return byRemaining;
      }
      return compareIgnoringCase(a.displayName, b.displayName);
    });
    return InventoryState(
      spools: spools,
      assignments: assignments,
      builtInSlots: builtInSlots,
      linkedTags: linkedTags,
    );
  }

  /// Pull-to-refresh. Keeps previous data underneath (no spinner flicker), same pattern as maintenance.
  ///
  /// [askBackend] is for what the user asked for (a pull, Retry): it asks the
  /// server again which backend it runs, which an automatic reload after every
  /// pushed change would send for nothing.
  Future<void> refresh({bool askBackend = false}) async {
    if (askBackend) ref.invalidate(inventoryBackendProvider);
    state = const AsyncLoading<InventoryState>();
    await _reload();
  }

  Future<void> _reload() async {
    final ref = this.ref;
    final next = await AsyncValue.guard(_load);
    if (ref.mounted) state = next;
  }

  /// [_reload] for after a write sent through [repo].
  Future<void> _reloadAfter(InventoryRepository repo) async {
    if (ref.stillOn(inventoryRepositoryProvider, repo)) await _reload();
  }

  /// Executes a mutation, then reloads the list (server is source of truth —
  /// no optimistic updates because writes are rare and data is computed).
  /// Exceptions propagate to the caller (UI shows snackbar), but state refreshes anyway.
  /// Returns what [action] returns.
  Future<T> _mutate<T>(Future<T> Function(InventoryRepository) action) async {
    final repo = ref.read(inventoryRepositoryProvider);
    try {
      return await action(repo);
    } finally {
      await _reloadAfter(repo);
    }
  }

  Future<Spool?> createSpool(SpoolDraft draft) =>
      _mutate((repo) => repo.createSpool(draft));

  /// Bulk-creates [quantity] identical spools ("restock") and reloads the list.
  /// Returns one entry per spool created ([SpoolInventorySource.bulkCreateSpools]).
  /// Exceptions propagate to the UI, but the list refreshes regardless
  /// (mirrors [_mutate]).
  Future<List<int?>> bulkCreateSpools(SpoolDraft draft, int quantity) async {
    final repo = ref.read(inventoryRepositoryProvider);
    try {
      return await repo.bulkCreateSpools(draft, quantity);
    } finally {
      await _reloadAfter(repo);
    }
  }

  Future<Spool?> updateSpool(int spoolId, SpoolDraft draft) =>
      _mutate((repo) => repo.updateSpool(spoolId, draft));

  Future<void> deleteSpool(int spoolId) =>
      _mutate((repo) async => repo.deleteSpool(spoolId).then((_) => null));

  Future<void> archiveSpool(int spoolId) =>
      _mutate((repo) async => repo.archiveSpool(spoolId).then((_) => null));

  Future<void> restoreSpool(int spoolId) =>
      _mutate((repo) async => repo.restoreSpool(spoolId).then((_) => null));

  Future<void> resetUsage(int spoolId) =>
      _mutate((repo) async => repo.resetUsage(spoolId).then((_) => null));

  /// Assigns a spool to a slot, ensuring it occupies EXACTLY one slot:
  /// if it was elsewhere, [from] points to the old slot and we unpin it first (move).
  /// [from] == same slot → just assign.
  Future<SlotConfigOutcome> assignSpool(
    SpoolAssignmentDraft draft, {
    SpoolAssignment? from,
  }) => _mutate((repo) async {
    final commands = ref.read(printerCommandsRepositoryProvider);
    final moving =
        from != null &&
        !(from.printerId == draft.printerId &&
            from.amsId == draft.amsId &&
            from.trayId == draft.trayId);
    final SlotConfigOutcome outcome;
    if (moving && ref.read(assignmentMoveProvider).orFalse) {
      // One request, one commit: a refusal leaves the spool where it was, so
      // there is nothing to clear first and nothing to put back.
      outcome = await repo.assignSpool(
        SpoolAssignmentDraft(
          spoolId: draft.spoolId,
          printerId: draft.printerId,
          amsId: draft.amsId,
          trayId: draft.trayId,
          move: true,
        ),
      );
    } else {
      // The old slot is cleared first: Spoolman takes a spool off by its id,
      // so clearing after the new assignment would take that off too.
      if (moving) {
        await repo.unassignSpool(from.printerId, from.amsId, from.trayId);
      }
      try {
        outcome = await repo.assignSpool(draft);
      } on Object {
        // A move that fails halfway puts the spool back where it was, rather
        // than leaving it in neither slot. If that fails too, the reload after
        // the error shows where the spool really is.
        if (moving) {
          await repo
              .assignSpool(
                SpoolAssignmentDraft(
                  spoolId: from.spoolId,
                  printerId: from.printerId,
                  amsId: from.amsId,
                  trayId: from.trayId,
                ),
              )
              .then(
                (_) => commands.nudgeRepublish([from.printerId]),
                onError: (Object _) {},
              );
        }
        rethrow;
      }
    }
    // Assigning a spool makes the server push an `ams_filament_setting` to the
    // printer, but the firmware does not reliably echo the new tray back —
    // notably for non-RFID slots and A1 mini externals. Without a nudge the
    // card keeps showing the old filament until something else makes the
    // printer speak.
    commands.nudgeRepublish([draft.printerId]);
    if (moving && from.printerId != draft.printerId) {
      commands.nudgeRepublish([from.printerId]);
    }
    return outcome;
  });

  Future<void> unassignSpool(int printerId, int amsId, int trayId) =>
      _mutate((repo) async {
        final commands = ref.read(printerCommandsRepositoryProvider);
        await repo.unassignSpool(printerId, amsId, trayId);
        commands.nudgeRepublish([printerId]);
      });

  /// Registers what the slot holds as a new spool and pins it there. The
  /// server does both halves in one call, so the invariant "one spool, one
  /// slot" needs no unpin step here — the slot was empty of a spool to begin
  /// with, which is the only state the UI offers this from.
  Future<int?> createSpoolFromSlot(int printerId, int amsId, int trayId) =>
      _mutate((repo) async {
        final commands = ref.read(printerCommandsRepositoryProvider);
        final id = await repo.createSpoolFromSlot(
          printerId: printerId,
          amsId: amsId,
          trayId: trayId,
        );
        commands.nudgeRepublish([printerId]);
        return id;
      });

  /// Runs a multi-select operation as one bulk call, and reloads ONCE at the
  /// end — a 20-spool archive would otherwise refetch the whole inventory 20
  /// times.
  ///
  /// [perSpool] is the same operation one spool at a time, used when the server
  /// answers 404: the bulk routes arrived in 0.2.5b1 and report an unknown id in
  /// the body rather than as a status, so that 404 means the routes are not
  /// there. Everything else (a 403 from a key without `filaments:update`, a
  /// dead server) propagates — the caller words it.
  Future<BulkOutcome> _bulk(
    Iterable<int> spoolIds,
    Future<BulkOutcome> Function(InventoryRepository, List<int>) bulk,
    Future<void> Function(InventoryRepository, int) perSpool,
  ) async {
    final repo = ref.read(inventoryRepositoryProvider);
    final ids = spoolIds.toList();
    try {
      try {
        return await bulk(repo, ids);
      } on AppApiException catch (e) {
        if (e.statusCode != 404) rethrow;
        return await _perSpoolFallback(repo, ids, perSpool);
      }
    } finally {
      await _reloadAfter(repo);
    }
  }

  /// One call per spool, for a server without the bulk routes. One spool the
  /// server refuses doesn't abort the rest — the tally it builds is the same
  /// shape the bulk routes answer with, minus the detail they carry. What is
  /// not about one spool propagates as it does from [_bulk]: a 401/403 or a
  /// dead server would refuse every spool the same way, and anything else is a
  /// bug in the app that belongs in the log.
  Future<BulkOutcome> _perSpoolFallback(
    InventoryRepository repo,
    List<int> ids,
    Future<void> Function(InventoryRepository, int) action,
  ) async {
    var ok = 0;
    var failed = 0;
    for (final id in ids) {
      try {
        await action(repo, id);
        ok++;
      } on ApiException {
        failed++;
      }
    }
    return BulkOutcome(ok: ok, failed: failed);
  }

  /// Applies one partial edit to every selected spool. There is no per-spool
  /// fallback worth having here: replaying a 14-field patch as N PATCHes on a
  /// server that never offered mass edit would be a different feature, so an
  /// older server surfaces the 404 and the UI says the server cannot do it.
  ///
  /// [addSuppliers] has no bulk route at all: it is one replace per spool, of
  /// that spool's own list merged with these ([mergeSupplierLinks]). A spool
  /// whose list the shelf never received is counted failed rather than
  /// written, since a replace from nothing would wipe what it has.
  Future<BulkOutcome> bulkUpdateSpools(
    Iterable<int> ids,
    SpoolBulkPatch patch, {
    List<SpoolSupplierLink> addSuppliers = const [],
  }) async {
    final repo = ref.read(inventoryRepositoryProvider);
    final linkWriter = ref.read(suppliersRepositoryProvider);
    final current = {
      for (final s in state.value?.spools ?? const <Spool>[]) s.id: s.suppliers,
    };
    try {
      final patched = patch.isEmpty
          ? null
          : await repo.bulkUpdate(ids.toList(), patch);
      if (addSuppliers.isEmpty) return patched ?? BulkOutcome.empty;

      // Counted per spool, not per write: a spool is done only when every
      // write to it landed, and one the patch already failed gets no replace.
      final failedIds = {...?patched?.notFound, ...?patched?.errorIds};
      var succeeded = 0;
      AppApiException? lastRefusal;
      for (final id in ids.where((id) => !failedIds.contains(id))) {
        final existing = current[id];
        if (existing == null) {
          failedIds.add(id);
          continue;
        }
        try {
          await linkWriter.saveSpoolLinks(
            id,
            mergeSupplierLinks(existing, addSuppliers),
            backend: await repo.backend(),
          );
          succeeded++;
        } on AppApiException catch (e) {
          failedIds.add(id);
          lastRefusal = e;
        } on Object {
          failedIds.add(id);
        }
      }
      // Nothing landed at all: the refusal is the answer, and the sheet stays
      // open to word it. Once the patch did land the sheet must close on a
      // tally, or a dismissed error reads as "nothing changed" — and the patch
      // needs the same permission as the replace, so a 403 cannot follow it.
      if (patched == null && lastRefusal != null && succeeded == 0) {
        throw lastRefusal;
      }
      final failed = ids.where(failedIds.contains).length;
      return BulkOutcome(
        ok: ids.length - failed,
        failed: failed,
        notFound: patched?.notFound ?? const [],
      );
    } finally {
      await _reloadAfter(repo);
    }
  }

  Future<BulkOutcome> archiveSpools(Iterable<int> ids) => _bulk(
    ids,
    (repo, ids) => repo.bulkArchive(ids),
    (repo, id) => repo.archiveSpool(id),
  );

  Future<BulkOutcome> restoreSpools(Iterable<int> ids) => _bulk(
    ids,
    (repo, ids) => repo.bulkRestore(ids),
    (repo, id) => repo.restoreSpool(id),
  );

  Future<BulkOutcome> deleteSpools(Iterable<int> ids) => _bulk(
    ids,
    (repo, ids) => repo.bulkDelete(ids),
    (repo, id) => repo.deleteSpool(id),
  );

  Future<BulkOutcome> resetUsageMany(Iterable<int> ids) => _bulk(
    ids,
    (repo, ids) => repo.bulkResetUsage(ids),
    (repo, id) => repo.resetUsage(id),
  );
}

/// [AssignedSpools.fillOf]'s answer.
typedef TrayFill = ({int? percent, double? grams, Spool? spool});

class AssignedSpools {
  const AssignedSpools(
    this.printerId,
    this._byKey,
    this._byExtruder, [
    this._tagShelf,
    this._spoolmanSlots = const {},
    this._builtInSlots = const {},
  ]);

  /// Empty resolver (inventory not loaded / error) — enriches nothing.
  static const empty = AssignedSpools(-1, {}, {});

  final int printerId;

  /// Key `amsId * 1000 + trayId` → spool (AMS unit slots).
  final Map<int, Spool> _byKey;

  /// Extruder (1=left, 0=right) → external spool.
  final Map<int, Spool> _byExtruder;

  /// Spool in an AMS unit slot (`amsId` = unit id, `trayId` = tray number in unit).
  /// Null if nothing is assigned.
  Spool? forAmsSlot(int amsId, int trayId) => _byKey[amsId * 1000 + trayId];

  /// External spool feeding a given extruder (1=left, 0=right).
  Spool? forExtruder(int? extruder) =>
      extruder == null ? null : _byExtruder[extruder];

  /// The shelf to match tags against — set only in Spoolman mode, where the
  /// server binds a tagged spool by its tag rather than by slot.
  final InventoryState? _tagShelf;

  /// Whether [tray]'s spool is bound by its RFID tag rather than by a slot
  /// assignment. In Spoolman mode bambuddy links a tagged spool on its own at
  /// every AMS sync (`spoolman.py::sync_ams_tray`) and charges usage to it
  /// before any slot assignment (`spoolman_tracking.py`); the web offers no
  /// assign or unassign on such a slot (`isBambuLabSpool` in PrintersPage).
  bool tagBinds(AmsTray tray) =>
      _tagShelf != null &&
      (_read(normalizeTrayUuid(tray.trayUuid)) != null ||
          _read(normalizeTagUid(tray.tagUid)) != null);

  /// The spool [tray]'s tag is bound to, if [tagBinds] and the server has one:
  /// looked up as the web does, in `/spoolman/spools/linked` by the first tag
  /// present, so an archived spool still carrying the tag binds nothing.
  Spool? boundByTag(AmsTray tray) {
    final shelf = _tagShelf;
    if (shelf == null || !tagBinds(tray)) return null;
    final tag = _nonEmpty(tray.trayUuid) ?? _nonEmpty(tray.tagUid);
    final linked = tag == null ? null : shelf.linkedTags[tag.toUpperCase()];
    return linked == null
        ? null
        : shelf.spools.firstWhereOrNull((s) => s.id == linked.id);
  }

  // An unread tag arrives as zeros, which still normalises to digits.
  static String? _read(String id) => id.contains(RegExp('[^0]')) ? id : null;

  /// Raw `ams_id`/`tray_id` → spool, as the web matches its rows: Spoolman's
  /// slot ledger (Spoolman mode only) and the built-in inventory's.
  final Map<int, Spool> _spoolmanSlots;
  final Map<int, Spool> _builtInSlots;

  static int slotKey(int amsId, int trayId) => amsId * 1000 + trayId;

  /// The built-in inventory's spool in a slot — for the external holder
  /// [amsId] 255 and the side as [trayId].
  Spool? builtInAt(int amsId, int trayId) =>
      _builtInSlots[slotKey(amsId, trayId)];

  /// Whether a spool is assigned to the slot: the web's
  /// `rackExternalAssigned`, an inventory assignment or, in Spoolman mode, a
  /// slot assignment.
  bool assignedAt(int amsId, int trayId) =>
      (_tagShelf != null ? _spoolmanSlots : _builtInSlots).containsKey(
        slotKey(amsId, trayId),
      );

  /// The fill a slot shows, the grams left on the spool it was read from and
  /// that spool — both null when the AMS's own reading won. A linked spool
  /// off the shelf still has its grams, from the linked map. The web's chain branch for branch
  /// (`PrintersPage.tsx`, ~5532 for an AMS slot, ~6299 for the holder): the
  /// Spoolman spool linked by the tray's tag, the Spoolman spool assigned to
  /// the slot, the built-in inventory's spool, the AMS. For the external
  /// holder [amsId] is 255 and [trayId] the side.
  TrayFill fillOf(
    AmsTray tray, {
    required int amsId,
    required int trayId,
    String? serial,
  }) {
    final shelf = _tagShelf;
    if (shelf != null) {
      final linked = _linked(shelf, tray, amsId, trayId, serial);
      final remaining = linked?.remaining;
      final net = linked?.filament;
      // `getSpoolmanFillLevel`: no remaining weight (0 included) or no net
      // weight reads as no answer.
      if (linked != null &&
          remaining != null &&
          remaining != 0 &&
          net != null &&
          net > 0) {
        return (
          percent: min(100, _jsRound(remaining / net * 100)),
          grams: remaining,
          spool: shelf.spools.firstWhereOrNull((s) => s.id == linked.id),
        );
      }
      // The web's Spoolman list leaves archived spools out.
      final slot = _spoolmanSlots[slotKey(amsId, trayId)];
      if (slot != null && !slot.isArchived && slot.labelWeight > 0) {
        return (
          percent: _percentOf(slot),
          grams: slot.remainingWeight,
          spool: slot,
        );
      }
    }
    final remain = tray.remain;
    final ams =
        _nonEmpty(tray.trayType) != null && remain != null && remain >= 0
        ? remain
        : null;
    final builtIn = builtInAt(amsId, trayId);
    if (builtIn != null && builtIn.labelWeight > 0) {
      final percent = _percentOf(builtIn);
      // Read as empty while the AMS still sees filament: a stale
      // `weight_used`, and the AMS wins (#676).
      if (percent != 0 || (ams ?? 0) <= 0) {
        return (
          percent: percent,
          grams: builtIn.remainingWeight,
          spool: builtIn,
        );
      }
    }
    return (percent: ams, grams: null, spool: null);
  }

  /// The spool a slot is named after: the one [fillOf] read its grams from —
  /// none when that is a linked spool off the shelf, never a different one —
  /// so the name and the grams always describe one spool. Without grams,
  /// [fillOf]'s chain without its weight conditions, so a spool whose weight
  /// is unknown still names the slot.
  Spool? spoolOf(
    AmsTray tray, {
    required int amsId,
    required int trayId,
    String? serial,
  }) {
    final fill = fillOf(tray, amsId: amsId, trayId: trayId, serial: serial);
    return fill.grams != null
        ? fill.spool
        : _unweighed(tray, amsId, trayId, serial);
  }

  Spool? _unweighed(AmsTray tray, int amsId, int trayId, String? serial) {
    final shelf = _tagShelf;
    if (shelf != null) {
      final linked = _linked(shelf, tray, amsId, trayId, serial);
      final byTag = linked == null
          ? null
          : shelf.spools.firstWhereOrNull((s) => s.id == linked.id);
      if (byTag != null) return byTag;
      final slot = _spoolmanSlots[slotKey(amsId, trayId)];
      if (slot != null && !slot.isArchived) return slot;
    }
    return builtInAt(amsId, trayId);
  }

  /// `tray_uuid || tag_uid || fallback`: only the first one present is looked
  /// up, as the web keys its linked map by a single tag.
  static LinkedSpool? _linked(
    InventoryState shelf,
    AmsTray tray,
    int amsId,
    int trayId,
    String? serial,
  ) {
    final tag =
        _nonEmpty(tray.trayUuid) ??
        _nonEmpty(tray.tagUid) ??
        fallbackSpoolTag(serial, amsId, trayId);
    return tag == null ? null : shelf.linkedTags[tag.toUpperCase()];
  }

  static int _percentOf(Spool s) =>
      _jsRound(max(0, s.labelWeight - s.weightUsed) / s.labelWeight * 100);

  /// `Math.round`: halves go up, so -1.5 is -1 where Dart's `round` says -2.
  /// Only a linked spool can go negative (Spoolman's remaining weight is not
  /// clamped), and the web shows that number as it is.
  static int _jsRound(double x) => (x + 0.5).floor();

  static String? _nonEmpty(String? s) => (s?.isEmpty ?? true) ? null : s;

  bool get isEmpty => _byKey.isEmpty && _byExtruder.isEmpty;
}

/// Assignment resolver for one printer (by `printerId`). Reads `inventoryProvider`
/// (shares the same fetch as the Filaments tab); degrades to empty if inventory
/// hasn't loaded or failed — dashboard works without it.
final assignedSpoolsProvider = Provider.autoDispose.family<AssignedSpools, int>(
  (ref, printerId) {
    final inv = ref.watch(inventoryProvider).value;
    if (inv == null) return AssignedSpools.empty;
    final spoolman =
        ref.watch(inventoryBackendProvider).value == InventoryBackend.spoolman;
    final spoolById = {for (final s in inv.spools) s.id: s};
    final byKey = <int, Spool>{};
    final byExtruder = <int, Spool>{};
    final bySlot = <int, Spool>{};
    for (final a in inv.assignments) {
      if (a.printerId != printerId) continue;
      final spool = spoolById[a.spoolId] ?? a.spool;
      if (spool == null) continue;
      bySlot[AssignedSpools.slotKey(a.amsId, a.trayId)] = spool;
      if (a.isExternalSpool) {
        final ext = a.extruder;
        if (ext != null) byExtruder[ext] = spool;
      } else {
        byKey[a.amsId * 1000 + a.trayId] = spool;
      }
    }
    final builtIn = spoolman
        ? {
            for (final a in inv.builtInSlots)
              if (a.printerId == printerId && a.spool != null)
                AssignedSpools.slotKey(a.amsId, a.trayId): a.spool!,
          }
        : bySlot;
    return AssignedSpools(
      printerId,
      byKey,
      byExtruder,
      spoolman ? inv : null,
      spoolman ? bySlot : const {},
      builtIn,
    );
  },
);

/// Filament consumed since the counters were last reset, over the whole shelf.
///
/// Archived spools are counted in — it is a running total, and dropping what
/// they consumed makes the number fall for no visible reason (server #1390).
///
/// A provider rather than a sum in the list header, which rebuilds on every
/// search keystroke; this way the shelf is walked again only when it changes.
final inventoryConsumedTotalProvider = Provider.autoDispose<double>((ref) {
  final spools = ref.watch(inventoryProvider).value?.spools ?? const [];
  var total = 0.0;
  for (final spool in spools) {
    total += spool.consumedWeight;
  }
  return total;
});

/// Search text (material/brand/color/location). Filtered client-side in the view.
final inventoryQueryProvider = StateProvider.autoDispose<String>((_) => '');

/// What the spool list is ordered by. [standard] is the order
/// [InventoryNotifier] loads it in, and has no direction.
enum InventorySort { standard, usage, added, price, lastDried, id }

/// [spools] reordered by [sort]. Stable, so ties keep the standard order, and
/// a spool without a price, an added date or a drying goes last in either
/// direction — "unknown" is not the cheapest, the oldest nor the driest.
List<Spool> sortSpools(
  List<Spool> spools,
  InventorySort sort, {
  required bool descending,
}) {
  int nullsLast(Comparable<Object>? a, Comparable<Object>? b) {
    if (a == null || b == null) return a == null ? (b == null ? 0 : 1) : -1;
    return descending ? b.compareTo(a) : a.compareTo(b);
  }

  final int Function(Spool, Spool)? compare = switch (sort) {
    InventorySort.standard => null,
    InventorySort.usage => (a, b) => nullsLast(a.weightUsed, b.weightUsed),
    InventorySort.added => (a, b) => nullsLast(a.createdAt, b.createdAt),
    InventorySort.price => (a, b) => nullsLast(a.costPerKg, b.costPerKg),
    InventorySort.lastDried => (a, b) => nullsLast(
      a.lastDriedAt,
      b.lastDriedAt,
    ),
    InventorySort.id => (a, b) => nullsLast(a.id, b.id),
  };
  if (compare == null) return spools;
  // `List.sort` is not stable; ties must keep the standard order.
  final sorted = [...spools];
  mergeSort(sorted, compare: compare);
  return sorted;
}

/// Set of inventory filters (apart from search) — chosen in the filter sheet.
/// All applied client-side on the full spool list. Defaults: active only, no limits.
/// Empty sets = "all". [sort] and [descending] are a view preference, not a
/// filter, so they are left out of [activeCount] and survive "clear all".
class InventoryFilters {
  const InventoryFilters({
    this.showArchived = false,
    this.lowStockOnly = false,
    this.materials = const {},
    this.brands = const {},
    this.locations = const {},
    this.materialNumbers = const {},
    this.suppliers = const {},
    this.sort = InventorySort.standard,
    this.descending = true,
  });

  /// false → active only (default); true → archived only.
  final bool showArchived;
  final bool lowStockOnly;
  final Set<String> materials;
  final Set<String> brands;
  final Set<String> locations;

  /// Material numbers (#2870), matched exactly: the server trims them, so a
  /// chip built from one spool matches every other spool of that product.
  final Set<String> materialNumbers;

  /// Supplier ids; a spool matches on any assignment, the purchase source or
  /// an alternative — "what can I get from this shop". Ids, not names: a
  /// rename reaches the links only with the next reload.
  final Set<int> suppliers;
  final InventorySort sort;
  final bool descending;

  /// Count of non-default filters — for badge on filter button.
  int get activeCount =>
      (showArchived ? 1 : 0) +
      (lowStockOnly ? 1 : 0) +
      (materials.isNotEmpty ? 1 : 0) +
      (brands.isNotEmpty ? 1 : 0) +
      (locations.isNotEmpty ? 1 : 0) +
      (materialNumbers.isNotEmpty ? 1 : 0) +
      (suppliers.isNotEmpty ? 1 : 0);

  /// Every filter back to its default, the sort left as it was.
  InventoryFilters cleared() =>
      InventoryFilters(sort: sort, descending: descending);

  InventoryFilters copyWith({
    bool? showArchived,
    bool? lowStockOnly,
    Set<String>? materials,
    Set<String>? brands,
    Set<String>? locations,
    Set<String>? materialNumbers,
    Set<int>? suppliers,
    InventorySort? sort,
    bool? descending,
  }) => InventoryFilters(
    showArchived: showArchived ?? this.showArchived,
    lowStockOnly: lowStockOnly ?? this.lowStockOnly,
    materials: materials ?? this.materials,
    brands: brands ?? this.brands,
    locations: locations ?? this.locations,
    materialNumbers: materialNumbers ?? this.materialNumbers,
    suppliers: suppliers ?? this.suppliers,
    sort: sort ?? this.sort,
    descending: descending ?? this.descending,
  );
}

final inventoryFiltersProvider = StateProvider.autoDispose<InventoryFilters>(
  (_) => const InventoryFilters(),
);

/// Whether the list folds identical spools into one row; a choice of the device.
final groupSpoolsProvider = NotifierProvider<GroupSpoolsNotifier, bool>(
  GroupSpoolsNotifier.new,
);

class GroupSpoolsNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(settingsRepositoryProvider).loadGroupSpools();

  Future<void> toggle() {
    state = !state;
    return ref.read(settingsRepositoryProvider).saveGroupSpools(state);
  }
}

/// Spool usage history — loaded on demand in details (family by id).
final spoolUsageProvider = FutureProvider.autoDispose
    .family<List<SpoolUsageEntry>, int>(
      (ref, spoolId) =>
          ref.watch(inventoryRepositoryProvider).fetchUsage(spoolId),
    );

/// Spool form reference data (Phase 2). Loaded on form open; degrades to empty list
/// (form allows manual entry), so errors don't block spool creation. Kept briefly
/// after close (`keepAlive`) so reopening doesn't fetch again.
final coreWeightsProvider = FutureProvider.autoDispose<List<CoreWeightEntry>>((
  ref,
) async {
  ref.keepForServer();
  try {
    return await ref.watch(inventoryRepositoryProvider).fetchCoreWeights();
  } on Object {
    return const [];
  }
});

final colorCatalogProvider = FutureProvider.autoDispose<List<ColorEntry>>((
  ref,
) async {
  ref.keepForServer();
  try {
    return await ref.watch(inventoryRepositoryProvider).fetchColors();
  } on Object {
    return const [];
  }
});

final filamentPresetsProvider =
    FutureProvider.autoDispose<List<FilamentPreset>>((ref) async {
      ref.keepForServer();
      try {
        return await ref
            .watch(inventoryRepositoryProvider)
            .fetchFilamentPresets();
      } on Object {
        return const [];
      }
    });

/// The printer models the fleet actually has, spelled exactly as the server
/// reports them.
///
/// **Not** `ownedPrinterCodesProvider`, which upper-cases the same field: that
/// one narrows a preset list by name, where case cannot matter, while this is
/// the key the server matches an override on by plain string equality
/// (`spool_filament_preset.py::_pick`) — a case-folded key writes a row nothing
/// resolves to. Two readers on purpose, neither safe to point at the other.
///
/// Sorted for a stable order in the spool form; a printer that reported no model
/// is left out, having nothing to key a row by.
final printerModelsProvider = FutureProvider.autoDispose<List<String>>((
  ref,
) async {
  final printers = await ref.watch(printersRepositoryProvider).fetchPrinters();
  final models = <String>{
    for (final p in printers)
      if ((p.model?.trim() ?? '').isNotEmpty) p.model!.trim(),
  }.toList()..sort();
  return models;
});

/// Whether this server has the per-model preset routes.
final presetOverridesSupportedProvider = capabilityGate(
  (ref) => ref.watch(inventoryRepositoryProvider).presetOverridesCapability,
);

/// Every saved profile default, read when the settings screen opens. Errors are
/// shown, not swallowed: the list is the whole of that screen.
final profileDefaultsProvider =
    FutureProvider.autoDispose<List<ProfileDefault>>(
      (ref) => ref.watch(profileDefaultsRepositoryProvider).list(),
    );

/// One spool's per-printer-model preset overrides, as stored right now.
///
/// Errors are NOT swallowed here, unlike the other reference data above: the
/// route replaces the whole list, so a form that opened on a failed read and
/// saved anyway would delete overrides the user never saw. The form reads the
/// error state and keeps its section read-only when it is set.
final spoolPresetOverridesProvider = FutureProvider.autoDispose
    .family<List<SpoolPresetOverride>, int>((ref, spoolId) async {
      // Loading while the gate is unanswered, never `[]`: the form seeds its
      // editable copy once, and a save replaces the whole list on the server.
      final supported = ref.watch(presetOverridesSupportedProvider);
      if (supported.hasError) {
        return Future.error(supported.error!, supported.stackTrace);
      }
      if (!supported.hasValue) {
        return Completer<List<SpoolPresetOverride>>().future;
      }
      if (!supported.requireValue) return const [];
      return ref
          .watch(inventoryRepositoryProvider)
          .fetchPresetOverrides(spoolId);
    });

/// The supplier master list. Empty until the gate says yes, and empty on a
/// failed read too: it only feeds pickers and the management sheet, while the
/// assignments a spool form writes back come from the spool itself.
final supplierListProvider = FutureProvider.autoDispose<List<Supplier>>((
  ref,
) async {
  if (!(ref.watch(suppliersSupportedProvider).value ?? false)) {
    return const [];
  }
  return ref.watch(suppliersRepositoryProvider).listSuppliers();
});

/// Server-side storage-location catalog (native backend). Degrades to empty on
/// error; [locationOptionsProvider] still surfaces locations used by spools.
final locationCatalogProvider = FutureProvider.autoDispose<List<StorageLocation>>(
  (ref) async {
    // No keepAlive: re-fetch on reopen so a location just created (as a side
    // effect of saving a spool with a new storage_location) shows up next time.
    try {
      return await ref.watch(inventoryRepositoryProvider).fetchLocations();
    } on Object {
      return const [];
    }
  },
);

/// One storage location and what the Home Assistant sensors bound to it read
/// right now.
class LocationClimate {
  const LocationClimate({required this.location, required this.readings});

  final StorageLocation location;

  /// The location's card-visible sensors, in the order the server sorted them.
  /// Never empty — a location with nothing to show is left out of
  /// [locationClimateProvider] entirely.
  final List<LocationSensorReading> readings;

  /// Whether any reading is outside the thresholds its binding carries.
  bool get alerting => readings.any((r) => r.alerting);
}

/// Whether the server has the location sensor routes.
final locationSensorsSupportedProvider = capabilityGate(
  (ref) => ref.watch(locationSensorsRepositoryProvider).sensorsCapability,
);

/// Live readings for every storage location that has a sensor bound to it,
/// keyed by [StorageLocation.matchKey] so a spool's free-text
/// `storage_location` can find its own.
///
/// Three requests deep at most, and only on a server that has the feature: the
/// listing says which locations are worth asking about, and locations without
/// a card-visible sensor are never asked. An error anywhere leaves the map
/// short rather than failing the screen — every surface reading it is additive.
final locationClimateProvider =
    FutureProvider.autoDispose<Map<String, LocationClimate>>((ref) async {
      // Empty until the gate says yes, then asked again: display only, and
      // nothing seeds from it (unlike the spool presets).
      final supported = ref.watch(locationSensorsSupportedProvider);
      if (!(supported.value ?? false)) return const {};
      final repo = ref.watch(locationSensorsRepositoryProvider);

      final bindings = await repo.listBindings();
      final wanted = <int>{
        for (final b in bindings)
          if (b.showOnCard) b.locationId,
      };
      if (wanted.isEmpty) return const {};

      final catalog = await ref.watch(locationCatalogProvider.future);
      final locations = [
        for (final loc in catalog)
          if (wanted.contains(loc.id) && loc.name.isNotEmpty) loc,
      ];
      final readings = await Future.wait(
        locations.map((loc) => repo.readings(loc.id)),
      );

      return {
        for (final (i, loc) in locations.indexed)
          if (readings[i].isNotEmpty)
            loc.matchKey: LocationClimate(location: loc, readings: readings[i]),
      };
    });

/// The climate of the location a spool is put away in, or null when the spool
/// has no location, the location has no sensor, or the server has none of this.
LocationClimate? climateOfSpool(
  Map<String, LocationClimate> climates,
  Spool spool,
) {
  final name = spool.storageLocation?.trim().toLowerCase();
  if (name == null || name.isEmpty) return null;
  return climates[name];
}

/// Options for the spool "location" picker: server catalog ∪ locations already
/// used by existing spools. Sorted, unique. Mirrors bambuddy's choose-or-add
/// UX — the picker also keeps free text, and the backend auto-creates the
/// catalog entry from `storage_location` on save.
final locationOptionsProvider = Provider.autoDispose<List<String>>((ref) {
  final catalog = ref.watch(locationCatalogProvider).value ?? const [];
  final spools = ref.watch(inventoryProvider).value?.spools ?? const [];
  return sortedDistinct([
    for (final l in catalog) l.name,
    for (final s in spools) s.storageLocation,
  ]);
});

/// A form's suggestions: trimmed, blanks dropped, each once, in plain `sort`
/// order (capitals before lower case).
List<String> sortedDistinct(Iterable<String?> values) => {
  for (final v in values)
    if (v?.trim() case final t? when t.isNotEmpty) t,
}.toList()..sort();

/// Material dropdown options: fixed popular ones + materials from catalog profiles
/// and existing spools (preserved user values). Sorted, unique.
const _commonMaterials = [
  'PLA',
  'PETG',
  'ABS',
  'ASA',
  'TPU',
  'PA',
  'PC',
  'PVA',
  'HIPS',
  'PET',
  'PP',
];

/// Common filament subtypes/variants (Subtype field in bambuddy).
const _commonSubtypes = [
  'Basic',
  'Matte',
  'Silk',
  'Tough',
  'Translucent',
  'Glow',
  'Marble',
  'Metal',
  'Wood',
  'CF',
  'GF',
  'Sparkle',
  'Gradient',
];

final materialOptionsProvider = Provider.autoDispose<List<String>>((ref) {
  final presets = ref.watch(filamentPresetsProvider).value ?? const [];
  final spools = ref.watch(inventoryProvider).value?.spools ?? const [];
  final set = <String>{
    ..._commonMaterials,
    for (final p in presets)
      if (p.type.trim().isNotEmpty) p.type.trim(),
    for (final s in spools) s.material,
  };
  final list = set.toList()..sort();
  return list;
});

final brandOptionsProvider = Provider.autoDispose<List<String>>((ref) {
  final presets = ref.watch(filamentPresetsProvider).value ?? const [];
  final spools = ref.watch(inventoryProvider).value?.spools ?? const [];
  return sortedDistinct([
    for (final p in presets) p.brand,
    for (final s in spools) s.brand,
  ]);
});

/// Material numbers already in use, for the form's suggestions.
final materialNumberOptionsProvider = Provider.autoDispose<List<String>>((ref) {
  final spools = ref.watch(inventoryProvider).value?.spools ?? const [];
  final list = <String>{
    for (final s in spools)
      if (s.materialNumber != null) s.materialNumber!,
  }.toList()..sort();
  return list;
});

final subtypeOptionsProvider = Provider.autoDispose<List<String>>((ref) {
  final spools = ref.watch(inventoryProvider).value?.spools ?? const [];
  return sortedDistinct([
    ..._commonSubtypes,
    for (final s in spools) s.subtype,
  ]);
});

/// The 3D Filament Profiles filament a spool is linked to (#2981); null for
/// none, and on a server without links.
final threedfpSpoolLinkProvider = FutureProvider.autoDispose.family<int?, int>((
  ref,
  spoolId,
) async {
  final inventory = ref.watch(inventoryRepositoryProvider);
  final threedfp = ref.watch(threedfpRepositoryProvider);
  final link = await threedfp.spoolLink(
    spoolman: await inventory.backend() == InventoryBackend.spoolman,
    spoolId: spoolId,
  );
  return link?.filamentId;
});
