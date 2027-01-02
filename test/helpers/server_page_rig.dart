import 'package:app_gateway/app_gateway.dart' show GatewayCookieJar;
import 'package:app_server/app_server.dart';
import 'package:bambuddy_mobile/core/api/gateway_check.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/core/network/server_address.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/features/setup/gateway_access.dart';
import 'package:bambuddy_mobile/features/settings/server_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';
import 'two_addresses.dart';

const pageDefaultUrl = 'https://printers.example.com';
const pageLocalUrl = 'http://192.168.1.20:8000';

/// Android's side of `app_network`: what it was asked, and the permission it
/// grants.
class FakeLocation {
  FakeLocation({this.access = 'none', this.grants = 'always'});

  String access;

  /// What the dialogs give, in the end.
  String grants;
  bool canAskAgain = true;
  final asked = <String>[];

  /// Without the reads of what is granted, which show nothing.
  List<String> get dialogs => [...asked.where((call) => call != 'status')];

  void install() {
    const channel = MethodChannel('dev.doyouhost.app_network');
    final messenger =
        TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      asked.add(call.method);
      switch (call.method) {
        case 'request' when grants != 'none':
          access = 'whileInUse';
        case 'requestBackground' when grants == 'always':
          access = 'always';
        case 'openAppSettings' || 'openLocationSettings':
          return true;
      }
      return {'access': access, 'locationOn': true, 'canAskAgain': canAskAgain};
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }
}

/// The server page over real storage, with the network, the permission and who
/// answers at an address played.
class ServerPageRig {
  final network = FakeNetwork();
  final location = FakeLocation();
  final networks = FakeHomeNetworks();
  final jar = FakeCookieJar();

  /// Every try of an address, and what it answers.
  final tried = <(String, TlsIdentity)>[];
  Future<({AddressAnswer answer, String url})> Function(String url) probe =
      (url) async => (answer: AddressAnswer.server, url: url);

  /// Whether the local address answers once it is saved.
  bool localAnswers = true;
  late SharedPreferences prefs;
  late ProviderContainer container;

  ServerProfile? get profile => container.read(serverProfileProvider);

  List<Override> get overrides => [
    networkSourceProvider.overrideWithValue(network),
    homeNetworksStoreProvider.overrideWithValue(networks),
    inertBackgroundMonitorOverride,
    edgeCookieJarProvider.overrideWithValue(jar),
    addressProbeProvider.overrideWithValue((url, identity) {
      tried.add((url, identity));
      return probe(url);
    }),
    addressSelectorProvider.overrideWith((ref) {
      ref.watch(serverProfileProvider.select((p) => (p?.id, p?.baseUrl)));
      final profile = ref.read(serverProfileProvider);
      if (profile == null) return null;
      final selector = AddressSelector(
        addresses: addressesOf(profile, ref.read(homeNetworksProvider)),
        network: network,
        probe: (_) async => localAnswers,
      )..start().ignore();
      ref.onDispose(selector.dispose);
      return selector;
    }),
  ];

  Future<void> pump(
    WidgetTester tester, {
    String? localUrl,
    List<String> home = const [],
    ServerProfile? saved,
    double scale = 1,
    List<Override> extra = const [],
    Future<void> Function(SettingsRepository settings)? store,

    /// Saved next to the selected one.
    List<ServerProfile> others = const [],

    /// Whose page it is; the selected one's by default.
    String? page,
  }) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    addTearDown(() => useTls(null, null));
    final settings = SettingsRepository(prefs);
    for (final other in others) {
      await settings.saveProfile(other);
    }
    final profile = await settings.saveProfile(
      saved ??
          ServerProfile(
            id: 'srv',
            baseUrl: pageDefaultUrl,
            localUrl: localUrl,
            authMode: AuthMode.apiKey,
          ),
    );
    networks.saved = {...networks.saved, if (home.isNotEmpty) profile.id: home};
    await store?.call(settings);
    location.install();
    useLogicalWindow(tester, const Size(360, 1600));
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: layerOverrides([
          sharedPreferencesProvider.overrideWithValue(prefs),
          initialHomeNetworksProvider.overrideWithValue(home),
          ...overrides,
        ], extra),
        child: plApp(
          Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          ServerScreen(serverId: page ?? profile.id),
                    ),
                  ),
                  child: const Text('UNDER'),
                ),
              );
            },
          ),
          builder: textScaled(scale),
        ),
      ),
    );
    await tester.tap(find.text('UNDER'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String id) async {
    await tester.ensureVisible(byLogId(id));
    await tester.tap(byLogId(id));
    await tester.pumpAndSettle();
  }

  Future<void> typeUrl(WidgetTester tester, String url) async {
    await tester.enterText(
      find.descendant(
        of: byLogId('server.address_url'),
        matching: find.byType(EditableText),
      ),
      url,
    );
    await tester.pump();
  }

  /// Leaves for the system's settings and comes back.
  Future<void> comeBack(WidgetTester tester) async {
    for (final state in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
  }
}

class FakeCookieJar implements GatewayCookieJar {
  var cleared = 0;

  @override
  Future<String?> header(Uri url) async => null;

  @override
  Future<void> flush() async {}

  @override
  Future<void> clear() async => cleared++;
}
