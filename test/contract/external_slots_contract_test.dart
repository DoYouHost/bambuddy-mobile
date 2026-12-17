import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/core/models/external_slot.dart';
import 'package:bambuddy_mobile/data/printer_commands_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// The names and links of the external spool inputs (server #3874) against a
/// real server: what the read lists, what a save stores and trims, what it
/// refuses, and that a server before the route reads as "no names".
///
/// Every test leaves the printer's inputs as it found them, since the server
/// keeps what a save wrote and the files after this one read the same rows.
void main() {
  group('external slots contract', skip: contractSkipReason, () {
    late Dio dio;
    late PrinterCommandsRepository commands;
    late int printerId;
    late bool supported;

    setUpAll(() async {
      dio = await authenticatedDio();
      commands = PrinterCommandsRepository(dio);
      printerId = await _seededPrinter(dio);
      supported = await contractServes(ServerFeature.externalSlots);
    });

    Future<void> clear() async {
      if (!supported) return;
      for (final tray in [254, 255]) {
        await commands.saveExternalSlot(printerId, tray);
      }
    }

    setUp(clear);
    tearDownAll(clear);

    test(
      'a server before the route reads as no names, not a failure',
      () async {
        if (supported) {
          markTestSkipped('the server has the route');
          return;
        }
        expect((await commands.externalSlots(printerId)).byTray, isEmpty);
        // 404 on the route is the route missing here: its handler looks no row
        // up, so the latch settles on it and the card never asks again.
        expect(await commands.externalSlotsCapability.supported, isFalse);
      },
    );

    test('a printer with no names lists none, and so does one that does not '
        'exist', () async {
      if (!supported) {
        markTestSkipped('the server has no external slot names (#3874)');
        return;
      }
      expect((await commands.externalSlots(printerId)).byTray, isEmpty);
      // What makes a 404 on the read mean "no route": the handler never raises
      // one of its own, not even for an id it does not know.
      final unknown = await dio.get<Map<String, dynamic>>(
        Endpoints.externalSlots(999999),
        options: Options(validateStatus: (_) => true),
      );
      expect(unknown.statusCode, 200);
      expect(unknown.data, isEmpty);
    });

    test('a save is stored, trimmed, listed and cleared', () async {
      if (!supported) {
        markTestSkipped('the server has no external slot names (#3874)');
        return;
      }
      final saved = await commands.saveExternalSlot(
        printerId,
        254,
        name: '  Spool box ',
        link: ' http://192.168.1.40:8080/ ',
      );
      expect(saved.name, 'Spool box');
      expect(saved.link, 'http://192.168.1.40:8080/');

      await commands.saveExternalSlot(printerId, 255, name: 'Dryer');
      final listed = await commands.externalSlots(printerId);
      expect(listed.byTray.keys.toSet(), {254, 255});
      expect(listed.nameOf(254), 'Spool box');
      expect(listed.linkOf(254), 'http://192.168.1.40:8080/');
      expect(listed.nameOf(255), 'Dryer');
      expect(listed.linkOf(255), isNull);

      // A name without a link keeps the name, a link without a name the link.
      await commands.saveExternalSlot(printerId, 254, link: 'https://a.lan/');
      final linkOnly = (await commands.externalSlots(printerId)).byTray[254]!;
      expect(linkOnly.name, isNull);
      expect(linkOnly.link, 'https://a.lan/');

      // Both empty forgets the input; the server never lists an empty row.
      await commands.saveExternalSlot(printerId, 254);
      expect((await commands.externalSlots(printerId)).byTray.keys, [255]);
    });

    test('the longest name is kept and one more is refused', () async {
      if (!supported) {
        markTestSkipped('the server has no external slot names (#3874)');
        return;
      }
      final longest = 'é' * externalSlotNameMax;
      expect(
        (await commands.saveExternalSlot(printerId, 254, name: longest)).name,
        longest,
      );
      await expectLater(
        commands.saveExternalSlot(printerId, 254, name: '$longest\u00e9'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 422)),
      );
      // The refusal changed nothing.
      expect((await commands.externalSlots(printerId)).nameOf(254), longest);
    });

    test('what is not an address the server would store is a 422 the editor '
        'words as a link problem', () async {
      if (!supported) {
        markTestSkipped('the server has no external slot names (#3874)');
        return;
      }
      for (final link in [
        'javascript:alert(1)',
        'feeder.local',
        'ftp://feeder.local/',
        'http://feeder local/',
        'http://127.1/',
        'http://feeder.local:0/',
        'http://feeder.local:65536/',
        'http://feeder.local\\path',
      ]) {
        await expectLater(
          commands.saveExternalSlot(printerId, 254, name: 'x', link: link),
          throwsA(
            isA<ApiException>().having((e) => e.statusCode, 'status', 422),
          ),
          reason: link,
        );
      }
      expect((await commands.externalSlots(printerId)).byTray, isEmpty);
    });

    test('a tray that is no external input is a 422, an unknown printer a '
        '404', () async {
      if (!supported) {
        markTestSkipped('the server has no external slot names (#3874)');
        return;
      }
      await expectLater(
        commands.saveExternalSlot(printerId, 3, name: 'x'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 422)),
      );
      await expectLater(
        commands.saveExternalSlot(999999, 254, name: 'x'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 404)),
      );
    });

    test('the editor\'s own writes are accepted, and stored as sent', () async {
      if (!supported) {
        markTestSkipped('the server has no external slot names (#3874)');
        return;
      }
      // Recorded by the card's widget test in printer_card_test.dart: a rename
      // with a link on one input, and the other cleared.
      await commands.saveExternalSlot(printerId, 255, name: 'To be cleared');
      final answers = await replayWrites(
        dio,
        recordedWrites('external_slot_save'),
        item: printerId,
      );
      for (final a in answers) {
        expect(a.statusCode, 200, reason: '${a.data}');
      }
      final stored = await commands.externalSlots(printerId);
      expect(stored.nameOf(254), 'Spool box');
      expect(stored.linkOf(254), 'http://192.168.1.40:8080/');
      expect(stored.byTray.containsKey(255), isFalse);
    });
  });
}

Future<int> _seededPrinter(Dio dio) async {
  final printers = (await dio.get<List<dynamic>>(Endpoints.printers)).data!;
  return (printers.firstWhere(isSeededRow) as Map<String, dynamic>)['id']
      as int;
}
