import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/core/models/queue_settings.dart';
import 'package:bambuddy_mobile/core/settings/server_settings.dart';
import 'package:bambuddy_mobile/data/server_settings_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// The server half of what `test/core/settings/server_settings_test.dart`
/// assumes.
///
/// That suite proves the app copes with a settings map shaped a particular way.
/// It cannot prove bambuddy still produces that shape, because the map it reads
/// is one we wrote. Everything here is the other side of the same statements —
/// and each one is a rule the app already depends on somewhere, not a curiosity.
///
/// These tests WRITE settings. That is safe only because the workflow gives
/// every run a container created seconds earlier and destroyed with the job;
/// never point BAMBUDDY_CONTRACT_URL at a server anyone relies on.
void main() {
  group('settings contract', skip: contractSkipReason, () {
    late Dio dio;
    String? originalSnippets;

    setUpAll(() async {
      dio = await authenticatedDio();
      final res = await dio.get<Map<String, dynamic>>(Endpoints.appSettings);
      originalSnippets = res.data?['gcode_snippets'] as String?;
    });

    tearDownAll(() async {
      if (originalSnippets != null) {
        await dio.put<dynamic>(
          Endpoints.appSettingsUpdate,
          data: {'gcode_snippets': originalSnippets},
        );
      }
    });

    test('the trailing slash on the write route is load-bearing', () async {
      // Two constants for one resource looks like an oversight until this runs:
      // FastAPI serves the write at the slashed path only, and the unslashed
      // one is not a redirect that Dio would follow — it is a refusal.
      expect(Endpoints.appSettingsUpdate, '${Endpoints.appSettings}/');

      final unslashed = await dio.put<dynamic>(
        Endpoints.appSettings,
        data: {'auto_archive': true},
        options: Options(validateStatus: (_) => true),
      );
      expect(
        unslashed.statusCode,
        405,
        reason:
            'PUT ${Endpoints.appSettings} answered ${unslashed.statusCode}; if '
            'the server started accepting it, the two constants could collapse '
            'into one — but until then dropping the slash silently stops saving',
      );

      final slashed = await dio.put<Map<String, dynamic>>(
        Endpoints.appSettingsUpdate,
        data: {'auto_archive': true},
      );
      expect(slashed.statusCode, 200);
    });

    test('an unknown key is accepted and then silently dropped', () async {
      // This is load-bearing in a way that is easy to miss: the app decides
      // whether a server supports a setting by whether the key comes back from
      // GET. That gate only means anything while an unknown key is accepted
      // without complaint and left out of the response. A server that started
      // rejecting unknown keys, or echoing them back, would change the answer
      // to "supported" for every setting the app can name.
      const probe = 'contract_probe_key_that_should_not_exist';

      final put = await dio.put<dynamic>(
        Endpoints.appSettingsUpdate,
        data: {probe: 42},
        options: Options(validateStatus: (_) => true),
      );
      expect(
        put.statusCode,
        200,
        reason:
            'the server refused an unknown key, so absence-from-GET is no '
            'longer a usable capability gate',
      );

      final get = await dio.get<Map<String, dynamic>>(Endpoints.appSettings);
      expect(
        get.data!.containsKey(probe),
        isFalse,
        reason:
            'the server echoed an unknown key back; absence-from-GET would '
            'then report every nameable setting as supported',
      );
    });

    test('a blob field arrives as JSON inside a string', () async {
      // decodeSettingBlob has two branches — string and object — and its comment
      // says the object one is there in case a future server types these fields
      // properly. This pins which branch is the live one today, so that change
      // arrives as a failing test rather than as configuration quietly lost.
      const snippets = '{"X1C":[{"name":"Contract probe","gcode":"G28"}]}';

      await dio.put<dynamic>(
        Endpoints.appSettingsUpdate,
        data: {'gcode_snippets': snippets},
      );
      final get = await dio.get<Map<String, dynamic>>(Endpoints.appSettings);

      expect(
        get.data!['gcode_snippets'],
        isA<String>(),
        reason:
            'no longer a string — decodeSettingBlob\'s object branch is now '
            'the live path, and every caller should be re-read against it',
      );

      final decoded = get.data!.settingBlob('gcode_snippets');
      expect(decoded, isNotNull);
      expect(decoded!.keys, contains('X1C'));
    });

    test('pause_warning_minutes: sent from the server that has it, taken '
        'from 1 to 120, refused outside', () async {
      // The pause warning screen offers its slider only when GET answers this
      // key, so a key that is absent on an older server is the whole gate, and
      // the bounds are the server's own: 422, never a clamp.
      final before = (await dio.get<Map<String, dynamic>>(
        Endpoints.appSettings,
      )).data!;
      if (!before.containsKey('pause_warning_minutes')) {
        markTestSkipped('server predates pause_warning_minutes');
        return;
      }
      final original = before['pause_warning_minutes'];
      expect(original, isA<int>());
      addTearDown(
        () => dio.put<dynamic>(
          Endpoints.appSettingsUpdate,
          data: {'pause_warning_minutes': original},
        ),
      );

      Future<Response<dynamic>> put(int minutes) => dio.put<dynamic>(
        Endpoints.appSettingsUpdate,
        data: {'pause_warning_minutes': minutes},
        options: Options(validateStatus: (_) => true),
      );

      final ok = await put(7);
      expect(ok.statusCode, 200);
      expect((ok.data as Map)['pause_warning_minutes'], 7);
      final after = (await dio.get<Map<String, dynamic>>(
        Endpoints.appSettings,
      )).data!;
      expect(after['pause_warning_minutes'], 7);

      for (final minutes in [1, 120]) {
        expect((await put(minutes)).statusCode, 200, reason: '$minutes');
      }
      for (final minutes in [0, 121]) {
        expect((await put(minutes)).statusCode, 422, reason: '$minutes');
      }
    });

    test('queue_reread_unidentified_spools: sent from the server that has it, '
        'and the switch\'s write is kept', () async {
      final settings = ServerSettingsRepository(dio);
      const setting = QueueSetting.rereadSpools;
      final before = await settings.fetch();
      if (!before.containsKey(setting.key)) {
        return markTestSkipped('server predates #3131');
      }
      final original = QueueSettings.fromSettings(before).flag(setting);
      addTearDown(
        () => settings.update(QueueSettings.patch(setting, original)),
      );
      await settings.update(QueueSettings.patch(setting, false));

      // What the switch on the queue settings screen sends to turn it on.
      final [answer] = await replayWrites(
        dio,
        recordedWrites('queue_reread_spools'),
      );

      expect(answer.statusCode, 200, reason: '${answer.data}');
      expect((await settings.fetch())[setting.key], isTrue);
    });

    test('queue_wake_awaiting_plate_clear: sent from the server that has it, '
        'and the switch\'s write is kept', () async {
      final settings = ServerSettingsRepository(dio);
      const setting = QueueSetting.wakeAwaitingPlate;
      final before = await settings.fetch();
      if (!before.containsKey(setting.key)) {
        return markTestSkipped('server predates #3345');
      }
      final original = QueueSettings.fromSettings(before).flag(setting);
      addTearDown(
        () => settings.update(QueueSettings.patch(setting, original)),
      );
      await settings.update(QueueSettings.patch(setting, false));

      final [answer] = await replayWrites(
        dio,
        recordedWrites('queue_wake_awaiting_plate'),
      );

      expect(answer.statusCode, 200, reason: '${answer.data}');
      expect((await settings.fetch())[setting.key], isTrue);
    });

    test('delete_timelapse_from_printer: sent from the server that has it, '
        'and the switch\'s write is kept', () async {
      final settings = ServerSettingsRepository(dio);
      const setting = QueueSetting.deleteTimelapse;
      final before = await settings.fetch();
      if (!before.containsKey(setting.key)) {
        return markTestSkipped('server predates #2842');
      }
      final original = QueueSettings.fromSettings(before).flag(setting);
      addTearDown(
        () => settings.update(QueueSettings.patch(setting, original)),
      );
      await settings.update(QueueSettings.patch(setting, false));

      final [answer] = await replayWrites(
        dio,
        recordedWrites('archive_delete_timelapse'),
      );

      expect(answer.statusCode, 200, reason: '${answer.data}');
      expect((await settings.fetch())[setting.key], isTrue);
    });

    test('the server parses the blob rather than storing it whole', () async {
      // A well-formed JSON array is still refused: the field is specified as an
      // object keyed by printer model. Worth pinning because it tells us the
      // validation lives server-side — the app cannot write a blob shape the
      // server has not agreed to, whatever it manages to serialise.
      final res = await dio.put<dynamic>(
        Endpoints.appSettingsUpdate,
        data: {'gcode_snippets': '[{"name":"Home","gcode":"G28"}]'},
        options: Options(validateStatus: (_) => true),
      );

      expect(
        res.statusCode,
        422,
        reason:
            'a JSON array was accepted where an object keyed by printer model '
            'is specified; the server may have stopped validating this field',
      );
    });

    test(
      'low_stock_threshold: the write the screen sends is stored, taken '
      'from 0.1 to 99.9, refused outside, and read back as a number',
      () async {
        // The notification settings row shows the server's number when GET
        // carries the key, writes it as the screen recorded it, and the list and
        // the background alert both measure against it.
        final before = (await dio.get<Map<String, dynamic>>(
          Endpoints.appSettings,
        )).data!;
        expect(
          before.containsKey('low_stock_threshold'),
          isTrue,
          reason: 'GET /settings no longer carries the key the row is gated on',
        );
        expect(lowStockThresholdFrom(before), isNonZero);
        final original = before['low_stock_threshold'];
        addTearDown(
          () => dio.put<dynamic>(
            Endpoints.appSettingsUpdate,
            data: {'low_stock_threshold': original},
          ),
        );

        final replies = await replayWrites(
          dio,
          recordedWrites('low_stock_threshold'),
        );
        expect(replies.single.statusCode, 200);
        final after = (await dio.get<Map<String, dynamic>>(
          Endpoints.appSettings,
        )).data!;
        expect(after['low_stock_threshold'], 15.5);
        expect(lowStockThresholdFrom(after), 15.5);

        Future<Response<dynamic>> put(num value) => dio.put<dynamic>(
          Endpoints.appSettingsUpdate,
          data: {'low_stock_threshold': value},
          options: Options(validateStatus: (_) => true),
        );
        for (final value in [lowStockThresholdMin, lowStockThresholdMax]) {
          expect((await put(value)).statusCode, 200, reason: '$value');
        }
        for (final value in [0, 100]) {
          expect((await put(value)).statusCode, 422, reason: '$value');
        }
      },
    );
  });
}
