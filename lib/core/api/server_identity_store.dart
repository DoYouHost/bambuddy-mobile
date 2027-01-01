import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_gateway/app_gateway.dart' show GatewayCookieJar;

import '../notifications/server_alerts.dart' show takeAlertsDown;
import '../settings/home_networks.dart';
import '../settings/server_keys.dart';
import '../settings/server_profile.dart';
import '../settings/settings_repository.dart';
import 'client_cert.dart';
import 'edge_access.dart';
import 'edge_cookie.dart';
import 'tls_overrides.dart';

/// What is stored for [slot]. Secure storage is opened only where the
/// preferences say there is something in it.
Future<TlsIdentity> loadTlsIdentity(
  SettingsRepository settings,
  TlsSlot slot, {
  ClientCertStore? certs,
  EdgeAccessStore? edges,
}) async => (
  ca: settings.loadCustomCa(slot),
  cert: await loadClientCert(settings, certs, slot),
  edge: await loadEdgeAccess(settings, edges, slot),
);

/// What an isolate has to know before its first request to the saved server.
typedef ServerAccess = ({
  TlsIdentity identity,
  TlsIdentity local,
  List<String> homeNetworks,
});

/// Reads it and puts it in force in this isolate, unless the app's providers do
/// that here ([providersKeepIdentity]). A server with one address costs
/// no read of a second identity and none of the home networks.
Future<ServerAccess> openServerAccess(
  SettingsRepository settings, {
  HomeNetworks networks = const PrefsHomeNetworks(),
}) async {
  final profile = settings.loadProfile();
  final identity = await loadTlsIdentity(settings, settings.defaultTlsSlot);
  final hasLocal = profile?.localUrl != null;
  final local = hasLocal
      ? await loadTlsIdentity(settings, profile!.localSlot)
      : noTlsIdentity;
  if (!providersKeepIdentity) {
    useServerIdentity(identity, profile: profile, local: local);
  }
  return (
    identity: identity,
    local: local,
    homeNetworks: hasLocal
        ? await networks.read(profile!.id)
        : const <String>[],
  );
}

/// [openServerAccess] for a saved server that is not the selected one, for as long
/// as [owner] has something to ask it. The selected one's stays in force; end it
/// with `presentAlso(owner, const {})`.
Future<List<String>> openOtherServerAccess(
  SettingsRepository settings,
  ServerProfile server, {
  required Object owner,
  HomeNetworks networks = const PrefsHomeNetworks(),
}) async {
  final identity = await loadTlsIdentity(settings, server.defaultSlot);
  final local = server.localUrl == null
      ? null
      : await loadTlsIdentity(settings, server.localSlot);
  presentAlso(owner, addressIdentities(server, identity, local));
  return local == null ? const [] : await networks.read(server.id);
}

/// What each address of [server] is reached with, for [presentAlso]; one whose
/// identity is not known is left out. The default one last: on a shared origin its
/// own wins.
Map<Uri, TlsIdentity> addressIdentities(
  ServerProfile server,
  TlsIdentity? identity,
  TlsIdentity? local,
) => {
  if (Uri.tryParse(server.localUrl ?? '') case final url? when local != null)
    url: local,
  Uri.parse(server.baseUrl): ?identity,
};

/// Runs every removal, so that one that fails does not keep the rest, and throws
/// the first error at the end.
Future<void> _all(List<Future<void> Function()> removals) async {
  Object? failed;
  for (final removal in removals) {
    try {
      await removal();
    } on Object catch (error) {
      failed ??= error;
    }
  }
  if (failed case final error?) throw error;
}

/// Removes the certificates and the gateway credential of [slot].
Future<void> forgetIdentity(
  SettingsRepository settings,
  TlsSlot slot, {
  ClientCertStore? certs,
  EdgeAccessStore? edges,
}) {
  final names = settings.tlsNames(slot);
  return _all([
    () => settings.saveCustomCa(null, slot),
    if (settings.loadHasClientCert(slot))
      () async {
        await (certs ?? ClientCertStore()).write(
          null,
          names(ClientCertStore.key),
        );
        await settings.saveHasClientCert(false, slot);
      },
    if (settings.loadHasEdgeAccess(slot))
      () async {
        await (edges ?? EdgeAccessStore()).write(
          null,
          names(EdgeAccessStore.key),
        );
        await settings.saveHasEdgeAccess(false, slot);
      },
  ]);
}

/// Removes the certificates and gateway credentials of both addresses of
/// [serverId] and its home networks.
Future<void> forgetServerAccess(
  SettingsRepository settings,
  String serverId, {
  ClientCertStore? certs,
  EdgeAccessStore? edges,
  HomeNetworks networks = const PrefsHomeNetworks(),
}) => _all([
  for (final local in [false, true])
    () => forgetIdentity(
      settings,
      (serverId: serverId, local: local),
      certs: certs,
      edges: edges,
    ),
  // Not only when there are some: a read that failed says there are none.
  () => networks.write(serverId, const []),
]);

/// Ends the cookies of the sign-in window after a removal: signing in again must
/// not need no typing. They are one host's at a time, and stay while that is an
/// address of a server that stays. Unknown whose they are, they go.
Future<void> dropSignInCookies(
  SettingsRepository settings,
  GatewayCookieJar cookies,
) async {
  final host = settings.loadSignInCookieHost();
  if (host != null && settings.loadServers().any((s) => s.isOn(host))) return;
  await cookies.clear();
  await settings.saveSignInCookieHost(null);
}

/// Forgets that a gateway session ended (#72) at the hosts no saved server is on
/// any more.
Future<void> dropEdgeSessionEnded(SettingsRepository settings) async {
  for (final host in settings.loadEdgeSessionsEnded()) {
    if (settings.loadServers().any((s) => s.isOn(host))) continue;
    await settings.clearEdgeSessionEnded(host);
  }
}

/// Ends the sign-outs and sign-ins the process did not live through, whichever
/// server they were of, before anything reads what they left. One that fails again
/// waits for the next start.
Future<void> finishSignOut(
  SettingsRepository settings, {
  HomeNetworks networks = const PrefsHomeNetworks(),
}) async {
  Future<void> attempt(Future<void> Function() work) async {
    try {
      await work();
    } on Object catch (error) {
      DiagnosticRecorder.active?.add(
        LogSource.app,
        'sign_out_unfinished',
        lvl: LogLevel.warn,
        fields: {'cause': error.runtimeType.toString()},
      );
    }
  }

  Future<void> secretsOf(String id) async {
    await settings.credentials.forServer(id).clearAll();
    await forgetServerAccess(settings, id, networks: networks);
  }

  // Before a removal changes the draft's names. Without a server, or with the demo
  // alone, it is the setup the user has begun, and stays.
  if (settings.hasRealServer) {
    await attempt(() => forgetIdentity(settings, draftTlsSlot));
  }
  for (final id in settings.loadSignOutPending()) {
    await attempt(() async {
      await settings.removeServer(id);
      await takeAlertsDown(settings.alertSlot(id));
      await dropSignInCookies(settings, const WebViewEdgeCookieJar());
      await dropEdgeSessionEnded(settings);
      await secretsOf(id);
      await settings.saveSignOutPending(id, false);
    });
  }
  for (final id in settings.loadSignInPending()) {
    await attempt(() async {
      if (settings.loadServer(id) == null) await secretsOf(id);
      await settings.saveSignInPending(id, false);
    });
  }
}
