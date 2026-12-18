import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/core/models/loaded_spools.dart';
import 'package:bambuddy_mobile/core/models/slice_job.dart';
import 'package:bambuddy_mobile/core/slicer/loaded_spool_match.dart';
import 'package:bambuddy_mobile/core/slicer/slice_nozzles.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/slicer_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'sent_writes.dart';

/// The nozzle flow and side of a slice (#3136, #3814), end to end: what an H2D
/// reports reaches the app through the server, and what the slice form sends
/// comes out of a real Bambu Studio sidecar in the G-code's own settings.
///
/// An older server drops the two fields without a word, which is why the form
/// does not offer them there; the same files prove that too.
const _settings = '/api/v1/settings/';

/// A cold slicer takes far longer than the default 30 s.
const _slow = Timeout(Duration(minutes: 5));

void main() {
  group('slice nozzles on a real slicer', skip: slicerSkipReason, () {
    const serial = '0948DB000000384';
    const printerPreset = 'Bambu Lab H2D 0.4 nozzle';
    const prefix = 'contract-slice-';
    const settingKeys = [
      'use_slicer_api',
      'preferred_slicer',
      'bambu_studio_api_url',
    ];

    late Dio dio;
    late SlicerRepository slicer;
    late LibraryRepository library;
    late bool served;
    int? printerId;
    late LoadedSpoolPrinter fitted;
    Map<String, dynamic>? settingsBefore;
    late int cube;
    late int twoColour;

    Future<int> upload(String name, List<int> bytes) async {
      final dir = await Directory.systemTemp.createTemp('slice-nozzles');
      try {
        final file = File('${dir.path}/$name')..writeAsBytesSync(bytes);
        await library.uploadFile(filePath: file.path, filename: name);
      } finally {
        await dir.delete(recursive: true);
      }
      return (await library.listFiles())
          .firstWhere((f) => f.filename == name)
          .id;
    }

    const corners = [
      [0, 0, 0],
      [20, 0, 0],
      [20, 20, 0],
      [0, 20, 0],
      [0, 0, 20],
      [20, 0, 20],
      [20, 20, 20],
      [0, 20, 20],
    ];
    const faces = [
      [0, 2, 1],
      [0, 3, 2],
      [4, 5, 6],
      [4, 6, 7],
      [0, 1, 5],
      [0, 5, 4],
      [1, 2, 6],
      [1, 6, 5],
      [2, 3, 7],
      [2, 7, 6],
      [3, 0, 4],
      [3, 4, 7],
    ];

    /// A 20 mm cube.
    List<int> stl() => utf8.encode(
      [
        'solid cube',
        for (final face in faces) ...[
          'facet normal 0 0 0\n outer loop',
          for (final i in face) '  vertex ${corners[i].join(' ')}',
          ' endloop\nendfacet',
        ],
        'endsolid cube\n',
      ].join('\n'),
    );

    /// Two cubes, one per filament, with the project colours a slicer saves: a
    /// multi-filament file without any crashes the sidecar.
    List<int> twoColourModel() {
      final mesh =
          '<mesh><vertices>'
          '${[for (final [x, y, z] in corners) '<vertex x="$x" y="$y" z="$z"/>'].join()}'
          '</vertices><triangles>'
          '${[for (final [a, b, c] in faces) '<triangle v1="$a" v2="$b" v3="$c"/>'].join()}'
          '</triangles></mesh>';
      const head = '<?xml version="1.0" encoding="UTF-8"?>';
      final files = {
        '[Content_Types].xml':
            '$head<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
            '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
            '<Default Extension="model" ContentType="application/vnd.ms-package.3dmanufacturing-3dmodel+xml"/>'
            '</Types>',
        '_rels/.rels':
            '$head<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
            '<Relationship Target="/3D/3dmodel.model" Id="rel-1" '
            'Type="http://schemas.microsoft.com/3dmanufacturing/2013/01/3dmodel"/>'
            '</Relationships>',
        '3D/3dmodel.model':
            '$head<model unit="millimeter" xmlns="http://schemas.microsoft.com/3dmanufacturing/core/2015/02">'
            '<resources><object id="1" type="model">$mesh</object>'
            '<object id="2" type="model">$mesh</object></resources><build>'
            '<item objectid="1" transform="1 0 0 0 1 0 0 0 1 120 150 0"/>'
            '<item objectid="2" transform="1 0 0 0 1 0 0 0 1 180 150 0"/>'
            '</build></model>',
        'Metadata/model_settings.config':
            '$head<config>'
            '<object id="1"><metadata key="extruder" value="1"/></object>'
            '<object id="2"><metadata key="extruder" value="2"/></object>'
            '</config>',
        'Metadata/project_settings.config': jsonEncode({
          'filament_colour': ['#FF0000', '#00FF00'],
          'filament_type': ['PLA', 'PLA'],
        }),
      };
      final zip = Archive();
      files.forEach(
        (name, text) => zip.addFile(ArchiveFile.string(name, text)),
      );
      return ZipEncoder().encodeBytes(zip);
    }

    /// Waits for [jobId] with the app's own poll, and reads the settings the
    /// slicer wrote into its output.
    Future<Map<String, dynamic>> slicedSettings(int jobId) async {
      final job = await pollUntil<SliceJob>(
        'slice job $jobId',
        () async {
          final job = await slicer.job(jobId);
          return job.isTerminal ? job : null;
        },
        within: const Duration(minutes: 3),
        every: const Duration(seconds: 2),
      );
      expect(job.isCompleted, isTrue, reason: '${job.errorDetail}');
      final bytes = (await dio.get<List<int>>(
        '${Endpoints.libraryFile(job.result!.libraryFileId!)}/download',
        options: Options(responseType: ResponseType.bytes),
      )).data!;
      final config = ZipDecoder()
          .decodeBytes(bytes)
          .findFile('Metadata/project_settings.config')!;
      return jsonDecode(utf8.decode(config.content)) as Map<String, dynamic>;
    }

    setUpAll(() async {
      dio = await authenticatedDio();
      slicer = SlicerRepository(dio);
      library = LibraryRepository(dio);
      served = (await contractServerVersion()).supports(
        ServerFeature.sliceNozzles,
      );
      final settings = (await dio.get<Map<String, dynamic>>(_settings)).data!;
      settingsBefore = {for (final k in settingKeys) k: settings[k]};
      await dio.patch<dynamic>(
        _settings,
        data: {
          'use_slicer_api': true,
          'preferred_slicer': 'bambu_studio',
          'bambu_studio_api_url': contractSlicerUrl,
        },
      );
      cube = await upload('${prefix}cube.stl', stl());
      twoColour = await upload('${prefix}two.3mf', twoColourModel());
      printerId = await createBrokerPrinter(
        dio,
        name: 'Contract H2D',
        serial: serial,
        model: 'H2D',
      );
      fitted = await pollUntil('the H2D\'s nozzles', () async {
        // Again on every poll: a report sent before the server subscribed is
        // lost.
        await publishReport(serial, {
          'command': 'push_status',
          'gcode_state': 'IDLE',
          'device': {
            // The second temperature is what makes the server count two
            // nozzles.
            'extruder': {
              'state': 2,
              'info': [
                {'id': 0, 'temp': 25},
                {'id': 1, 'temp': 26},
              ],
            },
            'nozzle': {
              'info': [
                {'id': 0, 'type': 'HH01', 'diameter': 0.4},
                {'id': 1, 'type': 'HS01', 'diameter': 0.4},
              ],
            },
          },
        });
        final p = (await slicer.loadedSpools())
            ?.where((p) => p.id == printerId)
            .firstOrNull;
        // An older server lists the printer without the keys at all.
        return p != null && (!served || p.nozzles.length == 2) ? p : null;
      }, within: const Duration(seconds: 60));
    });

    // The settings first: the files after this one expect no slicer. Nothing is
    // created before they are read, and a failed restore still cleans the rest.
    tearDownAll(() async {
      final before = settingsBefore;
      if (before == null) return;
      try {
        await dio.patch<dynamic>(_settings, data: before);
      } finally {
        if (printerId case final id?) {
          await dio.delete<dynamic>(Endpoints.printer(id));
        }
        for (final file in await library.listFiles()) {
          if (file.filename.startsWith(prefix)) {
            await library.deleteFile(file.id);
          }
        }
      }
    });

    // The printer reports its right nozzle as extruder 0 and its left as 1.
    test('what an H2D has fitted reaches the form\'s defaults', () {
      if (!served) {
        expect(fitted.nozzles, isEmpty);
        return;
      }
      final flows = defaultNozzleFlows([fitted], fitted.model, '0.4')!;
      expect(flows.flows, [standardFlow, highFlow]);
      expect(fittedSides([fitted], fitted.model), [
        (printerName: 'Contract H2D', left: '0.4', right: '0.4'),
      ]);
    });

    test('the sidecar\'s own profile says its model and size', () async {
      final preset = (await slicer.presets()).printers.firstWhere(
        (p) => p.name == printerPreset,
      );
      final registry = (await dio.get<Map<String, dynamic>>(
        Endpoints.slicerPrinterModels,
      )).data!.cast<String, String>();

      final model = printerPresetModel(printerProfileName(preset), registry);
      expect(model, 'H2D');
      expect(hasNozzleSideChoice(model), isTrue);
      expect(profileNozzleDiameter(preset.name), '0.4');
    });

    // Only an imported profile keeps the name of the one it was saved from.
    test('a profile under a name of its own says it through its parent '
        '(#3250)', () async {
      const name = '${prefix}Garage tuned';
      await dio.post<dynamic>(
        '/api/v1/local-presets/import',
        data: FormData.fromMap({
          'file': MultipartFile.fromString(
            jsonEncode({
              'name': name,
              'from': 'User',
              'inherits': printerPreset,
              'printer_settings_id': name,
              'printer_model': 'Bambu Lab H2D',
              'nozzle_diameter': ['0.4', '0.4'],
            }),
            filename: 'garage.json',
          ),
        }),
      );

      addTearDown(() async {
        for (final p in (await slicer.presets(refresh: true)).printers) {
          if (p.name == name) {
            await dio.delete<dynamic>('/api/v1/local-presets/${p.id}');
          }
        }
      });
      final mine = (await slicer.presets(
        refresh: true,
      )).printers.firstWhere((p) => p.name == name);

      expect(printerProfileName(mine), printerPreset);
    });

    // Recorded by `slice_nozzles_form_test.dart`: High Flow picked for the left
    // nozzle, the H2D's High Flow on the right, the filament put on the right.
    test(
      'what the form sends is what the slicer cuts',
      timeout: _slow,
      () async {
        final sent = (await replayWrites(
          dio,
          recordedWrites('slice_nozzles'),
          item: cube,
        )).single;
        expect(sent.statusCode, 202, reason: '${sent.data}');

        final settings = await slicedSettings(
          (sent.data as Map<String, dynamic>)['job_id'] as int,
        );

        expect(
          settings['nozzle_volume_type'],
          served ? [highFlow, highFlow] : [standardFlow, standardFlow],
        );
        expect(settings['filament_map'], served ? ['2'] : ['1']);
      },
    );

    // The control of the test above: it is the two fields that make the
    // difference. Left out, a newer server takes the flows off the fitted
    // printer, which is why the form may leave a guess unsent.
    test(
      'without them the flows are the fitted ones and the filament goes left',
      timeout: _slow,
      () async {
        final body =
            Map<String, dynamic>.of(
                recordedWrites('slice_nozzles').single.body!
                    as Map<String, dynamic>,
              )
              ..remove('nozzle_volume_type')
              ..remove('filament_map');

        final settings = await slicedSettings(
          await slicer.sliceLibraryFile(cube, body),
        );

        expect(settings['nozzle_volume_type'], [
          standardFlow,
          served ? highFlow : standardFlow,
        ]);
        expect(settings['filament_map'], ['1']);
      },
    );

    // Neither expectation is the slot order the slicer would take by itself. An
    // Auto entry is the server's to place, so only that it becomes a side.
    for (final (map, cut) in [
      ([2, 0], ['2', anyOf('1', '2')]),
      ([2, 1], ['2', '1']),
    ]) {
      test(
        'two filaments mapped $map are cut as mapped',
        timeout: _slow,
        () async {
          final body =
              recordedWrites('slice_nozzles').single.body!
                  as Map<String, dynamic>;
          final pla = body['filament_preset'];

          final settings = await slicedSettings(
            await slicer.sliceLibraryFile(twoColour, {
              'printer_preset': body['printer_preset'],
              'process_preset': body['process_preset'],
              'filament_presets': [pla, pla],
              'filament_map': map,
              'auto_arrange': true,
              // The tower of two cubes lands outside the area both nozzles
              // reach.
              'process_overrides': {'enable_prime_tower': '0'},
            }),
          );

          if (served) {
            expect(settings['filament_map'], cut);
            expect(settings['filament_map_mode'], 'Manual');
          } else {
            expect(settings['filament_map_mode'], isNot('Manual'));
          }
        },
      );
    }
  });
}
