import 'dart:convert';
import 'dart:io';

import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/api_key.dart';
import 'package:bambuddy_mobile/core/models/spool_preset_override.dart';
import 'package:bambuddy_mobile/core/models/supplier.dart';
import 'package:bambuddy_mobile/data/api_keys_repository.dart';
import 'package:bambuddy_mobile/data/archive_repository.dart';
import 'package:bambuddy_mobile/data/inventory_repository.dart';
import 'package:bambuddy_mobile/data/inventory_source.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/location_sensors_repository.dart';
import 'package:bambuddy_mobile/data/printer_files_repository.dart';
import 'package:bambuddy_mobile/data/scheduled_drying_repository.dart';
import 'package:bambuddy_mobile/data/suppliers_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// The rows lowered to 1.2.5.7, the release whose document already served them:
/// each route answers the app, and each write is read back. The print log, the
/// slicer's two rows, the queue variants and the outcome are proven in their own
/// files.
const _release = (1, 2, 5, 7);
const _prefix = 'contract-gate-';

const _pixelPng =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk'
    'YPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';

void main() {
  group('rows of 1.2.5.7', skip: flavorSkipReason('bambuddy'), () {
    late Dio dio;
    late int printerId;
    var below = false;

    setUpAll(() async {
      dio = await authenticatedDio();
      below = await contractBaseBelow(_release);
      final printers = (await dio.get<List<dynamic>>(Endpoints.printers)).data!;
      printerId =
          (printers.firstWhere(isSeededRow) as Map<String, dynamic>)['id']
              as int;
    });

    /// [body] on a server at or past the release, a skip below it.
    void gated(String name, Future<void> Function() body) =>
        test(name, () async {
          if (below) return markTestSkipped('the server predates 1.2.5.7');
          await body();
        });

    gated('a chamber takes 65 and not 66', () async {
      if (brokerSkipReason case final reason?) return markTestSkipped(reason);
      const serial = '00W09A000000393';
      final h2d = await createBrokerPrinter(
        dio,
        name: 'Contract gate H2D',
        serial: serial,
        model: 'H2D',
      );
      addTearDown(() => dio.delete<void>(Endpoints.printer(h2d)));
      await reportUntil(
        dio,
        printerId: h2d,
        serial: serial,
        report: {'gcode_state': 'IDLE', 'chamber_temper': 30},
        what: 'the H2D',
        ready: (s) => s.connected == true,
      );

      Future<Response<dynamic>> heat(int target) => dio.post<dynamic>(
        Endpoints.chamberTemperature(h2d),
        queryParameters: {'target': target},
        options: Options(validateStatus: (_) => true),
      );
      final command = await firstRequest(serial, () async {
        final answer = await heat(65);
        expect(answer.statusCode, 200, reason: '${answer.data}');
      }, where: (print) => print['command'] == 'gcode_line');
      expect(command['param'], contains('M141 S65'));
      expect((await heat(66)).statusCode, 422);
    });

    gated('the slim user list answers', () async {
      final users = (await dio.get<List<dynamic>>(Endpoints.usersSlim)).data!;
      expect(users, isNotEmpty);
    });

    gated('a label sheet\'s starting position is read, not dropped', () async {
      // An ignored field answers the same to any value; a read one is bounded.
      final answer = await dio.post<dynamic>(
        Endpoints.inventoryLabels,
        data: {
          'spool_ids': [1],
          'template': 'avery_l7160',
          'starting_position': 0,
        },
        options: Options(validateStatus: (_) => true),
      );
      expect(answer.statusCode, 422, reason: '${answer.data}');
      expect(jsonEncode(answer.data), contains('starting_position'));
    });

    gated('a printer download is prepared as a job', () async {
      final files = PrinterFilesRepository(dio);
      // The stand-in lists no files: a job over a path is prepared all the same.
      final job = await files.startDownloadJob(
        printerId,
        paths: ['/${_prefix}print.gcode'],
        sizes: const {},
        filename: '${_prefix}job.zip',
      );
      expect(job, isNotNull);
      addTearDown(() => files.cancelDownloadJob(printerId, job!.jobId));
      expect(await files.downloadJob(printerId, job!.jobId), isNotNull);
    });

    gated('a drying is scheduled, listed and cancelled', () async {
      if (brokerSkipReason case final reason?) return markTestSkipped(reason);
      final dryings = ScheduledDryingRepository(dio);
      // The seeded X1C reports no firmware that takes a drying; an X1E has no bar.
      const serial = '00W09A000000394';
      final x1e = await createBrokerPrinter(
        dio,
        name: 'Contract gate dryer',
        serial: serial,
        model: 'X1E',
      );
      addTearDown(() => dio.delete<void>(Endpoints.printer(x1e)));
      final created = await dryings.create(
        printerId: x1e,
        amsId: 0,
        temp: 45,
        durationHours: 4,
        startAfter: DateTime.now().add(const Duration(days: 1)),
      );
      addTearDown(() => dryings.cancel(created.id));

      final listed = await dryings.list(printerId: x1e);
      expect(listed.map((d) => d.id), contains(created.id));
    });

    gated('an archive names the media its printer holds', () async {
      final archives = ArchiveRepository(dio);
      final library = LibraryRepository(dio);
      final file = (await library.listFiles()).firstWhere(
        (f) => f.filename == 'contract-probe.3mf',
      );
      final bytes = (await dio.get<List<int>>(
        '${Endpoints.libraryFile(file.id)}/download',
        options: Options(responseType: ResponseType.bytes),
      )).data!;
      final uploaded = await dio.post<Map<String, dynamic>>(
        '${Endpoints.archives}upload',
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes(
            bytes,
            filename: '${_prefix}media.3mf',
          ),
        }),
      );
      final id = uploaded.data!['id'] as int;
      addTearDown(() => archives.delete(id, purgeStats: true));

      expect(await archives.printerMedia(id), isNotNull);
      expect(archives.printerMediaCapability.observedAnswer, isTrue);
    });

    gated('the location sensors answer', () async {
      final sensors = LocationSensorsRepository(dio);
      await sensors.listBindings();
      expect(sensors.sensorsCapability.observedAnswer, isTrue);
    });

    gated('a spool keeps a preset per model', () async {
      final spool =
          (await dio.post<Map<String, dynamic>>(
                Endpoints.inventorySpools,
                data: {'material': 'PLA', 'brand': '${_prefix}presets'},
              )).data!['id']
              as int;
      addTearDown(
        () => dio.delete<void>('${Endpoints.inventorySpools}/$spool'),
      );
      final inventory = InventoryRepository(NativeInventorySource(dio));

      await inventory.savePresetOverrides(spool, const [
        SpoolPresetOverride(
          printerModel: 'X1C',
          slicerFilament: 'GFL99',
          slicerFilamentName: 'Generic PLA',
        ),
      ]);

      final stored = await inventory.fetchPresetOverrides(spool);
      expect(stored.single.printerModel, 'X1C');
      expect(stored.single.slicerFilament, 'GFL99');
      expect(stored.single.slicerFilamentName, 'Generic PLA');
    });

    gated('a library file keeps its link, notes and photo', () async {
      final library = LibraryRepository(dio);
      deleteUploadsAfter(library, _prefix);
      final file = await uploadModel(
        library,
        '${_prefix}link.stl',
        utf8.encode('solid a\nendsolid a\n'),
      );

      await library.setFileLink(file, 'https://example.org/model');

      final listed = (await library.listFiles()).firstWhere(
        (f) => f.id == file,
      );
      expect(listed.externalUrl, 'https://example.org/model');

      await library.setFileNotes(file, 'two walls');
      final dir = await Directory.systemTemp.createTemp(_prefix);
      addTearDown(() => dir.delete(recursive: true));
      final photo = File('${dir.path}/shot.png');
      await photo.writeAsBytes(base64Decode(_pixelPng));
      await library.addFilePhoto(
        file,
        filePath: photo.path,
        filename: 'shot.png',
      );

      final row = (await library.listFiles()).firstWhere((f) => f.id == file);
      expect(row.hasNotes, isTrue);
      expect(row.photoCount, 1);
      final detail = await library.fileDetail(file);
      expect(detail.notes, 'two walls');
      await library.deleteFilePhoto(file, detail.photos.single);
      expect((await library.fileDetail(file)).photos, isEmpty);
    });

    gated('an API key keeps the notification scope', () async {
      final keys = ApiKeysRepository(dio);
      final created = await keys.create(
        const ApiKeyCreateInput(
          name: '${_prefix}key',
          scopes: {ApiKeyScope.sendNotifications},
        ),
      );
      addTearDown(() => keys.delete(created.apiKey.id));

      final stored = (await keys.list()).firstWhere(
        (k) => k.id == created.apiKey.id,
      );
      expect(stored.scopes, contains(ApiKeyScope.sendNotifications));
    });

    gated('a supplier is kept on a spool', () async {
      final suppliers = SuppliersRepository(dio);
      final supplier = await suppliers.createSupplier(
        const SupplierDraft(name: '${_prefix}shop'),
      );
      // Last registered runs first: the spool has to let go of the supplier.
      addTearDown(() => suppliers.deleteSupplier(supplier.id));
      final spool =
          (await dio.post<Map<String, dynamic>>(
                Endpoints.inventorySpools,
                data: {'material': 'PLA', 'brand': '${_prefix}supplier'},
              )).data!['id']
              as int;
      addTearDown(
        () => dio.delete<void>('${Endpoints.inventorySpools}/$spool'),
      );

      await suppliers.saveSpoolLinks(spool, [
        SpoolSupplierLink(supplierId: supplier.id, isPurchaseSource: true),
      ], backend: InventoryBackend.native);

      final stored = (await dio.get<Map<String, dynamic>>(
        '${Endpoints.inventorySpools}/$spool',
      )).data!;
      expect(
        (stored['suppliers'] as List).single,
        allOf(
          containsPair('supplier_id', supplier.id),
          containsPair('is_purchase_source', true),
        ),
      );
      expect(
        (await suppliers.fetchStats()).map((s) => s.supplierId),
        contains(supplier.id),
      );
    });
  });
}
