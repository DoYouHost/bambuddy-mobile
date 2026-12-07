import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/api_key.dart';
import 'package:bambuddy_mobile/core/models/threedfp.dart';
import 'package:bambuddy_mobile/data/threedfp_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// 3D Filament Profiles (#2981) against a real server pointed at
/// `tool/ci/fake_threedfp.py`: connecting, looking filaments up and linking a
/// spool. A server before it has none of these routes and skips.
void main() {
  group('3D Filament Profiles contract', skip: threedfpSkipReason, () {
    late Dio dio;
    late ThreeDfpRepository threedfp;
    var supported = false;
    int? spoolId;

    setUpAll(() async {
      dio = await authenticatedDio();
      threedfp = ThreeDfpRepository(dio);
      supported = await threedfp.status() != null;
    });

    tearDownAll(() async {
      if (!supported) return;
      for (final remove in [
        () => threedfp.disconnect(),
        () async {
          if (spoolId case final id?) {
            await dio.delete<dynamic>(Endpoints.inventorySpool(id));
          }
        },
      ]) {
        try {
          await remove();
        } catch (_) {}
      }
    });

    bool absent() {
      if (!supported) markTestSkipped('server has no 3DFP routes (#2981)');
      return !supported;
    }

    Matcher refusal(int status) => throwsA(
      isA<AppApiException>().having((e) => e.statusCode, 'status', status),
    );

    test('a server without the routes reads as such', () async {
      if (supported) return;
      expect(threedfp.capability.observedAnswer, isFalse);
      expect(await threedfp.spoolLink(spoolman: false, spoolId: 1), isNull);
    });

    test('connecting with a device code', () async {
      if (absent()) return;
      await threedfp.disconnect();
      expect((await threedfp.status())!.connected, isFalse);
      await expectLater(threedfp.lookup('101'), refusal(409));

      final code = await threedfp.deviceStart();
      expect(code.userCode, 'ABCD-1234');
      expect(code.verificationUrl, startsWith('https://'));
      expect(code.interval, const Duration(seconds: 1));
      expect(await threedfp.devicePoll(), ThreeDfpPoll.pending);
      expect(await threedfp.devicePoll(), ThreeDfpPoll.complete);

      final status = (await threedfp.status())!;
      expect(status.connected, isTrue);
      expect(status.email, 'contract@example.com');
      final account = await threedfp.account();
      expect(account.plan, 'free');
      expect(account.quotaRemaining, 97);
      expect(account.quotaLimit, 100);
      expect(account.canSync, isFalse);
      expect(account.upgradeUrl, startsWith('https://'));
    });

    test('a barcode answers summaries, an id the whole filament', () async {
      if (absent()) return;
      final found = await threedfp.lookup('4012345678901');
      expect(found.map((f) => f.id), [101, 102]);
      expect(found.every((f) => f.isSummary), isTrue);
      expect(found.last.rgb, '#009999');

      final full = await threedfp.filament(102);
      expect(full.isSummary, isFalse);
      expect(full.discontinued, isTrue);
      expect(full.title, 'Polymaker PETG Basic Teal');
      expect(full.nominalWeight, 1000);
      expect(full.spoolWeight, 201);
      expect(full.stores.map((s) => s.inStock), [true, false]);
      expect(full.stores.first.price, 29.99);

      final linked = await threedfp.lookup(
        'https://3dfilamentprofiles.com/filament/details/101',
      );
      expect(linked.single.isSummary, isFalse);
    });

    test('what cannot be answered says why', () async {
      if (absent()) return;
      expect(await threedfp.lookup('00000000'), isEmpty);
      await expectLater(threedfp.lookup('galaxy black'), refusal(400));
      await expectLater(threedfp.lookup('4999999999999'), refusal(429));
    });

    test('a spool keeps the filament it is linked to', () async {
      if (absent()) return;
      final spool = await dio.post<Map<String, dynamic>>(
        Endpoints.inventorySpools,
        data: {'material': 'PLA', 'brand': 'contract-3dfp'},
      );
      final id = spoolId = spool.data!['id'] as int;
      Future<int?> linked() async =>
          (await threedfp.spoolLink(spoolman: false, spoolId: id))!.filamentId;

      expect(await linked(), isNull);
      await threedfp.setSpoolLink(
        spoolman: false,
        spoolId: id,
        filamentId: 101,
      );
      expect(await linked(), 101);
      await threedfp.setSpoolLink(
        spoolman: false,
        spoolId: id,
        filamentId: null,
      );
      expect(await linked(), isNull);
    });

    Future<List<Response<dynamic>>> replay(
      List<SentWrite> writes, {
      int? item,
    }) async {
      final answers = await replayWrites(dio, writes, item: item);
      for (final answer in answers) {
        expect(answer.statusCode, lessThan(300), reason: '${answer.data}');
      }
      return answers;
    }

    // `threedfp_screen_test.dart` records them.
    test('what the account screen sends is taken', () async {
      if (absent()) return;
      await threedfp.disconnect();
      final writes = recordedWrites('threedfp_connect');
      await replay(writes.take(writes.length - 1).toList());
      expect((await threedfp.status())!.connected, isTrue);
      await replay([writes.last]);
      expect((await threedfp.status())!.connected, isFalse);

      // The tests after this one expect an account.
      await threedfp.deviceStart();
      await threedfp.devicePoll();
      expect(await threedfp.devicePoll(), ThreeDfpPoll.complete);
    });

    // `spool_form_threedfp_test.dart` records them, on spools 40 and 3.
    test('what the spool form sends is taken', () async {
      if (absent()) return;
      final [create, link] = recordedWrites('spool_threedfp_create');
      final made = (await replay([create])).single.data as Map;
      final id = made['id'] as int;
      addTearDown(() => dio.delete<dynamic>(Endpoints.inventorySpool(id)));
      Future<int?> linked() async =>
          (await threedfp.spoolLink(spoolman: false, spoolId: id))!.filamentId;

      await replay([link], item: id);
      expect(await linked(), 102);

      await replay(recordedWrites('spool_threedfp_unlink'), item: id);
      expect(await linked(), isNull);
    });

    test('an API key with the cloud scope acts as its owner', () async {
      if (absent()) return;
      final withCloud = ThreeDfpRepository(
        await contractApiKeyDio(dio, {
          ApiKeyScope.readStatus,
          ApiKeyScope.accessCloud,
        }),
      );
      expect((await withCloud.status())!.connected, isTrue);
      expect(await withCloud.lookup('101'), hasLength(1));

      final without = ThreeDfpRepository(
        await contractApiKeyDio(dio, {ApiKeyScope.readStatus}),
      );
      expect(await without.status(), isNull);
      expect(without.capability.observedAnswer, isFalse);
    });
  });
}
