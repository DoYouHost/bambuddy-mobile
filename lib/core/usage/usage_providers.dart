import 'dart:async';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_usage/app_usage.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers.dart'
    show serverIdentityProvider, serverProfileProvider;
import '../api/capabilities/server_identity.dart';
import '../diagnostics/report_config.dart' show bambuddyIdFields;
import 'usage_server.dart';
import 'usage_stats.dart';

/// Overridden in `main` with the reporter that has read its stored consent.
/// The default records nothing.
final usageReporterProvider = Provider<UsageReporter>(
  (ref) => UsageStats.inert(),
);

/// Whether this build can send anywhere. A test that exercises the switch
/// overrides it.
final usageAvailableProvider = Provider<bool>(
  (ref) => UsageConfig.isConfigured,
);

/// The consent, and what hangs off it: the tap probe is attached only while it
/// is granted, and the day's flush runs at launch and on every resume.
final usageControllerProvider = NotifierProvider<UsageController, UsageConsent>(
  UsageController.new,
);

class UsageController extends Notifier<UsageConsent> {
  InteractionProbe? _taps;
  AppLifecycleListener? _lifecycle;
  ProviderSubscription<AsyncValue<ServerIdentity?>>? _server;
  UsageDayTicker? _midnight;
  void Function()? _forgetServer;

  /// The server's id as last noted: what still stands on a day with no event.
  String? _serverId;

  UsageReporter get _reporter => ref.read(usageReporterProvider);

  @override
  UsageConsent build() {
    final reporter = _reporter;
    // A demo's screens and writes are the app's own fake.
    reporter.isPaused = () => ref.read(serverProfileProvider)?.isDemo ?? false;
    ref.onDispose(_stop);
    if (!ref.read(usageAvailableProvider)) return UsageConsent.unknown;

    _lifecycle = AppLifecycleListener(onResume: _onResume);
    if (reporter.consent == UsageConsent.granted) _start();
    unawaited(reporter.flush());
    return reporter.consent;
  }

  /// What the switch in the settings calls. A build with nowhere to send to
  /// ignores it, so a stored "granted" can never outlive the server it was for.
  Future<void> setConsent(UsageConsent value) async {
    if (!ref.read(usageAvailableProvider)) return;
    await _reporter.setConsent(value);
    // What the reporter holds after the await, not what this call asked for: a
    // switch flipped twice quickly lets the first answer finish after the second,
    // and the screen has to show the answer that stands.
    state = _reporter.consent;
    if (state == UsageConsent.granted) {
      _start();
    } else {
      _stopRecording();
    }
  }

  /// Everything that records, started together: the taps, the server's version,
  /// which is not even read before the user has agreed, and the call at midnight.
  void _start() {
    _attachTaps();
    // A phone left on one screen with the app in front (wall mode) has no
    // resume, no navigation and no tap on the second day; this is what tells the
    // statistics that the day has turned, so that it sends the last one and
    // counts the screen and the server again.
    _forgetServer ??= _reporter.keep(() => _serverId);
    _midnight ??= UsageDayTicker(() => unawaited(_reporter.newDay()))..start();
    _server ??= ref.listen(
      serverIdentityProvider,
      (_, next) => _noteServer(next),
      fireImmediately: true,
    );
  }

  void _stopRecording() {
    _detachTaps();
    _server?.close();
    _server = null;
    _midnight?.stop();
    _midnight = null;
    _forgetServer?.call();
    _forgetServer = null;
    _serverId = null;
  }

  void _noteServer(AsyncValue<ServerIdentity?> value) {
    // Nothing stands for a demo or a server that did not answer: an id left over
    // from the last server would be counted for the next one at midnight. While
    // loading or after an error Riverpod still hands out the last good value, so
    // only an answer is read.
    final server = _reporter.isPaused()
        ? null
        : usageServer(switch (value) {
            AsyncData(:final value) => value,
            _ => null,
          });
    _serverId = server == null
        ? null
        : UsageServerTracker.idOf(server.version, family: server.family);
    if (server != null) {
      UsageServerTracker(_reporter).note(server.version, family: server.family);
    }
  }

  /// A resume may be the first moment of a new day, which has not seen the
  /// server's version yet: the provider only speaks when the version changes.
  void _onResume() {
    unawaited(_reporter.flush());
    if (state == UsageConsent.granted) {
      _noteServer(ref.read(serverIdentityProvider));
    }
  }

  void _attachTaps() {
    _taps ??= InteractionProbe(
      onTap: UsageTapTracker(_reporter).onTap,
      decompose: bambuddyIdFields,
    )..attach();
  }

  void _detachTaps() {
    _taps?.detach();
    _taps = null;
  }

  void _stop() {
    _stopRecording();
    _lifecycle?.dispose();
    _lifecycle = null;
  }
}
