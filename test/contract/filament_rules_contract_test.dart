import 'dart:io';

import 'package:archive/archive.dart';
import 'package:bambuddy_mobile/core/ams/filament_scope.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/api_key.dart';
import 'package:bambuddy_mobile/core/models/group_write.dart';
import 'package:bambuddy_mobile/data/account_repository.dart';
import 'package:bambuddy_mobile/data/groups_repository.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/queue_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// A group's filament rules (#3522): the app predicts what `POST /queue/`
/// refuses, so each case asks the server and the app's own rule the same.
void main() {
  // Without a server, as in the app's own test run, the whole file is skipped.
  group('filament rules contract', skip: contractSkipReason, () {
    late Dio admin;
    final files = <String, int>{};

    /// A sliced plate printing one filament of [type] and preset [idx].
    Future<int> upload(String type, String idx) async {
      final name =
          'contract-rules-$type-${DateTime.now().microsecondsSinceEpoch}'
          '.gcode.3mf';
      final zip = Archive()
        ..addFile(
          ArchiveFile.string(
            'Metadata/slice_info.config',
            '<?xml version="1.0" encoding="UTF-8"?>\n'
                '<config><plate>'
                '<metadata key="index" value="1"/>'
                '<filament id="1" tray_info_idx="$idx" type="$type" '
                'color="#FF0000" used_g="5.0" used_m="1.0"/>'
                '</plate></config>\n',
          ),
        )
        ..addFile(ArchiveFile.string('Metadata/plate_1.gcode', '; $name\n'));
      final dir = await Directory.systemTemp.createTemp('filament-rules');
      final file = File('${dir.path}/$name')
        ..writeAsBytesSync(ZipEncoder().encodeBytes(zip));
      final library = LibraryRepository(admin);
      try {
        await library.uploadFile(filePath: file.path, filename: name);
      } finally {
        await dir.delete(recursive: true);
      }
      return (await library.listFiles())
          .firstWhere((f) => f.filename == name)
          .id;
    }

    setUpAll(() async {
      admin = await authenticatedDio();
      files['PETG'] = await upload('PETG', 'GFG03');
      files['PAHT-CF'] = await upload('PAHT-CF', 'GFN04');
    });

    tearDownAll(() async {
      for (final id in files.values) {
        await LibraryRepository(admin).deleteFile(id);
      }
    });

    const permissions = [
      'library:read_all',
      'queue:read',
      'queue:create',
      'api_keys:create',
      'api_keys:read',
      'api_keys:delete',
    ];

    /// Limits [groupId]; false where the server has no such rules.
    Future<bool> limit(
      int groupId,
      String mode,
      List<FilamentRule> rules,
    ) async {
      final res = await admin.patch<Map<String, dynamic>>(
        Endpoints.groupById(groupId),
        data: {
          'restrict_filaments': true,
          'filament_rule_mode': mode,
          'filament_rules': [for (final r in rules) r.toJson()],
        },
      );
      return res.data!.containsKey('restrict_filaments');
    }

    test('an unlimited user has no rules', () async {
      final user = await contractUser(admin, permissions);

      expect(user.me.filamentPolicies, isNull);
    });

    test('the app refuses exactly what the server refuses', () async {
      final user = await contractUser(admin, permissions);
      final groupId = user.me.groups.single.id;
      final queue = QueueRepository(user.dio);
      addTearDown(() async {
        final all = QueueRepository(admin);
        for (final job in await all.fetch()) {
          if (files.containsValue(job.libraryFileId)) await all.delete(job.id);
        }
      });
      const petg = ('PETG', 'GFG03');
      const paht = ('PAHT-CF', 'GFN04');
      const cases = [
        ('block', [FilamentRule('material', 'PETG')], petg),
        ('block', [FilamentRule('material', 'PLA')], petg),
        ('block', [FilamentRule('filament_id', 'gfg03')], petg),
        ('allow', [FilamentRule('filament_id', 'GFG00')], petg),
        ('allow', <FilamentRule>[], petg),
        // One material to the tray matcher, so one to the rules.
        ('block', [FilamentRule('material', 'PA-CF')], paht),
        ('allow', [FilamentRule('material', 'PA12-CF')], paht),
      ];

      for (final (mode, rules, (type, idx)) in cases) {
        if (!await limit(groupId, mode, rules)) {
          return markTestSkipped('no filament rules here');
        }
        final me = await AccountRepository(user.dio).me();
        final allowed = filamentAllowed(me.filamentPolicies, type, idx);
        final reason =
            '$mode ${rules.map((r) => r.value).toList()} for $type $idx';

        Object? refusal;
        try {
          await queue.addFromLibraryFile(files[type]!);
        } on AppApiException catch (e) {
          refusal = e;
        }

        if (allowed) {
          expect(refusal, isNull, reason: reason);
        } else {
          expect(
            refusal,
            isA<AuthException>()
                .having((e) => e.code, 'code', AppErrorCode.forbidden)
                .having((e) => e.detail, 'detail', contains('$type ($idx)')),
            reason: reason,
          );
        }
      }
    });

    test('what the group screens send is what the server stores', () async {
      final repo = GroupsRepository(admin);
      final create = recordedWrites('group_filaments_create');
      final name = 'contract-rules-${DateTime.now().microsecondsSinceEpoch}';

      final created = (await replayWrites(admin, [
        for (final w in create)
          (
            method: w.method,
            path: w.path,
            body: {...w.body! as Map<String, dynamic>, 'name': name},
            query: w.query,
          ),
      ])).single;
      expect(created.statusCode, 201, reason: '${created.data}');
      final id = (created.data as Map)['id'] as int;
      addTearDown(() => admin.delete<dynamic>(Endpoints.groupById(id)));

      await repo.list();
      final served = repo.filamentRulesCapability.observedAnswer!;
      var stored = (await repo.get(id)).filamentAccess;
      if (!served) {
        expect(stored, isNull);
        return markTestSkipped('no filament rules here');
      }
      expect(stored!.toJson(), {
        'restrict_filaments': true,
        'filament_rule_mode': 'block',
        'filament_rules': [
          {'match': 'material', 'value': 'ABS'},
        ],
      });

      final update = (await replayWrites(
        admin,
        recordedWrites('group_filaments_update'),
        item: id,
      )).single;
      expect(update.statusCode, 200, reason: '${update.data}');
      stored = (await repo.get(id)).filamentAccess;
      expect(stored!.mode, 'allow');
      expect(stored.rules.single.value, 'PETG');
    });

    test('administrators cannot be limited', () async {
      final repo = GroupsRepository(admin);
      final admins = (await repo.list()).firstWhere(
        (g) => g.isSystem && g.name == 'Administrators',
      );
      if (admins.filamentAccess == null) {
        return markTestSkipped('no filament rules here');
      }

      await expectLater(
        repo.update(
          admins.id,
          const GroupUpdateInput(
            filamentAccess: GroupFilamentAccess(limited: true),
          ),
        ),
        throwsA(
          isA<AppApiException>().having((e) => e.statusCode, 'status', 400),
        ),
      );
    });

    test('a key answers with its owner\'s rules', () async {
      final user = await contractUser(admin, permissions);
      if (!await limit(user.me.groups.single.id, 'block', const [
        FilamentRule('material', 'ABS'),
      ])) {
        return markTestSkipped('no filament rules here');
      }
      final key = await contractApiKeyDio(user.dio, {ApiKeyScope.readStatus});

      final me = await AccountRepository(key).me();

      expect(filamentAllowed(me.filamentPolicies, 'ABS', null), isFalse);
      expect(filamentAllowed(me.filamentPolicies, 'PLA', null), isTrue);
    });
  });
}
