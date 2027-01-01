import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/kept_for_server.dart';
import '../../core/api/action_outcome.dart';
import '../../core/models/queue_settings.dart';
import '../../providers.dart';

/// The queue / preheat / keep-warm block, and the writes to it. One key per
/// write: the body is partial, and saving the whole block would rewrite rows
/// the user never touched.
final queueSettingsProvider =
    AsyncNotifierProvider.autoDispose<QueueSettingsController, QueueSettings>(
      QueueSettingsController.new,
    );

class QueueSettingsController extends AsyncNotifier<QueueSettings> {
  /// The last block the server confirmed. [state] runs ahead of it during a
  /// drag and during a write, so a revert cannot read the value off [state].
  ///
  /// Refreshed from the **reply to the write**, not only from [build]: two
  /// writes can be in flight at once, and a `_confirmed` frozen at the first
  /// one's start reverts the second one's neighbour along with it.
  QueueSettings? _confirmed;

  @override
  Future<QueueSettings> build() async {
    ref.keepForServer();
    final settings = QueueSettings.fromSettings(
      await ref.watch(serverSettingsProvider.future),
    );
    _confirmed = settings;
    return settings;
  }

  /// Shows [value] without writing it, for a thumb that is still moving: a
  /// request per pixel is not a save.
  void preview(QueueSetting setting, Object value) {
    if (state.value case final current?) {
      state = AsyncValue.data(current.withValue(setting, value));
    }
  }

  /// Writes one setting, optimistically. A refusal puts the row back rather
  /// than leaving it reading "on" against a server where it is off; a success
  /// re-reads the map, which `require_plate_clear` and other gates derive from.
  Future<ActionOutcome> set(QueueSetting setting, Object value) async {
    final confirmed = _confirmed;
    if (confirmed == null || !confirmed.known.contains(setting)) {
      return ActionOutcome.ok;
    }
    preview(setting, value);
    // Read now: the answer is adopted after a request, when this controller may
    // be gone, and the server's word still belongs in the shared settings.
    final serverSettings = ref.read(serverSettingsProvider.notifier);
    final repo = ref.read(serverSettingsRepositoryProvider);
    bool sameServer() =>
        ref.mounted &&
        repo.sameServerAs(ref.read(serverSettingsRepositoryProvider));
    final outcome = await runAction(() async {
      final fresh = await repo.update(QueueSettings.patch(setting, value));
      // The route answers with the whole of AppSettings, so this is the
      // server's own word on every row, including one a concurrent write
      // just changed. Handed straight to the provider the rest of the app
      // reads: asking again would be a second request that can only agree —
      // or fail, and drop every feature gate to nothing after a save that
      // worked.
      if (sameServer()) _confirmed = QueueSettings.fromSettings(fresh);
      serverSettings.adopt(fresh, from: repo);
    }, logId: 'queue_settings.${setting.key}');
    if (!outcome.isOk) {
      // Only this row goes back. Reverting the whole block would undo a
      // neighbouring write that succeeded while this one was in flight.
      // What to put back is read now, from the block the server last confirmed
      // rather than from [state], which a drag has already moved — and not at
      // the start of the write: a second write to the same row may have been
      // confirmed meanwhile, and its value is the one the server holds.
      final previous = _confirmed?.values[setting];
      final current = sameServer() ? state.value : null;
      if (previous != null && current != null) {
        state = AsyncValue.data(current.withValue(setting, previous));
      }
    }
    return outcome;
  }
}
