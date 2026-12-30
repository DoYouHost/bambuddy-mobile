import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/action_outcome.dart';
import '../../data/printers_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../common/outcome_snack.dart';
import '../dashboard/providers.dart';

/// A write of the plate check's screens: sends it, reads the roster again when
/// it [changesRoster], and says how it ended, also when its screen was left meanwhile. Whether it
/// landed, and the app is still on the server it landed on.
Future<bool> writePlateCheck(
  BuildContext context,
  WidgetRef ref, {
  required String logId,
  required Future<void> Function(PrintersRepository printers) write,
  bool changesRoster = false,
  String? Function(AppLocalizations l10n)? done,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  final printers = ref.read(printersRepositoryProvider);
  // Not `ref`: the write outlives its screen.
  final container = ProviderScope.containerOf(context, listen: false);
  final server = container.read(serverProfileProvider);
  bool sameServer() => container.read(serverProfileProvider) == server;
  final outcome = await runAction(
    () => write(printers),
    logId: logId,
    onSuccess: () async {
      if (changesRoster &&
          sameServer() &&
          container.exists(dashboardProvider)) {
        await container.read(dashboardProvider.notifier).reread();
      }
    },
  );
  if (messenger.mounted && sameServer()) {
    snackOutcome(messenger, outcome, l10n, fallback: done?.call(l10n));
  }
  return outcome.isOk && sameServer();
}
