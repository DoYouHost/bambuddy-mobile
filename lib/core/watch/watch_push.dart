import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import '../../providers.dart';
import '../theme/appearance_providers.dart';

/// What [pushConfigToWatch] reads providers with: `ref.read`, or a container's.
typedef ProviderReader = T Function<T>(ProviderListenable<T> provider);

/// Hands the phone's server, theme and TLS identity, the login gateway's
/// credential included, to a paired watch, and the servers it has signed out of.
/// Best-effort, and a no-op on a phone that never had a server. A function of its own so a test can see what it sends: the
/// watch has no way to set any of it up, and goes without whatever is left out.
void pushConfigToWatch(ProviderReader read) {
  final profile = read(serverProfileProvider);
  final signedOut = read(settingsRepositoryProvider).loadSignedOutIds();
  final sync = read(watchConfigSyncProvider);
  if (profile == null) {
    if (signedOut.isNotEmpty) unawaited(sync.pushSignedOut(signedOut));
    return;
  }
  unawaited(
    sync.push(
      profile,
      signedOut: signedOut,
      theme: read(watchThemeProvider),
      ca: read(customCaProvider),
      clientCert: read(clientCertProvider),
      edge: read(edgeAccessProvider),
    ),
  );
}
