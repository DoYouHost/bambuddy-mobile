import 'dart:io';

import 'package:archive/archive.dart';
import 'package:bambuddy_mobile/core/models/library_file.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// What the listing says about a version group (#3628) against a real server: a
/// version kept in another folder comes along, marked. A server before it lists
/// the folder's own files and no version places, so nothing is folded there.
void main() {
  group('library version groups contract', skip: contractSkipReason, () {
    late Dio dio;
    late LibraryRepository library;
    final tag = 'ct-${DateTime.now().microsecondsSinceEpoch}';
    late int here;
    late int there;

    Future<int> folder(String name) async =>
        (await dio.post<Map<String, dynamic>>(
              '/api/v1/library/folders',
              data: {'name': name},
            )).data!['id']
            as int;

    Future<LibraryFile> upload(String name, int folderId) async {
      // The smallest 3MF the server takes for a sliced file.
      final zip = Archive()
        ..addFile(ArchiveFile.string('Metadata/plate_1.gcode', '; $name\n'));
      final dir = await Directory.systemTemp.createTemp('versions');
      final path = '${dir.path}/$name.gcode.3mf';
      await File(path).writeAsBytes(ZipEncoder().encodeBytes(zip));
      await library.uploadFile(
        filePath: path,
        filename: '$name.gcode.3mf',
        folderId: folderId,
      );
      await dir.delete(recursive: true);
      return (await library.listFiles(
        folderId: folderId,
      )).firstWhere((f) => f.filename == '$name.gcode.3mf');
    }

    setUpAll(() async {
      dio = await authenticatedDio();
      library = LibraryRepository(dio);
      here = await folder('$tag-here');
      there = await folder('$tag-there');
    });

    tearDownAll(() async {
      for (final id in [here, there]) {
        try {
          await library.deleteFolder(id);
        } catch (_) {}
      }
    });

    test('a version in another folder is listed with its group', () async {
      final first = await upload('$tag-x1c', here);
      final second = await upload('$tag-p1s', there);
      final created = await dio.post<Map<String, dynamic>>(
        '/api/v1/library/variant-groups',
        data: {
          'name': tag,
          'members': [
            {'library_file_id': first.id, 'target_model': 'X1C'},
            {'library_file_id': second.id, 'target_model': 'P1S'},
          ],
        },
        options: Options(validateStatus: (_) => true),
      );
      // 1.2.5 answers 405: it has no such route.
      if (const {404, 405}.contains(created.statusCode)) {
        return markTestSkipped('server has no variant groups (#671)');
      }
      expect(created.statusCode, 201);
      final groupId = created.data!['id'] as int;
      addTearDown(() => library.deleteVariantGroup(groupId));

      // Asked past the repository, so that a parameter it stops sending fails
      // here instead of reading as an older server.
      final raw = (await dio.get<List<dynamic>>(
        '/api/v1/library/files',
        queryParameters: {'folder_id': here, 'with_variant_members': true},
      )).data!;
      final files = await library.listFiles(folderId: here);
      final own = files.firstWhere((f) => f.id == first.id);
      expect(own.variantElsewhere, isFalse);
      if (raw.length < 2) {
        expect(files.map((f) => f.id), [first.id]);
        expect(own.variantPosition, isNull);
        return markTestSkipped('server lists no group versions (#3628)');
      }
      expect(own.variantPosition, 0);
      expect(own.variantGroupName, tag);
      expect(own.variantGroupEditable, isTrue);

      final other = files.firstWhere((f) => f.id == second.id);
      expect(other.variantElsewhere, isTrue);
      expect(other.variantPosition, 1);
      expect(other.folderName, '$tag-there');

      // Library-wide, as search lists it, nothing is elsewhere.
      final all = await library.listAllFiles();
      expect(
        all
            .where((f) => f.variantGroupId == groupId)
            .map((f) => f.variantElsewhere),
        [false, false],
      );
    });

    // `version_groups_screen_test.dart` records them on files 1 to 3 of group 7.
    test('what the group and a version send is taken', () async {
      final files = [
        await upload('$tag-a', here),
        await upload('$tag-b', here),
        await upload('$tag-c', there),
      ];
      final created = await dio.post<Map<String, dynamic>>(
        '/api/v1/library/variant-groups',
        data: {
          'members': [
            for (final (i, model) in ['X1C', 'P1S', 'H2D'].indexed)
              {'library_file_id': files[i].id, 'target_model': model},
          ],
        },
        options: Options(validateStatus: (_) => true),
      );
      if (const {404, 405}.contains(created.statusCode)) {
        return markTestSkipped('server has no variant groups (#671)');
      }
      final groupId = created.data!['id'] as int;
      final ids = {for (var i = 0; i < 3; i++) i + 1: files[i].id};
      final [queue, remove, ungroup, delete] = recordedWrites(
        'library_version_groups',
      );

      Future<Response<dynamic>> send(SentWrite write) async {
        final answer = (await replayWrites(dio, [write])).single;
        expect(answer.statusCode, lessThan(300), reason: '${answer.data}');
        return answer;
      }

      Future<List<LibraryFile>> mine() async => [
        for (final f in await library.listAllFiles())
          if (ids.containsValue(f.id)) f,
      ];

      final job = await send((
        method: queue.method,
        path: queue.path,
        body: {
          ...queue.body! as Map<String, dynamic>,
          'variants': [
            for (final v in (queue.body! as Map)['variants'] as List)
              {'library_file_id': ids[(v as Map)['library_file_id']]},
          ],
        },
        query: null,
      ));
      final jobId = (job.data as Map)['id'] as int;
      final queued = (await QueueRepository(
        dio,
      ).fetch()).firstWhere((q) => q.id == jobId);
      expect(queued.variants.map((v) => v.libraryFileId), ids.values);
      await QueueRepository(dio).delete(jobId);

      await send((
        method: remove.method,
        path: remove.path
            .replaceFirst('/7/', '/$groupId/')
            .replaceFirst(RegExp(r'2$'), '${ids[2]}'),
        body: null,
        query: null,
      ));
      expect(
        (await mine()).where((f) => f.variantGroupId == null).map((f) => f.id),
        [ids[2]],
      );

      await send((
        method: ungroup.method,
        path: ungroup.path.replaceFirst(RegExp(r'7$'), '$groupId'),
        body: null,
        query: null,
      ));
      expect((await mine()).map((f) => f.variantGroupId), [null, null, null]);

      await send((
        method: delete.method,
        path: delete.path,
        body: {
          ...delete.body! as Map<String, dynamic>,
          'file_ids': ids.values.toList(),
        },
        query: null,
      ));
      expect(await mine(), isEmpty);
    });
  });
}
