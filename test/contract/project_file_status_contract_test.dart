import 'dart:io';

import 'package:archive/archive.dart';
import 'package:bambuddy_mobile/core/models/library_file.dart';
import 'package:bambuddy_mobile/core/models/project.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/projects_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// A project's per-file print status (server #3745) against a real server: a
/// waiting job is counted against its file, and a server before it says nothing
/// about a file that has only a waiting job.
void main() {
  group('project file status contract', skip: contractSkipReason, () {
    late Dio dio;
    late ProjectsRepository projects;
    late QueueRepository queue;
    late int projectId;
    late int folderId;
    late LibraryFile file;
    int? job;

    setUpAll(() async {
      dio = await authenticatedDio();
      projects = ProjectsRepository(dio);
      queue = QueueRepository(dio);
      final library = LibraryRepository(dio);
      final tag = 'ct-${DateTime.now().microsecondsSinceEpoch}';
      projectId = (await projects.create(
        ProjectCreate(name: tag, targetSets: 3),
      )).id;
      folderId =
          (await dio.post<Map<String, dynamic>>(
                '/api/v1/library/folders',
                data: {'name': tag, 'project_id': projectId},
              )).data!['id']
              as int;
      // The smallest 3MF the server takes for a sliced file.
      final zip = Archive()
        ..addFile(ArchiveFile.string('Metadata/plate_1.gcode', '; $tag\n'));
      final dir = await Directory.systemTemp.createTemp('progress');
      final path = '${dir.path}/$tag.gcode.3mf';
      await File(path).writeAsBytes(ZipEncoder().encodeBytes(zip));
      await library.uploadFile(
        filePath: path,
        filename: '$tag.gcode.3mf',
        folderId: folderId,
      );
      await dir.delete(recursive: true);
      file = (await projects.files(projectId)).single;
    });

    tearDownAll(() async {
      // Each on its own: one that is already gone must not keep the others.
      for (final remove in [
        () async {
          if (job case final id?) await queue.delete(id);
        },
        () => dio.delete<dynamic>('/api/v1/library/folders/$folderId'),
        () => projects.delete(projectId),
      ]) {
        try {
          await remove();
        } catch (_) {}
      }
    });

    test('the uploaded file is one the sets count', () async {
      expect(file.isPrintable, isTrue);
      expect((await projects.linkedFolders(projectId)).single.id, folderId);
      // The sets target came with the route that counts against it (1.2.5.2).
      if (await projects.fileProgress(projectId) == null) {
        return markTestSkipped('the server has no file-progress route');
      }
      expect((await projects.get(projectId)).targetSets, 3);
    });

    test('a waiting job is counted against its file', () async {
      final untouched = await projects.fileProgress(projectId);
      if (untouched == null) {
        return markTestSkipped('the server has no file-progress route');
      }
      expect(untouched, isEmpty);
      final before = {for (final i in await queue.fetch()) i.id};
      await queue.addFromLibraryFile(
        file.id,
        printerId:
            ((await dio.get<List<dynamic>>(
                      '/api/v1/printers/',
                    )).data!.firstWhere(isSeededRow)
                    as Map<String, dynamic>)['id']
                as int,
        options: const QueueCreateOptions(manualStart: true),
      );
      job = (await queue.fetch()).firstWhere((i) => !before.contains(i.id)).id;

      final rows = (await projects.fileProgress(projectId))!;

      // An older server counts finished runs only, and leaves the file out.
      if (rows.isEmpty) {
        return markTestSkipped('the server predates #3745');
      }
      final row = rows.single;
      expect(row.fileId, file.id);
      expect(row.queuedCount, 1);
      expect(row.printingCount, 0);
      expect(row.completedCount, 0);
      expect(row.unsuccessfulCount, 0);
      expect(projects.fileStatusCapability.observedAnswer, isTrue);
      expect(plannedSetsFor([file.id], rows), 1);
    });
  });
}
