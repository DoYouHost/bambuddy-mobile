import 'package:app_server/app_server.dart';
import 'package:bambuddy_mobile/core/api/gateway_check.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/features/setup/local_address_screen.dart';
import 'package:bambuddy_mobile/features/setup/setup_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';
import '../../helpers/server_page_rig.dart';

/// The optional step of adding a server, from the setup screen to what is stored.
void main() {
  late ServerPageRig rig;
  setUp(() => rig = ServerPageRig());

  Future<void> pump(
    WidgetTester tester, {
    double scale = 1,
    ServerProfile? saved,
  }) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    rig.prefs = await SharedPreferences.getInstance();
    if (saved != null) await SettingsRepository(rig.prefs).saveProfile(saved);
    rig.location.install();
    useLogicalWindow(tester, const Size(360, 1400));
    // A server without a login: the first probe saves it.
    final dio = Dio()..httpClientAdapter = _OpenServer();
    await pumpPhone(
      tester,
      Consumer(
        builder: (context, ref, _) {
          rig.container = ProviderScope.containerOf(context);
          return const SetupScreen();
        },
      ),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(rig.prefs),
        bareDioProvider.overrideWithValue(dio),
        ...rig.overrides,
      ],
      builder: textScaled(scale),
    );
    await tester.pump();
  }

  Finder field(String id) =>
      find.descendant(of: byLogId(id), matching: find.byType(EditableText));

  Future<void> connect(
    WidgetTester tester, [
    String url = pageDefaultUrl,
  ]) async {
    await tester.enterText(field('setup.server_url'), url);
    await tester.ensureVisible(byLogId('setup.test_connection'));
    await tester.tap(byLogId('setup.test_connection'));
    // Not pumpAndSettle: the router takes the screen away, and there is none.
    await settle(tester);
  }

  Future<void> giveLocal(WidgetTester tester) async {
    await rig.tap(tester, 'setup.local_address');
    await tester.enterText(field('setup.local_url'), pageLocalUrl);
    await tester.pump();
    await rig.tap(tester, 'setup.network_add_current');
    await rig.tap(tester, 'setup.location_disclosure.confirm');
    await rig.tap(tester, 'setup.background_disclosure.confirm');
    await rig.tap(tester, 'setup.local_save');
  }

  testWidgets('nobody has to see it: connecting alone saves one address', (
    tester,
  ) async {
    await pump(tester);
    await connect(tester);
    expect(rig.profile!.baseUrl, pageDefaultUrl);
    expect(rig.profile!.localUrl, isNull);
    expect(rig.location.asked, isEmpty);
    expect(find.byType(LocalAddressScreen), findsNothing);
  });

  testWidgets('given before connecting, it is saved with the server', (
    tester,
  ) async {
    await pump(tester);
    await giveLocal(tester);
    expect(find.text(pageLocalUrl), findsOneWidget);
    expect(rig.profile, isNull);
    await connect(tester);
    final profile = rig.profile!;
    expect(profile.baseUrl, pageDefaultUrl);
    expect(profile.localUrl, pageLocalUrl);
    expect(rig.networks.saved, {
      profile.id: ['Home'],
    });
  });

  testWidgets('one tap skips it, and nothing typed there is kept', (
    tester,
  ) async {
    await pump(tester);
    await rig.tap(tester, 'setup.local_address');
    await tester.enterText(field('setup.local_url'), pageLocalUrl);
    await rig.tap(tester, 'setup.local_skip');
    expect(find.byType(LocalAddressScreen), findsNothing);
    await connect(tester);
    expect(rig.profile!.localUrl, isNull);
  });

  testWidgets('without a home network there is nothing to save', (
    tester,
  ) async {
    rig.location.grants = 'none';
    rig.network.reading = const WifiUnknown(WifiUnknownReason.permission);
    await pump(tester);
    await rig.tap(tester, 'setup.local_address');
    await tester.enterText(field('setup.local_url'), pageLocalUrl);
    await tester.pump();
    await rig.tap(tester, 'setup.network_add_current');
    await rig.tap(tester, 'setup.location_disclosure.confirm');
    expect(find.text(serverPl.serverNoLocation), findsOneWidget);
    await tester.tap(byLogId('setup.local_save'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(LocalAddressScreen), findsOneWidget);
    expect(rig.tried, isEmpty);
  });

  testWidgets('it can be taken back before connecting', (tester) async {
    rig.probe = (url) async => (answer: AddressAnswer.server, url: url);
    await pump(tester);
    await giveLocal(tester);
    await rig.tap(tester, 'setup.local_address_remove');
    expect(byLogId('setup.local_address'), findsOneWidget);
    await connect(tester);
    expect(rig.profile!.localUrl, isNull);
  });

  testWidgets('the demo does not offer it', (tester) async {
    await pump(tester);
    await rig.tap(tester, 'setup.demo');
    await rig.tap(tester, 'setup.demo_bambuddy');
    expect(byLogId('setup.local_address'), findsNothing);
  });

  testWidgets('signing in again keeps the local address, and offers none', (
    tester,
  ) async {
    await pump(
      tester,
      saved: const ServerProfile(
        id: 'srv',
        baseUrl: pageDefaultUrl,
        localUrl: pageLocalUrl,
        authMode: AuthMode.jwt,
      ),
    );
    expect(byLogId('setup.local_address'), findsNothing);
    await connect(tester);
    expect(rig.profile!.localUrl, pageLocalUrl);
  });

  for (final scale in testTextScales) {
    testWidgets('fits at text scale $scale', (tester) async {
      await pump(tester, scale: scale);
      expect(tester.takeException(), isNull);
      await giveLocal(tester);
      expect(tester.takeException(), isNull);
      expect(find.text(pageLocalUrl), findsOneWidget);
    });
  }
}

class _OpenServer implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async => jsonReply(
    options.uri.path.endsWith('/updates/version')
        ? {'version': '1.3.0', 'repo': 'maziggy/bambuddy'}
        : {'auth_enabled': false, 'requires_setup': false},
  );

  @override
  void close({bool force = false}) {}
}
