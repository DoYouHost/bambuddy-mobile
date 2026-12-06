import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/queue_todo.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// What the waiting queue needs a person for (server #3615, 1.3.3).
///
/// An older server reads `todo` as a job id and answers 422, which the app turns
/// into an empty list and "no such route": the same file proves both halves. Only
/// the entry a test can bring about without a printer in a state is checked: a
/// staged job. The plate, the changer and the filament entries need printer or
/// scheduler state the stand-in stack does not have; their shape is read by the
/// model tests from the schema.
void main() {
  group('the to-do list', skip: contractSkipReason, () {
    late Dio dio;
    late QueueRepository queue;
    late bool served;

    setUpAll(() async {
      dio = await authenticatedDio();
      queue = QueueRepository(dio);
      final res = await dio.get<dynamic>(
        Endpoints.queueTodo,
        options: Options(validateStatus: (_) => true),
      );
      served = res.statusCode == 200;
    });

    test(
      'is read where the server has it, and is nothing where it has not',
      () async {
        final todo = await queue.fetchTodo();

        expect(queue.todoCapability.observedAnswer, served);
        if (!served) expect(todo.count, 0);
      },
    );

    test(
      'an older server answers 422, the status the app reads as no route',
      () async {
        if (served) return markTestSkipped('the server has the route');
        final res = await dio.get<dynamic>(
          Endpoints.queueTodo,
          options: Options(validateStatus: (_) => true),
        );

        expect(res.statusCode, anyOf(404, 405, 422));
      },
    );

    test(
      'the count is the entries, and a group with none is not listed',
      () async {
        if (!served) return markTestSkipped('the server predates #3615');
        final todo = await queue.fetchTodo();

        expect(
          todo.count,
          todo.groups.fold<int>(0, (n, g) => n + g.entries.length),
        );
        expect(todo.groups.where((g) => g.entries.isEmpty), isEmpty);
      },
    );

    test(
      'a staged job is an entry the caller may start, until it goes',
      () async {
        if (!served) return markTestSkipped('the server predates #3615');
        final file = (await LibraryRepository(
          dio,
        ).listFiles()).firstWhere((f) => f.filename == 'contract-probe.3mf');
        final before = {for (final i in await queue.fetch()) i.id};
        await queue.addFromLibraryFile(
          file.id,
          options: const QueueCreateOptions(manualStart: true),
        );
        final created = (await queue.fetch())
            .where((i) => !before.contains(i.id))
            .toList();
        try {
          expect(created, hasLength(1));
          final todo = await queue.fetchTodo();
          final staged = [
            for (final g in todo.groups)
              for (final e in g.entries)
                if (e.kind == QueueTodoKind.startStaged) e,
          ].expand((e) => e.jobs).where((j) => j.id == created.single.id);

          expect(staged, hasLength(1));
          expect(staged.single.canStart, isTrue);
        } finally {
          for (final item in created) {
            await queue.delete(item.id);
          }
        }
        final after = await queue.fetchTodo();
        expect([
          for (final g in after.groups)
            for (final e in g.entries) ...e.jobs.map((j) => j.id),
        ], isNot(contains(created.single.id)));
      },
    );
  });
}
