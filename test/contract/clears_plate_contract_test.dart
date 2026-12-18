import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/library_file.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// A job, a library file and an archive that clear their own plate (server #3576,
/// 1.3.3): what the app reads, what it sends, and what the server keeps.
///
/// An older server takes `clears_plate` on every write and keeps nothing, so the
/// same file proves the app offers the switch only where it would not vanish.
/// Written to pass on the newest server and on the last release alike: [served]
/// is whether the library listing carries the key.
void main() {
  group('clears its own plate', skip: contractSkipReason, () {
    late Dio dio;
    late LibraryRepository library;
    late QueueRepository queue;
    late LibraryFile file;
    late bool served;
    late bool original;

    Future<LibraryFile> reread() async =>
        (await library.listFiles()).firstWhere((f) => f.id == file.id);

    setUpAll(() async {
      dio = await authenticatedDio();
      library = LibraryRepository(dio);
      queue = QueueRepository(dio);
      final files = await library.listFiles();
      file = files.firstWhere((f) => f.filename == 'contract-probe.3mf');
      original = file.clearsPlate;
      final raw = (await dio.get<List<dynamic>>(
        Endpoints.libraryFiles,
        queryParameters: {'include_root': true},
      )).data!;
      served = (raw.first as Map).containsKey('clears_plate');
    });

    tearDownAll(() async {
      if (served) {
        await library.setFileClearsPlate(file.id, clearsPlate: original);
      }
    });

    test('rows carry the flag exactly when the server keeps it', () async {
      await library.listFiles();
      await queue.fetch();

      expect(library.clearsPlateCapability.observedAnswer, served);
      expect(queue.clearsPlateCapability.observedAnswer, served);
    });

    test('a file flag is kept, or dropped in silence', () async {
      await library.setFileClearsPlate(file.id, clearsPlate: true);

      expect((await reread()).clearsPlate, served);
    });

    test('a job takes its file\'s flag unless one is sent', () async {
      if (!served) return markTestSkipped('the server predates #3576');
      await library.setFileClearsPlate(file.id, clearsPlate: true);
      final before = {for (final i in await queue.fetch()) i.id};

      await queue.addFromLibraryFile(
        file.id,
        options: const QueueCreateOptions(manualStart: true),
      );
      await queue.addFromLibraryFile(
        file.id,
        options: const QueueCreateOptions(
          manualStart: true,
          clearsPlate: false,
        ),
      );
      final created = (await queue.fetch())
          .where((i) => !before.contains(i.id))
          .toList();
      try {
        expect(created, hasLength(2));
        expect(
          created.map((i) => i.clearsPlate).toList()
            ..sort((a, b) => a ? 1 : -1),
          [false, true],
          reason: 'inherited from the file, and overridden by the sent value',
        );
      } finally {
        for (final item in created) {
          await queue.delete(item.id);
        }
      }
    });

    test('an update and a bulk update are kept and read back', () async {
      if (!served) return markTestSkipped('the server predates #3576');
      final before = {for (final i in await queue.fetch()) i.id};
      await queue.addFromLibraryFile(
        file.id,
        quantity: 2,
        options: const QueueCreateOptions(
          manualStart: true,
          clearsPlate: false,
        ),
      );
      final created = (await queue.fetch())
          .where((i) => !before.contains(i.id))
          .toList();
      try {
        expect(created, hasLength(2));

        await queue.updateItem(created.first.id, clearsPlate: true);
        var rows = await queue.fetch();
        expect(
          rows.firstWhere((i) => i.id == created.first.id).clearsPlate,
          isTrue,
        );
        expect(
          rows.firstWhere((i) => i.id == created.last.id).clearsPlate,
          isFalse,
        );

        final result = await queue.bulkUpdate([
          for (final i in created) i.id,
        ], const QueueBulkChanges(clearsPlate: true));
        expect(result.updated, 2);
        rows = await queue.fetch();
        for (final i in created) {
          expect(rows.firstWhere((r) => r.id == i.id).clearsPlate, isTrue);
        }
      } finally {
        for (final item in created) {
          await queue.delete(item.id);
        }
      }
    });

    test('an upload with the flag is stored with it', () async {
      if (!served) return markTestSkipped('the server predates #3576');
      final bytes = (await dio.get<List<int>>(
        '${Endpoints.libraryFile(file.id)}/download',
        options: Options(responseType: ResponseType.bytes),
      )).data!;
      final res = await dio.post<Map<String, dynamic>>(
        Endpoints.libraryFiles,
        queryParameters: {'clears_plate': true},
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes(bytes, filename: 'clears-upload.3mf'),
        }),
      );
      final id = res.data!['id'] as int;
      try {
        final stored = (await library.listFiles()).firstWhere(
          (f) => f.id == id,
        );
        expect(stored.clearsPlate, isTrue);
      } finally {
        await dio.delete<dynamic>(Endpoints.libraryFile(id));
      }
    });

    test('an older server sends no key, so the app offers no switch', () async {
      if (served) return markTestSkipped('the server knows #3576');
      expect(file.clearsPlate, isFalse);
      expect(library.clearsPlateCapability.observedAnswer, isFalse);
    });
  });
}
