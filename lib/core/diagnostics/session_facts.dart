import 'dart:io';
import 'dart:ui' show PlatformDispatcher;

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter/services.dart' show appFlavor;

import '../auth/credentials_store.dart';
import '../settings/server_profile.dart';

/// The exact values a session's redactor must never let through, of every saved
/// server: a notification's button may ask one that is not selected.
///
/// Split out of [loadSessionFacts] for the background isolates, which inherit
/// the UI header off disk and so need none of the facts — but with an empty
/// redactor the first records they write are the ones carrying secrets. A
/// `SocketException` reads "Failed host lookup: 'nas.example'", which is not a
/// URL, so only an exact value catches it.
///
/// Deliberately without `PackageInfo`: this runs before the foreground service
/// dials its socket, and one platform channel is one more thing that can hang
/// on the path to monitoring being live.
Future<Map<String, String>> sessionSecrets({
  required Iterable<ServerProfile> servers,
  required CredentialsVault credentials,
}) async {
  final secrets = <String, String>{};

  for (final profile in servers) {
    // Registered as exact values so they are cut even when they surface inside
    // a message we did not format, e.g. a server error echoing the key back.
    final own = credentials.forServer(profile.id);
    final apiKey = await _quietly(own.readApiKey);
    final jwt = await _quietly(own.readJwt);
    if (apiKey != null) secrets[apiKey] = '[APIKEY]';
    if (jwt != null) secrets[jwt] = '[JWT]';

    // Not in demo mode: the demo host is a constant shipped in the APK, there is
    // nothing to protect, and registering it would mask that word everywhere it
    // legitimately appears — `LogRedactor` replaces a known value as a substring.
    if (profile.isDemo) continue;
    for (final url in [profile.baseUrl, ?profile.localUrl]) {
      final host = Uri.tryParse(url)?.host;
      if (host != null && host.isNotEmpty) secrets[host] = '[HOST]';
    }
  }

  return secrets;
}

/// Reads the real facts off the device and the stored profile.
///
/// [readServerVersion] is a callback rather than a value because the version
/// comes off the network. Which server build produced the behaviour below is
/// the first question every report raises — the queue-enum diagnosis cost a
/// day for want of this line. A failure to read it is swallowed; a recording
/// must start regardless.
Future<SessionFacts> loadSessionFacts({
  required ServerProfile? profile,
  Iterable<ServerProfile> otherServers = const [],
  required CredentialsVault credentials,
  Future<String?> Function()? readServerVersion,
}) async {
  final app = await readAppVersion();
  final secrets = await sessionSecrets(
    servers: {?profile, ...otherServers},
    credentials: credentials,
  );

  return SessionFacts(
    app: app,
    os: Platform.operatingSystemVersion,
    locale: PlatformDispatcher.instance.locale.toLanguageTag(),
    server: readServerVersion == null
        ? null
        : await _quietly(readServerVersion),
    serverUrl: ServerFingerprint.tryParse(profile?.baseUrl),
    secrets: secrets,
    // bambuddy's own header fields. They stay flat top-level keys on the line,
    // exactly where they have always been; `SessionFacts` simply no longer
    // declares a slot for each app's private half of the header.
    //
    // `auth` is `AuthMode.name` verbatim, camel case included — whatever reads
    // it back has to match that spelling exactly.
    extra: {
      'flavor': appFlavor ?? 'mobile',
      if (profile != null) 'auth': profile.authMode.name,
      ...await deviceEnvironment(),
    },
  );
}

/// Secure storage can throw on a wiped keystore; a missing secret must not
/// stop a recording from starting.
Future<String?> _quietly(Future<String?> Function() read) async {
  try {
    return await read();
  } on Object {
    return null;
  }
}
