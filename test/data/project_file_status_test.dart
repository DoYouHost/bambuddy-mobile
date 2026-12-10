import 'package:app_util/app_util.dart';
import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:bambuddy_mobile/core/demo/demo_backend.dart';
import 'package:bambuddy_mobile/data/projects_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

/// Which `file-progress` a server sends (#3745), and the demo's own.
void main() {
  Future<ProjectsRepository> answering(List<Map<String, dynamic>> rows) async {
    final dio = testDio();
    mockServer(dio).onGet(
      '/api/v1/projects/1/file-progress',
      (server) => server.reply(200, rows),
    );
    final repo = ProjectsRepository(dio);
    await repo.fileProgress(1);
    return repo;
  }

  test('a row with the new counters shows the server has them', () async {
    final repo = await answering([
      {'file_id': 1, 'completed_count': 0, 'queued_count': 1},
    ]);
    expect(repo.fileStatusCapability.observedAnswer, isTrue);
  });

  test('a row with the finished count alone shows it has not', () async {
    final repo = await answering([
      {'file_id': 1, 'completed_count': 2},
    ]);
    expect(repo.fileStatusCapability.observedAnswer, isFalse);
  });

  test('an empty answer settles nothing', () async {
    final repo = await answering(const []);
    expect(repo.fileStatusCapability.observedAnswer, isNull);
  });

  test('the demo links files to a project and counts them', () async {
    final dio = Dio(BaseOptions(baseUrl: DemoConfig.baseUrl))
      ..httpClientAdapter = DemoHttpClientAdapter(
        DemoBackend.fresh().handle,
        latency: Duration.zero,
      );
    final repo = ProjectsRepository(dio);

    final files = await repo.files(1);
    final rows = (await repo.fileProgress(1))!;

    expect(await repo.linkedFolders(1), hasLength(1));
    expect(files, isNotEmpty);
    expect(
      files.map((f) => f.id).toSet(),
      containsAll(rows.map((r) => r.fileId)),
    );
    expect(rows.any((r) => r.queuedCount > 0), isTrue);
    expect(rows.any((r) => r.printingCount > 0), isTrue);
    expect(rows.any((r) => r.unsuccessfulCount > 0), isTrue);
    expect((await repo.get(1)).targetSets, greaterThan(0));
  });
}
