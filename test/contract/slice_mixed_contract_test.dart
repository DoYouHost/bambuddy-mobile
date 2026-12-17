import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/mixed_filament.dart';
import 'package:bambuddy_mobile/core/models/plate_list.dart';
import 'package:bambuddy_mobile/core/models/slice_job.dart';
import 'package:bambuddy_mobile/core/slicer/mix_color.dart';
import 'package:bambuddy_mobile/core/slicer/mixed_filaments.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/slicer_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// The mixed filaments of a Bambu Studio colour-mixing project (server #3901,
/// #3919) against a real server and slicer: what `.../filament-requirements` and
/// `.../plates` list, what a tuned mix sends, and what the server refuses.
///
/// The server applies the edits inside the slice job, so a refusal is a failed
/// job and not a 4xx. The slicer's own output is not read back: the sidecar
/// rewrites the project's settings from the presets, so a hand-made project comes
/// out without its mixes, and what a tuned mix writes is the server's own test
/// (`slicer_3mf_mixed`). What proves it here is the job completing, and the
/// refusals, which only the applying code can raise.
///
/// A server before #3901 lists no mixes at all, which is also what makes the app
/// show no section there, so the same file proves that.
const _settings = '/api/v1/settings/';
const _slow = Timeout(Duration(minutes: 5));

void main() {
  group('mixed filaments', skip: contractSkipReason, () {
    const prefix = 'contract-mix-';
    const settingKeys = [
      'use_slicer_api',
      'preferred_slicer',
      'bambu_studio_api_url',
    ];
    const cyan = '#00AEEF';
    const magenta = '#EC008C';

    late Dio dio;
    late SlicerRepository slicer;
    late LibraryRepository library;
    late int fileId;
    late bool served;
    late MixColorizer colorizer;
    Map<String, dynamic>? settingsBefore;

    Future<int> upload(String name, List<int> bytes) async {
      final dir = await Directory.systemTemp.createTemp('slice-mixed');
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

    /// Two cubes in the first two filaments, and two mixes of them as Bambu
    /// Studio writes a colour-mixing project: slot 3 a plain mix of the two at
    /// 70/30, slot 4 a gradient from the first towards the second.
    List<int> mixedProject() {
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
        // Without a plate file the plates route has no plate to list.
        'Metadata/plate_1.json': jsonEncode({'bbox_objects': <Object>[]}),
        'Metadata/slice_info.config':
            '$head<config><plate>'
            '<metadata key="index" value="1"/>'
            '<filament id="1" type="PLA" color="$cyan" used_m="1" used_g="3"/>'
            '<filament id="2" type="PLA" color="$magenta" used_m="1" used_g="3"/>'
            '<mixed_filament id="3" type="PLA" color="#5B50D6" components="1,2"/>'
            '<mixed_filament id="4" type="PLA" color="#8888CC" components="1,2"/>'
            '</plate></config>',
        'Metadata/project_settings.config': jsonEncode({
          'filament_colour': [cyan, magenta, '#5B50D6', '#8888CC'],
          'filament_type': ['PLA', 'PLA', 'PLA', 'PLA'],
          'filament_is_mixed': ['0', '0', '1', '1'],
          'filament_mixed_components': ['', '', '1,2', '1,2'],
          'filament_mixed_sublayer_ratios': ['', '', '0.7000,0.3000', ''],
          'filament_mixed_gradient': ['0', '0', '0', '1'],
          'filament_mixed_gradient_range': ['', '', '', '0.9000,0.1000'],
        }),
      };
      final zip = Archive();
      files.forEach(
        (name, text) => zip.addFile(ArchiveFile.string(name, text)),
      );
      return ZipEncoder().encodeBytes(zip);
    }

    Future<Map<String, dynamic>> requirements() async =>
        (await dio.get<Map<String, dynamic>>(
          Endpoints.libraryFileFilamentRequirements(fileId),
          queryParameters: {'full_slots': true, 'plate_id': 1},
        )).data!;

    Map<String, dynamic> body(List<Map<String, Object>> edits) => {
      'printer_preset': {
        'source': 'standard',
        'id': 'Bambu Lab X1 Carbon 0.4 nozzle',
      },
      'process_preset': {
        'source': 'standard',
        'id': '0.20mm Standard @BBL X1C',
      },
      // One per physical filament: a mix gets no preset of its own.
      'filament_presets': [
        for (var i = 0; i < 2; i++)
          {'source': 'standard', 'id': 'Bambu PLA Basic @BBL X1C'},
      ],
      'mixed_edits': edits,
    };

    /// The job [sent] started, once it is over.
    Future<SliceJob> finished(Response<dynamic> sent) => pollUntil<SliceJob>(
      'slice job',
      () async {
        final job = await slicer.job(
          (sent.data as Map<String, dynamic>)['job_id'] as int,
        );
        return job.isTerminal ? job : null;
      },
      within: const Duration(minutes: 3),
      every: const Duration(seconds: 2),
    );

    Future<Response<dynamic>> slice(Map<String, dynamic> body) =>
        dio.post<dynamic>(
          Endpoints.libraryFileSlice(fileId),
          data: body,
          options: Options(validateStatus: (_) => true),
        );

    setUpAll(() async {
      dio = await authenticatedDio();
      slicer = SlicerRepository(dio);
      library = LibraryRepository(dio);
      colorizer = MixColorizer.parse(
        File('assets/slicer/mix-recipes.json').readAsStringSync(),
        File('assets/slicer/mix-model.json').readAsStringSync(),
      );
      fileId = await upload('${prefix}project.3mf', mixedProject());
      served = (await requirements()).containsKey('mixed_filaments');
    });

    tearDownAll(() async {
      for (final file in await library.listFiles()) {
        if (file.filename.startsWith(prefix)) await library.deleteFile(file.id);
      }
    });

    test('the plate lists its mixes, as the app reads them', () async {
      final plan = MixedPlan.fromJson(await requirements());
      if (!served) {
        // A server before #3901 says nothing of mixes: no section, nothing sent.
        expect(plan.mixes, isEmpty);
        return;
      }
      expect(plan.variableLayerHeight, isFalse);
      expect(plan.mixes.map((m) => m.slotId), [3, 4]);

      final plain = plan.mixes[0];
      expect(plain.components, [1, 2]);
      expect(plain.ratios, [0.7, 0.3]);
      expect(plain.gradient, isNull);
      expect(plain.color, '#5B50D6');

      final fade = plan.mixes[1];
      expect(fade.components, [1, 2]);
      expect(fade.gradient, (start: 0.9, end: 0.1));
      expect(fade.ratios, isEmpty, reason: 'a gradient has no shares');
    });

    test('the plates list says the project has mixes, and which a plate '
        'prints', () async {
      final plates = PlateList.fromJson(
        (await dio.get<Map<String, dynamic>>(
          Endpoints.libraryFilePlates(fileId),
        )).data!,
      );
      if (!served) {
        expect(plates.hasMixedFilaments, isFalse);
        return;
      }
      expect(plates.hasMixedFilaments, isTrue);
      expect(plates.plates.single.mixedFilaments.map((m) => m.slotId), [3, 4]);
    });

    group('on a real slicer', skip: slicerSkipReason, () {
      setUpAll(() async {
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
      });

      tearDownAll(() async {
        final before = settingsBefore;
        if (before != null) await dio.patch<dynamic>(_settings, data: before);
      });

      test(
        'what the app builds for a tuned mix is accepted, and what it '
        'builds for a recoloured one too',
        timeout: _slow,
        () async {
          if (!served) {
            markTestSkipped('the server lists no mixed filaments (#3901)');
            return;
          }
          final plan = MixedPlan.fromJson(await requirements());
          String? colourOf(int id) => const {1: cyan, 2: magenta}[id];

          final tuned = mixedEditsBody(
            mixStates(
              mixes: plan.mixes,
              edits: {
                3: MixEdit(
                  ratios: const [0.5, 0.5],
                  color: studioMixColor(
                    plan.mixes[0],
                    colourOf,
                    colorizer,
                    const [0.5, 0.5],
                  )!,
                ),
                4: const MixEdit(
                  gradientRange: (start: 0.8, end: 0.2),
                  color: '#8888CC',
                ),
              },
              rowColour: (id) => colourOf(id) ?? '',
              projectColour: (id) => colourOf(id) ?? '',
              useEmbedded: false,
              colorizer: colorizer,
            ),
          );
          final accepted = await slice(body(tuned));
          expect(accepted.statusCode, 202, reason: '${accepted.data}');
          // The edits are applied inside the job: only its end says they fit.
          final first = await finished(accepted);
          expect(first.isCompleted, isTrue, reason: '${first.errorDetail}');

          // A spool of another colour behind slot 1: both mixes go, with their own
          // shares and range and the colour they now print in.
          final recoloured = mixedEditsBody(
            mixStates(
              mixes: plan.mixes,
              edits: const {},
              rowColour: (id) => id == 1 ? '#FF0000' : (colourOf(id) ?? ''),
              projectColour: (id) => colourOf(id) ?? '',
              useEmbedded: false,
              colorizer: colorizer,
            ),
          );
          expect(recoloured, hasLength(2));
          final second = await slice(body(recoloured));
          expect(second.statusCode, 202, reason: '${second.data}');
          final next = await finished(second);
          expect(next.isCompleted, isTrue, reason: '${next.errorDetail}');
        },
      );

      test('what the server cannot apply fails the job with the reason, before '
          'the slicer runs', () async {
        if (!served) {
          markTestSkipped('the server lists no mixed filaments (#3901)');
          return;
        }
        // The edits are applied inside the job, so the request itself is a 202
        // and the refusal is the job's.
        Future<void> refused(Map<String, Object> edit, String detail) async {
          final sent = await slice(body([edit]));
          expect(sent.statusCode, 202, reason: '$edit: ${sent.data}');
          final job = await finished(sent);
          expect(job.isCompleted, isFalse, reason: '$edit');
          expect(job.errorDetail, contains(detail), reason: '$edit');
        }

        // A physical filament is not a mix.
        await refused({
          'slot_id': 1,
          'ratios': [0.5, 0.5],
          'color': '#112233',
        }, 'not a mixed filament');
        // The wrong number of shares, shares that do not add up, a share of 0.
        await refused({
          'slot_id': 3,
          'ratios': [1.0],
          'color': '#112233',
        }, 'components');
        await refused({
          'slot_id': 3,
          'ratios': [0.5, 0.4],
          'color': '#112233',
        }, 'add up to 1');
        await refused({
          'slot_id': 3,
          'ratios': [1.0, 0.0],
          'color': '#112233',
        }, 'above 0');
        // A gradient is tuned by its range, a plain mix by its shares.
        await refused({
          'slot_id': 4,
          'ratios': [0.5, 0.5],
          'color': '#112233',
        }, 'gradient');
        await refused({
          'slot_id': 3,
          'gradient_range': [0.8, 0.2],
          'color': '#112233',
        }, 'not a gradient');
        await refused({
          'slot_id': 4,
          'gradient_range': [1.0, 0.2],
          'color': '#112233',
        }, 'between 0 and 1');
      });

      test(
        'the slicer cuts the tuned project, and the library file stays as uploaded',
        timeout: _slow,
        () async {
          if (!served) {
            markTestSkipped('the server lists no mixed filaments (#3901)');
            return;
          }
          final sent = await slice(
            body([
              {
                'slot_id': 3,
                'ratios': [0.5, 0.5],
                'color': '#7A5FB5',
              },
            ]),
          );
          expect(sent.statusCode, 202, reason: '${sent.data}');

          final job = await finished(sent);
          expect(job.isCompleted, isTrue, reason: '${job.errorDetail}');

          // The project in the library is the one that was uploaded.
          final source = (await requirements())['mixed_filaments'] as List;
          expect((source.first as Map)['ratios'], [0.7, 0.3]);
        },
      );
    });
  });
}
