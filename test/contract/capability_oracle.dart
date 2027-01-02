/// The capability specs asked of a REAL server's own OpenAPI document: the
/// runtime and the oracle are one piece of code (docs/20-printbuddy-support.md §4.2),
/// so a server whose document stops saying what the app believes fails here
/// before it reaches a user.
///
/// Called by `capability_specs_contract_test.dart` (the Bambuddy images) and
/// `printbuddy_capability_specs_contract_test.dart` (the fork).
library;

import 'dart:convert';
import 'dart:io';

import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/api/api_client.dart';
import 'package:bambuddy_mobile/core/api/capabilities/capability_specs.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_identity.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_manifest.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_manifest_repository.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

class _MemoryStore implements ManifestStore {
  String? value;

  @override
  String? read() => value;

  @override
  Future<void> write(String? v) async => value = v;
}

void defineCapabilityOracle({required String? skip}) {
  group('capability specs against the server\'s own document', skip: skip, () {
    late Dio bare;
    late ServerIdentity identity;
    late String documentText;
    late ServerManifest manifest;
    late Map<String, Object?> recorded;

    setUpAll(() async {
      // Both routes answer without a session, which is why the app may read the
      // document before it knows who is signed in.
      bare = createBareDio()..options.baseUrl = contractBaseUrl;
      final version = await bare.get<Object>(Endpoints.updatesVersion);
      identity = ServerIdentity.tryParse(version.data)!;
      final doc = await bare.get<String>(
        Endpoints.openApi,
        options: Options(responseType: ResponseType.plain),
      );
      documentText = doc.data!;
      manifest = reduceManifest(documentText)!;
      recorded =
          (jsonDecode(
                    File(
                      'test/contract/expected_capabilities.json',
                    ).readAsStringSync(),
                  )
                  as Map<String, Object?>)['servers']!
              as Map<String, Object?>;
    });

    test('every question can be read off this document', () {
      final unknown = [
        for (final f in capabilitySpecs.keys)
          if (manifest.declares(f) == null) f.name,
      ];

      expect(
        unknown,
        isEmpty,
        reason: 'a spec that cannot read a real schema is a bug in the spec',
      );
      expect(manifest.chamberTargetMaxC, isNotNull);
    });

    test('a Bambuddy\'s table never claims what its own document lacks', () {
      final version = identity.version;
      if (version == null) {
        markTestSkipped(
          '${identity.rawVersion} is not a Bambuddy number: no table to check',
        );
        return;
      }
      final over = [
        for (final f in capabilitySpecs.keys)
          if (version.supports(f) && manifest.declares(f) == false) f.name,
      ];

      expect(
        over,
        isEmpty,
        reason: 'the table offers a control the server cannot take',
      );
    });

    test(
      'the chamber bound is never lower than the table\'s, and never above 65',
      () {
        final version = identity.version;
        if (version != null) {
          expect(
            manifest.chamberMaxTargetC,
            greaterThanOrEqualTo(version.chamberMaxTargetC),
          );
        }
        expect(manifest.chamberMaxTargetC, lessThanOrEqualTo(65));
      },
    );

    test('says what was recorded for this build', () {
      final entry = recorded[identity.buildId];
      if (entry == null) {
        // Not a failure: a daily and a dev image move. What it says is printed so
        // that the next recording is a copy.
        markTestSkipped(
          'no verdicts recorded for ${identity.buildId}; it says '
          '${jsonEncode(manifest.toJson())}',
        );
        return;
      }
      final expected = entry as Map<String, Object?>;
      expect(identity.flavor.id, expected['flavor']);
      expect(manifest.declared, expected['declared']);
      expect(manifest.chamberTargetMaxC, expected['chamberTargetMaxC']);
    });

    test(
      'the repository, through the app\'s own client, reads the same answers',
      () async {
        final dio = await authenticatedDio();
        final repository = ServerManifestRepository(dio, _MemoryStore());

        final loaded = await repository.load(
          serverId: serverTag(contractBaseUrl),
          flavor: identity.flavor,
          identity: identity,
        );

        expect(loaded?.declared, manifest.declared);
        expect(loaded?.chamberTargetMaxC, manifest.chamberTargetMaxC);
      },
    );
  });
}
