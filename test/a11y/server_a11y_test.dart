import 'package:app_server/app_server.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/features/settings/app_settings_screen.dart';
import 'package:bambuddy_mobile/features/settings/server_screen.dart';
import 'package:bambuddy_mobile/features/setup/local_address_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import '../helpers/server_page_rig.dart';
import 'a11y_harness.dart';

const _profile = ServerProfile(
  id: 'srv',
  baseUrl: pageDefaultUrl,
  localUrl: pageLocalUrl,
  authMode: AuthMode.apiKey,
);

const _other = ServerProfile(
  id: 'two',
  baseUrl: 'https://work.example.com',
  label: 'Workshop on the other side of town',
  authMode: AuthMode.apiKey,
);

List<Override> _on(WifiReading reading, {ServerProfile profile = _profile}) => [
  serverProfileOverride(profile),
  initialHomeNetworksProvider.overrideWithValue(const ['Home', 'Workshop']),
  ...(ServerPageRig()..network.reading = reading).overrides,
];

void main() {
  setUp(() => FakeLocation(access: 'whileInUse').install());

  for (final (name, reading, shows) in [
    ('at home', const OnWifi('Home'), serverPl.serverInUse),
    ('away', const NotOnWifi(), serverPl.serverReasonNotHome),
    (
      'without location',
      const WifiUnknown(WifiUnknownReason.permission),
      serverPl.serverNoLocation,
    ),
  ]) {
    a11ySurface(
      'server page, $name',
      demo: false,
      overrides: _on(reading),
      home: () => const ServerScreen(serverId: 'srv'),
      shows: find.text(shows),
    );
  }

  a11ySurface(
    'server page, at home without location in the background',
    demo: false,
    overrides: _on(const OnWifi('Home')),
    home: () => const ServerScreen(serverId: 'srv'),
    shows: find.text(serverPl.serverNoBackgroundLocation),
  );

  a11ySurface(
    'server page, one address',
    demo: false,
    overrides: _on(
      const NotOnWifi(),
      profile: const ServerProfile(
        id: 'srv',
        baseUrl: pageDefaultUrl,
        authMode: AuthMode.none,
      ),
    ),
    home: () => const ServerScreen(serverId: 'srv'),
    shows: find.text(serverPl.serverAddLocal),
  );

  a11ySurface(
    'server page, not in use and with a name',
    demo: false,
    overrides: [
      ..._on(const OnWifi('Home')),
      serversProvider.overrideWithValue(const [_profile, _other]),
    ],
    home: () => const ServerScreen(serverId: 'two'),
    shows: byLogId('server.name'),
  );

  a11ySurface(
    'app settings, several servers',
    demo: false,
    overrides: [
      ..._on(const OnWifi('Home')),
      serversProvider.overrideWithValue(const [_profile, _other]),
    ],
    home: () => const AppSettingsScreen(),
    shows: find.text('Workshop on the other side of town'),
  );

  Future<void> open(WidgetTester tester, List<String> ids) async {
    for (final id in ids) {
      await a11yTap(tester, byLogId(id));
    }
  }

  for (final (name, ids, shows) in [
    ('address sheet', <String>[], byLogId('server.address_save')),
    (
      'certificates',
      ['server.address_certificates'],
      byLogId('server.cert_import'),
    ),
    (
      'gateway sheet',
      ['server.address_gateway'],
      byLogId('server.gateway_fixed'),
    ),
  ]) {
    a11ySurface(
      'server page, $name',
      demo: false,
      overrides: _on(const OnWifi('Home')),
      home: () => const ServerScreen(serverId: 'srv'),
      arrange: (tester) => open(tester, ['server.address_local', ...ids]),
      shows: shows,
    );
  }

  a11ySurface(
    'adding a server, local address',
    demo: false,
    overrides: _on(const OnWifi('Home')),
    home: () => const LocalAddressScreen(),
    shows: find.text(serverPl.serverSkip),
  );
}
