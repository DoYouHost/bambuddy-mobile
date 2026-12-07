import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/library_tag.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import '../helpers.dart';

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late LibraryRepository repo;

  setUp(() {
    dio = testDio();
    adapter = mockServer(dio);
    repo = LibraryRepository(dio);
  });

  group('moveFolder', () {
    test('sends the new parent, and 0 for the root', () async {
      final sent = captureRequests(dio);
      adapter.onPut(
        '/api/v1/library/folders/2',
        (s) => s.reply(200, {'id': 2, 'name': 'Kid'}),
        data: Matchers.any,
      );

      await repo.moveFolder(2, parentId: 7);
      await repo.moveFolder(2);

      expect(sent.requests.map((r) => r.data), [
        {'parent_id': 7},
        {'parent_id': 0},
      ]);
    });

    test('a refusal surfaces as the error', () {
      adapter.onPut(
        '/api/v1/library/folders/2',
        (s) => s.reply(400, {'detail': 'External folders cannot be moved'}),
        data: Matchers.any,
      );

      expect(
        () => repo.moveFolder(2, parentId: 7),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 400)),
      );
    });
  });

  group('listTags', () {
    test('parses the catalog, skips an invalid entry', () async {
      adapter.onGet(
        '/api/v1/library/tags',
        (s) => s.reply(200, [
          {'id': 1, 'name': 'zabawki', 'file_count': 3},
          'junk',
          {'id': 2, 'name': 'petg'}, // no file_count → 0
        ]),
      );

      final tags = await repo.listTags();

      expect(tags, hasLength(2));
      expect(tags!.first.name, 'zabawki');
      expect(tags.first.fileCount, 3);
      expect(tags.last.fileCount, 0);
    });

    test('404 → null (a server without a tag catalog)', () async {
      adapter.onGet(
        '/api/v1/library/tags',
        (s) => s.reply(404, {'detail': 'Not Found'}),
      );

      expect(await repo.listTags(), isNull);
      expect(repo.tagsCapability.observedAnswer, isFalse);
    });

    test('500 is an error, not a missing feature', () async {
      adapter.onGet(
        '/api/v1/library/tags',
        (s) => s.reply(500, {'detail': 'boom'}),
      );

      expect(repo.listTags(), throwsA(isA<AppApiException>()));
    });

    test('401 flows out as AuthException', () async {
      adapter.onGet(
        '/api/v1/library/tags',
        (s) => s.reply(401, {'detail': 'nope'}),
      );

      expect(
        repo.listTags(),
        throwsA(
          isA<AuthException>().having(
            (e) => e.code,
            'code',
            AppErrorCode.unauthorized,
          ),
        ),
      );
    });
  });

  test(
    'createTag: 409 keeps its status, so the UI can say "already exists"',
    () async {
      adapter.onPost(
        '/api/v1/library/tags',
        (s) => s.reply(409, {'detail': 'Tag with this name already exists'}),
        data: {'name': 'zabawki'},
      );

      expect(
        repo.createTag('zabawki'),
        throwsA(
          isA<AppApiException>().having((e) => e.statusCode, 'status', 409),
        ),
      );
    },
  );

  test('createTag: returns the created tag', () async {
    adapter.onPost(
      '/api/v1/library/tags',
      (s) => s.reply(201, {'id': 7, 'name': 'petg', 'file_count': 0}),
      data: {'name': 'petg'},
    );

    final tag = await repo.createTag('petg');

    expect(tag.id, 7);
    expect(tag.name, 'petg');
  });

  test(
    'listFilesByTags: sends repeated tag_ids and parses the file\'s tags',
    () async {
      adapter.onGet(
        '/api/v1/library/files',
        (s) => s.reply(200, [
          {
            'id': 11,
            'filename': 'kubek.3mf',
            'file_type': '3mf',
            'file_size': 1024,
            'print_count': 0,
            'tags': [
              {'id': 1, 'name': 'zabawki'},
              'junk',
            ],
          },
        ]),
        queryParameters: {
          'tag_ids': [1, 2],
        },
      );

      final files = await repo.listFilesByTags([1, 2]);

      expect(files, hasLength(1));
      expect(files.first.tagNames, ['zabawki']);
    },
  );

  // The URL's shape, not just the parameter map: FastAPI reads `tag_ids` as a
  // list from a REPEATED key. If Dio serialized it as `tag_ids[]=` or
  // `tag_ids=1,2`, the server would see zero tags and silently hand back the
  // whole library — the filter would look broken only on screen.
  test('listFilesByTags: tag_ids go out as a repeated key', () async {
    final sent = captureRequests(dio);
    adapter.onGet(
      '/api/v1/library/files',
      (s) => s.reply(200, <dynamic>[]),
      queryParameters: {
        'tag_ids': [1, 2],
      },
    );

    await repo.listFilesByTags([1, 2]);

    expect(
      sent.last.uri.query,
      'tag_ids=1&tag_ids=2&with_variant_members=true',
    );
  });

  test('listFiles: no tags in the response → empty list, not null', () async {
    adapter.onGet(
      '/api/v1/library/files',
      (s) => s.reply(200, [
        {
          'id': 12,
          'filename': 'stary.gcode',
          'file_type': 'gcode',
          'file_size': 10,
          'print_count': 1,
        },
      ]),
      queryParameters: {'include_root': true},
    );

    final files = await repo.listFiles();

    expect(files.single.tags, isEmpty);
  });

  test(
    'assignTags: sends the action by its contract name and reads the counters',
    () async {
      adapter.onPost(
        '/api/v1/library/tags/bulk-assign',
        (s) => s.reply(200, {
          'files_updated': 2,
          'associations_added': 0,
          'associations_removed': 4,
        }),
        data: {
          'file_ids': [11, 12],
          'tag_ids': <int>[],
          'action': 'replace',
        },
      );

      final result = await repo.assignTags(
        fileIds: [11, 12],
        tagIds: const [],
        action: TagAssignAction.replace,
      );

      expect(result.filesUpdated, 2);
      expect(result.removed, 4);
      expect(result.added, 0);
    },
  );

  test('assignTags: fewer files than sent = partial application', () async {
    adapter.onPost(
      '/api/v1/library/tags/bulk-assign',
      (s) => s.reply(200, {
        'files_updated': 1,
      }), // the rest of the fields absent → 0
      data: {
        'file_ids': [11, 12],
        'tag_ids': [1],
        'action': 'add',
      },
    );

    final result = await repo.assignTags(
      fileIds: [11, 12],
      tagIds: const [1],
      action: TagAssignAction.add,
    );

    expect(result.filesUpdated, 1);
    expect(result.added, 0);
  });

  group('cross-model variants (#671)', () {
    /// One listing row in the 1.2.6 shape — variant fields present.
    Map<String, dynamic> row126({int variantCount = 0, int? groupId}) => {
      'id': 7,
      'filename': 'mug.3mf',
      'file_type': '3mf',
      'file_size': 1024,
      'print_count': 0,
      'variant_group_id': groupId,
      'variant_count': variantCount,
    };

    /// The same row before 1.2.6 — the variant keys are absent entirely.
    Map<String, dynamic> row125() => {
      'id': 7,
      'filename': 'mug.3mf',
      'file_type': '3mf',
      'file_size': 1024,
      'print_count': 0,
    };

    test('variant_count present in the listing turns support on', () async {
      adapter.onGet(
        '/api/v1/library/files',
        (s) => s.reply(200, [row126(variantCount: 2, groupId: 3)]),
        queryParameters: {'include_root': true},
      );

      await repo.listFiles();

      expect(await repo.variantsCapability.supported, isTrue);
    });

    test('variant_count absent from the listing turns support off', () async {
      adapter.onGet(
        '/api/v1/library/files',
        (s) => s.reply(200, [row125()]),
        queryParameters: {'include_root': true},
      );

      await repo.listFiles();

      expect(await repo.variantsCapability.supported, isFalse);
    });

    test(
      'clears_plate in the listing turns the file flag on, its absence off',
      () async {
        adapter.onGet(
          '/api/v1/library/files',
          (s) => s.reply(200, [
            {...row126(), 'clears_plate': true},
          ]),
          queryParameters: {'include_root': true},
        );

        final files = await repo.listFiles();

        expect(repo.clearsPlateCapability.observedAnswer, isTrue);
        expect(files.single.clearsPlate, isTrue);
      },
    );

    test('a listing without it is an older server', () async {
      adapter.onGet(
        '/api/v1/library/files',
        (s) => s.reply(200, [row125()]),
        queryParameters: {'include_root': true},
      );

      final files = await repo.listFiles();

      expect(repo.clearsPlateCapability.observedAnswer, isFalse);
      expect(files.single.clearsPlate, isFalse);
    });

    test(
      'the file flag is written, and a refusal keeps its sentence',
      () async {
        adapter
          ..onPut(
            '/api/v1/library/files/7',
            (s) => s.reply(200, {}),
            data: {'clears_plate': true},
          )
          ..onPut(
            '/api/v1/library/files/8',
            (s) => s.reply(403, {
              'detail': 'Setting clears_plate requires printers:clear_plate',
            }),
            data: {'clears_plate': true},
          );

        await repo.setFileClearsPlate(7, clearsPlate: true);
        await expectLater(
          repo.setFileClearsPlate(8, clearsPlate: true),
          throwsA(
            isA<AuthException>().having(
              (e) => e.detail,
              'detail',
              contains('printers:clear_plate'),
            ),
          ),
        );
      },
    );

    test('a tag-filtered listing answers it too', () async {
      // The same handler and response model as the folder listing; a session
      // that opened the library on a tag filter learned nothing before.
      adapter.onGet(
        '/api/v1/library/files',
        (s) => s.reply(200, [row126()]),
        queryParameters: {
          'tag_ids': [4],
        },
      );

      await repo.listFilesByTags([4]);

      expect(repo.variantsCapability.observedAnswer, isTrue);
    });

    test('an empty listing settles nothing — the cautious no stands', () async {
      // A library with no files says nothing about the server generation, so
      // the observation must stay undecided rather than record "unsupported".
      adapter.onGet(
        '/api/v1/library/files',
        (s) => s.reply(200, <dynamic>[]),
        queryParameters: {'include_root': true},
      );

      await repo.listFiles();

      // With no ServerVersionService the fallback is false — what matters is
      // that an empty list did not pin the answer.
      expect(await repo.variantsCapability.supported, isFalse);
    });

    test('parses a file group', () async {
      adapter.onGet(
        '/api/v1/library/variant-groups/by-file/7',
        (s) => s.reply(200, {
          'id': 3,
          'name': 'Mug',
          'members': [
            {
              'library_file_id': 7,
              'filename': 'mug_h2c.3mf',
              'target_model': 'H2C',
              'position': 0,
            },
            {
              'library_file_id': 8,
              'filename': 'mug_h2s.3mf',
              'target_model': 'H2S',
              'position': 1,
            },
          ],
        }),
      );

      final group = await repo.variantGroupForFile(7);

      expect(group, isNotNull);
      expect(group!.targetModels, ['H2C', 'H2S']);
    });

    test(
      '404 → null: an ungrouped file and an old server read the same',
      () async {
        adapter.onGet(
          '/api/v1/library/variant-groups/by-file/7',
          (s) =>
              s.reply(404, {'detail': 'File is not part of a variant group'}),
        );

        expect(await repo.variantGroupForFile(7), isNull);
      },
    );

    test('createVariantGroup sends members in priority order', () async {
      adapter.onPost(
        '/api/v1/library/variant-groups',
        (s) => s.reply(201, {'id': 3, 'name': 'Mug', 'members': <dynamic>[]}),
        data: {
          'members': [
            {'library_file_id': 7},
            {'library_file_id': 8},
          ],
        },
      );

      final group = await repo.createVariantGroup([7, 8]);

      expect(group.id, 3);
    });
  });

  // The library twin of `ArchiveRepository.plates` — same payload shape, so one
  // model reads both. This is also where the slice screen's "as designed" gate
  // gets its answer now, instead of from a second request to the same route.
  group('plates', () {
    test('reads plates and design presets off the library route', () async {
      adapter.onGet(
        '/api/v1/library/files/9/plates',
        (s) => s.reply(200, {
          'file_id': 9,
          'plates': [
            {'index': 1, 'name': 'Left', 'has_thumbnail': false},
            {'index': 2, 'name': 'Right', 'has_thumbnail': false},
          ],
          'is_multi_plate': true,
          'embedded_printer': 'Bambu Lab X2D 0.4 nozzle',
          'embedded_process': '0.20mm Standard @BBL X2D',
          'design_overrides': [
            {'key': 'wall_loops', 'value': '4', 'printer_coupled': false},
          ],
        }),
      );

      final plates = await repo.plates(9);

      expect(plates.plates.map((p) => p.index), [1, 2]);
      expect(plates.isMultiPlate, isTrue);
      expect(plates.embedded.printer, 'Bambu Lab X2D 0.4 nozzle');
      expect(plates.embedded.serverSupportsAsDesigned, isTrue);
      expect(
        plates.hasGcode,
        isFalse,
        reason: 'the library route does not answer has_gcode at all',
      );
    });

    // The picker and the "as designed" switch are both niceties on top of a
    // form that works without them; an unreadable 3MF must not take the screen
    // down with it, and neither must a route that is not there.
    test('a failure and a missing route both leave nothing to offer', () async {
      adapter
        ..onGet(
          '/api/v1/library/files/9/plates',
          (s) => s.reply(500, {'detail': 'boom'}),
        )
        ..onGet(
          '/api/v1/library/files/8/plates',
          (s) => s.reply(404, {'detail': 'Not Found'}),
        );

      expect((await repo.plates(9)).embedded.isAvailable, isFalse);
      expect((await repo.plates(8)).plates, isEmpty);
    });
  });

  group('addToQueue', () {
    const path = '/api/v1/library/files/add-to-queue';

    test('sends no target unless one was chosen', () async {
      adapter.onPost(
        path,
        (s) => s.reply(200, {
          'added': [{}, {}],
          'errors': [],
        }),
        data: {
          'file_ids': [1, 2],
        },
      );

      final outcome = await repo.addToQueue([1, 2]);

      expect(outcome.added, 2);
      expect(outcome.rejections, isEmpty);
    });

    test('names the printer or the model it was given', () async {
      adapter
        ..onPost(
          path,
          (s) => s.reply(200, {
            'added': [{}],
            'errors': [],
          }),
          data: {
            'file_ids': [1],
            'printer_id': 7,
          },
        )
        ..onPost(
          path,
          (s) => s.reply(200, {
            'added': [{}],
            'errors': [],
          }),
          data: {
            'file_ids': [2],
            'target_model': 'X1C',
          },
        );

      expect((await repo.addToQueue([1], printerId: 7)).added, 1);
      expect((await repo.addToQueue([2], targetModel: 'X1C')).added, 1);
    });

    test('a partial batch reports what was skipped and why', () async {
      adapter.onPost(
        path,
        (s) => s.reply(200, {
          'added': [{}],
          'errors': [
            {'file_id': 2, 'filename': 'b', 'error': 'Not a sliced file.'},
            'junk',
          ],
        }),
        data: {
          'file_ids': [1, 2],
        },
      );

      final outcome = await repo.addToQueue([1, 2]);

      expect(outcome.added, 1);
      expect(outcome.rejections, ['Not a sliced file.']);
    });

    test(
      'nothing queued throws the first reason, in both server shapes',
      () async {
        const reasons = [
          {'file_id': 1, 'filename': 'a', 'error': 'File was sliced for P1S'},
        ];
        // Before #3112: a 200 whose body lists the refusals.
        adapter.onPost(
          path,
          (s) => s.reply(200, {'added': [], 'errors': reasons}),
          data: {
            'file_ids': [1],
          },
        );
        // From #3112: the same list inside a 400's detail.
        adapter.onPost(
          path,
          (s) => s.reply(400, {
            'detail': {
              'message': 'No files could be added.',
              'errors': reasons,
            },
          }),
          data: {
            'file_ids': [2],
          },
        );

        for (final id in [1, 2]) {
          await expectLater(
            repo.addToQueue([id]),
            throwsA(
              isA<ApiException>().having(
                (e) => e.detail,
                'detail',
                'File was sliced for P1S',
              ),
            ),
          );
        }
      },
    );

    test('a 400 with no readable reasons is still a failure', () async {
      adapter.onPost(
        path,
        (s) => s.reply(400, {
          'detail': {'message': 'No files could be added.', 'errors': []},
        }),
        data: {
          'file_ids': [1],
        },
      );

      await expectLater(
        repo.addToQueue([1]),
        throwsA(
          isA<ApiException>().having(
            (e) => e.detail,
            'detail',
            'No files could be added.',
          ),
        ),
      );
    });

    test('a batch-level 400 keeps its sentence', () async {
      adapter.onPost(
        path,
        (s) => s.reply(400, {'detail': 'No active printers for model: H2D'}),
        data: {
          'file_ids': [1],
          'target_model': 'H2D',
        },
      );

      await expectLater(
        repo.addToQueue([1], targetModel: 'H2D'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.detail,
            'detail',
            'No active printers for model: H2D',
          ),
        ),
      );
    });

    test('an unreadable 200 is a success with nothing to report', () async {
      adapter.onPost(
        path,
        (s) => s.reply(200, {'ok': true}),
        data: {
          'file_ids': [1],
        },
      );

      final outcome = await repo.addToQueue([1]);

      expect(outcome.rejections, isEmpty);
    });
  });

  group('photos, link and notes (#3077)', () {
    Map<String, dynamic> row({bool extras = true}) => {
      'id': 1,
      'filename': 'benchy.gcode.3mf',
      'file_type': 'gcode',
      'file_size': 10,
      'print_count': 0,
      'created_at': '2026-09-26T10:00:00',
      if (extras) ...{
        'photo_count': 2,
        'external_url': 'https://example.com',
        'has_notes': true,
      },
    };

    test('the listing decides whether the server has them', () async {
      adapter
        ..onGet(
          '/api/v1/library/files',
          (s) => s.reply(200, [row()]),
          queryParameters: {'include_root': true},
        )
        ..onGet(
          '/api/v1/library/files',
          (s) => s.reply(200, [row(extras: false)]),
          queryParameters: {'include_root': false, 'folder_id': 9},
        );

      final files = await repo.listFiles();
      expect(repo.fileExtrasCapability.observedAnswer, isTrue);
      expect(files.single.photoCount, 2);
      expect(files.single.hasNotes, isTrue);
      expect(files.single.externalUrl, 'https://example.com');

      final older = await repo.listFiles(folderId: 9);
      expect(repo.fileExtrasCapability.observedAnswer, isFalse);
      expect(older.single.photoCount, 0);
      expect(older.single.hasNotes, isFalse);
    });

    test('the detail carries the photo names and the import source', () async {
      adapter.onGet(
        '/api/v1/library/files/1',
        (s) => s.reply(200, {
          'id': 1,
          'notes': 'PETG',
          'external_url': null,
          'source_url': 'https://makerworld.com/models/1',
          'photos': ['a1b2c3d4.jpg'],
        }),
      );

      final d = await repo.fileDetail(1);

      expect(d.notes, 'PETG');
      expect(d.externalUrl, isNull);
      expect(d.sourceUrl, 'https://makerworld.com/models/1');
      expect(d.photos, ['a1b2c3d4.jpg']);
    });

    test('an older detail without the fields reads as empty', () async {
      adapter.onGet(
        '/api/v1/library/files/1',
        (s) => s.reply(200, {'id': 1, 'notes': null}),
      );

      final d = await repo.fileDetail(1);

      expect(d.photos, isEmpty);
      expect(d.sourceUrl, isNull);
    });

    test(
      'the detail settles the plate flag gate, as a listing would',
      () async {
        adapter.onGet(
          '/api/v1/library/files/1',
          (s) => s.reply(200, {'id': 1, 'clears_plate': false}),
        );

        await repo.fileDetail(1);

        expect(repo.clearsPlateCapability.observedAnswer, isTrue);
      },
    );

    test('a detail without the flag is an older server', () async {
      adapter.onGet(
        '/api/v1/library/files/2',
        (s) => s.reply(200, {'id': 2, 'notes': null}),
      );

      await repo.fileDetail(2);

      expect(repo.clearsPlateCapability.observedAnswer, isFalse);
    });

    test('a refused link keeps the server sentence', () async {
      adapter.onPut(
        '/api/v1/library/files/1',
        (s) => s.reply(422, {
          'detail': [
            {
              'msg':
                  'Value error, external_url must start with http:// or '
                  'https://',
            },
          ],
        }),
        data: {'external_url': 'ftp://x'},
      );

      await expectLater(
        repo.setFileLink(1, 'ftp://x'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.detail,
            'detail',
            'external_url must start with http:// or https://',
          ),
        ),
      );
    });

    test('a photo is deleted by its own name', () async {
      adapter.onDelete(
        '/api/v1/library/files/1/photos/a1b2c3d4.jpg',
        (s) => s.reply(200, {'photos': []}),
      );

      await repo.deleteFilePhoto(1, 'a1b2c3d4.jpg');
    });
  });

  group('moveFiles', () {
    void reply(Object? body) => adapter.onPost(
      '/api/v1/library/files/move',
      (s) => s.reply(200, body),
      data: {
        'file_ids': [7],
        'folder_id': 3,
      },
    );

    test('reads what moved and the first skip', () async {
      reply({
        'status': 'success',
        'moved': 0,
        'skipped': 1,
        'skipped_reasons': [
          {
            'file_id': 7,
            'code': 'name_collision',
            'reason': "a file named 'cube.3mf' already exists in target",
          },
        ],
      });

      expect(await repo.moveFiles([7], folderId: 3), (
        moved: 0,
        skipped: 1,
        skipCode: 'name_collision',
        skipReason: "a file named 'cube.3mf' already exists in target",
      ));
    });

    test('skips without a count of moved files moved nothing', () async {
      reply({
        'skipped': 1,
        'skipped_reasons': [
          {'code': 'name_collision', 'reason': 'exists'},
        ],
      });

      expect((await repo.moveFiles([7], folderId: 3)).moved, 0);
    });

    test(
      'a reply without skips, or of another shape, skipped nothing',
      () async {
        for (final body in <Object?>[
          {'status': 'success', 'moved': 1},
          {'moved': 1, 'skipped': 0, 'skipped_reasons': <Object>[]},
          {'moved': 1, 'skipped_reasons': 'none'},
          'ok',
          null,
        ]) {
          reply(body);
          final outcome = await repo.moveFiles([7], folderId: 3);
          expect(outcome.moved, 1, reason: '$body');
          expect(outcome.skipped, 0, reason: '$body');
          expect(outcome.skipReason, isNull, reason: '$body');
        }
      },
    );
  });
}
