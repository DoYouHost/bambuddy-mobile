import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exceptions.dart';
import '../../core/models/archive_slim.dart';
import '../../core/models/archive_stats.dart';
import '../../core/models/failure_analysis.dart';
import '../../core/models/inventory.dart' show MaterialNumberStats;
import '../../core/models/supplier.dart';
import '../../data/failure_analysis_cache.dart';
import '../../data/inventory_source.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import 'stats_computed.dart';
import '../../core/models/value_equality.dart';

/// Active time range label — shared by AppBar and widget captions.
String statsRangeLabel(AppLocalizations l10n, StatsRange range) =>
    switch (range) {
      StatsRange.allTime => l10n.statsRangeAllTime,
      StatsRange.last7Days => l10n.statsRangeLast7Days,
      StatsRange.last30Days => l10n.statsRangeLast30Days,
      StatsRange.last90Days => l10n.statsRangeLast90Days,
      StatsRange.thisYear => l10n.statsRangeThisYear,
      StatsRange.custom => l10n.statsRangeCustom,
    };

/// Predefined time ranges for stats (equivalent of web "All Time" dropdown).
/// [custom] uses explicit [StatsFilter.from]/[StatsFilter.to].
enum StatsRange { allTime, last7Days, last30Days, last90Days, thisYear, custom }

/// Stats filter: time range (+ optional explicit dates for [StatsRange.custom]).
@immutable
class StatsFilter with ValueEquality {
  const StatsFilter({
    this.range = StatsRange.allTime,
    this.from,
    this.to,
    this.createdById,
  });

  final StatsRange range;
  final DateTime? from;
  final DateTime? to;

  /// Print creator filter — `null` = all users (no filter sent), `-1` = no
  /// assigned user (system/unauthenticated), positive = specific user id.
  final int? createdById;

  StatsFilter copyWith({StatsRange? range, DateTime? from, DateTime? to}) =>
      StatsFilter(
        range: range ?? this.range,
        from: from ?? this.from,
        to: to ?? this.to,
        createdById: createdById,
      );

  @override
  List<Object?> get props => [range, from, to, createdById];
}

/// Active stats filter. Changing value reloads [statsProvider].
final statsFilterProvider = NotifierProvider<StatsFilterNotifier, StatsFilter>(
  StatsFilterNotifier.new,
);

class StatsFilterNotifier extends Notifier<StatsFilter> {
  @override
  StatsFilter build() => const StatsFilter();

  void setRange(StatsRange range) {
    if (range == StatsRange.custom) return; // custom uses setCustom
    state = StatsFilter(range: range, createdById: state.createdById);
  }

  void setCustom(DateTime from, DateTime to) {
    state = StatsFilter(
      range: StatsRange.custom,
      from: from,
      to: to,
      createdById: state.createdById,
    );
  }

  /// `null` = All Users, `-1` = No User (System), positive = specific user id.
  void setCreatedById(int? createdById) {
    state = StatsFilter(
      range: state.range,
      from: state.from,
      to: state.to,
      createdById: createdById,
    );
  }
}

/// Fetched statistics for active [statsFilterProvider]. We compute `from`/`to`
/// dates from chosen range and delegate to repository. Relative dates anchored to
/// `now` computed once per build (no clock in state).
final statsProvider =
    AsyncNotifierProvider.autoDispose<StatsNotifier, ArchiveStats>(
      StatsNotifier.new,
    );

class StatsNotifier extends AsyncNotifier<ArchiveStats> {
  @override
  Future<ArchiveStats> build() async {
    ref.watch(serverProfileProvider);
    final filter = ref.watch(statsFilterProvider);
    final (from, to) = _resolveDates(filter);
    return ref
        .read(statsRepositoryProvider)
        .fetch(from: from, to: to, createdById: filter.createdById);
  }

  /// Pull-to-refresh: refetch for current filter.
  Future<void> refresh() async {
    final ref = this.ref;
    state = const AsyncLoading<ArchiveStats>();
    final filter = ref.read(statsFilterProvider);
    final (from, to) = _resolveDates(filter);
    final next = await AsyncValue.guard(
      () => ref
          .read(statsRepositoryProvider)
          .fetch(from: from, to: to, createdById: filter.createdById),
    );
    if (!ref.mounted) return;
    state = next;
  }

  /// Convert [StatsRange] to concrete `from`/`to`. `allTime` → both `null`
  /// (server returns all). Relative ranges computed backward from today.
  static (DateTime?, DateTime?) _resolveDates(StatsFilter f) {
    final now = clock.now();
    final today = DateTime(now.year, now.month, now.day);
    return switch (f.range) {
      StatsRange.allTime => (null, null),
      StatsRange.last7Days => (today.subtract(const Duration(days: 6)), today),
      StatsRange.last30Days => (
        today.subtract(const Duration(days: 29)),
        today,
      ),
      StatsRange.last90Days => (
        today.subtract(const Duration(days: 89)),
        today,
      ),
      StatsRange.thisYear => (DateTime(now.year), today),
      StatsRange.custom => (f.from, f.to),
    };
  }
}

/// The current name of every printer the server still has, `printer_id →
/// name`. Config only (no statuses) — cheap.
///
/// Live names only: what to do when the live list cannot name an id is a
/// question with one answer, and it is [printerLabelsProvider] that gives it.
/// This used to merge in the recorded names itself as well, which meant the
/// same merge was written twice and the two spellings had already drifted —
/// only the one below drops a blank name.
///
/// Errors are not caught: a key that may read archives but not `/printers`
/// leaves this in its error state, and the merge below reads it through
/// `value`, so the labels fall back to what the print log recorded.
final livePrinterNamesProvider = FutureProvider.autoDispose<Map<int, String>>((
  ref,
) async {
  final printers = await ref.watch(printersRepositoryProvider).fetchPrinters();
  return {for (final printer in printers) printer.id: printer.name};
});

/// Labels for the per-printer breakdowns: the live printer's current name
/// first, so a rename shows up straight away, and behind it the name the
/// server's print log last recorded for that id. Only the second one can name
/// a printer that has since been deleted — the live list has no row for it,
/// which is why its history used to read as a bare `#id`.
final printerLabelsProvider = Provider.autoDispose<Map<int, String>>((ref) {
  final live = ref.watch(livePrinterNamesProvider).value ?? const {};
  final recorded = ref.watch(statsProvider).value?.printerNames ?? const {};
  final labels = <int, String>{};

  // A blank name is dropped rather than stored, on both sides. Two reasons it
  // has to be a filter and not a merge: `PrinterUpdate.name` carries no
  // `min_length` server-side and the PATCH route assigns it unchecked, so a
  // printer really can end up nameless; and the row's `#id` fallback keys on
  // the label being *absent*, which an empty string is not — it would draw a
  // bar with nothing written on it. Letting a nameless live printer overwrite
  // the name its own print log recorded is the worse half of that.
  void put(int id, String name) {
    if (name.trim().isNotEmpty) labels[id] = name;
  }

  recorded.forEach((id, name) {
    final printerId = int.tryParse(id);
    if (printerId != null) put(printerId, name);
  });
  // Live last, so a rename wins over what the log recorded before it.
  live.forEach(put);
  return labels;
});

/// Slim list of all prints for active filter — source of rich stats (heatmap,
/// records, colors, usage over time, histograms).
final archiveSlimProvider = FutureProvider.autoDispose<List<ArchiveSlim>>((
  ref,
) async {
  ref.watch(serverProfileProvider);
  final filter = ref.watch(statsFilterProvider);
  final (from, to) = StatsNotifier._resolveDates(filter);
  return ref
      .read(statsRepositoryProvider)
      .fetchSlim(from: from, to: to, createdById: filter.createdById);
});

/// Users for the Stats "filter by user" picker. Empty (including on 403 —
/// no permission) hides the picker entirely; this mirrors server-side
/// gating without the app needing its own permission model.
///
/// Which identities get a non-empty answer is up to the server: the repository
/// asks `/users/slim` first and falls back to the full listing, so on 1.2.5.3+
/// the picker also appears for API-key sessions holding the Read Status scope,
/// where before it never could.
/// Stock and spend per purchase-source supplier, over the screen's date range.
///
/// Empty on a server without suppliers and in Spoolman mode: the aggregate
/// reads the built-in spool table, which Spoolman leaves empty, so it would
/// answer "nothing bought anywhere" next to an inventory that shows suppliers.
final supplierStatsProvider = FutureProvider.autoDispose<List<SupplierStats>>((
  ref,
) async {
  ref.watch(serverProfileProvider);
  if (await ref.watch(inventoryRepositoryProvider).backend() !=
      InventoryBackend.native) {
    return const [];
  }
  if (!(ref.watch(suppliersSupportedProvider).value ?? false)) {
    return const [];
  }
  final (from, to) = StatsNotifier._resolveDates(
    ref.watch(statsFilterProvider),
  );
  return ref.watch(suppliersRepositoryProvider).fetchStats(from: from, to: to);
});

/// Stock and spend per material number, over the screen's date range.
///
/// Empty on a server without the number and in Spoolman mode, for the reason
/// [supplierStatsProvider] gives: the aggregate reads the built-in spool table.
final materialNumberStatsProvider =
    FutureProvider.autoDispose<List<MaterialNumberStats>>((ref) async {
      ref.watch(serverProfileProvider);
      final repo = ref.watch(inventoryRepositoryProvider);
      if (await repo.backend() != InventoryBackend.native) return const [];
      if (!(ref.watch(materialNumberSupportedProvider).value ?? false)) {
        return const [];
      }
      final (from, to) = StatsNotifier._resolveDates(
        ref.watch(statsFilterProvider),
      );
      return repo.fetchMaterialNumberStats(from: from, to: to);
    });

final statsUsersProvider = FutureProvider.autoDispose<List<UserSummary>>((
  ref,
) async {
  ref.watch(serverProfileProvider);
  try {
    return await ref.read(statsRepositoryProvider).fetchUsers();
  } on AppApiException catch (e) {
    // Only a refusal means "this identity may not list users". Absorbing
    // everything else told the same story about a dropped connection, so a
    // server that was merely unreachable read as one that said no.
    if (e.code != AppErrorCode.forbidden) rethrow;
    return const [];
  }
});

/// Computed aggregates from slim list (pure calculation, no I/O).
///
/// Holds the aggregates of the previous list while a new one loads: `whenData`
/// would hand back a bare loading state, and the cards would vanish into a
/// spinner and be built again instead of moving to the new range.
final statsComputedProvider = Provider.autoDispose<AsyncValue<StatsComputed>>((
  ref,
) {
  final slim = ref.watch(archiveSlimProvider);
  if (slim.hasError) {
    // A load after a failure carries the failure along (a new range reloads, a
    // pull refreshes): it is a load, not the old error again.
    if (slim.isLoading) return const AsyncLoading();
    return AsyncError(slim.error!, slim.stackTrace ?? StackTrace.empty);
  }
  // Computed once per list: `select` ignores the loading flips in between.
  final computed = ref.watch(_computedOfSlimProvider);
  return computed == null ? const AsyncLoading() : AsyncData(computed);
});

final _computedOfSlimProvider = Provider.autoDispose<StatsComputed?>((ref) {
  final items = ref.watch(archiveSlimProvider.select((s) => s.value));
  return items == null ? null : StatsComputed.from(items);
});

/// Persistent failure analysis cache (on disk, SharedPreferences).
final failureAnalysisCacheProvider = Provider<FailureAnalysisCache>(
  (ref) => FailureAnalysisCache(
    ref.watch(sharedPreferencesProvider),
    // As in [apiClientProvider]: another flavor at the same address is another
    // server.
    server: ref.watch(
      serverProfileProvider.select(
        (p) => p == null ? '' : '${p.effectiveFlavor.id} ${p.baseUrl}',
      ),
    ),
  ),
);

/// Failure analysis for active filter — with cache and incremental fetch.
/// On screen entry, immediately show last cached result, then fetch missing
/// period in background and update state:
/// - "all time": bank complete days (archive is append-only) and separately
///   add today's incomplete day — server counts only narrow window instead of
///   whole archive on each entry;
/// - other ranges: full refetch (stale-while-revalidate) because window's lower
///   bound shifts over time and pure increment isn't correct.
///
/// For "all time" instead of no dates (server would guess 30 days), anchor `from`
/// in far past to cover entire archive.
final failureAnalysisProvider =
    AsyncNotifierProvider.autoDispose<FailureAnalysisNotifier, FailureAnalysis>(
      FailureAnalysisNotifier.new,
    );

class FailureAnalysisNotifier extends AsyncNotifier<FailureAnalysis> {
  @override
  Future<FailureAnalysis> build() async {
    ref.watch(serverProfileProvider);
    final filter = ref.watch(statsFilterProvider);
    final cached = ref.read(failureAnalysisCacheProvider).load(filter);
    if (cached != null) {
      // Show cache immediately; fetch fresh data in background and update.
      _refreshInBackground(filter, cached);
      return cached.analysis;
    }
    // No cache (e.g., first launch) — full fetch.
    return _fetch(filter, base: null);
  }

  void _refreshInBackground(StatsFilter filter, FailureCacheEntry base) {
    final ref = this.ref;
    Future(() async {
      // [base] is of the server and filter of then.
      if (!ref.mounted) return;
      try {
        final fresh = await _fetch(filter, base: base);
        if (ref.mounted) state = AsyncData(fresh);
      } on Object {
        // Silent — cache stays shown on screen.
      }
    });
  }

  /// Compute fresh result and update cache. For "all time" append only missing
  /// period to [base]; otherwise full fetch of entire range.
  Future<FailureAnalysis> _fetch(
    StatsFilter filter, {
    required FailureCacheEntry? base,
  }) async {
    final repo = ref.read(statsRepositoryProvider);
    final cache = ref.read(failureAnalysisCacheProvider);
    final now = clock.now();
    final today = DateTime(now.year, now.month, now.day);

    if (filter.range != StatsRange.allTime) {
      var (from, to) = StatsNotifier._resolveDates(filter);
      from ??= DateTime(2000);
      to ??= today;
      final full = await repo.fetchFailures(
        from: from,
        to: to,
        createdById: filter.createdById,
      );
      await cache.save(
        filter,
        FailureCacheEntry(analysis: full, coveredThrough: null, fetchedAt: now),
      );
      return full;
    }

    // "All time" incrementally. Cache holds aggregate of COMPLETE days
    // [2000..coveredThrough] WITHOUT today's (incomplete) day — that's always
    // fetched fresh to avoid freezing partial data in cache.
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    var banked = base?.analysis ?? const FailureAnalysis();
    final coveredThrough = base?.coveredThrough;
    final bankStart = coveredThrough == null
        ? DateTime(2000)
        : DateTime(
            coveredThrough.year,
            coveredThrough.month,
            coveredThrough.day + 1,
          );
    // Bank days that closed since last time (typically 0–1 day).
    if (!bankStart.isAfter(yesterday)) {
      final bank = await repo.fetchFailures(
        from: bankStart,
        to: yesterday,
        createdById: filter.createdById,
      );
      banked = banked.merge(bank);
      await cache.save(
        filter,
        FailureCacheEntry(
          analysis: banked,
          coveredThrough: yesterday,
          fetchedAt: now,
        ),
      );
    }
    // Today's incomplete day — separate, outside cache.
    final todayPart = await repo.fetchFailures(
      from: today,
      to: today,
      createdById: filter.createdById,
    );
    return banked.merge(todayPart);
  }
}
