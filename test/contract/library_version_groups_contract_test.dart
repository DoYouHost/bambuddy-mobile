import 'dart:io';

import 'package:archive/archive.dart';
import 'package:bambuddy_mobile/core/models/library_file.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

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
  });
}
