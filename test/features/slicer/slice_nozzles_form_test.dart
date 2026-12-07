import 'dart:async';
import 'dart:convert';

import 'package:bambuddy_mobile/core/models/embedded_settings.dart';
import 'package:bambuddy_mobile/core/models/filament_requirement.dart';
import 'package:bambuddy_mobile/core/models/loaded_spools.dart';
import 'package:bambuddy_mobile/core/models/plate_list.dart';
import 'package:bambuddy_mobile/core/models/slicer_pipeline.dart';
import 'package:bambuddy_mobile/core/models/slicer_preset.dart';
import 'package:bambuddy_mobile/core/slicer/slice_nozzles.dart';
import 'package:bambuddy_mobile/data/pipelines_repository.dart';
import 'package:bambuddy_mobile/data/slicer_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/ams_slot_config_providers.dart';
import 'package:bambuddy_mobile/features/pipelines/pipelines_providers.dart';
import 'package:bambuddy_mobile/features/slicer/slice_nozzle_card.dart';
import 'package:bambuddy_mobile/features/slicer/slice_providers.dart';
import 'package:bambuddy_mobile/features/slicer/slice_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';

/// The nozzle flow and side of a slice (#3136, #3814), with the real slicer and
/// pipeline repositories, so what is recorded is what leaves the phone.
const _h2d = SlicerPreset(
  source: 'standard',
  id: 'Bambu Lab H2D 0.4 nozzle',
  name: 'Bambu Lab H2D 0.4 nozzle',
);
const _p2s = SlicerPreset(
  source: 'standard',
  id: 'Bambu Lab P2S 0.4 nozzle',
  name: 'Bambu Lab P2S 0.4 nozzle',
);

/// Named as a real sidecar names them: the recorded requests are really sliced
/// by `slice_nozzles_contract_test.dart`.
const _process = '0.20mm Standard @BBL H2D';
const _pla = 'Bambu PLA Basic @BBL H2D';

UnifiedPresets _presets(SlicerPreset printer) => UnifiedPresets(
  printers: [printer],
  processes: const [
    SlicerPreset(source: 'standard', id: _process, name: _process),
  ],
  filaments: const [SlicerPreset(source: 'standard', id: _pla, name: _pla)],
);

const _twoSlots = [
  FilamentRequirement(slotId: 1, type: 'PLA', color: '#FF0000'),
  FilamentRequirement(slotId: 2, type: 'PLA', color: '#00FF00'),
];

LoadedSpoolNozzle _n(int id, String size, [String? flow]) =>
    LoadedSpoolNozzle(extruderId: id, diameter: size, flow: flow);

/// An H2D with a 0.4 on the left and [right] on the right.
LoadedSpoolPrinter _farm({
  int id = 1,
  String name = 'Farm',
  String right = '0.4',
}) => LoadedSpoolPrinter(
  id: id,
  name: name,
  model: 'H2D',
  nozzles: [_n(1, '0.4', standardFlow), _n(0, right, highFlow)],
);

ResponseBody _json(Object? body) => ResponseBody.fromString(
  jsonEncode(body),
  200,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

void main() {
  late ScriptedAdapter server;

  Future<void> openForm(
    WidgetTester tester, {
    SlicerPreset printer = _h2d,
    List<LoadedSpoolPrinter>? loaded,
    List<FilamentRequirement> requirements = _twoSlots,
    List<SlicerPipeline> pipelines = const [],
    bool nozzles = true,
    int? archivePrinter,
    bool library = false,
    EmbeddedSettings embedded = EmbeddedSettings.none,
    double textScale = 1,
    Future<void>? holdSpools,
  }) async {
    usePhoneWindow(tester, dp: 2600);
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    server = ScriptedAdapter((o) {
      if (o.method == 'GET') {
        return _json({
          'job_id': 7,
          'status': 'completed',
          'result': {'library_file_id': 9, 'name': 'out.gcode.3mf'},
        });
      }
      return _json({
        'job_id': 7,
        'id': 3,
        'name': 'saved',
        ...o.data as Map<String, dynamic>,
      });
    });
    final dio = testDio()..httpClientAdapter = server;
    await pumpPhone(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showSliceScreen(
              context,
              library
                  ? const SliceTarget.libraryFile(5, 'cube.stl')
                  : SliceTarget.archive(
                      5,
                      'thing.3mf',
                      printerId: archivePrinter,
                    ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
      builder: textScaled(textScale),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        noServerProfileOverride,
        slicerRepositoryProvider.overrideWithValue(SlicerRepository(dio)),
        pipelinesRepositoryProvider.overrideWithValue(PipelinesRepository(dio)),
        slicerPresetsProvider.overrideWith((ref) async => _presets(printer)),
        sliceNozzlesProvider.overrideWithValue(AsyncData(nozzles)),
        sliceLayoutOptionsProvider.overrideWithValue(const AsyncData(false)),
        processSettingsAvailableProvider.overrideWithValue(
          const AsyncData(false),
        ),
        embeddedSettingsProvider.overrideWith((ref, arg) async => embedded),
        ownedPrinterCodesProvider.overrideWith((ref) async => <String>{}),
        ownedFilamentsProvider.overrideWith((ref) async => const []),
        ownedSpoolFacetsProvider.overrideWith(
          (ref) async =>
              (materials: const <String>{}, brands: const <String>{}),
        ),
        filamentRequirementsProvider.overrideWith(
          (ref, arg) async => requirements,
        ),
        plateListProvider.overrideWith((ref, arg) async => PlateList.none),
        pipelinesSupportedProvider.overrideWithValue(const AsyncData(true)),
        pipelinesProvider.overrideWith((ref) async => pipelines),
        canWritePipelinesProvider.overrideWithValue(const AsyncData(true)),
        loadedSpoolsProvider.overrideWith((ref) async {
          await holdSpools;
          return loaded ?? [_farm()];
        }),
        printerModelRegistryProvider.overrideWith(
          (ref) async => const <String, String>{},
        ),
      ],
    );
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  Finder card() => byLogId('slice.nozzles');
  Finder onCard(String text) =>
      find.descendant(of: card(), matching: find.text(text));

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(card());
    await settle(tester);
  }

  Future<void> closeSheet(WidgetTester tester) async {
    Navigator.of(tester.element(byLogId('sheet.slice_nozzles'))).pop();
    await settle(tester);
  }

  /// The [label] chip of the [index]th row of [id]: flows left then right,
  /// sides filament by filament.
  Finder chip(String id, int index, String label) {
    final chips = find.descendant(
      of: byLogId(id),
      matching: find.widgetWithText(ChoiceChip, label),
    );
    return chips.at(index);
  }

  Future<void> pick(
    WidgetTester tester,
    String id,
    int index,
    String label,
  ) async {
    await tester.ensureVisible(chip(id, index, label));
    await tester.tap(chip(id, index, label));
    await settle(tester);
  }

  Future<Map<String, dynamic>> slice(WidgetTester tester) async {
    await tester.tap(byLogId('slice.submit'));
    await settle(tester);
    return writesOf(server.requests).last.body! as Map<String, dynamic>;
  }

  final dualDefault =
      '${pl.extruderLeftShort}: $standardFlow · '
      '${pl.extruderRightShort}: $highFlow';

  group('a dual-nozzle printer', () {
    testWidgets('slices for the fitted flows and leaves the sides to the '
        'server', (tester) async {
      await openForm(tester);

      expect(onCard(pl.sliceNozzles), findsOneWidget);
      expect(onCard(dualDefault), findsOneWidget);
      expect(onCard(pl.sliceNozzleAsFitted('Farm')), findsOneWidget);
      final body = await slice(tester);

      expect(body['nozzle_volume_type'], [standardFlow, highFlow]);
      expect(body.containsKey('filament_map'), isFalse);
    });

    testWidgets('sends what the sheet picked', (tester) async {
      await openForm(
        tester,
        library: true,
        requirements: const [
          FilamentRequirement(slotId: 1, type: 'PLA', color: '#00AE42'),
        ],
      );
      await openSheet(tester);
      await pick(tester, 'slice.nozzle_flow', 0, highFlow);
      await pick(tester, 'slice.nozzle_side', 0, pl.sliceSideRight);
      await closeSheet(tester);

      // A pick needs no "as fitted" under it.
      expect(onCard(pl.sliceNozzleAsFitted('Farm')), findsNothing);
      await slice(tester);

      expect(writesOf(server.requests), hasLength(1));
      expectSentAsRecorded('slice_nozzles', writesOf(server.requests));
    });

    // A sheet opened over printers not yet known would stay without them.
    testWidgets('the card waits for what the printers have fitted', (
      tester,
    ) async {
      final spools = Completer<void>();
      await openForm(tester, holdSpools: spools.future);
      expect(card(), findsNothing);

      spools.complete();
      await settle(tester);

      expect(onCard(dualDefault), findsOneWidget);
    });

    // The server picks that side itself; the warning must say which it means.
    testWidgets('a warning on an Auto filament names the side', (tester) async {
      await openForm(
        tester,
        loaded: [
          LoadedSpoolPrinter(
            id: 1,
            name: 'Odd',
            model: 'H2D',
            nozzles: [_n(1, '0.2'), _n(0, '0.6')],
          ),
        ],
      );
      await openSheet(tester);

      expect(
        find.text(
          '${pl.sliceSideLeft}: ${pl.sliceNozzleMisfit('Odd', '0.2', '0.4')}',
        ),
        findsNWidgets(2),
      );
    });

    testWidgets('picking Auto again drops the map', (tester) async {
      await openForm(tester);
      await openSheet(tester);
      await pick(tester, 'slice.nozzle_side', 0, pl.sliceSideRight);
      await pick(
        tester,
        'slice.nozzle_side',
        0,
        pl.sliceSideAutoTo(pl.sliceSideLeft),
      );
      await closeSheet(tester);

      expect((await slice(tester)).containsKey('filament_map'), isFalse);
    });

    testWidgets('a side of the wrong size shows on the card', (tester) async {
      await openForm(tester, loaded: [_farm(right: '0.6')]);
      await openSheet(tester);
      await pick(tester, 'slice.nozzle_side', 1, pl.sliceSideRight);
      expect(
        find.text(
          '${pl.sliceSideRight}: ${pl.sliceNozzleMisfit('Farm', '0.6', '0.4')}',
        ),
        findsOneWidget,
      );
      await closeSheet(tester);

      expect(
        onCard(pl.sliceNozzleMisfitRow('2', pl.sliceSideRight, '0.6', '0.4')),
        findsOneWidget,
      );
    });

    testWidgets('a re-slice reads the archive\'s own printer', (tester) async {
      await openForm(
        tester,
        archivePrinter: 2,
        loaded: [
          _farm(),
          _farm(id: 2, name: 'Own', right: '0.6'),
        ],
      );
      await openSheet(tester);
      await pick(tester, 'slice.nozzle_side', 0, pl.sliceSideRight);

      expect(
        find.text(
          '${pl.sliceSideRight}: ${pl.sliceNozzleMisfit('Own', '0.6', '0.4')}',
        ),
        findsOneWidget,
      );
    });
  });

  group('a single nozzle', () {
    testWidgets('offers the flow alone, and a guess is not sent', (
      tester,
    ) async {
      await openForm(
        tester,
        printer: _p2s,
        loaded: const [LoadedSpoolPrinter(id: 4, name: 'Quiet', model: 'P2S')],
      );

      expect(onCard(pl.sliceNozzle), findsOneWidget);
      expect(onCard(pl.sliceNozzleFlowUnknown), findsOneWidget);
      await openSheet(tester);
      expect(byLogId('slice.nozzle_side'), findsNothing);
      await closeSheet(tester);
      expect((await slice(tester)).containsKey('nozzle_volume_type'), isFalse);
    });

    testWidgets('tapping the flow already shown is not a pick', (tester) async {
      await openForm(tester, printer: _p2s, loaded: const []);
      await openSheet(tester);
      await pick(tester, 'slice.nozzle_flow', 0, standardFlow);
      await closeSheet(tester);

      expect(onCard(pl.sliceNozzleFlowUnknown), findsOneWidget);
      expect((await slice(tester)).containsKey('nozzle_volume_type'), isFalse);
    });

    testWidgets('sends a flow the user picked with no printer to read', (
      tester,
    ) async {
      await openForm(tester, printer: _p2s, loaded: const []);
      await openSheet(tester);
      await pick(tester, 'slice.nozzle_flow', 0, highFlow);
      await closeSheet(tester);

      expect((await slice(tester))['nozzle_volume_type'], [highFlow]);
    });

    testWidgets('a profile of the user\'s own name is read by its parent', (
      tester,
    ) async {
      await openForm(
        tester,
        printer: const SlicerPreset(
          source: 'local',
          id: '9',
          name: 'Garage tuned',
          inherits: 'Bambu Lab H2D 0.4 nozzle',
        ),
      );

      expect(onCard(dualDefault), findsOneWidget);
    });
  });

  group('no nozzle choice', () {
    for (final (name, nozzles, printer) in [
      ('on an older server', false, _h2d),
      (
        'for a model with one flow',
        true,
        const SlicerPreset(
          source: 'standard',
          id: 'a1',
          name: 'Bambu Lab A1 mini 0.4 nozzle',
        ),
      ),
    ]) {
      testWidgets(name, (tester) async {
        await openForm(
          tester,
          nozzles: nozzles,
          printer: printer,
          loaded: const [],
        );

        expect(card(), findsNothing);
        final body = await slice(tester);
        expect(body.containsKey('nozzle_volume_type'), isFalse);
        expect(body.containsKey('filament_map'), isFalse);
      });
    }

    testWidgets('while the file\'s own settings drive the slice', (
      tester,
    ) async {
      await openForm(
        tester,
        embedded: const EmbeddedSettings(
          printer: 'Bambu Lab H2D 0.4 nozzle',
          process: '0.20mm Standard',
          serverSupportsAsDesigned: true,
        ),
      );
      await tester.tap(byLogId('slice.as_designed'));
      await settle(tester);

      expect(card(), findsNothing);
      final body = await slice(tester);
      expect(body.containsKey('nozzle_volume_type'), isFalse);
      expect(body.containsKey('filament_map'), isFalse);
    });
  });

  group('pipelines', () {
    testWidgets('saving keeps the picked sides', (tester) async {
      await openForm(tester);
      await openSheet(tester);
      await pick(tester, 'slice.nozzle_side', 1, pl.sliceSideRight);
      await closeSheet(tester);
      await tester.tap(byLogId('slice.pipeline_save'));
      await settle(tester);
      await tester.enterText(find.byType(TextField).last, 'Two colour H2D');
      // The dialog's button turns on with the next frame.
      await tester.pump();
      await tester.tap(
        find.widgetWithText(FilledButton, pl.pipelineSaveConfirm),
      );
      await settle(tester);

      expect(writesOf(server.requests), hasLength(1));
      expectSentAsRecorded('pipeline_nozzle_sides', writesOf(server.requests));
    });

    testWidgets('applying one brings its sides', (tester) async {
      await openForm(
        tester,
        pipelines: const [
          SlicerPipeline(
            id: 3,
            name: 'Sided',
            printerPreset: PresetRef(
              source: 'standard',
              id: 'Bambu Lab H2D 0.4 nozzle',
            ),
            processPreset: PresetRef(source: 'standard', id: _process),
            filamentPresets: [
              PresetRef(source: 'standard', id: _pla),
              PresetRef(source: 'standard', id: _pla),
            ],
            filamentMap: [2, 1],
          ),
        ],
      );
      await tester.tap(byLogId('slice.pipeline_apply'));
      await settle(tester);
      await tester.tap(find.text('Sided'));
      await settle(tester);
      // The "applied" snackbar lies over the submit button until it leaves.
      await tester.pump(const Duration(seconds: 6));
      await settle(tester);

      expect((await slice(tester))['filament_map'], [2, 1]);
    });
  });

  // A plate that prints no filament says nothing about which sides are used, so
  // every side needs a fitting nozzle, as on the web.
  test('no used filament reads every nozzle', () {
    final nozzles = SliceNozzles.of(
      model: 'H2D',
      diameter: '0.4',
      printers: [_farm(right: '0.6')],
      usedSlots: const [],
      sides: const {},
      pickedFlows: null,
    )!;

    expect(nozzles.fromPrinter, isNull);
    expect(nozzles.requestFlows, isNull);
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('card and sheet fit at text scale $scale', (tester) async {
      await openForm(
        tester,
        textScale: scale,
        loaded: [_farm(right: '0.6')],
      );
      await openSheet(tester);
      await pick(tester, 'slice.nozzle_side', 1, pl.sliceSideRight);
      expect(tester.takeException(), isNull);
      await closeSheet(tester);

      expect(tester.takeException(), isNull);
    });
  }
}
