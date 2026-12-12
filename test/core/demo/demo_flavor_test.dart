import 'dart:convert';
import 'dart:io';

import 'package:bambuddy_mobile/core/api/api_client.dart';
import 'package:bambuddy_mobile/core/api/capabilities/capability_specs.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_flavor.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_identity.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_manifest.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:bambuddy_mobile/core/demo/demo_backend.dart';
import 'package:bambuddy_mobile/core/demo/demo_openapi.dart';
import 'package:bambuddy_mobile/core/demo/demo_upload_adapter.dart';
import 'package:bambuddy_mobile/core/auth/credentials_store.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// The demo can play a Printbuddy. What that has to mean: the app, asking the
/// demo what it asks a server, gets the answers a measured Printbuddy gives
/// (`test/contract/expected_capabilities.json`), and a Bambuddy demo is as it was.
void main() {
  Dio demo(ServerFlavor flavor) {
    final backend = DemoBackend.fresh()..flavor = flavor;
    return Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
      ..httpClientAdapter = DemoUploadAdapter(backend, latency: Duration.zero);
  }

  group('the addresses', () {
    test('three of them are the demo, and only one is the Printbuddy', () {
      for (final url in [
        'http://demo',
        'http://demo.bambuddy.app',
        'http://demo-printbuddy',
        'http://DEMO-PRINTBUDDY:8000',
      ]) {
        expect(DemoConfig.isDemoUrl(url), isTrue, reason: url);
      }
      expect(
        DemoConfig.isDemoUrl('http://demo-printbuddy.example.com'),
        isFalse,
      );
      expect(DemoConfig.isDemoUrl('http://demos'), isFalse);

      expect(DemoConfig.isPrintbuddyDemoUrl('http://demo'), isFalse);
      expect(
        DemoConfig.isPrintbuddyDemoUrl('http://demo.bambuddy.app'),
        isFalse,
      );
      expect(DemoConfig.isPrintbuddyDemoUrl('http://demo-printbuddy'), isTrue);
    });

    test('each names its canonical address', () {
      expect(
        DemoConfig.canonical('http://demo.bambuddy.app'),
        DemoConfig.baseUrl,
      );
      expect(
        DemoConfig.canonical('http://DEMO-PRINTBUDDY'),
        DemoConfig.printbuddyBaseUrl,
      );
    });
  });

  group('the identity it answers with', () {
    Future<ServerIdentity> identityOf(Dio dio) async {
      final res = await dio.get<Object>('/api/v1/updates/version');
      return ServerIdentity.tryParse(res.data)!;
    }

    test('a Bambuddy demo is the Bambuddy it was', () async {
      final id = await identityOf(demo(ServerFlavor.bambuddy));
      expect(id.flavor, ServerFlavor.bambuddy);
      expect(id.version, isNotNull);
    });

    test(
      'a Printbuddy demo is a Printbuddy, with no Bambuddy number',
      () async {
        final id = await identityOf(demo(ServerFlavor.printbuddy));
        expect(id.flavor, ServerFlavor.printbuddy);
        expect(id.version, isNull);
        expect(id.rawVersion, '0.2.5.7b1');
      },
    );
  });

  group('what the app reads off its document', () {
    late Map<String, dynamic> printbuddy;

    setUpAll(() {
      final recorded =
          (jsonDecode(
                    File(
                      'test/contract/expected_capabilities.json',
                    ).readAsStringSync(),
                  )
                  as Map<String, dynamic>)['servers']
              as Map<String, dynamic>;
      printbuddy =
          (recorded.values.firstWhere(
                    (v) => (v as Map)['flavor'] == 'printbuddy',
                  )
                  as Map)['declared']
              as Map<String, dynamic>;
    });

    Future<ServerManifest> manifestOf(Dio dio) async {
      final res = await dio.get<Object>('/openapi.json');
      return reduceManifest(jsonEncode(res.data))!;
    }

    test('it answers every question as the measured Printbuddy does', () async {
      final manifest = await manifestOf(demo(ServerFlavor.printbuddy));

      final differ = [
        for (final f in ServerFeature.values)
          if (printbuddy.containsKey(f.name) &&
              manifest.declares(f) != printbuddy[f.name])
            '${f.name}: demo ${manifest.declares(f)}, measured ${printbuddy[f.name]}',
      ];
      expect(differ, isEmpty);
    });

    test('what the demo lacks is what the recorded Printbuddy lacks', () {
      final recordedLacks = {
        for (final e in printbuddy.entries)
          if (e.value == false) e.key,
      };
      expect(
        {for (final f in demoPrintbuddyLacks) f.name},
        recordedLacks,
        reason: 'update demoPrintbuddyLacks with expected_capabilities.json',
      );
    });

    test('every question the catalogue holds has an answer', () async {
      final manifest = await manifestOf(demo(ServerFlavor.printbuddy));
      final unknown = [
        for (final f in capabilitySpecs.keys)
          if (manifest.declares(f) == null) f.name,
      ];
      expect(unknown, isEmpty);
    });
  });

  group('its printers', () {
    Future<List<Map<String, dynamic>>> rows(Dio dio) async =>
        ((await dio.get<List<dynamic>>(
          '/api/v1/printers/',
        )).data!).cast<Map<String, dynamic>>();

    test(
      'carry none of what a Bambuddy added, as a Printbuddy\'s do not',
      () async {
        for (final row in await rows(demo(ServerFlavor.printbuddy))) {
          for (final key in [
            'wear_cost_per_hour',
            'dispatch_priority',
            'require_plate_clear',
            'plate_capacity',
            'plates_remaining',
            'plate_changer_show_count',
            'wled_config',
          ]) {
            expect(
              row.containsKey(key),
              isFalse,
              reason: '${row['name']} $key',
            );
          }
        }
      },
    );

    test('a Bambuddy demo still carries them', () async {
      final all = await rows(demo(ServerFlavor.bambuddy));
      expect(all.any((r) => r.containsKey('plate_capacity')), isTrue);
      expect(all.any((r) => r.containsKey('wear_cost_per_hour')), isTrue);
    });
  });

  group('the client', () {
    tearDown(() => DemoBackend.instance.flavor = ServerFlavor.bambuddy);

    Future<ServerIdentity> askedThrough(String baseUrl) async {
      final client = ApiClient(
        profile: ServerProfile(baseUrl: baseUrl, authMode: AuthMode.none),
        credentials: InMemoryCredentialsStore(),
      );
      final res = await client.dio.get<Object>('/api/v1/updates/version');
      return ServerIdentity.tryParse(res.data)!;
    }

    test('built for the Printbuddy demo, talks to a Printbuddy', () async {
      expect(
        (await askedThrough(DemoConfig.printbuddyBaseUrl)).flavor,
        ServerFlavor.printbuddy,
      );
    });

    test(
      'built for the Bambuddy demo after it, talks to a Bambuddy again',
      () async {
        await askedThrough(DemoConfig.printbuddyBaseUrl);
        expect(
          (await askedThrough(DemoConfig.baseUrl)).flavor,
          ServerFlavor.bambuddy,
        );
      },
    );
  });
}
