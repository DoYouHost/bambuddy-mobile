import 'package:app_usage/app_usage.dart';
import 'package:app_usage_ui/app_usage_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../../core/diagnostics/report_config.dart' show bambuddyIdFields;
import '../../core/usage/usage_server.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart'
    show serverIdentityProvider, serverProfileProvider;

/// The server that answers now, null while none does. Two things would count one
/// that was left: with no profile the identity still comes from the last client,
/// and while loading or after an error Riverpod hands out the last good value.
final _usageServerProvider = Provider<UsageServer?>((ref) {
  if (ref.watch(serverProfileProvider.select((p) => p == null))) return null;
  return usageServer(switch (ref.watch(serverIdentityProvider)) {
    AsyncData(:final value) => value,
    _ => null,
  });
});

/// Tells the shared consent flow which server is counted and what this app
/// promises. Goes into every scope that mounts the app or its router, the tour's
/// own included.
final Override usageBindingsOverride = usageBindingsProvider.overrideWithValue(
  UsageBindings(
    isDemo: serverProfileProvider.select((p) => p?.isDemo ?? false),
    server: _usageServerProvider,
    texts: (context) {
      final l10n = AppLocalizations.of(context);
      return (
        promptBody: l10n.usagePromptBody,
        screensExample: l10n.usageSentScreensEx,
        tapsExample: l10n.usageSentTapsEx,
        writesExample: l10n.usageSentWritesEx,
        sentServer: l10n.usageSentServer,
        notSentNames: l10n.usageNotSentNames,
        notSentSecrets: l10n.usageNotSentSecrets,
      );
    },
    exampleIds: [
      UsageRouteTracker.idOf('/queue'),
      UsageRouteTracker.idOf('/inventory'),
      UsageTapTracker.idOf('queue.add'),
      UsageActionTracker.idOf('POST', '/api/v1/queue'),
      UsageActionTracker.idOf('POST', '/api/v1/queue/:id/start'),
      UsageServerTracker.idOf('1.3.3'),
    ],
    decompose: bambuddyIdFields,
  ),
);
