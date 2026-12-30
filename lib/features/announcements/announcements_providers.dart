import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exceptions.dart';
import '../../core/models/announcement.dart';
import '../../data/announcements_repository.dart';
import '../../providers.dart';

final announcementsProvider =
    AsyncNotifierProvider.autoDispose<AnnouncementsNotifier, AnnouncementFeed>(
      AnnouncementsNotifier.new,
    );

/// The maintainers' inbox, kept by the dashboard for the drawer's dot and
/// count. Re-read as the web's query is: every 10 minutes (the server itself
/// only goes to GitHub every few hours), when the server announces a change,
/// and on every regained contact — the web's refetch on window focus.
class AnnouncementsNotifier extends AsyncNotifier<AnnouncementFeed> {
  static const pollEvery = Duration(minutes: 10);

  @override
  Future<AnnouncementFeed> build() async {
    if (ref.watch(serverProfileProvider) == null) {
      return AnnouncementFeed.hidden;
    }
    ref.listen(announcementsChangedProvider, (_, _) => unawaited(refresh()));
    ref.listen(serverContactEpochProvider, (_, _) => unawaited(refresh()));
    final timer = Timer.periodic(pollEvery, (_) => unawaited(refresh()));
    ref.onDispose(timer.cancel);
    return ref.read(announcementsRepositoryProvider).fetch();
  }

  /// Writes started so far, and the server of each still waiting. A re-read
  /// that overlapped one may carry the server's state from before it
  /// committed, so its answer is dropped.
  int _writes = 0;
  final _writesInFlight = <AnnouncementsRepository>[];

  /// Keeps the inbox on screen while it loads; a failed re-read keeps the
  /// last one rather than dropping the entry.
  Future<void> refresh() async {
    final ref = this.ref;
    if (ref.read(serverProfileProvider) == null) return;
    final writesBefore = _writes;
    final repo = ref.read(announcementsRepositoryProvider);
    final overlapped = _writesInFlight.contains(repo);
    final next = await AsyncValue.guard(repo.fetch);
    if (!ref.mounted || overlapped || _writes != writesBefore) return;
    if (next.hasValue || !state.hasValue) state = next;
  }

  /// Read at once, here and on the server — so it is read on the web too. A
  /// failed write is rolled back and the inbox re-read, as the web's is.
  Future<void> markRead(String id) => _markRead({id});

  /// The server has no bulk route, so one write per unread message, in turn.
  Future<void> markAllRead() async {
    final feed = state.value;
    if (feed == null) return;
    await _markRead({
      for (final a in feed.items)
        if (a.unread) a.id,
    });
  }

  Future<void> _markRead(Set<String> ids) async {
    final ref = this.ref;
    final feed = state.value;
    if (feed == null || ids.isEmpty) return;
    final optimistic = feed.markedRead(ids);
    final recorded = <String>{};
    _writes++;
    final repo = ref.read(announcementsRepositoryProvider);
    _writesInFlight.add(repo);
    state = AsyncData(optimistic);
    try {
      for (final id in ids) {
        // The inbox can close between two writes, or the app move to another
        // server; there is nothing to roll back.
        if (!ref.mounted) return;
        await repo.markRead(id);
        recorded.add(id);
      }
    } catch (e) {
      if (e is! AppApiException) rethrow;
    } finally {
      _writesInFlight.remove(repo);
      if (ref.mounted && recorded.length < ids.length) {
        // Back to what it was, less what the server already took, unless
        // something newer replaced it meanwhile.
        if (identical(state.value, optimistic)) {
          state = AsyncData(feed.markedRead(recorded));
        }
        unawaited(refresh());
      }
    }
  }
}
