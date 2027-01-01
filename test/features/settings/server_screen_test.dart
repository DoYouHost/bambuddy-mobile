import 'dart:async';
import 'dart:io';

import 'package:app_gateway/app_gateway.dart';
import 'package:app_server/app_server.dart';
import 'package:app_server_ui/app_server_ui.dart'
    show ServerLocalizations, ServerPageBody;
import 'package:app_util/app_util.dart' show CustomCa;
import 'package:bambuddy_mobile/app.dart' show appLocalizationsDelegates;
import 'package:bambuddy_mobile/core/api/gateway_check.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:bambuddy_mobile/core/settings/home_networks.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/features/settings/server_addresses.dart';
import 'package:bambuddy_mobile/features/settings/server_screen.dart';
import 'package:bambuddy_mobile/features/setup/gateway_sign_in_screen.dart';
import 'package:bambuddy_mobile/features/setup/address_draft.dart';
import 'package:bambuddy_mobile/l10n/app_localizations.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';
import '../../helpers/server_page_rig.dart';

final _ca = CustomCa.parse(
  'root.pem',
  File('test/fixtures/tls/ca.pem').readAsBytesSync(),
)!;
final _token = ServiceToken(
  host: 'printers.example.com',
  clientId: 'abc.access',
  clientSecret: 's3cret',
);
final _session = BrowserSession.fromHeader(
  host: 'printers.example.com',
  header: 's=1',
)!;

void main() {
  late ServerPageRig rig;
  setUp(() => rig = ServerPageRig());

  /// What the two disclosures end with.
  Future<void> agree(WidgetTester tester, String id) =>
      rig.tap(tester, 'server.$id.confirm');

  /// The draft of the address sheet on screen, which the certificate page edits.
  Future<AddressDraft> draftOf(WidgetTester tester) async {
    await rig.tap(tester, 'server.address_certificates');
    final draft = tester
        .widget<AddressCertificatesScreen>(
          find.byType(AddressCertificatesScreen),
        )
        .draft;
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    return draft;
  }

  group('one address', () {
    testWidgets('asks the phone nothing and offers a local one', (
      tester,
    ) async {
      await rig.pump(tester);
      expect(find.text(pageDefaultUrl), findsOneWidget);
      expect(byLogId('server.address_add_local'), findsOneWidget);
      expect(byLogId('server.network_add_current'), findsNothing);
      await rig.comeBack(tester);
      expect(rig.network.reads, 0);
      expect(rig.network.listens, 0);
      expect(rig.location.asked, isEmpty);
    });

    testWidgets('a moved server keeps its id and its secrets\' names', (
      tester,
    ) async {
      await rig.pump(tester);
      await rig.tap(tester, 'server.address_default');
      await rig.typeUrl(tester, 'https://new.example.com/');
      await rig.tap(tester, 'server.address_save');
      expect(rig.profile!.baseUrl, 'https://new.example.com');
      expect(rig.profile!.id, 'srv');
      expect(find.text('https://new.example.com'), findsOneWidget);
    });

    testWidgets('it is never turned into the demo', (tester) async {
      await rig.pump(tester);
      await rig.tap(tester, 'server.address_default');
      await rig.typeUrl(tester, 'http://demo');
      await rig.tap(tester, 'server.address_save');
      expect(rig.profile!.baseUrl, pageDefaultUrl);
      expect(find.text(serverPl.serverProblemNotServer), findsOneWidget);
    });
  });

  group('adding a local address', () {
    testWidgets('keeps the one reached, and no permission is asked for it', (
      tester,
    ) async {
      rig.probe = (_) async =>
          (answer: AddressAnswer.server, url: 'https://nas.lan');
      await rig.pump(tester);
      await rig.tap(tester, 'server.address_add_local');
      await rig.typeUrl(tester, pageLocalUrl);
      await rig.tap(tester, 'server.address_save');
      expect(rig.profile!.localUrl, 'https://nas.lan');
      expect(rig.profile!.baseUrl, pageDefaultUrl);
      expect(find.text(serverPl.serverReasonNoNetworks), findsOneWidget);
      expect(rig.location.asked, isEmpty);
    });

    for (final (answer, text, anyway) in [
      (AddressAnswer.none, serverPl.serverProblemNoAnswer, true),
      (AddressAnswer.certificate, serverPl.serverProblemCertificate, true),
      (AddressAnswer.gateway, serverPl.serverProblemGateway, true),
      (AddressAnswer.somethingElse, serverPl.serverProblemNotServer, false),
    ]) {
      testWidgets('${answer.name} is said, '
          '${anyway ? 'and can be kept anyway' : 'and is not kept'}', (
        tester,
      ) async {
        rig.probe = (url) async => (answer: answer, url: url);
        await rig.pump(tester);
        await rig.tap(tester, 'server.address_add_local');
        await rig.typeUrl(tester, pageLocalUrl);
        await rig.tap(tester, 'server.address_save');
        expect(find.text(text), findsOneWidget);
        expect(rig.profile!.localUrl, isNull);
        await rig.tap(tester, 'server.address_save');
        expect(rig.profile!.localUrl, anyway ? pageLocalUrl : isNull);
      });
    }

    testWidgets('leaving while it is checked saves nothing', (tester) async {
      final answer = Completer<({AddressAnswer answer, String url})>();
      rig.probe = (_) => answer.future;
      await rig.pump(tester);
      await rig.tap(tester, 'server.address_add_local');
      await rig.typeUrl(tester, pageLocalUrl);
      await tester.tap(byLogId('server.address_save'));
      await tester.pump();
      await tester.binding.handlePopRoute();
      answer.complete((answer: AddressAnswer.server, url: pageLocalUrl));
      await tester.pumpAndSettle();
      expect(rig.profile!.localUrl, isNull);
      expect(find.byType(ServerScreen), findsOneWidget);
    });

    testWidgets(
      'a double tap on the row opens one sheet, on Save checks once',
      (tester) async {
        await rig.pump(tester);
        // Both before the sheet is there, as when two taps come in one frame.
        final open = tester
            .widget<ServerPageBody>(find.byType(ServerPageBody))
            .onAddLocal;
        open();
        open();
        await tester.pumpAndSettle();
        expect(byLogId('server.address_url'), findsOneWidget);
        await rig.typeUrl(tester, pageLocalUrl);
        await tester.tap(byLogId('server.address_save'));
        await tester.tap(byLogId('server.address_save'), warnIfMissed: false);
        await tester.pumpAndSettle();
        expect(rig.tried, hasLength(1));
        expect(find.byType(ServerScreen), findsOneWidget);
      },
    );
  });

  group('the certificate and the credential', () {
    testWidgets('are checked and kept with the address, for it alone', (
      tester,
    ) async {
      await rig.pump(tester);
      await rig.tap(tester, 'server.address_add_local');
      await rig.typeUrl(tester, 'https://nas.lan');
      (await draftOf(tester)).setCa(_ca);
      await tester.pumpAndSettle();
      expect(find.text('root.pem'), findsOneWidget);
      await rig.tap(tester, 'server.address_save');

      expect(rig.tried.single.$2.ca, _ca);
      final profile = rig.profile!;
      final container = rig.container;
      expect(container.read(addressTlsProvider(profile.localSlot)).ca, _ca);
      expect(container.read(addressTlsProvider(profile.defaultSlot)).ca, null);
      expect(presentsTlsIdentity(Uri.parse('https://nas.lan')), isTrue);
      expect(presentsTlsIdentity(Uri.parse(pageDefaultUrl)), isFalse);
      expect(find.text(pl.addressOwnCertificate), findsOneWidget);
    });

    testWidgets('leaving drops what was changed and keeps what was there', (
      tester,
    ) async {
      await rig.pump(
        tester,
        store: (s) => s.saveCustomCa(_ca, (serverId: 'srv', local: false)),
      );
      expect(find.text(pl.addressOwnCertificate), findsOneWidget);
      await rig.tap(tester, 'server.address_default');
      await rig.tap(tester, 'server.address_certificates');
      await rig.tap(tester, 'server.ca_remove');
      await rig.tap(tester, 'server.ca_remove_confirm.confirm');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('root.pem'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      final slot = rig.profile!.defaultSlot;
      expect(rig.container.read(addressTlsProvider(slot)).ca, _ca);
      expect(
        rig.container.read(settingsRepositoryProvider).loadCustomCa(slot),
        _ca,
      );
      await rig.tap(tester, 'server.address_default');
      expect(find.text('root.pem'), findsOneWidget);
    });

    testWidgets('an address that cannot be stored keeps the old certificate', (
      tester,
    ) async {
      await rig.pump(
        tester,
        localUrl: pageLocalUrl,
        home: ['Home'],
        extra: [homeNetworksStoreProvider.overrideWithValue(_FullDisk())],
      );
      await rig.tap(tester, 'server.address_default');
      (await draftOf(tester)).setCa(_ca);
      await tester.pumpAndSettle();
      final errors = <Object>[];
      await runZonedGuarded(() async {
        await rig.tap(tester, 'server.address_save');
      }, (error, _) => errors.add(error));
      errors.addAll([?tester.takeException()]);

      expect(errors, [isA<FileSystemException>()]);
      final slot = rig.profile!.defaultSlot;
      expect(rig.container.read(addressTlsProvider(slot)).ca, isNull);
      expect(byLogId('server.address_save'), findsOneWidget);
    });

    testWidgets('a removed sign-in takes its cookies along', (tester) async {
      await rig.pump(
        tester,
        extra: [initialEdgeAccessProvider.overrideWithValue(_session)],
      );
      expect(find.text(pl.gatewayTitle), findsOneWidget);
      await rig.tap(tester, 'server.address_default');
      await rig.tap(tester, 'server.address_gateway');
      await rig.tap(tester, 'server.gateway_remove');
      await rig.tap(tester, 'server.gateway_remove_confirm.confirm');
      expect(rig.jar.cleared, 0, reason: 'not saved yet');
      await rig.tap(tester, 'server.address_save');
      expect(rig.container.read(edgeAccessProvider), isNull);
      expect(rig.jar.cleared, 1);
    });

    testWidgets('one for an alias does not replace the one of the address the '
        'alias leads to', (tester) async {
      await rig.pump(
        tester,
        extra: [initialEdgeAccessProvider.overrideWithValue(_token)],
      );
      rig.probe = (_) async =>
          (answer: AddressAnswer.server, url: pageDefaultUrl);
      await rig.tap(tester, 'server.address_default');
      await rig.typeUrl(tester, 'https://alias.example.com');
      (await draftOf(tester)).setEdge(
        ServiceToken(
          host: 'alias.example.com',
          clientId: 'id',
          clientSecret: 's',
        ),
      );
      await tester.pumpAndSettle();
      await rig.tap(tester, 'server.address_save');

      expect(rig.profile!.baseUrl, pageDefaultUrl);
      expect(rig.container.read(edgeAccessProvider), _token);
    });

    testWidgets('a move to another host ends the sign-in, cookies too', (
      tester,
    ) async {
      await rig.pump(
        tester,
        extra: [initialEdgeAccessProvider.overrideWithValue(_session)],
      );
      await rig.tap(tester, 'server.address_default');
      await rig.typeUrl(tester, 'https://moved.example.com');
      await rig.tap(tester, 'server.address_save');
      expect(rig.container.read(edgeAccessProvider), isNull);
      expect(rig.jar.cleared, 1);
    });

    testWidgets('signing in at the gateway is tried with the certificate of '
        'the sheet', (tester) async {
      await rig.pump(
        tester,
        extra: [
          signInPageProvider.overrideWithValue(
            (
              _, {
              required onNavigate,
              required onOpened,
              required onLoaded,
              required onFailed,
            }) => const SizedBox(),
          ),
        ],
      );
      await rig.tap(tester, 'server.address_add_local');
      await rig.typeUrl(tester, 'https://nas.lan');
      (await draftOf(tester)).setCa(_ca);
      await tester.pumpAndSettle();
      await rig.tap(tester, 'server.address_gateway');
      await tester.tap(byLogId('server.gateway_sign_in'));
      await tester.pumpAndSettle();

      final window = tester.widget<GatewaySignInScreen>(
        find.byType(GatewaySignInScreen),
      );
      await window.identify!(window.server, _token);
      expect(rig.tried.last.$1, 'https://nas.lan');
      expect(rig.tried.last.$2, (ca: _ca, cert: null, edge: _token));
    });

    testWidgets('a credential of another host is not shown as this one\'s', (
      tester,
    ) async {
      await rig.pump(
        tester,
        extra: [initialEdgeAccessProvider.overrideWithValue(_token)],
      );
      await rig.tap(tester, 'server.address_default');
      expect(find.text(pl.gatewayFixedFor(_token.host)), findsOneWidget);
      await rig.typeUrl(tester, 'https://other.example.com');
      await tester.pumpAndSettle();
      expect(find.text(pl.gatewayFixedFor(_token.host)), findsNothing);
    });
  });

  group('home networks', () {
    testWidgets('the current one: explained, granted, added, used', (
      tester,
    ) async {
      await rig.pump(tester, localUrl: pageLocalUrl);
      await rig.tap(tester, 'server.network_add_current');
      expect(
        find.text(
          serverPl.serverLocationMessage('Bambuddy', pl.homeWifiFeatures),
        ),
        findsOneWidget,
      );
      expect(rig.location.asked, ['status'], reason: 'explained first');
      await agree(tester, 'location_disclosure');
      await agree(tester, 'background_disclosure');

      expect(rig.location.dialogs, ['request', 'requestBackground']);
      expect(rig.networks.saved, {
        'srv': ['Home'],
      });
      expect(find.text('Home'), findsOneWidget);
      expect(find.text(serverPl.serverInUse), findsOneWidget);
      expect(rig.container.read(serverUrlProvider), pageLocalUrl);
    });

    testWidgets('a refusal adds nothing and says why', (tester) async {
      rig.location.grants = 'none';
      rig.network.reading = const WifiUnknown(WifiUnknownReason.permission);
      await rig.pump(tester, localUrl: pageLocalUrl);
      await rig.tap(tester, 'server.network_add_current');
      await agree(tester, 'location_disclosure');
      expect(find.text(serverPl.serverNoLocation), findsOneWidget);
      expect(rig.networks.saved, isEmpty);
    });

    testWidgets('"not now" never reaches Android\'s dialog', (tester) async {
      rig.network.reading = const WifiUnknown(WifiUnknownReason.permission);
      await rig.pump(tester, localUrl: pageLocalUrl);
      await rig.tap(tester, 'server.network_add_current');
      await rig.tap(tester, 'server.location_disclosure.cancel');
      expect(rig.location.asked, ['status']);
      expect(rig.networks.saved, isEmpty);
    });

    testWidgets('granted in the system settings, it is added on the way back', (
      tester,
    ) async {
      rig.location.canAskAgain = false;
      rig.network.reading = const WifiUnknown(WifiUnknownReason.permission);
      await rig.pump(tester, localUrl: pageLocalUrl);
      await rig.tap(tester, 'server.network_add_current');
      await agree(tester, 'location_disclosure');
      expect(rig.location.asked.last, 'openAppSettings');
      expect(find.byType(SnackBar), findsNothing, reason: 'still away');

      rig.location.access = 'always';
      rig.network.reading = const OnWifi('Home');
      await rig.comeBack(tester);
      expect(rig.networks.saved['srv'], ['Home']);
    });

    testWidgets('leaving the page under the disclosure asks for nothing', (
      tester,
    ) async {
      await rig.pump(tester, localUrl: pageLocalUrl);
      await rig.tap(tester, 'server.network_add_current');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(rig.location.dialogs, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a typed one is kept although the permission is refused', (
      tester,
    ) async {
      rig.location.grants = 'none';
      await rig.pump(tester, localUrl: pageLocalUrl);
      await rig.tap(tester, 'server.network_type');
      await tester.enterText(
        find.descendant(
          of: byLogId('server.network_name'),
          matching: find.byType(EditableText),
        ),
        'Workshop',
      );
      await tester.pump();
      await rig.tap(tester, 'server.network_confirm');
      await agree(tester, 'location_disclosure');
      expect(rig.networks.saved['srv'], ['Workshop']);
      expect(rig.location.dialogs, ['request']);
    });

    testWidgets('a permission taken away later is offered again', (
      tester,
    ) async {
      await rig.pump(tester, localUrl: pageLocalUrl, home: ['Home']);
      expect(find.text(serverPl.serverInUse), findsOneWidget);
      rig.network.move(const WifiUnknown(WifiUnknownReason.permission));
      await rig.comeBack(tester);
      expect(find.text(serverPl.serverNoLocation), findsOneWidget);
      expect(rig.container.read(serverUrlProvider), pageDefaultUrl);

      await tester.tap(byLogId('server.location_problem'));
      await tester.pumpAndSettle();
      rig.network.reading = const OnWifi('Home');
      await agree(tester, 'location_disclosure');
      await agree(tester, 'background_disclosure');
      expect(find.text(serverPl.serverNoLocation), findsNothing);
      expect(rig.container.read(serverUrlProvider), pageLocalUrl);
    });

    testWidgets('the page follows the phone to another network', (
      tester,
    ) async {
      await rig.pump(tester, localUrl: pageLocalUrl, home: ['Home']);
      rig.network.move(const OnWifi('Cafe'));
      await tester.pumpAndSettle();
      expect(find.text(serverPl.serverReasonNotHome), findsOneWidget);
    });

    testWidgets('a local address that does not answer is said', (tester) async {
      rig.localAnswers = false;
      await rig.pump(tester, localUrl: pageLocalUrl, home: ['Home']);
      expect(find.text(serverPl.serverReasonNoAnswer), findsOneWidget);
    });

    testWidgets('two removed at once are both gone, the address stays', (
      tester,
    ) async {
      await rig.pump(tester, localUrl: pageLocalUrl, home: ['Home', 'Work']);
      final remove = byLogId('server.network_remove');
      await tester.tap(remove.at(0));
      await tester.tap(remove.at(1));
      await tester.pumpAndSettle();
      expect(rig.networks.saved, isEmpty);
      expect(rig.profile!.localUrl, pageLocalUrl);
      expect(rig.container.read(serverUrlProvider), pageDefaultUrl);
      expect(find.text(serverPl.serverReasonNoNetworks), findsOneWidget);
    });

    testWidgets('removing the local address takes its networks along', (
      tester,
    ) async {
      await rig.pump(tester, localUrl: pageLocalUrl, home: ['Home']);
      await rig.tap(tester, 'server.address_local');
      await rig.tap(tester, 'server.address_remove');
      expect(rig.profile!.localUrl, isNull);
      expect(rig.networks.saved, isEmpty);
      expect(byLogId('server.address_add_local'), findsOneWidget);
    });
  });

  testWidgets('"Sign out and remove" asks, then forgets the server', (
    tester,
  ) async {
    await rig.pump(tester, localUrl: pageLocalUrl, home: ['Home']);
    await rig.tap(tester, 'server.sign_out_remove');
    expect(find.textContaining(pl.serverKeptNote), findsOneWidget);
    await rig.tap(tester, 'server.remove_confirm.cancel');
    expect(rig.profile, isNotNull);

    await rig.tap(tester, 'server.sign_out_remove');
    await rig.tap(tester, 'server.remove_confirm.confirm');
    expect(rig.profile, isNull);
    expect(rig.networks.saved, isEmpty);
    expect(rig.jar.cleared, 1);
    expect(tester.takeException(), isNull);
  });

  group('the demo', () {
    const demo = ServerProfile(
      baseUrl: DemoConfig.baseUrl,
      authMode: AuthMode.none,
    );

    testWidgets('plays a local address without trying it', (tester) async {
      await rig.pump(tester, saved: demo);
      await rig.tap(tester, 'server.address_add_local');
      expect(byLogId('server.address_gateway'), findsNothing);
      await rig.typeUrl(tester, pageLocalUrl);
      await rig.tap(tester, 'server.address_save');
      expect(rig.tried, isEmpty);
      await rig.tap(tester, 'server.network_add_current');
      await agree(tester, 'location_disclosure');
      await agree(tester, 'background_disclosure');
      expect(find.text(serverPl.serverInUse), findsOneWidget);
      expect(rig.container.read(serverUrlProvider), DemoConfig.baseUrl);
      expect(rig.networks.saved, isEmpty, reason: 'in memory only');
    });

    testWidgets('does not move to another address', (tester) async {
      await rig.pump(tester, saved: demo);
      await rig.tap(tester, 'server.address_default');
      await rig.typeUrl(tester, 'https://real.example.com');
      await rig.tap(tester, 'server.address_save');
      expect(find.text(serverPl.serverProblemNotServer), findsOneWidget);
      expect(rig.profile!.isDemo, isTrue);
    });
  });

  testWidgets('a background permission that is missing is said while the local '
      'address is in use, and gone once it is given', (tester) async {
    rig.location.access = 'whileInUse';
    await rig.pump(tester, localUrl: pageLocalUrl, home: ['Home']);
    expect(find.text(serverPl.serverInUse), findsOneWidget);
    expect(find.text(serverPl.serverNoBackgroundLocation), findsOneWidget);
    await rig.tap(tester, 'server.location_problem');
    await agree(tester, 'background_disclosure');
    expect(find.text(serverPl.serverNoBackgroundLocation), findsNothing);
  });

  group('of a server that is not in use', () {
    const other = ServerProfile(
      id: 'two',
      baseUrl: 'https://work.example.com',
      localUrl: 'http://10.0.0.5:8000',
      authMode: AuthMode.jwt,
    );
    ServerProfile two() => rig.container.read(savedServerProvider('two'))!;

    Future<void> open(WidgetTester tester, {double scale = 1}) async {
      rig.networks.saved = {
        'two': ['Office'],
      };
      await rig.pump(
        tester,
        localUrl: pageLocalUrl,
        home: ['Home'],
        others: [other],
        page: 'two',
        scale: scale,
      );
    }

    testWidgets('everything is changed there, and the one in use is not', (
      tester,
    ) async {
      await open(tester);
      final before = rig.profile;
      expect(find.text('https://work.example.com'), findsOneWidget);
      expect(find.text('Office'), findsOneWidget);
      expect(find.text(serverPl.serverInUse), findsNothing);
      expect(find.text(serverPl.serverReasonNotHome), findsNothing);

      await rig.tap(tester, 'server.address_default');
      await rig.typeUrl(tester, 'https://new.example.com');
      (await draftOf(tester)).setCa(_ca);
      await tester.pumpAndSettle();
      await rig.tap(tester, 'server.address_save');
      expect(two().baseUrl, 'https://new.example.com');
      expect(two().localUrl, other.localUrl);
      expect(find.text('https://new.example.com'), findsOneWidget);
      expect(find.text(pl.addressOwnCertificate), findsOneWidget);
      expect(rig.container.read(addressTlsProvider(two().defaultSlot)).ca, _ca);
      expect(rig.container.read(tlsIdentityProvider).ca, isNull);

      rig.location.access = 'always';
      rig.network.reading = const OnWifi('Lab');
      await rig.tap(tester, 'server.network_add_current');
      expect(rig.networks.saved, {
        'two': ['Office', 'Lab'],
        'srv': ['Home'],
      });
      expect(find.text('Lab'), findsOneWidget);
      await tester.tap(byLogId('server.network_remove').at(0));
      await tester.tap(byLogId('server.network_remove').at(1));
      await tester.pumpAndSettle();
      expect(rig.networks.saved, {
        'srv': ['Home'],
      });

      expect(rig.profile, before);
      expect(rig.container.read(homeNetworksProvider), ['Home']);
    });

    Finder name() => find.descendant(
      of: byLogId('server.name'),
      matching: find.byType(EditableText),
    );

    testWidgets('a name is kept once typed, and is the title', (tester) async {
      await open(tester);
      expect(find.text('work.example.com'), findsOneWidget);
      await tester.enterText(name(), 'W');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(name(), 'Work');
      await tester.pump(const Duration(milliseconds: 300));
      expect(two().label, isNull, reason: 'still typing');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(two().label, 'Work');
      expect(find.text('Work'), findsNWidgets(2));

      await tester.enterText(name(), '  ');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(two().label, isNull);
      expect(find.text('work.example.com'), findsOneWidget);
    });

    testWidgets('leaving at once keeps the name', (tester) async {
      await open(tester);
      await tester.enterText(name(), 'Work');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        rig.container.read(settingsRepositoryProvider).loadServer('two')?.label,
        'Work',
      );
      expect(rig.profile!.label, isNull);
    });

    testWidgets('a name typed before the removal does not bring it back', (
      tester,
    ) async {
      await open(tester);
      await tester.enterText(name(), 'Work');
      await rig.tap(tester, 'server.sign_out_remove');
      await rig.tap(tester, 'server.remove_confirm.confirm');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.byType(ServerScreen), findsNothing);
      expect(rig.container.read(serversProvider).map((s) => s.id), ['srv']);
      expect(rig.networks.saved.keys, ['srv']);
      expect(tester.takeException(), isNull);
    });

    for (final scale in testTextScales) {
      testWidgets('fits at text scale $scale', (tester) async {
        await open(tester, scale: scale);
        await tester.enterText(
          name(),
          'The print farm in the basement of the old school building',
        );
        await tester.pumpAndSettle(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
      });
    }
  });

  for (final scale in testTextScales) {
    testWidgets('fits at text scale $scale', (tester) async {
      await rig.pump(
        tester,
        localUrl: 'http://a-rather-long-name.home.example.com:8000/bambuddy',
        home: ['A network with a name of 32 byte'],
        scale: scale,
      );
      expect(tester.takeException(), isNull);
      await rig.tap(tester, 'server.address_local');
      expect(tester.takeException(), isNull);
      await rig.tap(tester, 'server.address_gateway');
      expect(tester.takeException(), isNull);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      (await draftOf(tester)).setCa(_ca);
      await rig.tap(tester, 'server.address_certificates');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the app itself carries the words of the shared screens', (
    tester,
  ) async {
    for (final locale in AppLocalizations.supportedLocales) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(locale),
          locale: locale,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) =>
                Text(ServerLocalizations.of(context).serverSignOutRemove),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: '$locale');
    }
  });

  test('the disclosure names the features the store listing names', () {
    String plain(String text) => text.replaceAll(RegExp(r'\s+'), ' ');
    final listing = plain(
      File('docs/90-play-store-listing.md').readAsStringSync(),
    );
    for (final locale in AppLocalizations.supportedLocales) {
      var features = plain(lookupAppLocalizations(locale).homeWifiFeatures);
      // The French disclosure reads "permettre à", which takes no article.
      if (locale.languageCode == 'fr') {
        features = features
            .replaceFirst('vos alertes', 'les alertes')
            .replaceFirst('vos widgets', 'les widgets');
      }
      expect(listing, contains(features), reason: '$locale');
    }
  });
}

class _FullDisk implements HomeNetworks {
  @override
  Future<List<String>> read(String serverId) async => const [];

  @override
  Future<void> write(String serverId, List<String> ssids) async =>
      throw const FileSystemException('full');
}
