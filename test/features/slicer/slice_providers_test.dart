import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/core/models/plate_list.dart';
import 'package:bambuddy_mobile/data/archive_repository.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'package:bambuddy_mobile/core/models/slicer_preset.dart';
import 'package:bambuddy_mobile/data/inventory_repository.dart';
import 'package:bambuddy_mobile/data/slicer_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:bambuddy_mobile/features/common/dash_async.dart';
import 'package:bambuddy_mobile/features/slicer/slice_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

/// Records what the preset-values provider actually asked for, so the family's
/// caching and the ref it puts on the wire are both observable.
class _CountingRepository extends SlicerRepository {
  _CountingRepository() : super(Dio());

  final asked = <(String, String)>[];

  @override
  Future<PresetValues?> presetValues(SlicerPreset preset) async {
    asked.add((preset.source, preset.id));
    return const PresetValues(resolved: true, reason: 'ok');
  }
}

class _MockInventory extends Mock implements InventoryRepository {}

class _PlatesRepository extends ArchiveRepository {
  _PlatesRepository(this.answer) : super(Dio());

  PlateList answer;

  @override
  Future<PlateList> plates(int archiveId) async => answer;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  ProviderContainer container({List<Override> overrides = const []}) {
    final c = ProviderContainer(retry: neverRetry, overrides: overrides);
    addTearDown(c.dispose);
    return c;
  }

  group('processSchemaProvider', () {
    test('loads the vendored metadata', () async {
      final c = container();
      final catalog = await c.read(processSchemaProvider.future);
      expect(catalog, isNotNull);
      expect(catalog!.schema, isNotEmpty);
      expect(catalog.tree, isNotEmpty);
    });
  });

  group('processSettingsAvailableProvider', () {
    Future<bool> available({
      required bool serverAccepts,
      bool assetsLoad = true,
    }) {
      final c = container(
        overrides: [
          processOverridesProvider.overrideWithValue(AsyncData(serverAccepts)),
          if (!assetsLoad)
            processSchemaProvider.overrideWith((ref) async => null),
        ],
      );
      return settledGate(c, processSettingsAvailableProvider);
    }

    test('needs the server to accept process_overrides', () async {
      expect(await available(serverAccepts: false), isFalse);
      expect(await available(serverAccepts: true), isTrue);
    });

    test('needs our own assets to have loaded', () async {
      // A broken asset is our build's problem, not the server's, and the two
      // fail independently — hence one gate rather than two checks in the sheet.
      expect(await available(serverAccepts: true, assetsLoad: false), isFalse);
    });

    test('an older server is not asked about the assets at all', () async {
      // Short-circuit: below 1.2.6 there is nothing to show regardless, and
      // decoding 156 KB to discover that would be wasted on every slice.
      var decoded = false;
      final c = container(
        overrides: [
          processOverridesProvider.overrideWithValue(const AsyncData(false)),
          processSchemaProvider.overrideWith((ref) async {
            decoded = true;
            return null;
          }),
        ],
      );
      expect(await settledGate(c, processSettingsAvailableProvider), isFalse);
      expect(decoded, isFalse);
    });

    test(
      'the schema starts decoding while the server is still asked',
      () async {
        // The slice screen watches this before its presets have loaded, so the
        // decode overlaps that wait instead of following it.
        var decoded = false;
        final c = container(
          overrides: [
            processOverridesProvider.overrideWithValue(const AsyncLoading()),
            processSchemaProvider.overrideWith((ref) async {
              decoded = true;
              return null;
            }),
          ],
        );
        c.listen(processSettingsAvailableProvider, (_, _) {});
        await pumpEventQueue();

        expect(decoded, isTrue);
      },
    );

    test('a server that could not be asked costs no decode either', () async {
      var decoded = false;
      final c = container(
        overrides: [
          processOverridesProvider.overrideWithValue(
            AsyncError(StateError('no profile'), StackTrace.empty),
          ),
          processSchemaProvider.overrideWith((ref) async {
            decoded = true;
            return null;
          }),
        ],
      );
      c.listen(processSettingsAvailableProvider, (_, _) {});
      await pumpEventQueue();

      expect(decoded, isFalse);
      expect(c.read(processSettingsAvailableProvider).hasError, isTrue);
    });

    test('a schema that failed to load reads as unavailable', () async {
      final c = container(
        overrides: [
          processOverridesProvider.overrideWithValue(const AsyncData(true)),
          processSchemaProvider.overrideWith(
            (ref) async => throw StateError('asset'),
          ),
        ],
      );
      c.listen(processSettingsAvailableProvider, (_, _) {});
      await pumpEventQueue();

      expect(c.read(processSettingsAvailableProvider).orFalse, isFalse);
      expect(c.read(processSettingsAvailableProvider).hasError, isTrue);
    });
  });

  group('presetValuesProvider', () {
    test('puts the preset source and id on the wire', () async {
      final repo = _CountingRepository();
      final c = container(
        overrides: [slicerRepositoryProvider.overrideWithValue(repo)],
      );

      await c.read(presetValuesProvider(('local', '12')).future);
      expect(repo.asked, [('local', '12')]);
    });

    test('the same preset is one read, a different one is another', () async {
      // The reason the family key is a record: SlicerPreset compares by
      // identity, so keying on it would refetch the same preset on every
      // rebuild of the sheet.
      final repo = _CountingRepository();
      final c = container(
        overrides: [slicerRepositoryProvider.overrideWithValue(repo)],
      );

      // Listening keeps the autoDispose family alive between reads, as a widget
      // watching it would.
      const first = ('local', '12');
      const same = ('local', '12');
      const other = ('cloud', '99');
      for (final key in [first, same, other]) {
        c.listen(presetValuesProvider(key), (_, _) {});
      }
      await c.read(presetValuesProvider(first).future);
      await c.read(presetValuesProvider(same).future);
      await c.read(presetValuesProvider(other).future);

      expect(repo.asked, [('local', '12'), ('cloud', '99')]);
    });
  });

  group('ownedFilamentsProvider', () {
    Spool spool(int id, {String? preset, String? rgba}) =>
        Spool(id: id, material: 'PLA', rgba: rgba, slicerFilamentName: preset);

    Future<List<OwnedFilament>> owned(List<Spool> shelf) {
      final repo = _MockInventory();
      when(() => repo.fetchSpools()).thenAnswer((_) async => shelf);
      return container(
        overrides: [inventoryRepositoryProvider.overrideWithValue(repo)],
      ).read(ownedFilamentsProvider.future);
    }

    test(
      'a shelf of one filament in many colours keeps every colour',
      () async {
        // One preset covers every spool of that filament, so collapsing on the
        // name alone kept an arbitrary colour and threw the rest away — and the
        // auto-pick can only match a colour that survived this far.
        final shelf = await owned([
          spool(1, preset: 'Bambu PLA Basic', rgba: 'FF0000FF'),
          spool(2, preset: 'Bambu PLA Basic', rgba: '00FF00FF'),
          spool(3, preset: 'Bambu PLA Basic', rgba: '0000FFFF'),
        ]);

        expect(shelf, hasLength(3));
        expect(
          shelf.map((f) => f.color),
          containsAll(['FF0000FF', '00FF00FF', '0000FFFF']),
        );
      },
    );

    test('two spools of the same filament and colour are one entry', () async {
      final shelf = await owned([
        spool(1, preset: 'Bambu PLA Basic', rgba: 'FF0000FF'),
        spool(2, preset: 'Bambu PLA Basic', rgba: 'FF0000FF'),
      ]);

      expect(shelf, hasLength(1));
    });

    test('a spool with no preset mapping is not an owned filament', () async {
      // Spoolman carries no slicer mapping at all, and the modal then falls
      // back to printer compatibility rather than showing a nameless row.
      final shelf = await owned([
        spool(1),
        spool(2, preset: '   '),
        spool(3, preset: 'Bambu PLA Basic'),
      ]);

      expect(shelf.map((f) => f.name), ['Bambu PLA Basic']);
    });
  });

  group('plateListProvider tells the filament settings latch what it saw', () {
    // A server that has the feature sends the key on every answer, an empty list
    // included; one that has not leaves it out. A failed read says nothing.
    Future<bool?> observed(PlateList answer) async {
      final slicer = SlicerRepository(Dio());
      final c = container(
        overrides: [
          slicerRepositoryProvider.overrideWithValue(slicer),
          archiveRepositoryProvider.overrideWithValue(
            _PlatesRepository(answer),
          ),
        ],
      );
      await c.read(plateListProvider((true, 5)).future);
      return slicer.filamentSettingsCapability.observedAnswer;
    }

    test('the key, even an empty list, opens it', () async {
      expect(
        await observed(
          PlateList.fromJson({'design_filament_setting_overrides': const []}),
        ),
        isTrue,
      );
    });

    test('an answer without the key closes it', () async {
      expect(await observed(PlateList.fromJson({'plates': const []})), isFalse);
    });

    test('a failed read settles nothing', () async {
      expect(await observed(PlateList.none), isNull);
    });

    test('the library route is watched the same way', () async {
      final slicer = SlicerRepository(Dio());
      final c = container(
        overrides: [
          slicerRepositoryProvider.overrideWithValue(slicer),
          libraryRepositoryProvider.overrideWithValue(
            _LibraryPlates(
              PlateList.fromJson({
                'design_filament_setting_overrides': const [],
              }),
            ),
          ),
        ],
      );
      await c.read(plateListProvider((false, 7)).future);
      expect(slicer.filamentSettingsCapability.observedAnswer, isTrue);
    });
  });
}

class _LibraryPlates extends LibraryRepository {
  _LibraryPlates(this.answer) : super(Dio());

  final PlateList answer;

  @override
  Future<PlateList> plates(int fileId) async => answer;
}
