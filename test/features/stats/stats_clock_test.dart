import 'package:bambuddy_mobile/core/models/archive_stats.dart';
import 'package:bambuddy_mobile/core/models/failure_analysis.dart';
import 'package:bambuddy_mobile/data/stats_repository.dart';
import 'package:bambuddy_mobile/features/stats/stats_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

/// Records the windows the stats providers ask for.
class _Repo extends StatsRepository {
  _Repo() : super(Dio());

  final stats = <(DateTime?, DateTime?)>[];
  final failures = <(DateTime?, DateTime?)>[];

  @override
  Future<ArchiveStats> fetch({
    DateTime? from,
    DateTime? to,
    int? createdById,
  }) async {
    stats.add((from, to));
    return const ArchiveStats();
  }

  @override
  Future<FailureAnalysis> fetchFailures({
    int? days,
    DateTime? from,
    DateTime? to,
    int? createdById,
  }) async {
    failures.add((from, to));
    return const FailureAnalysis();
  }
}

void main() {
  // The clock is pinned to a day nowhere near the real one, so a provider that
  // reads the wall clock asks for a different window.
  final pinned = DateTime(2031, 3, 15, 23, 50);

  Future<(ProviderContainer, _Repo)> container() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = _Repo();
    final c = ProviderContainer(
      retry: neverRetry,
      overrides: [
        noServerProfileOverride,
        sharedPreferencesProvider.overrideWithValue(prefs),
        statsRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(c.dispose);
    return (c, repo);
  }

  test('a relative range counts back from the clock\'s today', () async {
    final (c, repo) = await container();
    c.read(statsFilterProvider.notifier).setRange(StatsRange.last7Days);

    await withClock(Clock.fixed(pinned), () async {
      await c.read(statsProvider.future);
    });

    expect(repo.stats.single, (DateTime(2031, 3, 9), DateTime(2031, 3, 15)));
  });

  test('this year starts on the clock\'s 1 January', () async {
    final (c, repo) = await container();
    c.read(statsFilterProvider.notifier).setRange(StatsRange.thisYear);

    await withClock(Clock.fixed(pinned), () async {
      await c.read(statsProvider.future);
    });

    expect(repo.stats.single, (DateTime(2031), DateTime(2031, 3, 15)));
  });

  test('all-time failures bank up to the clock\'s yesterday and ask for its '
      'today separately', () async {
    final (c, repo) = await container();

    await withClock(Clock.fixed(pinned), () async {
      await c.read(failureAnalysisProvider.future);
    });

    expect(repo.failures, [
      (DateTime(2000), DateTime(2031, 3, 14)),
      (DateTime(2031, 3, 15), DateTime(2031, 3, 15)),
    ]);
  });
}
