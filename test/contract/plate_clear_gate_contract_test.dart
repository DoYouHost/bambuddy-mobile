import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/data/watch_queue_gateway.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// A user who may clear a plate but not read `GET /settings` still has to learn
/// that the server waits for it (issue #82).
///
/// Writes `require_plate_clear` and puts it back.
void main() {
  group('plate-clear gate contract', skip: contractSkipReason, () {
    late Dio admin;
    late Object? original;

    Future<void> requirePlateClear(Object? value) => admin.put<dynamic>(
      Endpoints.appSettingsUpdate,
      data: {'require_plate_clear': value},
    );

    setUpAll(() async {
      admin = await authenticatedDio();
      final res = await admin.get<Map<String, dynamic>>(Endpoints.appSettings);
      original = res.data?['require_plate_clear'];
    });

    tearDownAll(() => requirePlateClear(original));

    test(
      'a user without settings:read is told, and told of a change',
      () async {
        final user = await contractUser(admin, [
          'printers:read',
          'printers:clear_plate',
        ]);
        await requirePlateClear(true);

        final refused = await user.dio.get<dynamic>(
          Endpoints.appSettings,
          options: Options(validateStatus: (_) => true),
        );
        expect(refused.statusCode, 403, reason: 'the premise of this test');

        final app = contractContainer(user.dio);
        expect(await settledGate<bool>(app, requirePlateClearProvider), isTrue);
        final watch = WatchQueueGateway(user.dio, authMode: () => AuthMode.jwt);
        expect(await watch.plateGate(), isTrue);

        await requirePlateClear(false);
        await app.read(serverUiPreferencesProvider.notifier).refresh();

        expect(
          await settledGate<bool>(app, requirePlateClearProvider),
          isFalse,
        );
        expect(await watch.plateGate(), isFalse);
      },
    );
  });
}
