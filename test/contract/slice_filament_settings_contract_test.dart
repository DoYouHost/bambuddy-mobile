import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/plate_list.dart';
import 'package:bambuddy_mobile/core/models/slice_job.dart';
import 'package:bambuddy_mobile/core/slicer/filament_settings.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/data/slicer_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';
import 'crafted_project.dart';

/// Filament settings per slot (server #3878) against a real server and slicer:
/// what `.../plates` says the file's filament changed, what the slice form sends
/// for it, and what ends up in the sliced file.
///
/// The project changes three settings of its second filament that the server can
/// carry, and lists two more as changed with no value in the file, which it cannot
/// carry. (The slicer reads the project's own settings, so a value it would refuse,
/// a retraction past the limit or `nil`, would fail the slice before the server's
/// rules were in question: those are the server's own tests.) A server before the
/// feature drops both
/// request fields without a word, and says nothing in `.../plates`, which is what
/// the app reads to offer the control at all.
const _settings = '/api/v1/settings/';
const _slow = Timeout(Duration(minutes: 5));

void main() {
  group('filament settings per slot', skip: contractSkipReason, () {
    const prefix = 'contract-fil-';
    const settingKeys = [
      'use_slicer_api',
      'preferred_slicer',
      'bambu_studio_api_url',
    ];
    const preset = {'source': 'standard', 'id': 'Bambu PLA Basic @BBL X1C'};

    late Dio dio;
    late SlicerRepository slicer;
    late LibraryRepository library;
    late int fileId;
    late bool served;
    Map<String, dynamic>? settingsBefore;

    Future<int> upload(String name, List<int> bytes) async {
      final dir = await Directory.systemTemp.createTemp('slice-filament');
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

    /// Two filaments, the second changed from its system preset: the layout of
    /// `different_settings_to_system` is `[process, ...filaments, printer]`.
    List<int> project() => craftedCubeProject({
      'Metadata/slice_info.config':
          '<?xml version="1.0" encoding="UTF-8"?><config><plate>'
          '<metadata key="index" value="1"/>'
          '<filament id="1" type="PLA" color="#FFFFFF" used_m="1" used_g="3"/>'
          '<filament id="2" type="PLA" color="#E4572E" used_m="1" used_g="3"/>'
          '</plate></config>',
      'Metadata/project_settings.config': jsonEncode({
        'filament_colour': ['#FFFFFF', '#E4572E'],
        'filament_type': ['PLA', 'PLA'],
        'filament_settings_id': [
          'Bambu PLA Basic @BBL X1C',
          'Bambu PLA Basic @BBL X1C',
        ],
        'different_settings_to_system': [
          '',
          '',
          'nozzle_temperature;nozzle_temperature_initial_layer;'
              'filament_flow_ratio;filament_retraction_length;'
              'filament_max_volumetric_speed',
          '',
        ],
        'nozzle_temperature': ['220', '245'],
        'nozzle_temperature_initial_layer': ['220', '250'],
        'filament_flow_ratio': ['0.98', '0.95'],
      }),
    });

    Future<Map<String, dynamic>> platesJson() async =>
        (await dio.get<Map<String, dynamic>>(
          Endpoints.libraryFilePlates(fileId),
        )).data!;

    Map<String, dynamic> body({Map<String, Object?> extra = const {}}) => {
      'printer_preset': {
        'source': 'standard',
        'id': 'Bambu Lab X1 Carbon 0.4 nozzle',
      },
      'process_preset': {
        'source': 'standard',
        'id': '0.20mm Standard @BBL X1C',
      },
      'filament_presets': [preset, preset],
      ...extra,
    };

    /// The two request fields the way the slice form builds them.
    Map<String, Object?> fields(
      List<SlotFilamentSettings?> slots,
      PlateList plates,
    ) {
      final built = filamentSettingsBody(
        slots: slots,
        fileValues: [
          for (var i = 0; i < slots.length; i++) plates.designSettingsOf(i),
        ],
        used: (_) => true,
      );
      return {
        'design_filament_setting_keys': ?built.keys,
        'filament_setting_overrides': ?built.overrides,
      };
    }

    Future<SliceJob> sliced(Map<String, dynamic> request) async {
      final sent = await dio.post<dynamic>(
        Endpoints.libraryFileSlice(fileId),
        data: request,
        options: Options(validateStatus: (_) => true),
      );
      expect(sent.statusCode, 202, reason: '${sent.data}');
      return pollUntil<SliceJob>(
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
    }

    /// The project settings the slicer wrote into what it sliced.
    Future<Map<String, dynamic>> written(SliceJob job) async {
      expect(job.isCompleted, isTrue, reason: '${job.errorDetail}');
      final bytes = (await dio.get<List<int>>(
        '/api/v1/library/files/${job.result?.libraryFileId}/download',
        options: Options(responseType: ResponseType.bytes),
      )).data!;
      final config = ZipDecoder()
          .decodeBytes(bytes)
          .findFile('Metadata/project_settings.config');
      expect(config, isNotNull, reason: 'the sliced file has no settings');
      return jsonDecode(utf8.decode(config!.content as List<int>))
          as Map<String, dynamic>;
    }

    /// What the sliced file holds of [key] for filament [slot] (0-based). A dual
    /// nozzle profile keeps one entry per nozzle variant of each filament, laid
    /// out filament after filament, and a typed value goes into every one of them.
    List<String> entriesOf(Map<String, dynamic> config, String key, int slot) {
      final all = [for (final v in config[key] as List) '$v'];
      final per = all.length ~/ 2;
      return all.sublist(slot * per, (slot + 1) * per);
    }

    setUpAll(() async {
      dio = await authenticatedDio();
      slicer = SlicerRepository(dio);
      library = LibraryRepository(dio);
      fileId = await upload('${prefix}project.3mf', project());
      served = (await platesJson()).containsKey(
        'design_filament_setting_overrides',
      );
    });

    tearDownAll(() async {
      for (final file in await library.listFiles()) {
        if (file.filename.startsWith(prefix)) await library.deleteFile(file.id);
      }
    });

    test('the plates say what the file changed per filament, and only what '
        'can be carried', () async {
      final plates = PlateList.fromJson(await platesJson());
      if (!served) {
        // A server before the feature says nothing, which is what keeps the
        // control away from it.
        expect(plates.designFilamentSettings, isNull);
        return;
      }
      expect(plates.designSettingsOf(0), isNull);
      // The retraction and the speed are listed as changed with no value to
      // carry: neither is offered, so a tick can never promise what the server
      // would skip.
      expect(plates.designSettingsOf(1), {
        nozzleTemperatureKey: '245',
        nozzleTemperatureFirstLayerKey: '250',
        flowRatioKey: '0.95',
      });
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
        'typed values and ticked file values reach the sliced filament',
        timeout: _slow,
        () async {
          final plates = PlateList.fromJson(await platesJson());
          final request = fields(const [
            null,
            SlotFilamentSettings(
              typed: {nozzleTemperatureKey: '260', retractionLengthKey: '1.2'},
              fromFile: {flowRatioKey, nozzleTemperatureFirstLayerKey},
            ),
          ], plates);
          final config = await written(await sliced(body(extra: request)));

          List<String> second(String key) => entriesOf(config, key, 1);
          if (!served) {
            // The silent drop the gate exists for: accepted, completed, unused.
            expect(second(nozzleTemperatureKey), isNot(contains('260')));
            return;
          }
          // Typed values win and are written as numbers a preset stores, into
          // every nozzle variant of the filament.
          expect(second(nozzleTemperatureKey), everyElement('260'));
          expect(second(retractionLengthKey), everyElement('1.2'));
          // The file's values, taken by name: the server read them from the file.
          expect(second(flowRatioKey), everyElement('0.95'));
          expect(second(nozzleTemperatureFirstLayerKey), everyElement('250'));
          // The first filament was not touched.
          expect(
            entriesOf(config, nozzleTemperatureKey, 0),
            isNot(contains('260')),
          );
          expect(entriesOf(config, flowRatioKey, 0), isNot(contains('0.95')));
        },
      );

      test(
        'a form nothing was set in slices with the presets\' values',
        () async {
          final config = await written(await sliced(body()));
          expect(
            entriesOf(config, nozzleTemperatureKey, 1),
            isNot(contains('260')),
          );
          expect(entriesOf(config, flowRatioKey, 1), isNot(contains('0.95')));
        },
        timeout: _slow,
      );

      test(
        'a value outside its range is dropped and the slice still cuts, '
        'which is why the form checks it first',
        timeout: _slow,
        () async {
          if (!served) {
            markTestSkipped('the server has no filament settings (#3878)');
            return;
          }
          final config = await written(
            await sliced(
              body(
                extra: {
                  'filament_setting_overrides': [
                    {},
                    {nozzleTemperatureKey: '400', flowRatioKey: '0.9'},
                  ],
                },
              ),
            ),
          );
          expect(
            entriesOf(config, nozzleTemperatureKey, 1),
            isNot(contains('400')),
          );
          expect(
            entriesOf(config, flowRatioKey, 1),
            everyElement('0.9'),
            reason: 'the rest of the filament\'s settings still apply',
          );
        },
      );
    });
  });
}
