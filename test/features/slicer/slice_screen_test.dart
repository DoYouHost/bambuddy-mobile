import 'dart:async';

import 'dart:convert';
import 'dart:io';

import 'package:bambuddy_mobile/core/models/embedded_settings.dart';
import 'package:bambuddy_mobile/core/models/filament_requirement.dart';
import 'package:bambuddy_mobile/core/models/loaded_spools.dart';
import 'package:bambuddy_mobile/core/models/mixed_filament.dart';
import 'package:bambuddy_mobile/core/models/plate_list.dart';
import 'package:bambuddy_mobile/core/models/slice_job.dart';
import 'package:bambuddy_mobile/core/models/slicer_pipeline.dart';
import 'package:bambuddy_mobile/core/models/slicer_preset.dart';
import 'package:bambuddy_mobile/core/slicer/filament_settings.dart';
import 'package:bambuddy_mobile/core/slicer/mix_color.dart';
import 'package:bambuddy_mobile/core/slicer/process_schema_catalog.dart';
import 'package:bambuddy_mobile/data/slicer_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/ams_slot_config_providers.dart';
import 'package:bambuddy_mobile/features/pipelines/pipelines_providers.dart';
import 'package:bambuddy_mobile/features/slicer/slice_filament_settings_sheet.dart';
import 'package:bambuddy_mobile/features/slicer/slice_providers.dart';
import 'package:bambuddy_mobile/features/slicer/object_preview.dart';
import 'package:bambuddy_mobile/features/slicer/slice_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dash_kit/dash_kit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';

/// The slice screen: its shape, and its process-override wiring — whether the
/// entry appears, and what reaches the request body.
///
/// The body is the point. `SliceRequest` forbids no extra fields, so a mistake
/// here does not fail — it slices with settings nobody asked for, or silently
/// without the ones they did.
const _schema = {
  'layer_height': {
    'type': 'coFloat',
    'mode': 'simple',
    'label': 'Layer height',
    'default': 0.2,
  },
  'sparse_infill_density': {
    'type': 'coPercent',
    'mode': 'simple',
    'label': 'Sparse infill density',
    'sidetext': '%',
    'default': 15,
  },
  'support_filament': {
    'type': 'coInt',
    'mode': 'simple',
    'label': 'Support/raft base',
    'min': 0,
    'default': 0,
  },
  'enable_mixed_color_sublayer': {
    'type': 'coBool',
    'mode': 'advanced',
    'label': 'Mixed-color sublayer',
    'default': false,
  },
};

const _tree = [
  {
    'page': 'Quality',
    'groups': [
      {
        'group': 'Layer height',
        'options': [
          'layer_height',
          'sparse_infill_density',
          'support_filament',
        ],
      },
    ],
  },
];

Future<ProcessSchemaCatalog> _catalog() async {
  final catalog = ProcessSchemaCatalog(
    readAsset: (key) async => switch (key) {
      'assets/slicer/process-schema.json' => jsonEncode(_schema),
      'assets/slicer/process-ui-tree.json' => jsonEncode(_tree),
      _ => jsonEncode(const {'locals': {}, 'rules': []}),
    },
  );
  await catalog.load();
  return catalog;
}

const _presets = UnifiedPresets(
  printers: [SlicerPreset(source: 'local', id: '1', name: 'Bambu Lab X2D')],
  processes: [
    SlicerPreset(source: 'local', id: '12', name: '0.20 mm Standard'),
  ],
  filaments: [SlicerPreset(source: 'local', id: '30', name: 'Bambu PLA Basic')],
);

/// Captures the slice request and reports the job as done immediately.
class _CapturingRepository extends SlicerRepository {
  _CapturingRepository() : super(Dio());

  Map<String, dynamic>? body;

  /// When set, the request fails with it: something the app cannot read.
  int sent = 0;

  Object? explode;

  /// What the finished job reports back, as the server's `SliceResponse`.
  Map<String, dynamic> result = const {
    'library_file_id': 9,
    'name': 'out.gcode.3mf',
  };

  String jobStatus = 'completed';

  @override
  Future<int> sliceLibraryFile(int fileId, Map<String, dynamic> request) =>
      sliceArchive(fileId, request);

  @override
  Future<int> sliceArchive(int archiveId, Map<String, dynamic> request) async {
    sent++;
    if (explode != null) throw explode!;
    body = request;
    return 7;
  }

  @override
  Future<SliceJob> job(int jobId) async => SliceJob.fromJson({
    'job_id': jobId,
    'status': jobStatus,
    'result': result,
  });
}

/// Stands in for the 3D page: keeps what it was told and reports what a test
/// says.
class _FakePreview {
  PreviewState? state;
  ModelSource? source;
  late ValueChanged<PreviewEvent> say;

  Widget build({
    required ModelSource source,
    required PreviewState state,
    required ValueChanged<PreviewEvent> onEvent,
  }) {
    this.source = source;
    this.state = state;
    say = onEvent;
    return const Placeholder();
  }
}

void main() {
  late ProcessSchemaCatalog catalog;
  late _CapturingRepository repo;
  late _FakePreview preview;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    catalog = await _catalog();
  });

  setUp(() {
    repo = _CapturingRepository();
    preview = _FakePreview();
  });

  Future<void> openSheet(
    WidgetTester tester, {
    bool available = true,
    PresetValues presetValues = const PresetValues(
      resolved: true,
      reason: 'ok',
    ),
    List<FilamentRequirement> requirements = const [],
    EmbeddedSettings embedded = EmbeddedSettings.none,
    UnifiedPresets presets = _presets,
    bool layoutOptions = false,
    Set<String> ownedCodes = const {},
    List<SlicerPipeline> pipelines = const [],
    bool pipelinesSupported = false,
    List<OwnedFilament> owned = const [],
    Future<UnifiedPresets>? heldPresets,
    void Function()? onSchemaLoad,
    List<LoadedSpoolPrinter>? loaded,
    Duration loadedAfter = Duration.zero,
    Map<String, String> registry = const {},
    Map<String, Object> prefs = const {},
    PlateList plates = PlateList.none,
    List<int>? requirementPlates,
    Map<int, List<FilamentRequirement>> requirementsByPlate = const {},
    Duration requirementsAfter = Duration.zero,
    MixedPlan mixedPlan = MixedPlan.none,
    Map<int, MixedPlan> mixedByPlate = const {},
    bool schemaMissing = false,
    Future<PresetValues> Function(String processId)? presetValuesFor,
    String slicer = 'bambu_studio',
    MixColorizer? colorizer,
    bool filamentSettings = false,
    bool onePerPlate = false,
    bool copies = false,
    bool objectEditing = false,
    SliceTarget target = const SliceTarget.archive(5, 'thing.3mf'),
    SlicerRepository? repository,
    void Function(bool started)? onClosed,
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    final preferences = await SharedPreferences.getInstance();
    await pumpPhone(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                // `?.call(await …)` would skip opening the form with no
                // listener.
                final started = await showSliceScreen(context, target);
                onClosed?.call(started);
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
      overrides: [
        slicerRepositoryProvider.overrideWithValue(repository ?? repo),
        slicerPresetsProvider.overrideWith(
          (ref) => heldPresets ?? Future.value(presets),
        ),
        embeddedSettingsProvider.overrideWith((ref, arg) async => embedded),
        sliceLayoutOptionsProvider.overrideWithValue(AsyncData(layoutOptions)),
        sliceFilamentSettingsProvider.overrideWithValue(
          AsyncData(filamentSettings),
        ),
        sliceOnePerPlateProvider.overrideWithValue(AsyncData(onePerPlate)),
        sliceCopiesProvider.overrideWithValue(AsyncData(copies)),
        sliceObjectRotationsProvider.overrideWithValue(
          AsyncData(objectEditing),
        ),
        objectPreviewProvider.overrideWithValue(preview.build),
        ownedPrinterCodesProvider.overrideWith((ref) async => ownedCodes),
        ownedFilamentsProvider.overrideWith((ref) async => owned),
        ownedSpoolFacetsProvider.overrideWith(
          (ref) async =>
              (materials: const <String>{}, brands: const <String>{}),
        ),
        filamentRequirementsProvider.overrideWith((ref, arg) async {
          requirementPlates?.add(arg.plate);
          final byPlate = requirementsByPlate[arg.plate];
          if (byPlate == null) return requirements;
          await Future<void>.delayed(requirementsAfter);
          return byPlate;
        }),
        plateListProvider.overrideWith((ref, arg) async => plates),
        mixedPlanProvider.overrideWith(
          (ref, arg) async => mixedByPlate[arg.plate] ?? mixedPlan,
        ),
        mixColorizerProvider.overrideWith((ref) async => colorizer),
        preferredSlicerProvider.overrideWithValue(AsyncData(slicer)),
        // With [onSchemaLoad] the availability gate is the real one, so the
        // test can see when the screen makes it decode the schema.
        if (onSchemaLoad == null)
          processSettingsAvailableProvider.overrideWithValue(
            AsyncData(available),
          )
        else
          processOverridesProvider.overrideWithValue(const AsyncData(true)),
        processSchemaProvider.overrideWith((ref) async {
          onSchemaLoad?.call();
          return schemaMissing ? null : catalog;
        }),
        presetValuesProvider.overrideWith(
          (ref, arg) async =>
              presetValuesFor == null ? presetValues : presetValuesFor(arg.$2),
        ),
        // Inert by default: without these the bar probes the pipeline routes
        // over a real Dio and leaves a hanging timer, the same trap as
        // [inertFirmwareOverride].
        pipelinesSupportedProvider.overrideWithValue(
          AsyncData(pipelinesSupported),
        ),
        pipelinesProvider.overrideWith((ref) async => pipelines),
        // Reaches `currentUserProvider` and the repository's observed latch,
        // neither of which these tests stand up.
        canWritePipelinesProvider.overrideWithValue(const AsyncData(true)),
        // Null by default: a server without #3172, so no filters at all.
        loadedSpoolsProvider.overrideWith((ref) async {
          await Future<void>.delayed(loadedAfter);
          return loaded;
        }),
        printerModelRegistryProvider.overrideWith((ref) async => registry),
        sharedPreferencesProvider.overrideWithValue(preferences),
      ],
    );
    await tester.tap(find.text('open'));
    if (heldPresets != null) {
      // A spinner is up while they load, and it never settles.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      return;
    }
    await tester.pumpAndSettle();
  }

  /// Taps [button], which starts a slice, and lets the progress dialog finish.
  ///
  /// Pumped by hand rather than settled: the progress dialog shows an
  /// indeterminate LinearProgressIndicator while the job runs, and an
  /// indeterminate animation never settles. A few frames are enough for the fake
  /// job to report itself terminal, which also cancels its poll timer.
  Future<void> pressAndRun(WidgetTester tester, Finder button) async {
    await tester.tap(button);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Slices and returns the captured body.
  Future<Map<String, dynamic>> slice(WidgetTester tester) async {
    await pressAndRun(tester, byLogId('slice.submit'));
    return repo.body!;
  }

  /// Taps [finder] from mid-viewport: `ensureVisible` alone leaves a row under
  /// the app bar.
  Future<void> tapRevealed(WidgetTester tester, Finder finder) async {
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('turning and moving objects (#3971)', () {
    const stlFile = SliceTarget.libraryFile(5, 'part.stl');
    const two = [
      (index: 0, name: 'Bracket', plate: 1),
      (index: 1, name: null, plate: 2),
    ];

    Future<void> openEditor(WidgetTester tester) async {
      // Below the fold under a plate card or at large text.
      await tester.scrollUntilVisible(
        byLogId('slice.objects'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(byLogId('slice.objects'));
      await tester.pumpAndSettle();
      await tester.tap(byLogId('slice.objects'));
      await tester.pumpAndSettle();
      preview.say(const ObjectsLoaded(two));
      await tester.pumpAndSettle();
    }

    Future<void> done(WidgetTester tester) =>
        tapRevealed(tester, byLogId('objects.done'));

    Finder turn(int degrees, String axis) => find.bySemanticsLabel(
      degrees > 0
          ? pl.sliceObjectRotatePlus(axis, degrees)
          : pl.sliceObjectRotateMinus(axis, -degrees),
    );

    Finder field(String axis) => find.widgetWithText(TextField, axis);

    testWidgets('a turn and a move go out under the object\'s place', (
      tester,
    ) async {
      await openSheet(tester, objectEditing: true, target: stlFile);
      await openEditor(tester);
      expect(preview.source!.path, '/api/v1/library/files/5/download');
      expect(preview.source!.isStl, isTrue);
      expect(preview.state!.selected, 0);

      await tapRevealed(tester, turn(90, 'Z'));
      expect(preview.state!.edits[0]!.z, 90);
      await tapRevealed(tester, find.text(pl.sliceObjectMove));
      await tester.enterText(field('X mm'), '-12,5');
      await tester.pumpAndSettle();
      await done(tester);
      expect(find.text(pl.sliceObjectCount(1)), findsOneWidget);

      expect((await slice(tester))['object_rotations'], [
        {
          'instance_index': 0,
          'x': 0.0,
          'y': 0.0,
          'z': 90.0,
          'translate_x_mm': -12.5,
          'translate_y_mm': 0.0,
        },
      ]);
    });

    // Replayed by `slice_objects_contract_test.dart` on a real slicer, so the
    // presets are named as its sidecar names them.
    testWidgets('what leaves the phone for a turned object', (tester) async {
      const printer = 'Bambu Lab X1 Carbon 0.4 nozzle';
      const process = '0.20mm Standard @BBL X1C';
      const pla = 'Bambu PLA Basic @BBL X1C';
      final server = ScriptedAdapter(
        (o) => jsonReply(
          o.method == 'GET'
              ? {
                  'job_id': 7,
                  'status': 'completed',
                  'result': {'library_file_id': 9},
                }
              : {'job_id': 7},
        ),
      );
      await openSheet(
        tester,
        objectEditing: true,
        target: const SliceTarget.libraryFile(5, 'bar.stl'),
        repository: SlicerRepository(testDio()..httpClientAdapter = server),
        presets: const UnifiedPresets(
          printers: [
            SlicerPreset(source: 'standard', id: printer, name: printer),
          ],
          processes: [
            SlicerPreset(source: 'standard', id: process, name: process),
          ],
          filaments: [SlicerPreset(source: 'standard', id: pla, name: pla)],
        ),
      );
      await openEditor(tester);
      // The bar is 60 long on X: a quarter turn about Y stands it up.
      await tapRevealed(tester, turn(90, 'Y'));
      await done(tester);
      await pressAndRun(tester, byLogId('slice.submit'));

      expectSentAsRecorded('slice_objects', writesOf(server.requests));
    });

    testWidgets('a drag on the model fills the fields, and a reset empties '
        'the request', (tester) async {
      await openSheet(tester, objectEditing: true, target: stlFile);
      await openEditor(tester);

      preview.say(const ObjectTapped(1));
      preview.say(const ObjectRotated(1, 45, 0, 0));
      await tester.pumpAndSettle();
      expect(preview.state!.selected, 1);
      expect(tester.widget<TextField>(field('X')).controller!.text, '45');

      await tapRevealed(tester, byLogId('objects.reset'));
      await done(tester);
      expect(await slice(tester), isNot(contains('object_rotations')));
    });

    testWidgets('an angle past half a turn is kept as the shorter one', (
      tester,
    ) async {
      await openSheet(tester, objectEditing: true, target: stlFile);
      await openEditor(tester);

      await tester.enterText(field('Y'), '270');
      await tester.pumpAndSettle();
      expect(preview.state!.edits[0]!.y, -90);
      // Still as typed while the field is being written in.
      expect(tester.widget<TextField>(field('Y')).controller!.text, '270');

      await tester.enterText(field('Y'), '-');
      await tester.pumpAndSettle();
      expect(preview.state!.edits[0]!.y, -90, reason: 'not a number yet');
      await tester.enterText(field('Y'), '');
      await tester.pumpAndSettle();
      expect(preview.state!.edits, isEmpty);
    });

    testWidgets('an emptied field stays empty while it is typed into', (
      tester,
    ) async {
      await openSheet(tester, objectEditing: true, target: stlFile);
      await openEditor(tester);
      await tester.enterText(field('X'), '90');
      await tester.enterText(field('X'), '');
      await tester.pumpAndSettle();

      expect(tester.widget<TextField>(field('X')).controller!.text, isEmpty);
      expect(preview.state!.edits, isEmpty);
    });

    testWidgets('a reset clears a half-typed number', (tester) async {
      await openSheet(tester, objectEditing: true, target: stlFile);
      await openEditor(tester);
      await tester.enterText(field('X'), '90');
      await tester.enterText(field('X'), '-');
      await tester.pumpAndSettle();
      await tapRevealed(tester, byLogId('objects.reset'));

      expect(tester.widget<TextField>(field('X')).controller!.text, '0');
    });

    testWidgets('leaving by Back keeps the edits', (tester) async {
      await openSheet(tester, objectEditing: true, target: stlFile);
      await openEditor(tester);
      await tapRevealed(tester, turn(-90, 'X'));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.text(pl.sliceObjectCount(1)), findsOneWidget);
      expect((await slice(tester))['object_rotations'], hasLength(1));
    });

    testWidgets('auto-arrange keeps the turns and drops the moves', (
      tester,
    ) async {
      await openSheet(
        tester,
        objectEditing: true,
        layoutOptions: true,
        target: stlFile,
      );
      await openEditor(tester);
      preview.say(const ObjectMoved(0, 10, 0));
      preview.say(const ObjectRotated(1, 0, 0, 90));
      await tester.pumpAndSettle();
      await done(tester);
      await tester.ensureVisible(byLogId('slice.auto_arrange'));
      await tester.tap(byLogId('slice.auto_arrange'));
      await tester.pumpAndSettle();

      final sent = (await slice(tester))['object_rotations'] as List;
      expect(sent.single['instance_index'], 1);
    });

    testWidgets('only the sliced plate\'s objects are listed', (tester) async {
      await openSheet(
        tester,
        objectEditing: true,
        plates: const PlateList(
          plates: [PlateInfo(index: 1), PlateInfo(index: 2)],
        ),
        target: const SliceTarget.libraryFile(5, 'two.3mf'),
      );
      await openEditor(tester);

      expect(byLogId('objects.object'), findsOneWidget);
      expect(find.text('Bracket #1'), findsOneWidget);
      expect(preview.state!.plate, 1);
    });

    testWidgets('a refused file says why and can be tried again', (
      tester,
    ) async {
      await openSheet(tester, objectEditing: true, target: stlFile);
      await openEditor(tester);
      preview.say(const PreviewFailed(status: 403));
      await tester.pumpAndSettle();
      expect(find.text(pl.sliceModelHttpError(403)), findsOneWidget);

      await tester.tap(find.text(pl.retry));
      await tester.pumpAndSettle();
      expect(find.byType(Placeholder), findsOneWidget);
    });

    testWidgets('no row for a STEP, or on a server without it', (tester) async {
      await openSheet(
        tester,
        objectEditing: true,
        target: const SliceTarget.libraryFile(5, 'part.step'),
      );
      expect(byLogId('slice.objects'), findsNothing);
    });

    testWidgets('a server without the field is offered no row', (tester) async {
      await openSheet(tester, target: stlFile);
      expect(byLogId('slice.objects'), findsNothing);
    });

    for (final scale in testTextScales) {
      testWidgets('the editor fits at ${scale * 100}% text', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        usePhoneWindow(tester);
        await openSheet(tester, objectEditing: true, target: stlFile);
        await openEditor(tester);
        await tapRevealed(tester, find.text(pl.sliceObjectMove));
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('the form says a job was started, failed or not', (tester) async {
    bool? started;
    repo.jobStatus = 'failed';
    await openSheet(tester, onClosed: (v) => started = v);
    await slice(tester);
    await tester.tap(byLogId('slice_progress.close'));
    await tester.pumpAndSettle();

    expect(started, isTrue);
  });

  testWidgets('a slice that fails with an unexpected error unlocks the form, '
      'and still reports it', (tester) async {
    repo.explode = StateError('unreadable answer');
    await openSheet(tester);
    final errors = await tapCapturingErrors(
      tester,
      find.text(pl.sliceStart),
      animated: true,
    );

    expect(errors.single, isA<StateError>());
    expect(buttonAt(tester, 'slice.submit').onPressed, isNotNull);
  });

  testWidgets('the process schema decodes while the presets still load', (
    tester,
  ) async {
    // The card it gates is built only once the presets are in; asked from
    // there, the decode began after that wait instead of during it.
    final presets = Completer<UnifiedPresets>();
    var decoding = false;
    await openSheet(
      tester,
      heldPresets: presets.future,
      onSchemaLoad: () => decoding = true,
    );

    expect(decoding, isTrue);

    // One frame, not a settle: the card has to be in the frame the presets
    // arrive in, or it still lands after the form and pushes it down.
    presets.complete(_presets);
    await tester.pump();
    expect(byLogId('slice.process_settings'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  group('the shape of the form', () {
    testWidgets('the plate is a plain row, not folded behind Advanced', (
      tester,
    ) async {
      // It was briefly collapsed together with the layout switches; the plate
      // and how objects land on it are basic choices, not expert ones, so they
      // sit in the list like everything else.
      await openSheet(tester);
      expect(find.text(pl.sliceBedType), findsOneWidget);
      expect(find.text(pl.processSettingsModeAdvanced), findsNothing);
    });

    testWidgets('the submit button is reachable without scrolling to it', (
      tester,
    ) async {
      // The reason this is a screen: as the last item of a scrolling sheet the
      // button sat below the fold on a multicolour file, and was clipped.
      await openSheet(
        tester,
        requirements: const [
          FilamentRequirement(slotId: 1, type: 'PLA', color: '#FF0000'),
          FilamentRequirement(slotId: 2, type: 'PETG', color: '#00FF00'),
          FilamentRequirement(slotId: 3, type: 'PETG', color: '#0000FF'),
        ],
      );
      // The form really is longer than the viewport — the last filament is
      // below the fold, which is what used to bury the button with it.
      expect(find.text(pl.sliceFilamentNumbered('3')), findsNothing);
      // And the button is still tappable without a single scroll.
      final body = await slice(tester);
      expect(body['filament_presets'], hasLength(3));
    });
  });

  group('slots the plate does not use', () {
    testWidgets('are marked, and still pickable', (tester) async {
      // With full_slots the list covers every project slot, so a slot the plate
      // ignores still needs a preset — the slicer wants one per slot. Saying
      // which ones it ignores is what stops a hunt for the wrong spool.
      await openSheet(
        tester,
        requirements: const [
          FilamentRequirement(slotId: 1, type: 'PLA', usedInPlate: true),
          FilamentRequirement(slotId: 2, type: 'PETG', usedInPlate: false),
        ],
      );
      expect(find.text(pl.sliceFilamentUnused), findsOneWidget);
      expect(find.text(pl.sliceFilamentNumbered('2')), findsOneWidget);

      // Every slot still reaches the request, positionally.
      final body = await slice(tester);
      expect(body['filament_presets'], hasLength(2));
    });

    testWidgets('are not marked when the server discriminated nothing', (
      tester,
    ) async {
      // Its own fallback flags every slot used, so all-true means either "all
      // used" or "could not tell" — marking then would claim knowledge nobody
      // has.
      await openSheet(
        tester,
        requirements: const [
          FilamentRequirement(slotId: 1, type: 'PLA', usedInPlate: true),
          FilamentRequirement(slotId: 2, type: 'PETG', usedInPlate: true),
        ],
      );
      expect(find.text(pl.sliceFilamentUnused), findsNothing);
    });
  });

  group('the entry point', () {
    testWidgets('is absent when the server or our assets cannot support it', (
      tester,
    ) async {
      // Absent rather than disabled: an older server drops process_overrides
      // without a word, so a control that appears to work is worse than none.
      await openSheet(tester, available: false);
      expect(find.text(pl.processSettingsTitle), findsNothing);
    });

    testWidgets('shows the preset is untouched before anything is edited', (
      tester,
    ) async {
      await openSheet(tester);
      expect(find.text(pl.processSettingsTitle), findsOneWidget);
      expect(find.text(pl.sliceProcessSettingsUnchanged), findsOneWidget);
    });
  });

  group('the request body', () {
    testWidgets('carries no process_overrides key when nothing was edited', (
      tester,
    ) async {
      await openSheet(tester);
      final body = await slice(tester);
      expect(
        body.containsKey('process_overrides'),
        isFalse,
        reason: 'an untouched sheet must slice exactly as it did before',
      );
      expect(body['printer_preset'], {'source': 'local', 'id': '1'});
    });

    testWidgets('carries the edits, serialised through the schema', (
      tester,
    ) async {
      await openSheet(tester);
      await tester.tap(find.text(pl.processSettingsTitle));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('layer_height')),
          matching: find.byType(TextField),
        ),
        '0.28',
      );
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('sparse_infill_density')),
          matching: find.byType(TextField),
        ),
        '25',
      );
      await tester.pumpAndSettle();

      // Back out of the screen: the edits live in the sheet, so there is no
      // confirm step to press.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text(pl.sliceProcessSettingsChanged(2)), findsOneWidget);

      final body = await slice(tester);
      expect(body['process_overrides'], {
        'layer_height': '0.28',
        // The percent keeps its sign, which the bare field does not show.
        'sparse_infill_density': '25%',
      });
    });

    testWidgets('carries a filament slot as the index the slicer stores', (
      tester,
    ) async {
      // The form's own picks are what name the slots in there, so this proves the
      // whole path: pick → label → index → body.
      await openSheet(
        tester,
        requirements: const [
          FilamentRequirement(slotId: 1, type: 'PLA', usedInPlate: true),
          FilamentRequirement(slotId: 2, type: 'PETG', usedInPlate: false),
        ],
      );
      await tester.tap(find.text(pl.processSettingsTitle));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('support_filament')),
          matching: find.byType(DropdownMenu<String>),
        ),
      );
      await tester.pumpAndSettle();

      // Named after the preset the form auto-picked, not "1" and "2"; and the
      // slot the plate ignores says so here too.
      expect(find.textContaining('1: Bambu PLA Basic'), findsWidgets);
      expect(find.textContaining(pl.sliceFilamentUnused), findsWidgets);

      await tester.tap(find.textContaining('2: Bambu PLA Basic').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      final body = await slice(tester);
      expect(body['process_overrides'], {'support_filament': '2'});
    });

    testWidgets('drops an edit that matches what the preset already says', (
      tester,
    ) async {
      await openSheet(
        tester,
        presetValues: const PresetValues(
          resolved: true,
          reason: 'ok',
          values: {'layer_height': '0.28'},
        ),
      );
      await tester.tap(find.text(pl.processSettingsTitle));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('layer_height')),
          matching: find.byType(TextField),
        ),
        '0.28',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.text(pl.sliceProcessSettingsUnchanged), findsOneWidget);
      final body = await slice(tester);
      expect(
        body.containsKey('process_overrides'),
        isFalse,
        reason: 'an override equal to the preset is noise in the process JSON',
      );
    });
  });

  group('the colour each slot prints in', () {
    // Without it the slicer writes its compiled-in green onto every slot, and
    // the print dialog then reports a colour mismatch against the AMS slot the
    // print was mapped to (server #2977).
    const shelf = [
      (name: 'Bambu PLA Basic', material: 'PLA', color: 'ff0000ff'),
      (name: 'Bambu PLA Basic', material: 'PLA', color: '0000ffff'),
    ];

    testWidgets('reaches the body as the picked spool colour', (tester) async {
      await openSheet(
        tester,
        owned: shelf,
        requirements: const [
          FilamentRequirement(slotId: 1, type: 'PLA', color: '#0000FF'),
        ],
      );
      final body = await slice(tester);
      expect(body['filament_colours'], ['#0000FF']);
    });

    testWidgets('is absent when the inventory names no colour', (tester) async {
      // Nothing to say: the request has to stay identical to one from before
      // the field existed, so the server's own fallback chain still runs.
      await openSheet(tester);
      final body = await slice(tester);
      expect(body.containsKey('filament_colours'), isFalse);
    });
  });

  group('the printer a file was designed for', () {
    // The case that makes the note necessary: the design targets a printer the
    // user does not own, so it is filtered out of the offered list and the
    // switch would otherwise live behind the picker's "all presets" toggle.
    const foreign = EmbeddedSettings(
      printer: 'Bambu Lab X1 Carbon 0.4 nozzle',
      process: '0.20mm Standard @BBL X1C',
      serverSupportsAsDesigned: true,
    );
    const catalog = UnifiedPresets(
      printers: [
        SlicerPreset(
          source: 'local',
          id: '1',
          name: 'Bambu Lab X2D 0.4 nozzle',
        ),
        SlicerPreset(
          source: 'standard',
          id: '9',
          name: 'Bambu Lab X1 Carbon 0.4 nozzle',
        ),
      ],
      processes: [SlicerPreset(source: 'local', id: '12', name: '0.20 mm')],
      filaments: [SlicerPreset(source: 'local', id: '30', name: 'Bambu PLA')],
    );

    Future<void> open(
      WidgetTester tester, {
      EmbeddedSettings embedded = foreign,
      UnifiedPresets presets = catalog,
    }) => openSheet(
      tester,
      embedded: embedded,
      presets: presets,
      ownedCodes: const {'X2D'},
    );

    testWidgets('is named on the printer row when it is not the picked one', (
      tester,
    ) async {
      await open(tester);

      expect(find.text(pl.sliceDesignedFor('X1 Carbon 0.4')), findsOneWidget);
      expect(find.text(pl.sliceAsDesigned), findsNothing);
    });

    testWidgets('switches to it, which is what reveals the switch', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text(pl.sliceUseDesignedPrinter));
      await tester.pumpAndSettle();

      expect(find.text('Bambu Lab X1 Carbon 0.4 nozzle'), findsWidgets);
      expect(find.text(pl.sliceAsDesigned), findsOneWidget);
      expect(
        find.text(pl.sliceDesignedFor('X1 Carbon 0.4')),
        findsNothing,
        reason: 'nothing left to point at once it is the picked printer',
      );
    });

    testWidgets('offers the action as a button, not as a word in a sentence', (
      tester,
    ) async {
      // It started as a tappable fragment at the end of the sentence, which the
      // printer's name pushed onto a line of its own — an orphan "·" that read
      // as a rendering fault, with a tap target the size of the words.
      await open(tester);
      final size = tester.getSize(
        find.widgetWithText(FilledButton, pl.sliceUseDesignedPrinter),
      );

      expect(size.height, greaterThanOrEqualTo(36));
      expect(size.width, greaterThanOrEqualTo(48));
    });

    testWidgets('is named without an action when no preset matches it', (
      tester,
    ) async {
      // Knowing what the file wants is worth something even when there is
      // nothing to switch to; an action that cannot work is not.
      await open(tester, presets: _presets);

      expect(find.text(pl.sliceDesignedFor('X1 Carbon 0.4')), findsOneWidget);
      expect(find.text(pl.sliceUseDesignedPrinter), findsNothing);
    });

    testWidgets('says nothing when the file names no printer', (tester) async {
      await open(tester, embedded: EmbeddedSettings.none);
      expect(find.textContaining('Plik jest pod'), findsNothing);
    });
  });

  group('slice as designed', () {
    const designed = EmbeddedSettings(
      printer: 'Bambu Lab X2D',
      process: '0.20mm Standard @BBL X2D',
      serverSupportsAsDesigned: true,
    );

    testWidgets('is absent while the server cannot honour it', (tester) async {
      // Absent rather than disabled, for the same reason the layout switches
      // are: nothing rejects the field, so a switch that looks live and slices
      // by the profile anyway is worse than no switch.
      await openSheet(
        tester,
        embedded: const EmbeddedSettings(
          printer: 'Bambu Lab X2D',
          process: '0.20mm Standard @BBL X2D',
          serverSupportsAsDesigned: false,
        ),
      );
      expect(find.text(pl.sliceAsDesigned), findsNothing);
    });

    testWidgets('is absent for a file with no embedded profile', (
      tester,
    ) async {
      await openSheet(tester);
      expect(find.text(pl.sliceAsDesigned), findsNothing);
    });

    testWidgets('is absent while the picked printer is a different model', (
      tester,
    ) async {
      // The design's printer is not among the offered ones, so the form keeps
      // its own default and the offer never applies — honouring another
      // printer's embedded settings would lay the model out for the wrong bed.
      await openSheet(
        tester,
        embedded: const EmbeddedSettings(
          printer: 'Bambu Lab P1S 0.4 nozzle',
          process: '0.20mm Standard @BBL P1S',
          serverSupportsAsDesigned: true,
        ),
      );
      expect(find.text(pl.sliceAsDesigned), findsNothing);
    });

    testWidgets('defaults the printer to the one the file was designed for', (
      tester,
    ) async {
      // Without this the switch is unreachable in practice: the user would have
      // to guess which printer makes the offer appear.
      await openSheet(
        tester,
        embedded: designed,
        presets: const UnifiedPresets(
          printers: [
            SlicerPreset(source: 'local', id: '2', name: 'Bambu Lab A1'),
            SlicerPreset(source: 'local', id: '1', name: 'Bambu Lab X2D'),
          ],
          processes: [
            SlicerPreset(source: 'local', id: '12', name: '0.20 mm Standard'),
          ],
          filaments: [
            SlicerPreset(source: 'local', id: '30', name: 'Bambu PLA Basic'),
          ],
        ),
      );

      expect(find.text(pl.sliceAsDesigned), findsOneWidget);
      final body = await slice(tester);
      expect(body['printer_preset'], {
        'source': 'local',
        'id': '1',
      }, reason: 'the design\'s printer, not the first in the list');
    });

    testWidgets('sends the field, and nothing the file overrules', (
      tester,
    ) async {
      await openSheet(tester, embedded: designed);
      await tester.tap(find.text(pl.sliceAsDesigned));
      await tester.pumpAndSettle();

      expect(find.text(pl.sliceAsDesignedInactive), findsWidgets);

      final body = await slice(tester);
      expect(body['use_embedded_settings'], isTrue);
      // Still required by the server's validator on this path, and ignored
      // there — so they stay in the body.
      expect(body['printer_preset'], {'source': 'local', 'id': '1'});
      expect(body['process_preset'], {'source': 'local', 'id': '12'});
      expect(body['filament_preset'], {'source': 'local', 'id': '30'});
    });

    testWidgets('locks every control the profiles drive, dims it and drops '
        'its chevron', (tester) async {
      await openSheet(tester, embedded: designed);
      ListTile tile(String label) => tester.widget<ListTile>(
        find.ancestor(of: find.text(label), matching: find.byType(ListTile)),
      );
      // ListTile.enabled alone barely reads on the dark theme — the row still
      // looked tappable, which is what a live emulator showed.
      double dimOf(String label) => tester
          .widgetList<Opacity>(
            find.ancestor(of: find.text(label), matching: find.byType(Opacity)),
          )
          .map((o) => o.opacity)
          .fold(1.0, (a, b) => a * b);
      int chevronsIn(String label) => tester
          .widgetList<Icon>(
            find.descendant(
              of: find.ancestor(
                of: find.text(label),
                matching: find.byType(ListTile),
              ),
              matching: find.byIcon(Icons.chevron_right),
            ),
          )
          .length;

      expect(tile('Drukarka').enabled, isTrue);
      expect(dimOf('Drukarka'), 1.0);
      expect(chevronsIn('Drukarka'), 1);
      await tester.tap(find.text(pl.sliceAsDesigned));
      await tester.pumpAndSettle();

      // The printer among them: moving off the design's target would drop the
      // gate and take the switch with it.
      expect(tile('Drukarka').enabled, isFalse);
      expect(tile('Proces / Jakość').enabled, isFalse);
      expect(tile('Płyta robocza').enabled, isFalse);
      expect(tile('Ustawienia procesu').enabled, isFalse);
      expect(tile('Filament').enabled, isFalse);
      expect(dimOf('Drukarka'), lessThan(0.6));
      expect(dimOf('Płyta robocza'), lessThan(0.6));
      expect(chevronsIn('Drukarka'), 0);
      expect(chevronsIn('Płyta robocza'), 0);
    });

    testWidgets('cannot have the printer changed under it', (tester) async {
      // Why the flag needs no reset on a printer change: there is no way to
      // make one. The row does not open, so a switch left on cannot be carried
      // to a printer the design does not target.
      await openSheet(tester, embedded: designed);
      await tester.tap(find.text(pl.sliceAsDesigned));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.slicePrinter));
      await tester.pumpAndSettle();

      expect(
        find.text(pl.sliceSearchHint),
        findsNothing,
        reason: 'the preset picker must not have opened',
      );
    });

    testWidgets('drops a build plate that was picked before it was turned on', (
      tester,
    ) async {
      // bed_type patches a process JSON the embedded path never builds, so
      // sending it would only misreport what this slice did.
      await openSheet(tester, embedded: designed);
      await tester.tap(find.text(pl.sliceBedType));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Textured PEI Plate'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.sliceAsDesigned));
      await tester.pumpAndSettle();

      expect((await slice(tester)).containsKey('bed_type'), isFalse);
    });

    testWidgets('keeps the plate when it is turned off again', (tester) async {
      // The other half of the case above, or the assertion proves nothing: an
      // absent key is also what an untouched picker produces.
      await openSheet(tester, embedded: designed);
      await tester.tap(find.text(pl.sliceBedType));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Textured PEI Plate'));
      await tester.pumpAndSettle();

      expect((await slice(tester))['bed_type'], 'Textured PEI Plate');
    });

    testWidgets('drops process overrides that were edited before it was on', (
      tester,
    ) async {
      await openSheet(tester, embedded: designed);
      await tester.tap(find.text(pl.processSettingsTitle));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('layer_height')),
          matching: find.byType(TextField),
        ),
        '0.28',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // Recorded while off — the same edit reaches the body in the group above.
      expect(find.text(pl.sliceProcessSettingsChanged(1)), findsOneWidget);
      await tester.tap(find.text(pl.sliceAsDesigned));
      await tester.pumpAndSettle();

      expect((await slice(tester)).containsKey('process_overrides'), isFalse);
    });

    testWidgets('leaves a filament slot nothing could fill still pickable', (
      tester,
    ) async {
      // The validator wants a ref per slot on this path too, so locking an
      // empty slot would dead-end the form: unsubmittable and unfixable.
      await openSheet(
        tester,
        embedded: designed,
        presets: const UnifiedPresets(
          printers: [
            SlicerPreset(source: 'local', id: '1', name: 'Bambu Lab X2D'),
          ],
          processes: [SlicerPreset(source: 'local', id: '12', name: '0.20 mm')],
          filaments: [],
        ),
      );
      await tester.tap(find.text(pl.sliceAsDesigned));
      await tester.pumpAndSettle();

      final filament = tester.widget<ListTile>(
        find.ancestor(
          of: find.text(pl.sliceFilament),
          matching: find.byType(ListTile),
        ),
      );
      expect(filament.enabled, isTrue);
    });

    testWidgets('leaves the layout switches live', (tester) async {
      // They act on the geometry through the CLI, not through the process
      // config, so they work whatever the settings come from.
      await openSheet(tester, embedded: designed, layoutOptions: true);
      await tester.tap(find.text(pl.sliceAsDesigned));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.sliceAutoOrient));
      await tester.pumpAndSettle();

      final body = await slice(tester);
      expect(body['use_embedded_settings'], isTrue);
      expect(body['auto_orient'], isTrue);
    });

    testWidgets('turned off again slices by the profile as before', (
      tester,
    ) async {
      await openSheet(tester, embedded: designed);
      await tester.tap(find.text(pl.sliceAsDesigned));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.sliceAsDesigned));
      await tester.pumpAndSettle();

      final body = await slice(tester);
      expect(
        body.containsKey('use_embedded_settings'),
        isFalse,
        reason: 'the default path must stay byte-identical to before',
      );
    });
  });

  group('applying a pipeline', () {
    const bundle = SlicerPipeline(
      id: 3,
      name: 'X2D Gridfinity PETG',
      printerPreset: PresetRef(source: 'local', id: '1'),
      processPreset: PresetRef(source: 'local', id: '99'),
      filamentPresets: [PresetRef(source: 'local', id: '31')],
      bedType: 'Engineering Plate',
    );

    /// A catalog that can actually resolve [bundle] — the presets the default
    /// `_presets` lacks.
    const catalogWithBundle = UnifiedPresets(
      printers: [SlicerPreset(source: 'local', id: '1', name: 'Bambu Lab X2D')],
      processes: [
        SlicerPreset(source: 'local', id: '12', name: '0.20 mm Standard'),
        SlicerPreset(source: 'local', id: '99', name: '0.30 mm Gridfinity'),
      ],
      filaments: [
        SlicerPreset(source: 'local', id: '30', name: 'Bambu PLA Basic'),
        SlicerPreset(source: 'local', id: '31', name: 'Bambu PETG HF'),
      ],
    );

    Future<void> apply(WidgetTester tester) async {
      await tester.tap(find.text(pl.pipelineApply));
      await tester.pumpAndSettle();
      await tester.tap(find.text('X2D Gridfinity PETG').last);
      await tester.pumpAndSettle();
      // The "applied" SnackBar sits over the submit button, and its display
      // window is a Timer rather than an animation — so `pumpAndSettle` returns
      // with it still up. Wait it out, or the slice tap lands on the toast.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }

    /// The form is a lazy `ListView`, and the pipeline card pushed the filament
    /// rows past the fold — off-screen children are never built, so a finder
    /// would report them missing whatever the state says. Scrolls them in.
    Future<void> revealSlots(WidgetTester tester) async {
      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pumpAndSettle();
    }

    testWidgets('the row is absent on a server without the routes', (
      tester,
    ) async {
      // Older servers 404 the whole feature, and an API-key session is refused
      // it — a control that can only fail is worse than none.
      await openSheet(tester, pipelines: const [bundle]);
      expect(find.text(pl.pipelineSection), findsNothing);
    });

    testWidgets('fills every slot from one pick', (tester) async {
      await openSheet(
        tester,
        presets: catalogWithBundle,
        pipelines: const [bundle],
        pipelinesSupported: true,
      );
      await apply(tester);
      await revealSlots(tester);

      expect(find.text('0.30 mm Gridfinity'), findsOneWidget);
      expect(find.text('Bambu PETG HF'), findsOneWidget);
      expect(find.text('Engineering Plate'), findsOneWidget);

      final body = await slice(tester);
      expect(body['printer_preset'], {'source': 'local', 'id': '1'});
      expect(body['process_preset'], {'source': 'local', 'id': '99'});
      expect(body['filament_preset'], {'source': 'local', 'id': '31'});
      expect(body['bed_type'], 'Engineering Plate');
    });

    testWidgets('does not clear the slots it just filled', (tester) async {
      // Picking a printer normally wipes the process and filaments, because
      // they were chosen for the old one. A pipeline supplies all four at once,
      // so routing it through that reset would undo the pick.
      await openSheet(
        tester,
        presets: catalogWithBundle,
        pipelines: const [bundle],
        pipelinesSupported: true,
      );
      await apply(tester);
      await revealSlots(tester);

      expect(find.text(pl.sliceSelect), findsNothing);
    });

    testWidgets('a shorter pipeline leaves the slots it does not reach', (
      tester,
    ) async {
      // `filament_presets` is positional, so entry i only ever lands on slot i
      // and the tail keeps whatever was auto-picked for it.
      await openSheet(
        tester,
        presets: catalogWithBundle,
        pipelines: const [bundle],
        pipelinesSupported: true,
        requirements: const [
          FilamentRequirement(slotId: 1, type: 'PETG', color: '#00FF00'),
          FilamentRequirement(slotId: 2, type: 'PLA', color: '#FF0000'),
        ],
      );
      await apply(tester);
      await revealSlots(tester);

      expect(find.text('Bambu PETG HF'), findsOneWidget);
      expect(
        find.text('Bambu PLA Basic'),
        findsOneWidget,
        reason: 'slot 2 is beyond the pipeline and must keep its own pick',
      );

      final body = await slice(tester);
      expect(body['filament_presets'], [
        {'source': 'local', 'id': '31'},
        {'source': 'local', 'id': '30'},
      ]);
    });

    testWidgets('a preset this catalog does not list still reaches the request', (
      tester,
    ) async {
      // A pipeline outlives the preset list it was saved from, and a cloud tier
      // that failed to load empties whole slots. Dropping the ref would rewrite
      // the user's pipeline silently on the next slice.
      await openSheet(
        tester,
        presets: _presets, // knows neither process 99 nor filament 31
        pipelines: const [bundle],
        pipelinesSupported: true,
      );
      await apply(tester);
      await revealSlots(tester);

      expect(find.text(pl.pipelinePresetGone), findsWidgets);

      final body = await slice(tester);
      expect(body['process_preset'], {'source': 'local', 'id': '99'});
      expect(body['filament_preset'], {'source': 'local', 'id': '31'});
    });
  });

  group('where the sliced file landed', () {
    /// The result dialog's text, read through the localization API rather than
    /// spelled out — the harness runs in Polish.
    testWidgets('a file filed somewhere else says so, and why', (tester) async {
      // The slice succeeded; it just did not land in the external folder the
      // source lives in. Silence here is what made #2810 unreproducible from
      // the UI: the row appears in the right folder, the file never arrives.
      repo.result = const {
        'library_file_id': 9,
        'name': 'out.gcode.3mf',
        'external_write_fallback': 'external_readonly',
      };
      await openSheet(tester);
      await slice(tester);

      expect(
        find.text(
          '${pl.sliceExternalFallback} '
          '${pl.sliceExternalReadonly}',
        ),
        findsOneWidget,
      );
    });

    testWidgets('every reason the server can send has a sentence', (
      tester,
    ) async {
      // The five `_resolve_slice_destination` returns (library.py). A reason
      // the app knows but has no clause for reads as the generic half alone,
      // which is indistinguishable from a reason it has never heard of.
      for (final reason in const [
        'external_readonly',
        'external_no_path',
        'external_unreachable',
        'external_not_writable',
        'external_invalid_name',
      ]) {
        repo.result = {
          'library_file_id': 9,
          'name': 'out.gcode.3mf',
          'external_write_fallback': reason,
        };
        await openSheet(tester);
        await slice(tester);

        expect(
          find.text(pl.sliceExternalFallback),
          findsNothing,
          reason: '$reason rendered without a reason clause',
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('a reason this build has no sentence for still says where', (
      tester,
    ) async {
      // A newer server may name a reason this app does not know. The half that
      // matters — where the file is — must not depend on recognizing it.
      repo.result = const {
        'library_file_id': 9,
        'name': 'out.gcode.3mf',
        'external_write_fallback': 'external_something_new',
      };
      await openSheet(tester);
      await slice(tester);

      expect(find.text(pl.sliceExternalFallback), findsOneWidget);
    });

    testWidgets('a normal slice says nothing about folders', (tester) async {
      // Null on every ordinary slice, and on every server older than 1.2.5.4.
      await openSheet(tester);
      await slice(tester);

      expect(find.textContaining(pl.sliceExternalFallback), findsNothing);
    });
  });

  group('online printers and loaded spools (#3172)', () {
    const registry = {'Bambu Lab X1 Carbon': 'X1C', 'Bambu Lab H2D': 'H2D'};
    const x1c = SlicerPreset(
      source: 'standard',
      id: 'x1c',
      name: 'Bambu Lab X1 Carbon 0.4 nozzle',
    );
    const h2d = SlicerPreset(
      source: 'standard',
      id: 'h2d',
      name: 'Bambu Lab H2D 0.4 nozzle',
    );
    const generic = SlicerPreset(
      source: 'standard',
      id: 'generic',
      name: 'Generic PLA @BBL H2D',
      filamentType: 'PLA',
    );
    const basic = SlicerPreset(
      source: 'standard',
      id: 'basic',
      name: 'Bambu PLA Basic @BBL H2D',
      filamentType: 'PLA',
    );
    const presets = UnifiedPresets(
      printers: [x1c, h2d],
      processes: [
        SlicerPreset(source: 'standard', id: 'p', name: '0.20mm Standard'),
      ],
      filaments: [generic, basic],
    );
    const online = [
      LoadedSpoolPrinter(
        id: 1,
        name: 'H2D one',
        model: 'H2D',
        ams: [
          LoadedSpoolUnit(
            id: 0,
            isAmsHt: false,
            trays: [
              LoadedSpoolTray(
                amsId: 0,
                trayId: 0,
                trayType: 'PLA',
                traySubBrands: 'PLA Basic',
                trayInfoIdx: 'GFA00',
                trayColor: 'FF8800FF',
              ),
            ],
          ),
        ],
      ),
    ];

    Future<void> open(
      WidgetTester tester, {
      List<LoadedSpoolPrinter>? loaded = online,
      bool onlyOnline = false,
      bool onlyLoaded = false,
    }) => openSheet(
      tester,
      presets: presets,
      loaded: loaded,
      registry: registry,
      prefs: {
        'slice_only_online_printers': onlyOnline,
        'slice_only_loaded_spools': onlyLoaded,
      },
    );

    testWidgets('a server without the route offers no filters', (tester) async {
      await open(tester, loaded: null);
      expect(byLogId('slice.only_online'), findsNothing);
      expect(byLogId('slice.only_loaded'), findsNothing);
    });

    testWidgets('both start off and change nothing', (tester) async {
      await open(tester);
      expect(byLogId('slice.only_online'), findsOneWidget);
      final body = await slice(tester);
      expect(body['printer_preset'], x1c.toRef());
      expect(body['filament_preset'], generic.toRef());
    });

    testWidgets('only online printers moves the auto-pick to an online model', (
      tester,
    ) async {
      await open(tester, onlyOnline: true);
      expect((await slice(tester))['printer_preset'], h2d.toRef());
    });

    testWidgets('an answer that lands after the form moves its auto-pick', (
      tester,
    ) async {
      await openSheet(
        tester,
        presets: presets,
        loaded: online,
        loadedAfter: const Duration(seconds: 1),
        registry: registry,
        prefs: {'slice_only_online_printers': true},
      );
      expect(find.text(x1c.name), findsOneWidget, reason: 'nothing known yet');
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect((await slice(tester))['printer_preset'], h2d.toRef());
    });

    testWidgets('a row the user filled survives the move to an online model', (
      tester,
    ) async {
      await openSheet(
        tester,
        presets: presets,
        loaded: online,
        // Long enough for the two sheets to open and close before it lands.
        loadedAfter: const Duration(seconds: 30),
        registry: registry,
        prefs: {'slice_only_online_printers': true},
      );
      await tester.tap(find.text(generic.name));
      await tester.pumpAndSettle();
      await tester.tap(find.text(basic.name));
      await tester.pumpAndSettle();

      expect(find.text(x1c.name), findsOneWidget, reason: 'not moved yet');
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      final body = await slice(tester);
      expect(body['printer_preset'], h2d.toRef());
      expect(body['filament_preset'], basic.toRef());
    });

    testWidgets('a row made for the old printer does not survive the move', (
      tester,
    ) async {
      const forX1c = SlicerPreset(
        source: 'standard',
        id: 'x1c-pla',
        name: 'Generic PLA @BBL X1C',
        filamentType: 'PLA',
      );
      await openSheet(
        tester,
        presets: const UnifiedPresets(
          printers: [x1c, h2d],
          processes: [
            SlicerPreset(source: 'standard', id: 'p', name: '0.20mm Standard'),
          ],
          filaments: [generic, forX1c],
        ),
        loaded: online,
        loadedAfter: const Duration(seconds: 30),
        registry: registry,
        prefs: {'slice_only_online_printers': true},
      );
      // On the X1C the H2D profile is ruled out, so the X1C one is the
      // auto-pick; choosing it again makes it the user's own pick.
      await tester.tap(find.text(forX1c.name));
      await tester.pumpAndSettle();
      await tester.tap(find.text(forX1c.name).last);
      await tester.pumpAndSettle();

      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      final body = await slice(tester);
      expect(body['printer_preset'], h2d.toRef());
      expect(body['filament_preset'], generic.toRef());
    });

    testWidgets('a process for another printer is not the auto-pick, even '
        'an imported one', (tester) async {
      // The web's rule: an imported preset is ruled out by its own
      // `compatible_printers`, not kept for being imported.
      const forH2d = SlicerPreset(
        source: 'local',
        id: 'h2d-proc',
        name: 'My 0.20mm',
        compatiblePrinters: ['Bambu Lab H2D 0.4 nozzle'],
      );
      const untagged = SlicerPreset(
        source: 'standard',
        id: 'any',
        name: '0.20mm Standard',
      );
      await openSheet(
        tester,
        presets: const UnifiedPresets(
          printers: [x1c],
          processes: [forH2d, untagged],
          filaments: [basic],
        ),
        registry: registry,
        loaded: const [],
      );

      final body = await slice(tester);
      expect(body['process_preset'], untagged.toRef());
    });

    testWidgets('when every process is for another printer the list is not '
        'left empty', (tester) async {
      const forH2d = SlicerPreset(
        source: 'standard',
        id: 'h2d-proc',
        name: '0.20mm Standard @BBL H2D',
      );
      await openSheet(
        tester,
        presets: const UnifiedPresets(
          printers: [x1c],
          processes: [forH2d],
          filaments: [basic],
        ),
        registry: registry,
        loaded: const [],
      );

      final body = await slice(tester);
      expect(body['process_preset'], forH2d.toRef());
    });

    group('a printer change', () {
      const standard = SlicerPreset(
        source: 'standard',
        id: 'std',
        name: '0.20mm Standard',
      );
      const strength = SlicerPreset(
        source: 'standard',
        id: 'strength',
        name: '0.20mm Strength',
      );
      const forX1cOnly = SlicerPreset(
        source: 'standard',
        id: 'x1c-only',
        name: '0.20mm Fine @BBL X1C',
      );

      Future<void> pickProcessThenMove(
        WidgetTester tester,
        SlicerPreset process,
      ) async {
        await openSheet(
          tester,
          presets: const UnifiedPresets(
            printers: [x1c, h2d],
            processes: [standard, strength, forX1cOnly],
            filaments: [generic],
          ),
          registry: registry,
          loaded: const [],
        );
        await tester.tap(find.text(standard.name));
        await tester.pumpAndSettle();
        await tester.tap(find.text(process.name).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text(x1c.name));
        await tester.pumpAndSettle();
        await tester.tap(find.text(h2d.name).last);
        await tester.pumpAndSettle();
      }

      testWidgets('keeps a process the new printer can use', (tester) async {
        await pickProcessThenMove(tester, strength);
        final body = await slice(tester);
        expect(body['printer_preset'], h2d.toRef());
        expect(body['process_preset'], strength.toRef());
      });

      testWidgets('chooses again for one made for the old printer', (
        tester,
      ) async {
        await pickProcessThenMove(tester, forX1cOnly);
        final body = await slice(tester);
        expect(body['process_preset'], standard.toRef());
      });
    });

    testWidgets('the move stays among the printers the user owns', (
      tester,
    ) async {
      // The H2D is online but none of the user's: the form keeps to the
      // owned list it offers, as the designed-printer default does.
      await openSheet(
        tester,
        presets: presets,
        loaded: online,
        loadedAfter: const Duration(seconds: 1),
        registry: registry,
        ownedCodes: const {'X1C'},
        prefs: {'slice_only_online_printers': true},
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text(x1c.name), findsOneWidget);
      expect(find.text(h2d.name), findsNothing);
    });

    testWidgets('a loaded spool of the slot\'s material wins over the first', (
      tester,
    ) async {
      const petg = SlicerPreset(
        source: 'standard',
        id: 'petg',
        name: 'Generic PETG @BBL H2D',
        filamentType: 'PETG',
      );
      await openSheet(
        tester,
        presets: const UnifiedPresets(
          printers: [x1c, h2d],
          processes: [
            SlicerPreset(source: 'standard', id: 'p', name: '0.20mm Standard'),
          ],
          filaments: [generic, basic, petg],
        ),
        registry: registry,
        requirements: const [FilamentRequirement(slotId: 1, type: 'PETG')],
        prefs: {
          'slice_only_online_printers': true,
          'slice_only_loaded_spools': true,
        },
        loaded: const [
          LoadedSpoolPrinter(
            id: 1,
            name: 'H2D one',
            model: 'H2D',
            ams: [
              LoadedSpoolUnit(
                id: 0,
                isAmsHt: false,
                trays: [
                  LoadedSpoolTray(
                    amsId: 0,
                    trayId: 0,
                    trayType: 'PLA',
                    traySubBrands: 'PLA Basic',
                    trayInfoIdx: 'GFA00',
                  ),
                  LoadedSpoolTray(
                    amsId: 0,
                    trayId: 1,
                    trayType: 'PETG',
                    trayInfoIdx: 'GFG99',
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      expect((await slice(tester))['filament_preset'], petg.toRef());
    });

    testWidgets('only loaded spools auto-picks the spool in the AMS', (
      tester,
    ) async {
      await open(tester, onlyOnline: true, onlyLoaded: true);
      expect((await slice(tester))['filament_preset'], basic.toRef());
    });

    testWidgets('with nothing online it says the lists stay whole', (
      tester,
    ) async {
      await open(tester, loaded: const [], onlyOnline: true);
      expect(find.text(pl.sliceNoneOnline), findsOneWidget);
      expect((await slice(tester))['printer_preset'], x1c.toRef());
    });

    /// Opens the filament row's sheet. The row sits below the fold once the
    /// filters are on screen.
    Future<void> openFilament(WidgetTester tester) async {
      await tester.scrollUntilVisible(
        find.text(pl.sliceFilament),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text(pl.sliceFilament));
      await tester.pumpAndSettle();
    }

    testWidgets('the row opens on the spools, and a spool fills it and its '
        'colour', (tester) async {
      // On the H2D: the X1C the form starts on has no printer online.
      await open(tester, onlyOnline: true);
      await openFilament(tester);
      expect(byLogId('slice.filament_tab'), findsOneWidget);
      await tester.tap(byLogId('slice.spool_tile'));
      await tester.pumpAndSettle();

      expect(find.text(pl.sliceSpoolFrom('H2D one · A1')), findsOneWidget);
      final body = await slice(tester);
      expect(body['filament_preset'], basic.toRef());
      expect(body['filament_colours'], ['#FF8800']);
    });

    testWidgets('a profile picked from the other tab drops the spool', (
      tester,
    ) async {
      await open(tester, onlyOnline: true);
      await openFilament(tester);
      await tester.tap(byLogId('slice.spool_tile'));
      await tester.pumpAndSettle();
      await openFilament(tester);
      await tester.tap(find.text(pl.sliceTabProfiles));
      await tester.pumpAndSettle();
      await tester.tap(find.text(generic.name).last);
      await tester.pumpAndSettle();

      expect(find.textContaining('H2D one · A1'), findsNothing);
      final body = await slice(tester);
      expect(body['filament_preset'], generic.toRef());
      expect(body.containsKey('filament_colours'), isFalse);
    });

    testWidgets('slots that cannot be picked are one compact line', (
      tester,
    ) async {
      await openSheet(
        tester,
        presets: presets,
        registry: registry,
        prefs: {'slice_only_online_printers': true},
        loaded: const [
          LoadedSpoolPrinter(
            id: 1,
            name: 'H2D one',
            model: 'H2D',
            ams: [
              LoadedSpoolUnit(
                id: 0,
                isAmsHt: false,
                trays: [
                  LoadedSpoolTray(
                    amsId: 0,
                    trayId: 0,
                    trayType: 'PA-CF',
                    traySubBrands: 'Odd brand',
                  ),
                  LoadedSpoolTray(amsId: 0, trayId: 1, exists: false),
                ],
              ),
            ],
          ),
        ],
      );
      await openFilament(tester);
      expect(byLogId('slice.spool_tile'), findsNothing);
      expect(find.text(pl.sliceSpoolsUnavailable), findsOneWidget);
      expect(
        find.text('A1 · PA-CF · ${pl.sliceSpoolNoProfileShort}'),
        findsOneWidget,
      );
      expect(find.text('A2 · ${pl.sliceSpoolEmpty}'), findsOneWidget);
    });

    testWidgets("a rack printer's inputs read Ext-n, not L and R", (
      tester,
    ) async {
      await openSheet(
        tester,
        presets: presets,
        registry: registry,
        prefs: {'slice_only_online_printers': true},
        loaded: const [
          LoadedSpoolPrinter(
            id: 1,
            name: 'H2D one',
            // The list keeps printers of the sliced model, so the rack is told
            // here by its AMS 3H (unit 32).
            model: 'H2D',
            ams: [
              LoadedSpoolUnit(
                id: 32,
                isAmsHt: false,
                trays: [LoadedSpoolTray(amsId: 32, trayId: 0, exists: false)],
              ),
            ],
            externalHolders: 9,
            // Inputs 250 and 255, stored as trays 5 and 1.
            external: [
              LoadedSpoolTray(amsId: 255, trayId: 5, exists: false),
              LoadedSpoolTray(amsId: 255, trayId: 1, exists: false),
            ],
          ),
        ],
      );
      await openFilament(tester);
      expect(find.text('Ext-6 · ${pl.sliceSpoolEmpty}'), findsOneWidget);
      expect(find.text('Ext-1 · ${pl.sliceSpoolEmpty}'), findsOneWidget);
      expect(find.textContaining('Ext-R'), findsNothing);
    });

    testWidgets('the spools tab says when no printer of the model is online', (
      tester,
    ) async {
      await open(tester);
      await openFilament(tester);
      expect(find.text(pl.sliceLoadedNoneOfModel), findsOneWidget);
    });

    testWidgets('the sheet lists every owned printer\'s presets, starting '
        'on the selected one', (tester) async {
      const forX1c = SlicerPreset(
        source: 'standard',
        id: 'x1c-pla',
        name: 'Generic PLA @BBL X1C',
        filamentType: 'PLA',
      );
      await openSheet(
        tester,
        presets: const UnifiedPresets(
          printers: [h2d, x1c],
          processes: [
            SlicerPreset(source: 'standard', id: 'p', name: '0.20mm Standard'),
          ],
          filaments: [generic, forX1c],
        ),
        registry: registry,
        ownedCodes: const {'H2D', 'X1C'},
        loaded: const [],
      );
      await openFilament(tester);
      expect(find.text(forX1c.name), findsNothing, reason: 'starts on H2D');
      await tester.tap(find.widgetWithText(ChoiceChip, 'X1C'));
      await tester.pumpAndSettle();
      expect(find.text(forX1c.name), findsOneWidget);
    });

    testWidgets('with nothing online the sheet is the profile list alone', (
      tester,
    ) async {
      await open(tester, loaded: const []);
      await openFilament(tester);
      expect(byLogId('slice.filament_tab'), findsNothing);
      expect(byLogId('slice.preset_option'), findsWidgets);
    });

    testWidgets('a switch is remembered on the device', (tester) async {
      await open(tester);
      await tester.tap(byLogId('slice.only_loaded'));
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('slice_only_loaded_spools'), isTrue);
    });
  });

  group('copies of the plate', () {
    const model = SliceTarget.libraryFile(5, 'part.3MF');
    const plates = PlateList(
      plates: [PlateInfo(index: 1), PlateInfo(index: 2)],
    );

    Future<void> open(
      WidgetTester tester, {
      SliceTarget target = model,
      PlateList plates = PlateList.none,
      bool copies = true,
      bool objectEditing = false,
    }) => openSheet(
      tester,
      target: target,
      plates: plates,
      copies: copies,
      layoutOptions: true,
      objectEditing: objectEditing,
    );

    // Rows low in the form are not built until scrolled to.
    Future<void> reveal(WidgetTester tester, String id) =>
        tester.scrollUntilVisible(
          byLogId(id),
          150,
          scrollable: find.byType(Scrollable).first,
        );

    Future<void> more(WidgetTester tester, [int times = 1]) async {
      await reveal(tester, 'slice.copies_up');
      for (var i = 0; i < times; i++) {
        await tapRevealed(tester, byLogId('slice.copies_up'));
      }
    }

    SwitchListTile arrange(WidgetTester tester) => tester.widget(
      find.ancestor(
        of: find.text(pl.sliceAutoArrange),
        matching: find.byType(SwitchListTile),
      ),
    );

    IconButton button(WidgetTester tester, String id) => tester.widget(
      find.descendant(
        of: byLogId(id),
        matching: find.byType(IconButton),
        matchRoot: true,
      ),
    );

    testWidgets('a server without copies is not offered them', (tester) async {
      await open(tester, copies: false);
      expect(find.text(pl.sliceCopies), findsNothing);
      expect((await slice(tester)).containsKey('copies'), isFalse);
    });

    testWidgets('a STL is not offered copies', (tester) async {
      await open(tester, target: const SliceTarget.libraryFile(5, 'part.stl'));
      expect(find.text(pl.sliceCopies), findsNothing);
    });

    testWidgets('one copy sends nothing', (tester) async {
      await open(tester);
      expect(button(tester, 'slice.copies_down').onPressed, isNull);
      final body = await slice(tester);
      expect(body.containsKey('copies'), isFalse);
      expect(body.containsKey('auto_arrange'), isFalse);
    });

    testWidgets('more than one is sent and shows arrange on and locked', (
      tester,
    ) async {
      await open(tester);
      await more(tester, 2);

      expect(arrange(tester).value, isTrue);
      expect(arrange(tester).onChanged, isNull);
      final body = await slice(tester);
      expect(body['copies'], 3);
      // The server arranges copies itself; only the user's own choice is sent.
      expect(body.containsKey('auto_arrange'), isFalse);
    });

    for (final chosen in [false, true]) {
      testWidgets(
        'back at one copy arrange is ${chosen ? 'on' : 'off'} again',
        (tester) async {
          await open(tester);
          if (chosen) {
            await tapRevealed(tester, byLogId('slice.auto_arrange'));
          }
          await more(tester);
          await tapRevealed(tester, byLogId('slice.copies_down'));

          expect(arrange(tester).value, chosen);
          expect(arrange(tester).onChanged, isNotNull);
          final body = await slice(tester);
          expect(body.containsKey('copies'), isFalse);
          expect(body['auto_arrange'], chosen ? true : null);
        },
      );
    }

    testWidgets('the count stops at 100', (tester) async {
      await open(tester);
      await more(tester);
      // 98 more taps would say nothing new: drive the control itself.
      tester.widget<DashStepper>(find.byType(DashStepper)).onChanged!(99);
      await tester.pumpAndSettle();
      await more(tester);

      expect(button(tester, 'slice.copies_up').onPressed, isNull);
      expect((await slice(tester))['copies'], 100);
    });

    testWidgets('all plates holds the copies back', (tester) async {
      await open(tester, plates: plates);
      await more(tester);
      await tester.scrollUntilVisible(
        byLogId('slice.all_plates'),
        -150,
        scrollable: find.byType(Scrollable).first,
      );
      await tapRevealed(tester, byLogId('slice.all_plates'));
      await reveal(tester, 'slice.copies_up');

      expect(button(tester, 'slice.copies_up').onPressed, isNull);
      expect(button(tester, 'slice.copies_down').onPressed, isNull);
      expect(arrange(tester).value, isFalse);
      expect(arrange(tester).onChanged, isNotNull);
      final body = await slice(tester);
      expect(body['plate'], 0);
      expect(body.containsKey('copies'), isFalse);
    });

    testWidgets('copies take the moves and keep the turns', (tester) async {
      await open(tester, objectEditing: true);
      await more(tester);
      await reveal(tester, 'slice.objects');
      await tapRevealed(tester, byLogId('slice.objects'));
      preview.say(
        const ObjectsLoaded([
          (index: 0, name: 'Bracket', plate: 1),
          (index: 1, name: null, plate: 1),
        ]),
      );
      await tester.pumpAndSettle();
      preview.say(const ObjectMoved(0, 10, 0));
      preview.say(const ObjectRotated(1, 0, 0, 90));
      await tester.pumpAndSettle();
      await tapRevealed(tester, find.text(pl.sliceObjectMove));
      expect(find.text(pl.sliceObjectCopiesLocked), findsOneWidget);
      expect(find.text(pl.sliceObjectArrangeLocked), findsNothing);
      await tester.tap(byLogId('objects.done'));
      await tester.pumpAndSettle();

      final sent = (await slice(tester))['object_rotations'] as List;
      expect(sent.single['instance_index'], 1);
    });

    testWidgets('a double tap on Slice sends one request', (tester) async {
      await open(tester);
      await more(tester);
      await tester.tap(byLogId('slice.submit'));
      await tester.tap(byLogId('slice.submit'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 100));
      expect(repo.sent, 1);
    });

    // Recorded here, replayed by `slice_copies_contract_test.dart`.
    testWidgets('what leaves the phone for two copies', (tester) async {
      const printer = 'Bambu Lab X1 Carbon 0.4 nozzle';
      const process = '0.20mm Standard @BBL X1C';
      const pla = 'Bambu PLA Basic @BBL X1C';
      final server = ScriptedAdapter(
        (o) => jsonReply(
          o.method == 'GET'
              ? {
                  'job_id': 7,
                  'status': 'completed',
                  'result': {'library_file_id': 9},
                }
              : {'job_id': 7},
        ),
      );
      await openSheet(
        tester,
        copies: true,
        layoutOptions: true,
        target: const SliceTarget.libraryFile(5, 'two.3mf'),
        repository: SlicerRepository(testDio()..httpClientAdapter = server),
        presets: const UnifiedPresets(
          printers: [
            SlicerPreset(source: 'standard', id: printer, name: printer),
          ],
          processes: [
            SlicerPreset(source: 'standard', id: process, name: process),
          ],
          filaments: [SlicerPreset(source: 'standard', id: pla, name: pla)],
        ),
        requirements: const [
          FilamentRequirement(slotId: 1, type: 'PLA', color: '#FF0000'),
          FilamentRequirement(slotId: 2, type: 'PLA', color: '#00FF00'),
        ],
      );
      await more(tester);
      await pressAndRun(tester, byLogId('slice.submit'));

      expectSentAsRecorded('slice_copies', writesOf(server.requests));
    });

    for (final scale in testTextScales) {
      testWidgets('the copies row fits at ${scale * 100}% text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await open(tester, plates: plates);
        await more(tester);
        for (final id in ['slice.copies_down', 'slice.copies_up']) {
          final size = tester.getSize(byLogId(id));
          expect(size.shortestSide, greaterThanOrEqualTo(48));
        }
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('which plate to slice', () {
    const twoPlates = PlateList(
      plates: [
        PlateInfo(index: 1, name: 'Body'),
        PlateInfo(index: 2, name: 'Lid'),
      ],
    );

    testWidgets('a single-plate source names no plate', (tester) async {
      await openSheet(tester);
      expect(byLogId('slice.plate'), findsNothing);
      expect((await slice(tester)).containsKey('plate'), isFalse);
    });

    testWidgets('a multi-plate source slices plate 1 until told otherwise', (
      tester,
    ) async {
      await openSheet(tester, plates: twoPlates);
      expect(byLogId('slice.plate'), findsOneWidget);
      expect(
        (await slice(tester)).containsKey('plate'),
        isFalse,
        reason: 'plate 1 is what the sidecar slices with none named',
      );
    });

    testWidgets('another plate is sliced, with its own slots', (tester) async {
      final asked = <int>[];
      await openSheet(tester, plates: twoPlates, requirementPlates: asked);
      await tester.tap(byLogId('slice.plate'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Lid'));
      await tester.pumpAndSettle();

      expect(asked, contains(2), reason: 'the slots are read for plate 2');
      expect((await slice(tester))['plate'], 2);
    });

    testWidgets('all plates slice as plate 0, every slot in use', (
      tester,
    ) async {
      await openSheet(
        tester,
        plates: twoPlates,
        requirements: const [
          FilamentRequirement(slotId: 1, type: 'PLA'),
          FilamentRequirement(slotId: 2, type: 'PLA', usedInPlate: false),
        ],
      );
      // The second row sits below the fold with the plate card above it.
      await tester.scrollUntilVisible(
        find.text(pl.sliceFilamentUnused),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.scrollUntilVisible(
        byLogId('slice.all_plates'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(byLogId('slice.all_plates'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(pl.sliceFilamentNumbered('2')),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      expect(find.text(pl.sliceFilamentUnused), findsNothing);
      expect(find.text(pl.sliceAllPlates(2)), findsWidgets);
      await pressAndRun(tester, find.text(pl.sliceAllPlates(2)).last);
      expect(repo.body!['plate'], 0);
    });

    testWidgets('one file per plate is sent and the result counts the files', (
      tester,
    ) async {
      repo.result = const {
        'library_file_id': 9,
        'library_file_ids': [9, 10],
        'name': 'thing - plate 1.gcode.3mf',
        'print_time_seconds': 60,
      };
      await openSheet(tester, plates: twoPlates, onePerPlate: true);
      expect(byLogId('slice.one_per_plate'), findsNothing);

      await tapRevealed(tester, byLogId('slice.all_plates'));
      await tapRevealed(tester, byLogId('slice.one_per_plate'));
      expect(find.text(pl.sliceAllPlatesSeparate(2)), findsOneWidget);
      expect(find.text(pl.sliceAllPlatesHint), findsNothing);

      final body = await slice(tester);
      expect(body['plate'], 0);
      expect(body['one_file_per_plate'], isTrue);
      expect(find.text(pl.sliceDoneFiles(2)), findsOneWidget);
      // The first plate's name and time are not the job's.
      expect(find.text('thing - plate 1.gcode.3mf'), findsNothing);
      expect(find.text(pl.sliceResultTime('1m')), findsNothing);
    });

    // Replayed by `slice_per_plate_contract_test.dart` on a real slicer, so the
    // presets are named as its sidecar names them.
    testWidgets('what leaves the phone for one file per plate', (tester) async {
      const printer = 'Bambu Lab X1 Carbon 0.4 nozzle';
      const process = '0.20mm Standard @BBL X1C';
      const pla = 'Bambu PLA Basic @BBL X1C';
      final server = ScriptedAdapter(
        (o) => jsonReply(
          o.method == 'GET'
              ? {
                  'job_id': 7,
                  'status': 'completed',
                  'result': {'library_file_id': 9},
                }
              : {'job_id': 7},
        ),
      );
      await openSheet(
        tester,
        plates: twoPlates,
        onePerPlate: true,
        target: const SliceTarget.libraryFile(5, 'two.3mf'),
        repository: SlicerRepository(testDio()..httpClientAdapter = server),
        presets: const UnifiedPresets(
          printers: [
            SlicerPreset(source: 'standard', id: printer, name: printer),
          ],
          processes: [
            SlicerPreset(source: 'standard', id: process, name: process),
          ],
          filaments: [SlicerPreset(source: 'standard', id: pla, name: pla)],
        ),
        requirements: const [
          FilamentRequirement(slotId: 1, type: 'PLA', color: '#FF0000'),
          FilamentRequirement(slotId: 2, type: 'PLA', color: '#00FF00'),
        ],
      );
      await tapRevealed(tester, byLogId('slice.all_plates'));
      await tapRevealed(tester, byLogId('slice.one_per_plate'));
      await pressAndRun(tester, byLogId('slice.submit'));

      expectSentAsRecorded('slice_per_plate', writesOf(server.requests));
    });

    testWidgets('one file per plate is not sent once all plates is off', (
      tester,
    ) async {
      await openSheet(tester, plates: twoPlates, onePerPlate: true);
      await tapRevealed(tester, byLogId('slice.all_plates'));
      await tapRevealed(tester, byLogId('slice.one_per_plate'));
      await tapRevealed(tester, byLogId('slice.all_plates'));
      expect(find.text(pl.sliceAllPlatesHint), findsOneWidget);

      final body = await slice(tester);
      expect(body.containsKey('plate'), isFalse);
      expect(body.containsKey('one_file_per_plate'), isFalse);
    });

    testWidgets('a server without one file per plate is not offered it', (
      tester,
    ) async {
      await openSheet(tester, plates: twoPlates);
      await tapRevealed(tester, byLogId('slice.all_plates'));
      expect(byLogId('slice.one_per_plate'), findsNothing);
    });

    for (final scale in testTextScales) {
      testWidgets('the plate switches fit at ${scale * 100}% text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await openSheet(tester, plates: twoPlates, onePerPlate: true);
        await tapRevealed(tester, byLogId('slice.all_plates'));
        await tapRevealed(tester, byLogId('slice.one_per_plate'));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a new plate\'s rows wait for its slots', (tester) async {
      const tpu = SlicerPreset(
        source: 'local',
        id: '31',
        name: 'Generic TPU',
        filamentType: 'TPU',
      );
      await openSheet(
        tester,
        plates: twoPlates,
        presets: const UnifiedPresets(
          printers: [
            SlicerPreset(source: 'local', id: '1', name: 'Bambu Lab X2D'),
          ],
          processes: [
            SlicerPreset(source: 'local', id: '12', name: '0.20 mm Standard'),
          ],
          filaments: [
            SlicerPreset(source: 'local', id: '30', name: 'Bambu PLA Basic'),
            tpu,
          ],
        ),
        owned: const [(name: 'Generic TPU', material: 'TPU', color: null)],
        requirementsByPlate: const {
          2: [
            FilamentRequirement(slotId: 1, type: 'TPU'),
            FilamentRequirement(slotId: 2, type: 'PLA'),
          ],
        },
        requirementsAfter: const Duration(seconds: 5),
      );
      await tester.tap(byLogId('slice.plate'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Lid'));
      await tester.pump();

      final submit = tester.widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text(pl.sliceStart),
          matching: find.bySubtype<ButtonStyleButton>(),
        ),
      );
      expect(submit.onPressed, isNull, reason: 'no slots, no slice yet');

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      final body = await slice(tester);
      expect((body['filament_presets'] as List).first, tpu.toRef());
    });

    testWidgets('a slot edit is dropped with the plate it named', (
      tester,
    ) async {
      await openSheet(
        tester,
        plates: twoPlates,
        requirements: const [
          FilamentRequirement(slotId: 1, type: 'PLA'),
          FilamentRequirement(slotId: 2, type: 'PETG'),
        ],
      );
      await tester.tap(find.text(pl.processSettingsTitle));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('support_filament')),
          matching: find.byType(DropdownMenu<String>),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('2: Bambu PLA Basic').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.tap(byLogId('slice.plate'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Lid'));
      await tester.pumpAndSettle();

      expect((await slice(tester)).containsKey('process_overrides'), isFalse);
    });
  });

  group('mixed filaments (#3919)', () {
    const cyan = '#00AEEF';
    const magenta = '#EC008C';
    const reqs = [
      FilamentRequirement(slotId: 1, type: 'PLA', color: cyan),
      FilamentRequirement(slotId: 2, type: 'PLA', color: magenta),
    ];
    const plain = MixedFilament(
      slotId: 5,
      components: [1, 2],
      type: 'PLA',
      color: '#5B50D6',
      ratios: [0.7, 0.3],
    );
    const fade = MixedFilament(
      slotId: 7,
      components: [1, 2],
      color: '#8888CC',
      gradient: (start: 0.9, end: 0.1),
    );
    late MixColorizer colorizer;

    setUpAll(() {
      colorizer = MixColorizer.parse(
        File('assets/slicer/mix-recipes.json').readAsStringSync(),
        File('assets/slicer/mix-model.json').readAsStringSync(),
      );
    });

    Future<void> open(
      WidgetTester tester, {
      List<MixedFilament> mixes = const [plain, fade],
      bool variableLayerHeight = false,
      String slicer = 'bambu_studio',
      PresetValues presetValues = const PresetValues(
        resolved: true,
        reason: 'ok',
      ),
      List<OwnedFilament> owned = const [],
      PlateList plates = PlateList.none,
      Map<int, MixedPlan> byPlate = const {},
      EmbeddedSettings embedded = EmbeddedSettings.none,
      bool schemaMissing = false,
      UnifiedPresets presets = _presets,
      Future<PresetValues> Function(String processId)? presetValuesFor,
    }) async {
      await openSheet(
        tester,
        requirements: reqs,
        mixedPlan: MixedPlan(
          mixes: mixes,
          variableLayerHeight: variableLayerHeight,
        ),
        mixedByPlate: byPlate,
        colorizer: colorizer,
        slicer: slicer,
        presetValues: presetValues,
        owned: owned,
        plates: plates,
        embedded: embedded,
        schemaMissing: schemaMissing,
        presets: presets,
        presetValuesFor: presetValuesFor,
      );
      // The section is the last of a long form: a taller window builds it
      // without a scroll.
      useLogicalWindow(tester, const Size(390, 2600));
      await tester.pumpAndSettle();
    }

    Finder rows() => byLogId('slice.mix_row');

    Future<void> tune(WidgetTester tester, int row) async {
      await tester.ensureVisible(rows().at(row));
      await tester.tap(rows().at(row));
      await tester.pumpAndSettle();
    }

    Future<void> setSlider(WidgetTester tester, int index, double v) async {
      tester.widget<Slider>(find.byType(Slider).at(index)).onChanged!(v);
      await tester.pump();
    }

    Future<void> save(WidgetTester tester) async {
      await tester.tap(byLogId('slice.mix_save'));
      await tester.pumpAndSettle();
    }

    testWidgets('a file with no mixes has no section, and sends no key', (
      tester,
    ) async {
      await open(tester, mixes: const []);

      expect(rows(), findsNothing);
      expect(find.textContaining(pl.sliceMixedHint), findsNothing);
      expect((await slice(tester)).containsKey('mixed_edits'), isFalse);
    });

    testWidgets('lists each mix, and sends nothing for one left alone', (
      tester,
    ) async {
      await open(tester);

      expect(rows(), findsNWidgets(2));
      expect(find.text(pl.sliceMixedHeading(2).toUpperCase()), findsOneWidget);
      expect(find.text(pl.sliceMixedSlot('5')), findsOneWidget);
      expect(find.text(pl.sliceMixedSlot('7')), findsOneWidget);
      expect(find.textContaining('70%'), findsOneWidget);
      // A gradient is its two ends, not shares.
      expect(find.textContaining('90% → 10%'), findsOneWidget);
      expect(find.text(pl.sliceMixedTuned), findsNothing);
      expect((await slice(tester)).containsKey('mixed_edits'), isFalse);
    });

    testWidgets('a mix the plate prints nothing with says so', (tester) async {
      await open(
        tester,
        mixes: const [
          MixedFilament(
            slotId: 5,
            components: [1, 2],
            ratios: [0.5, 0.5],
            usedInPlate: false,
          ),
        ],
      );
      expect(find.text(pl.sliceMixedUnused), findsOneWidget);
    });

    testWidgets('tuning a plain mix sends its shares and the colour Studio '
        'gives them', (tester) async {
      await open(tester, mixes: const [plain]);
      await tune(tester, 0);

      await setSlider(tester, 0, 50);
      // The label follows the slider.
      expect(find.text(pl.sliceMixedShare('Cyjan', 50)), findsOneWidget);
      await save(tester);

      expect(find.text(pl.sliceMixedTuned), findsOneWidget);
      final body = await slice(tester);
      final edit = (body['mixed_edits'] as List).single as Map;
      expect(edit['slot_id'], 5);
      expect(edit['ratios'], [0.5, 0.5]);
      expect(edit['color'], colorizer.mix([cyan, magenta], [0.5, 0.5]));
      expect(edit.containsKey('gradient_range'), isFalse);
    });

    testWidgets('Cancel throws the change away, Reset takes the mix back to '
        'the project\'s', (tester) async {
      await open(tester, mixes: const [plain]);
      await tune(tester, 0);
      await setSlider(tester, 0, 20);
      await tester.tap(byLogId('slice.mix_cancel'));
      await tester.pumpAndSettle();
      expect(find.text(pl.sliceMixedTuned), findsNothing);

      await tune(tester, 0);
      await setSlider(tester, 0, 20);
      await save(tester);
      expect(find.text(pl.sliceMixedTuned), findsOneWidget);

      await tune(tester, 0);
      await tester.tap(byLogId('slice.mix_reset'));
      await tester.pumpAndSettle();
      expect(find.text(pl.sliceMixedTuned), findsNothing);
      expect((await slice(tester)).containsKey('mixed_edits'), isFalse);
    });

    testWidgets('saving a sheet nothing was moved in keeps what was there', (
      tester,
    ) async {
      await open(tester, mixes: const [plain]);
      await tune(tester, 0);
      await setSlider(tester, 0, 40);
      await save(tester);

      await tune(tester, 0);
      await save(tester);

      final edit = ((await slice(tester))['mixed_edits'] as List).single as Map;
      expect(edit['ratios'], [0.4, 0.6]);
    });

    testWidgets('moved away and put back, the mix is not tuned: Save sends '
        'nothing and Reset is gone', (tester) async {
      await open(tester, mixes: const [plain]);
      await tune(tester, 0);
      await setSlider(tester, 0, 20);
      expect(byLogId('slice.mix_reset'), findsOneWidget);
      await setSlider(tester, 0, 70);
      expect(byLogId('slice.mix_reset'), findsNothing);
      await save(tester);

      expect(find.text(pl.sliceMixedTuned), findsNothing);
      expect((await slice(tester)).containsKey('mixed_edits'), isFalse);
    });

    testWidgets('put back to the project\'s shares, a tuned mix loses its '
        'edit on Save', (tester) async {
      await open(tester, mixes: const [plain]);
      await tune(tester, 0);
      await setSlider(tester, 0, 20);
      await save(tester);
      expect(find.text(pl.sliceMixedTuned), findsOneWidget);

      await tune(tester, 0);
      await setSlider(tester, 0, 70);
      await save(tester);

      expect(find.text(pl.sliceMixedTuned), findsNothing);
      expect((await slice(tester)).containsKey('mixed_edits'), isFalse);
    });

    testWidgets('a share never goes below 1%, whatever the slider says', (
      tester,
    ) async {
      await open(tester, mixes: const [plain]);
      await tune(tester, 0);
      await setSlider(tester, 0, 1);
      await save(tester);

      final edit = ((await slice(tester))['mixed_edits'] as List).single as Map;
      expect(edit['ratios'], [0.01, 0.99]);
    });

    testWidgets('a gradient is tuned by its two ends and sent as a range', (
      tester,
    ) async {
      await open(tester, mixes: const [fade]);
      await tune(tester, 0);
      expect(find.byType(Slider), findsNWidgets(2));

      await setSlider(tester, 0, 80);
      await setSlider(tester, 1, 20);
      await save(tester);

      final edit = ((await slice(tester))['mixed_edits'] as List).single as Map;
      expect(edit['slot_id'], 7);
      expect(edit['gradient_range'], [0.8, 0.2]);
      expect(edit.containsKey('ratios'), isFalse);
    });

    testWidgets('three components: a slider each but the last, which takes the '
        'rest', (tester) async {
      await open(
        tester,
        mixes: const [
          MixedFilament(
            slotId: 6,
            components: [1, 2, 3],
            color: '#8C8C78',
            ratios: [0.4, 0.3, 0.3],
          ),
        ],
      );
      await tune(tester, 0);
      expect(find.byType(Slider), findsNWidgets(2));

      await setSlider(tester, 0, 60);
      await save(tester);

      final edit = ((await slice(tester))['mixed_edits'] as List).single as Map;
      final ratios = (edit['ratios'] as List).cast<double>();
      expect(ratios, [0.6, 0.3, 0.1]);
      expect(ratios.reduce((a, b) => a + b), closeTo(1, 1e-9));
    });

    testWidgets('three components: a finger past what the other shares leave '
        'is held at the most they allow', (tester) async {
      await open(
        tester,
        mixes: const [
          MixedFilament(
            slotId: 6,
            components: [1, 2, 3],
            color: '#8C8C78',
            ratios: [0.4, 0.3, 0.3],
          ),
        ],
      );
      await tune(tester, 0);
      final slider = find.byType(Slider).first;
      final box = tester.getRect(slider);
      double x(double fraction) => box.left + 24 + (box.width - 48) * fraction;

      final gesture = await tester.startGesture(Offset(x(0.4), box.center.dy));
      await gesture.moveTo(Offset(x(0.95), box.center.dy));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      // The others keep 1% and 30%, so the first takes 69% at most: the label
      // says so, and so does the thumb, not the finger.
      expect(find.textContaining('69%'), findsWidgets);
      expect(tester.widget<Slider>(slider).value, 69);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.widget<Slider>(slider).value, 69);
    });

    testWidgets('a picked spool in another colour resends the mix in the '
        'colour it will print', (tester) async {
      await open(
        tester,
        mixes: const [plain],
        owned: const [
          (name: 'Bambu PLA Basic', material: 'PLA', color: 'FF0000FF'),
        ],
      );

      final edit = ((await slice(tester))['mixed_edits'] as List).single as Map;
      expect(edit['slot_id'], 5);
      // The project's own shares, in the colours now picked.
      expect(edit['ratios'], [0.7, 0.3]);
      expect(edit['color'], colorizer.mix(['#FF0000', '#FF0000'], [0.7, 0.3]));
    });

    testWidgets('the file\'s own settings: a recolour changes nothing, and '
        'the notes about process settings are not made', (tester) async {
      await open(
        tester,
        mixes: const [fade],
        owned: const [
          (name: 'Bambu PLA Basic', material: 'PLA', color: 'FF0000FF'),
        ],
        embedded: const EmbeddedSettings(
          printer: 'Bambu Lab X2D',
          process: '0.20 mm Standard',
          serverSupportsAsDesigned: true,
        ),
      );
      await tester.tap(byLogId('slice.as_designed'));
      await tester.pumpAndSettle();

      expect(find.text(pl.sliceMixedSublayerOff), findsNothing);
      expect((await slice(tester)).containsKey('mixed_edits'), isFalse);
    });

    testWidgets('a gradient with the sublayer off says so, and Turn it on '
        'sets the process option', (tester) async {
      await open(tester, mixes: const [fade]);

      expect(find.text(pl.sliceMixedSublayerOff), findsOneWidget);
      await tester.ensureVisible(byLogId('slice.mix_sublayer_on'));
      await tester.tap(byLogId('slice.mix_sublayer_on'));
      await tester.pumpAndSettle();

      expect(find.text(pl.sliceMixedSublayerOff), findsNothing);
      final body = await slice(tester);
      expect(
        (body['process_overrides'] as Map)['enable_mixed_color_sublayer'],
        '1',
      );
    });

    testWidgets('without the process schema the note stays, with no button '
        'that would change nothing', (tester) async {
      await open(tester, mixes: const [fade], schemaMissing: true);

      expect(find.text(pl.sliceMixedSublayerOff), findsOneWidget);
      expect(byLogId('slice.mix_sublayer_on'), findsNothing);
    });

    testWidgets(
      'a process preset still loading forgets an earlier "Turn it on", '
      'as no override would go out',
      (tester) async {
        final held = Completer<PresetValues>();
        await open(
          tester,
          mixes: const [fade],
          presets: const UnifiedPresets(
            printers: [
              SlicerPreset(source: 'local', id: '1', name: 'Bambu Lab X2D'),
            ],
            processes: [
              SlicerPreset(source: 'local', id: '12', name: '0.20 mm Standard'),
              SlicerPreset(source: 'local', id: '13', name: '0.28 mm Draft'),
            ],
            filaments: [
              SlicerPreset(source: 'local', id: '30', name: 'Bambu PLA Basic'),
            ],
          ),
          presetValuesFor: (id) => id == '13'
              ? held.future
              : Future.value(const PresetValues(resolved: true, reason: 'ok')),
        );
        await tester.ensureVisible(byLogId('slice.mix_sublayer_on'));
        await tester.tap(byLogId('slice.mix_sublayer_on'));
        await tester.pumpAndSettle();
        expect(find.text(pl.sliceMixedSublayerOff), findsNothing);

        await tester.tap(find.text('0.20 mm Standard').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('0.28 mm Draft'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text(pl.sliceMixedSublayerOff), findsOneWidget);
        expect(byLogId('slice.mix_sublayer_on'), findsNothing);

        // Its values arrive, and what was turned on counts again.
        held.complete(const PresetValues(resolved: true, reason: 'ok'));
        await tester.pumpAndSettle();
        expect(find.text(pl.sliceMixedSublayerOff), findsNothing);
        expect(
          ((await slice(tester))['process_overrides']
              as Map)['enable_mixed_color_sublayer'],
          '1',
        );
      },
    );

    testWidgets('no sublayer note when the preset has it on, or no gradient '
        'is printed', (tester) async {
      await open(
        tester,
        mixes: const [fade],
        presetValues: const PresetValues(
          resolved: true,
          values: {'enable_mixed_color_sublayer': true},
        ),
      );
      expect(find.text(pl.sliceMixedSublayerOff), findsNothing);
    });

    testWidgets('a plain mix needs no sublayer', (tester) async {
      await open(tester, mixes: const [plain]);
      expect(find.text(pl.sliceMixedSublayerOff), findsNothing);
    });

    testWidgets('a project with variable layer height is told the sublayer '
        'does not mix well with it', (tester) async {
      await open(
        tester,
        mixes: const [fade],
        variableLayerHeight: true,
        presetValues: const PresetValues(
          resolved: true,
          values: {'enable_mixed_color_sublayer': true},
        ),
      );
      expect(find.text(pl.sliceMixedVariableLayer), findsOneWidget);
    });

    testWidgets(
      'the file\'s own settings: no claim about layer height either',
      (tester) async {
        await open(
          tester,
          mixes: const [fade],
          variableLayerHeight: true,
          presetValues: const PresetValues(
            resolved: true,
            values: {'enable_mixed_color_sublayer': true},
          ),
          embedded: const EmbeddedSettings(
            printer: 'Bambu Lab X2D',
            process: '0.20 mm Standard',
            serverSupportsAsDesigned: true,
          ),
        );
        expect(find.text(pl.sliceMixedVariableLayer), findsOneWidget);

        await tester.tap(byLogId('slice.as_designed'));
        await tester.pumpAndSettle();
        expect(find.text(pl.sliceMixedVariableLayer), findsNothing);
      },
    );

    testWidgets('OrcaSlicer: the rows are for reading, and Slice waits', (
      tester,
    ) async {
      await open(tester, slicer: 'orcaslicer');

      expect(find.text(pl.sliceMixedOrca), findsOneWidget);
      expect(find.text(pl.sliceMixedSublayerOff), findsNothing);
      expect(rows(), findsNWidgets(2));
      await tester.ensureVisible(rows().first);
      await tester.tap(rows().first, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(byLogId('sheet.slice_mix'), findsNothing);
      expect(buttonAt(tester, 'slice.submit').onPressed, isNull);
    });

    testWidgets('a file that has mixes on another plate is refused by Orca '
        'too', (tester) async {
      await open(
        tester,
        mixes: const [],
        slicer: 'orcaslicer',
        plates: const PlateList(hasMixedFilaments: true),
      );
      // No row to show, but the project has a mix and the slicer cannot: the
      // note says why Slice is off.
      expect(rows(), findsNothing);
      expect(find.text(pl.sliceMixedOrca), findsOneWidget);
      expect(buttonAt(tester, 'slice.submit').onPressed, isNull);
    });

    group('with two plates', () {
      const other = MixedFilament(
        slotId: 9,
        components: [1, 2],
        color: '#112233',
        ratios: [0.5, 0.5],
      );
      final plates = PlateList(
        plates: [
          const PlateInfo(index: 1, name: 'Base', mixedFilaments: [plain]),
          const PlateInfo(index: 2, name: 'Lid', mixedFilaments: [other]),
        ],
      );

      testWidgets('slicing every plate lists the mixes of all of them', (
        tester,
      ) async {
        await open(
          tester,
          mixes: const [plain],
          plates: plates,
          byPlate: const {
            1: MixedPlan(mixes: [plain]),
            2: MixedPlan(mixes: [other]),
          },
        );
        expect(rows(), findsNWidgets(1));

        await tester.ensureVisible(byLogId('slice.all_plates'));
        await tester.tap(byLogId('slice.all_plates'));
        await tester.pumpAndSettle();

        expect(rows(), findsNWidgets(2));
      });

      testWidgets('a mix another plate prints is not "not on this plate" when '
          'every plate is sliced', (tester) async {
        const elsewhere = MixedFilament(
          slotId: 9,
          components: [1, 2],
          color: '#112233',
          ratios: [0.5, 0.5],
          usedInPlate: false,
        );
        await open(
          tester,
          mixes: const [plain, elsewhere],
          plates: const PlateList(
            plates: [
              PlateInfo(index: 1, name: 'Base', mixedFilaments: [plain]),
              PlateInfo(
                index: 2,
                name: 'Lid',
                mixedFilaments: [
                  MixedFilament(
                    slotId: 9,
                    components: [1, 2],
                    ratios: [0.5, 0.5],
                  ),
                ],
              ),
            ],
          ),
        );
        expect(find.text(pl.sliceMixedUnused), findsOneWidget);

        await tester.ensureVisible(byLogId('slice.all_plates'));
        await tester.tap(byLogId('slice.all_plates'));
        await tester.pumpAndSettle();

        expect(find.text(pl.sliceMixedUnused), findsNothing);
      });

      testWidgets('another plate starts its mixes over', (tester) async {
        await open(
          tester,
          mixes: const [plain],
          plates: plates,
          byPlate: const {
            1: MixedPlan(mixes: [plain]),
            2: MixedPlan(mixes: [other]),
          },
        );
        await tune(tester, 0);
        await setSlider(tester, 0, 20);
        await save(tester);
        expect(find.text(pl.sliceMixedTuned), findsOneWidget);

        await tester.tap(byLogId('slice.plate'));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Lid'));
        await tester.pumpAndSettle();
        await tester.tap(byLogId('slice.plate'));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Base'));
        await tester.pumpAndSettle();

        expect(find.text(pl.sliceMixedTuned), findsNothing);
        expect((await slice(tester)).containsKey('mixed_edits'), isFalse);
      });
    });

    for (final scale in testTextScales) {
      testWidgets('the section and its sheet fit at ${scale * 100}% text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await open(
          tester,
          mixes: const [
            plain,
            fade,
            MixedFilament(
              slotId: 6,
              components: [1, 2, 3],
              color: '#8C8C78',
              ratios: [0.4, 0.3, 0.3],
            ),
          ],
        );
        await tune(tester, 2);
        // With a change made, Reset joins the preview on the same line.
        await setSlider(tester, 0, 60);

        expect(tester.takeException(), isNull);
        expect(byLogId('slice.mix_save'), findsOneWidget);
        expect(byLogId('slice.mix_reset'), findsOneWidget);
      });
    }
  });

  group('filament settings per slot (#3878)', () {
    const reqs = [
      FilamentRequirement(slotId: 1, type: 'PLA', color: '#FFFFFF'),
      FilamentRequirement(slotId: 2, type: 'PETG', color: '#E4572E'),
      FilamentRequirement(
        slotId: 3,
        type: 'PLA',
        color: '#3B82F6',
        usedInPlate: false,
      ),
    ];
    const withFile = PlateList(
      answered: true,
      designFilamentSettings: [
        {},
        {
          nozzleTemperatureKey: '245',
          nozzleTemperatureFirstLayerKey: '250',
          flowRatioKey: '0.95',
        },
        {},
      ],
    );
    const two = PlateList(
      answered: true,
      designFilamentSettings: [
        {},
        {nozzleTemperatureKey: '245'},
        {},
      ],
      plates: [
        PlateInfo(index: 1, name: 'Base'),
        PlateInfo(index: 2, name: 'Lid'),
      ],
    );

    Future<void> open(
      WidgetTester tester, {
      bool gate = true,
      PlateList plates = withFile,
      EmbeddedSettings embedded = EmbeddedSettings.none,
      Map<String, dynamic> preset = const {},
    }) async {
      await openSheet(
        tester,
        requirements: reqs,
        plates: plates,
        embedded: embedded,
        filamentSettings: gate,
        presetValues: PresetValues(
          resolved: true,
          reason: 'ok',
          values: preset,
        ),
      );
      useLogicalWindow(tester, const Size(390, 2600));
      await tester.pumpAndSettle();
    }

    Finder buttons() => byLogId('slice.slot_settings');
    Finder field(int i) => find.descendant(
      of: byLogId('slice.filament_setting').at(i),
      matching: find.byType(EditableText),
    );
    Finder save() => find.descendant(
      of: byLogId('slice.filament_settings_save'),
      matching: find.byType(FilledButton),
    );

    Future<void> openSlot(WidgetTester tester, int row) async {
      await tester.tap(buttons().at(row));
      await tester.pumpAndSettle();
    }

    Future<void> type(WidgetTester tester, int i, String text) async {
      await tester.enterText(field(i), text);
      await tester.pump();
    }

    Future<void> saveSheet(WidgetTester tester) async {
      await tester.tap(byLogId('slice.filament_settings_save'));
      await tester.pumpAndSettle();
    }

    testWidgets('without the server feature there is no button and no key', (
      tester,
    ) async {
      await open(tester, gate: false);

      expect(buttons(), findsNothing);
      final body = await slice(tester);
      expect(body.containsKey('filament_setting_overrides'), isFalse);
      expect(body.containsKey('design_filament_setting_keys'), isFalse);
    });

    testWidgets('each slot the plate prints has a button, the one it does not '
        'has none', (tester) async {
      await open(tester);

      expect(buttons(), findsNWidgets(2));
      expect(byLogId('slice.slot'), findsNWidgets(5));
    });

    testWidgets('a filament the plate skips is used all the same when a process '
        'setting prints with it, and is then offered and sent', (tester) async {
      // Supports on, printed in the third filament, which the plate does not use.
      await open(
        tester,
        preset: const {'enable_support': '1', 'support_filament': '3'},
      );

      expect(buttons(), findsNWidgets(3));
      expect(find.text(pl.sliceFilamentUnused), findsNothing);
      await openSlot(tester, 2);
      await type(tester, 0, '230');
      await saveSheet(tester);
      expect((await slice(tester))['filament_setting_overrides'], [
        {},
        {},
        {nozzleTemperatureKey: '230'},
      ]);
    });

    testWidgets('with supports off the same filament is skipped again', (
      tester,
    ) async {
      await open(
        tester,
        preset: const {'enable_support': '0', 'support_filament': '3'},
      );

      expect(buttons(), findsNWidgets(2));
      expect(find.text(pl.sliceFilamentUnused), findsOneWidget);
    });

    testWidgets('a region filament counts without supports', (tester) async {
      await open(tester, preset: const {'outer_wall_filament_id': 3});

      expect(buttons(), findsNWidgets(3));
    });

    testWidgets('with the keyboard up in a short window the sheet fits and '
        'Save is still reachable', (tester) async {
      // The sheet alone, as the form behind it has nowhere to go in a window
      // this short either.
      SlotFilamentSettings? saved;
      await pumpPhone(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async => saved = await showFilamentSettingsSheet(
                  context,
                  slotLabel: 'Filament 2',
                  presetName: 'Bambu PLA Basic',
                  initial: const SlotFilamentSettings(),
                  fileValues: const {nozzleTemperatureKey: '245'},
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      useLogicalWindow(tester, const Size(800, 390));
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await tester.enterText(field(0), '250');
      await tester.pump();
      await tester.ensureVisible(byLogId('slice.filament_settings_save'));
      await saveSheet(tester);
      expect(saved?.typed, {nozzleTemperatureKey: '250'});
    });

    testWidgets('an untouched form sends nothing new', (tester) async {
      await open(tester);

      final body = await slice(tester);
      expect(body.containsKey('filament_setting_overrides'), isFalse);
      expect(body.containsKey('design_filament_setting_keys'), isFalse);
    });

    testWidgets('the row still picks the preset, only the button opens the '
        'settings', (tester) async {
      await open(tester);

      await tester.tap(find.text(pl.sliceFilamentNumbered('2')));
      await tester.pumpAndSettle();
      expect(byLogId('sheet.slice_filament_settings'), findsNothing);
      expect(find.byType(BottomSheet), findsOneWidget, reason: 'the presets');
      await tester.tapAt(const Offset(195, 20));
      await tester.pumpAndSettle();

      await openSlot(tester, 1);
      expect(byLogId('sheet.slice_filament_settings'), findsOneWidget);
      expect(
        find.text(pl.sliceFilamentSettingsTitle(pl.sliceFilamentNumbered('2'))),
        findsOneWidget,
      );
    });

    testWidgets('a typed value is sent for its slot as text, and the row says '
        'how many were set', (tester) async {
      await open(tester);
      await openSlot(tester, 1);
      await type(tester, 0, ' 260 ');
      await saveSheet(tester);

      expect(find.text(pl.sliceProcessSettingsChanged(1)), findsOneWidget);
      final body = await slice(tester);
      expect(body['filament_setting_overrides'], [
        {},
        {nozzleTemperatureKey: '260'},
      ]);
      expect(body.containsKey('design_filament_setting_keys'), isFalse);
    });

    testWidgets('all five settings are sent in the server\'s own keys', (
      tester,
    ) async {
      await open(tester);
      await openSlot(tester, 0);
      for (final (i, v) in ['250', '255', '0.98', '1.5', '14'].indexed) {
        await type(tester, i, v);
      }
      await saveSheet(tester);

      expect((await slice(tester))['filament_setting_overrides'], [
        {
          nozzleTemperatureKey: '250',
          nozzleTemperatureFirstLayerKey: '255',
          flowRatioKey: '0.98',
          retractionLengthKey: '1.5',
          maxVolumetricSpeedKey: '14',
        },
      ]);
    });

    testWidgets('ticking the file\'s values sends only their names', (
      tester,
    ) async {
      await open(tester);
      await openSlot(tester, 1);
      await tester.tap(byLogId('slice.filament_settings_use_file'));
      await tester.pump();
      await saveSheet(tester);

      expect(find.text(pl.sliceProcessSettingsChanged(3)), findsOneWidget);
      final body = await slice(tester);
      expect(body['design_filament_setting_keys'], [
        [],
        [nozzleTemperatureKey, nozzleTemperatureFirstLayerKey, flowRatioKey],
      ]);
      expect(body.containsKey('filament_setting_overrides'), isFalse);
    });

    testWidgets('one file value can be taken alone, and a typed value beside '
        'it is sent too', (tester) async {
      await open(tester);
      await openSlot(tester, 1);
      await tester.tap(byLogId('slice.filament_setting_file').at(2));
      await tester.pump();
      await type(tester, 2, '0.97');
      await saveSheet(tester);

      final body = await slice(tester);
      expect(body['design_filament_setting_keys'], [
        [],
        [flowRatioKey],
      ]);
      expect(body['filament_setting_overrides'], [
        {},
        {flowRatioKey: '0.97'},
      ]);
    });

    testWidgets('the master tick takes every file value, and ticked again '
        'none; one taken by hand makes the next tap take the rest', (
      tester,
    ) async {
      await open(tester);
      await openSlot(tester, 1);
      Checkbox master() => tester.widget<Checkbox>(
        find.descendant(
          of: byLogId('slice.filament_settings_use_file'),
          matching: find.byType(Checkbox),
        ),
      );

      await tester.tap(byLogId('slice.filament_settings_use_file'));
      await tester.pump();
      expect(master().value, isTrue);
      await tester.tap(byLogId('slice.filament_settings_use_file'));
      await tester.pump();
      expect(master().value, isFalse);

      await tester.tap(byLogId('slice.filament_setting_file').first);
      await tester.pump();
      expect(master().value, isNull, reason: 'one of three is the dash');
      await tester.tap(byLogId('slice.filament_settings_use_file'));
      await tester.pump();
      expect(master().value, isTrue);
      await tester.tap(byLogId('slice.filament_settings_use_file'));
      await tester.pump();
      await saveSheet(tester);

      expect(find.text(pl.sliceProcessSettingsChanged(3)), findsNothing);
      expect(
        (await slice(tester)).containsKey('design_filament_setting_keys'),
        isFalse,
      );
    });

    testWidgets('a slot the file changed nothing in offers no file values', (
      tester,
    ) async {
      await open(tester);
      await openSlot(tester, 0);

      expect(byLogId('slice.filament_settings_use_file'), findsNothing);
      expect(byLogId('slice.filament_setting_file'), findsNothing);
    });

    testWidgets('the file\'s value is shown while ticked, and the field stays '
        'editable', (tester) async {
      await open(tester);
      await openSlot(tester, 1);

      expect(
        find.text(pl.sliceFilamentSettingsFileValue('245 °C')),
        findsOneWidget,
      );
      expect(
        find.text(pl.sliceFilamentSettingsFileValue('0.95')),
        findsOneWidget,
      );
      await tester.tap(byLogId('slice.filament_setting_file').first);
      await tester.pump();
      // The empty field now shows the file's value where it showed the preset's.
      expect(find.text('245'), findsOneWidget);
    });

    group('what the server would refuse is said before it is sent', () {
      for (final c in <(int, String, String Function())>[
        (0, '400', () => pl.sliceFilamentSettingsRange('165', '360')),
        (0, '164', () => pl.sliceFilamentSettingsRange('165', '360')),
        (1, '250.5', () => pl.sliceFilamentSettingsNotWhole),
        (2, '0', () => pl.sliceFilamentSettingsRangeAbove('0', '2')),
        (2, '2.1', () => pl.sliceFilamentSettingsRangeAbove('0', '2')),
        (3, '21', () => pl.sliceFilamentSettingsRange('0', '20')),
        (4, '0', () => pl.sliceFilamentSettingsRangeAbove('0', '200')),
        (4, 'abc', () => pl.sliceFilamentSettingsNotNumber),
        (0, '0x10', () => pl.sliceFilamentSettingsNotNumber),
      ]) {
        testWidgets('field ${c.$1}: "${c.$2}"', (tester) async {
          await open(tester);
          await openSlot(tester, 0);
          await type(tester, c.$1, c.$2);

          expect(find.text(c.$3()), findsOneWidget);
          expect(tester.widget<FilledButton>(save()).onPressed, isNull);

          // Put right, it saves again.
          await type(tester, c.$1, '');
          expect(tester.widget<FilledButton>(save()).onPressed, isNotNull);
        });
      }

      testWidgets('the ends of every range are fine', (tester) async {
        await open(tester);
        await openSlot(tester, 0);
        for (final (i, v) in ['165', '360', '2', '0', '200'].indexed) {
          await type(tester, i, v);
        }
        expect(tester.widget<FilledButton>(save()).onPressed, isNotNull);
      });

      testWidgets('one wrong field holds back the others\' save', (
        tester,
      ) async {
        await open(tester);
        await openSlot(tester, 0);
        await type(tester, 0, '250');
        await type(tester, 2, 'x');

        expect(tester.widget<FilledButton>(save()).onPressed, isNull);
      });
    });

    testWidgets('a comma is read as the decimal point', (tester) async {
      await open(tester);
      await openSlot(tester, 0);
      await type(tester, 2, '0,97');
      expect(tester.widget<EditableText>(field(2)).controller.text, '0.97');
      await saveSheet(tester);

      expect((await slice(tester))['filament_setting_overrides'], [
        {flowRatioKey: '0.97'},
      ]);
    });

    testWidgets('Cancel keeps what was there, and so does a dismissed sheet', (
      tester,
    ) async {
      await open(tester);
      await openSlot(tester, 0);
      await type(tester, 0, '250');
      await saveSheet(tester);

      await openSlot(tester, 0);
      await type(tester, 0, '300');
      await tester.tap(byLogId('slice.filament_settings_cancel'));
      await tester.pumpAndSettle();
      await openSlot(tester, 0);
      expect(tester.widget<EditableText>(field(0)).controller.text, '250');
      await type(tester, 0, '320');
      await tester.tapAt(const Offset(195, 20));
      await tester.pumpAndSettle();

      expect((await slice(tester))['filament_setting_overrides'], [
        {nozzleTemperatureKey: '250'},
      ]);
    });

    testWidgets('Reset empties the sheet, and saving it takes the slot back to '
        'its preset', (tester) async {
      await open(tester);
      await openSlot(tester, 1);
      await tester.tap(byLogId('slice.filament_settings_use_file'));
      await type(tester, 3, '2');
      await saveSheet(tester);
      expect(find.text(pl.sliceProcessSettingsChanged(4)), findsOneWidget);

      await openSlot(tester, 1);
      await tester.tap(byLogId('slice.filament_settings_reset'));
      await tester.pump();
      expect(tester.widget<EditableText>(field(3)).controller.text, '');
      await saveSheet(tester);

      expect(
        find.textContaining(pl.sliceProcessSettingsChanged(0)),
        findsNothing,
      );
      final body = await slice(tester);
      expect(body.containsKey('filament_setting_overrides'), isFalse);
      expect(body.containsKey('design_filament_setting_keys'), isFalse);
    });

    testWidgets('a field has its own reset, which keeps the others', (
      tester,
    ) async {
      await open(tester);
      await openSlot(tester, 0);
      await type(tester, 0, '250');
      await type(tester, 2, '0.9');
      await tester.tap(byLogId('slice.filament_setting_reset').first);
      await tester.pump();
      expect(tester.widget<EditableText>(field(0)).controller.text, '');
      await saveSheet(tester);

      expect((await slice(tester))['filament_setting_overrides'], [
        {flowRatioKey: '0.9'},
      ]);
    });

    testWidgets('another plate has other slots, so the settings start over', (
      tester,
    ) async {
      await open(tester, plates: two);
      await openSlot(tester, 0);
      await type(tester, 0, '250');
      await saveSheet(tester);
      expect(find.text(pl.sliceProcessSettingsChanged(1)), findsOneWidget);

      await tester.tap(byLogId('slice.plate'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Lid'));
      await tester.pumpAndSettle();

      expect(find.text(pl.sliceProcessSettingsChanged(1)), findsNothing);
      final body = await slice(tester);
      expect(body.containsKey('filament_setting_overrides'), isFalse);
    });

    testWidgets('the file\'s own settings take no filament values', (
      tester,
    ) async {
      await open(
        tester,
        embedded: const EmbeddedSettings(
          printer: 'Bambu Lab X2D',
          process: '0.20 mm Standard',
          serverSupportsAsDesigned: true,
        ),
      );
      await openSlot(tester, 0);
      await type(tester, 0, '250');
      await saveSheet(tester);

      await tester.tap(find.text(pl.sliceAsDesigned));
      await tester.pumpAndSettle();
      expect(buttons(), findsNothing);
      final body = await slice(tester);
      expect(body['use_embedded_settings'], isTrue);
      expect(body.containsKey('filament_setting_overrides'), isFalse);
      expect(body.containsKey('design_filament_setting_keys'), isFalse);
    });

    for (final scale in testTextScales) {
      testWidgets('the row and its sheet fit at ${scale * 100}% text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await open(tester);
        await openSlot(tester, 1);
        await tester.tap(byLogId('slice.filament_settings_use_file'));
        await type(tester, 0, '400');

        expect(tester.takeException(), isNull);
        expect(byLogId('slice.filament_settings_save'), findsOneWidget);
        expect(byLogId('slice.filament_settings_cancel'), findsOneWidget);
        await tester.tap(byLogId('slice.filament_settings_cancel'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text(pl.sliceProcessSettingsChanged(0)), findsNothing);
      });
    }
  });

  group('DecimalPointInput', () {
    test('turns every comma into a point and leaves the rest', () {
      const formatter = DecimalPointInput();
      TextEditingValue apply(String text) => formatter.formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        ),
      );
      expect(apply('0,97').text, '0.97');
      expect(apply('1,2,3').text, '1.2.3');
      expect(apply('245').text, '245');
      expect(apply('0,97').selection.baseOffset, 4);
    });
  });
}
