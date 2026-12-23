import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/queue_settings.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/error_messages.dart';
import '../../providers.dart';
import '../common/dash_async.dart';
import 'queue_settings_providers.dart';
import 'server_settings_lock.dart';

/// The page every screen over the server's queue block shares: the app bar,
/// pull-to-refresh, the loading and error states, the lock note and the
/// "server too old" state.
///
/// [available] is the one condition that decides between the rows and
/// [EmptyStateView]: a screen offers itself only when `GET /settings` answered
/// its key (a missing key is a server predating the setting, and writing it
/// would be dropped in silence, not refused). [rows] builds what goes under the
/// lock note; the lock is passed in because it also decides what is writable.
Widget serverSettingPage(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required bool Function(QueueSettings settings) available,
  required List<Widget> Function(
    QueueSettings settings,
    ServerSettingsLock? lock,
  )
  rows,
}) {
  final l10n = AppLocalizations.of(context);
  // Null while the verdict is still being worked out. Unresolved is *not*
  // writable: defaulting to "yes" lit the controls for a second on a session
  // that would only ever get a 403 out of them, and the lock banner then
  // arrived on top of a tap the user had already made.
  final lock = ref.watch(serverSettingsLockProvider).value;

  return DashBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: dashAppBar(context, title: title),
      // The settings are fetched once per session and shared with every
      // feature gate in the app, so a change made on the web has no other way
      // in — and a failed fetch degrades to an empty map, which without this
      // left the screen blank with nothing to press.
      body: RefreshIndicator(
        onRefresh: () async {
          // The repository too, not just the settings: it carries the latch
          // a 403 closed, and that latch is what greys the form. Without a
          // fresh one, a permission granted server-side after the refusal
          // could never be picked up — the controls that would have proved
          // it are the ones being greyed. `serverSettingsLockProvider`
          // watches the repository, so it rebuilds off this and needs no
          // invalidation of its own.
          ref.invalidate(serverSettingsRepositoryProvider);
          await ref.read(serverSettingsProvider.notifier).refresh();
        },
        child: dashAsync(
          context,
          ref.watch(queueSettingsProvider),
          onRetry: () => ref.invalidate(serverSettingsProvider),
          data: (settings) => available(settings)
              ? ListView(
                  padding: screenListPadding(context),
                  children: [
                    if (lock.reason(l10n) case final reason?) ...[
                      InlineNote(
                        reason,
                        icon: Icons.lock_outline,
                        padding: const EdgeInsets.symmetric(
                          horizontal: DashSpace.xs,
                        ),
                      ),
                      const SizedBox(height: DashSpace.md),
                    ],
                    ...rows(settings, lock),
                  ],
                )
              : EmptyStateView(
                  message: l10n.queueSettingsUnavailable,
                  icon: Icons.tune,
                ),
        ),
      ),
    ),
  );
}

/// Writes one setting: optimistic on screen, reverted with the reason if the
/// server refuses it.
Future<void> writeServerSetting(
  BuildContext context,
  WidgetRef ref,
  QueueSetting setting,
  Object value,
) async {
  // Taken before the await: the screen may be gone when the answer arrives.
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  final outcome = await ref
      .read(queueSettingsProvider.notifier)
      .set(setting, value);
  if (outcome.messageFor(l10n) case final message?) messenger.snack(message);
}
