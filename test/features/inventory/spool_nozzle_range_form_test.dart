import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/core/models/slicer_preset.dart';
import 'package:bambuddy_mobile/core/models/supplier.dart';
import 'package:bambuddy_mobile/data/inventory_repository.dart';
import 'package:bambuddy_mobile/data/inventory_source.dart';
import 'package:bambuddy_mobile/features/dashboard/ams_slot_config_providers.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_providers.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_screen.dart';
import 'package:bambuddy_mobile/features/slicer/slice_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';
import 'fake_suppliers.dart';

/// The nozzle temperature range of the spool form (#3769), with the real
/// notifier and repository, so what is recorded is what leaves the phone.
const _rangePath = '/api/v1/inventory/preset-nozzle-range';

const _presets = [
  SlicerPreset(
    source: 'standard',
    id: 'GFA00',
    name: 'Bambu PLA Basic',
    filamentType: 'PLA',
  ),
  SlicerPreset(
    source: 'standard',
    id: 'GFA01',
    name: 'Bambu PLA Matte',
    filamentType: 'PLA',
  ),
  SlicerPreset(
    source: 'standard',
    id: 'GFX99',
    name: 'No range at all',
    filamentType: 'PLA',
  ),
];

const _ranges = <String, Map<String, int?>>{
  'GFA00': {'nozzle_temp_min': 190, 'nozzle_temp_max': 230},
  'GFA01': {'nozzle_temp_min': 220, 'nozzle_temp_max': 260},
};

ResponseBody _json(Object? body, [int status = 200]) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

Spool _spool({int? min, int? max}) => Spool(
  id: 3,
  material: 'PLA',
  nozzleTempMin: min,
  nozzleTempMax: max,
  suppliers: const [],
);

void main() {
  late ScriptedAdapter server;

  Future<void> openForm(
    WidgetTester tester, {
    Spool? existing,
    Spool? copyOf,
    bool oldServer = false,
    Completer<void>? holdPla,
    InventoryBackend backend = InventoryBackend.native,
    double textScale = 1,
    FakeSuppliers? suppliers,
  }) async {
    usePhoneWindow(tester, dp: 2600);
    server = ScriptedAdapter((o) {
      if (o.path == _rangePath) {
        if (oldServer) return _json({'detail': 'Not Found'}, 404);
        final preset = '${o.queryParameters['slicer_filament']}';
        final answer =
            _ranges[preset] ??
            {'nozzle_temp_min': null, 'nozzle_temp_max': null};
        if (preset == 'GFA00' && holdPla != null) {
          return ResponseBody(
            Stream.fromFuture(
              holdPla.future.then(
                (_) => Uint8List.fromList(utf8.encode(jsonEncode(answer))),
              ),
            ),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        return _json(answer);
      }
      if (o.method == 'GET') return _json(const <Object>[]);
      // As the routes answer: the spool as this write left it.
      return _json({'id': 3, ...o.data as Map<String, dynamic>});
    });
    final dio = testDio()..httpClientAdapter = server;
    final repo = InventoryRepository(
      backend == InventoryBackend.native
          ? NativeInventorySource(dio)
          : SpoolmanInventorySource(dio),
    );
    await pumpPhone(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () =>
                openSpoolForm(context, existing: existing, copyOf: copyOf),
            child: const Text('open'),
          ),
        ),
      ),
      builder: textScaled(textScale),
      overrides: [
        inventoryProvider.overrideWith(
          () => FixedInventory(InventoryState(spools: [])),
        ),
        inventoryRepositoryProvider.overrideWithValue(repo),
        inventoryBackendOverride(backend),
        noServerProfileOverride,
        presetOverridesSupportedProvider.overrideWithValue(
          const AsyncData(false),
        ),
        slicerPresetsProvider.overrideWith(
          (_) async => const UnifiedPresets(
            printers: [],
            processes: [],
            filaments: _presets,
          ),
        ),
        printerModelRegistryProvider.overrideWith((_) async => const {}),
        if (suppliers != null)
          suppliersRepositoryProvider.overrideWithValue(suppliers),
      ],
    );
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  Finder min() => find.descendant(
    of: byLogId('spool_form.nozzle_min'),
    matching: find.byType(TextField),
  );
  Finder max() => find.descendant(
    of: byLogId('spool_form.nozzle_max'),
    matching: find.byType(TextField),
  );
  String text(WidgetTester tester, Finder f) =>
      tester.widget<TextField>(f).controller!.text;
  (String, String) shown(WidgetTester tester) =>
      (text(tester, min()), text(tester, max()));

  Future<void> pickPreset(WidgetTester tester, String name) async {
    await tester.tap(byLogId('spool_form.preset'));
    await settle(tester);
    await tester.tap(find.text(name).last);
    await settle(tester);
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(byLogId('spool_form.save'));
    await settle(tester);
  }

  Map<String, dynamic> sent() =>
      writesOf(server.requests).single.body! as Map<String, dynamic>;
  bool sentRange() => sent().keys.any((k) => k.startsWith('nozzle_temp'));
  int lookups() => server.requests.where((r) => r.path == _rangePath).length;

  group('filled from the preset', () {
    testWidgets('a new spool gets the picked preset\'s range and sends it', (
      tester,
    ) async {
      await openForm(tester);
      await pickPreset(tester, 'Bambu PLA Basic');

      expect(shown(tester), ('190', '230'));
      expect(find.text(pl.inventoryNozzleFromPreset), findsOneWidget);
      await save(tester);

      expectSentAsRecorded(
        'spool_nozzle_from_preset',
        writesOf(server.requests),
      );
    });

    testWidgets('another preset replaces it, one without a range empties it', (
      tester,
    ) async {
      await openForm(tester);
      await pickPreset(tester, 'Bambu PLA Basic');
      await pickPreset(tester, 'Bambu PLA Matte');
      expect(shown(tester), ('220', '260'));

      await pickPreset(tester, 'No range at all');
      expect(shown(tester), ('', ''));
      expect(find.text(pl.inventoryNozzleFromPreset), findsNothing);
      await save(tester);
      expect(sentRange(), isFalse);
    });

    testWidgets('clearing the preset takes its range with it', (tester) async {
      await openForm(tester);
      await pickPreset(tester, 'Bambu PLA Basic');
      await tester.tap(byLogId('spool_form.preset.clear'));
      await settle(tester);

      expect(shown(tester), ('', ''));
    });

    testWidgets('a late answer for the previous preset is dropped', (
      tester,
    ) async {
      final gate = Completer<void>();
      await openForm(tester, holdPla: gate);
      await pickPreset(tester, 'Bambu PLA Basic');
      await pickPreset(tester, 'Bambu PLA Matte');
      gate.complete();
      await settle(tester);

      expect(shown(tester), ('220', '260'));
    });

    testWidgets('an older server without the route leaves the fields to type', (
      tester,
    ) async {
      await openForm(tester, oldServer: true);
      await pickPreset(tester, 'Bambu PLA Basic');

      expect(shown(tester), ('', ''));
      expect(find.byType(SnackBar), findsNothing);
      await tester.enterText(min(), '195');
      await tester.enterText(max(), '215');
      await save(tester);

      expect(sent()['nozzle_temp_min'], 195);
      expect(sent()['nozzle_temp_max'], 215);
    });

    testWidgets('a typed range is not overwritten', (tester) async {
      await openForm(tester);
      await tester.enterText(min(), '200');
      await tester.enterText(max(), '210');
      await pickPreset(tester, 'Bambu PLA Basic');

      expect(shown(tester), ('200', '210'));
      expect(find.text(pl.inventoryNozzleFromPreset), findsNothing);
    });
  });

  group('a stored range', () {
    testWidgets('opening asks nothing and an untouched save leaves it out '
        '(#3768)', (tester) async {
      await openForm(tester, existing: _spool(min: 200, max: 220));

      expect(shown(tester), ('200', '220'));
      expect(lookups(), 0);
      await save(tester);
      expect(sentRange(), isFalse);
    });

    testWidgets('picking a preset does not replace it', (tester) async {
      await openForm(tester, existing: _spool(min: 200, max: 220));
      await pickPreset(tester, 'Bambu PLA Matte');

      expect(shown(tester), ('200', '220'));
      await save(tester);
      expect(sentRange(), isFalse);
    });

    testWidgets('a spool without one gets the picked preset\'s', (
      tester,
    ) async {
      await openForm(tester, existing: _spool());
      expect(lookups(), 0);
      await pickPreset(tester, 'Bambu PLA Matte');
      await save(tester);

      expect(sent()['nozzle_temp_min'], 220);
      expect(sent()['nozzle_temp_max'], 260);
    });

    testWidgets('emptying both fields clears it on the server', (tester) async {
      await openForm(tester, existing: _spool(min: 200, max: 220));
      await tester.enterText(min(), '');
      await tester.enterText(max(), '');
      await save(tester);

      expectSentAsRecorded('spool_nozzle_cleared', writesOf(server.requests));
    });

    testWidgets('a copy takes the source spool\'s', (tester) async {
      await openForm(tester, copyOf: _spool(min: 200, max: 220));
      expect(lookups(), 0);
      await save(tester);

      expect(sent()['nozzle_temp_min'], 200);
      expect(sent()['nozzle_temp_max'], 220);
    });
  });

  // The spool write landed and a later one failed, so the sheet stayed open on
  // a spool that now has the preset's range.
  testWidgets('a retry clears the range it wrote and has since dropped', (
    tester,
  ) async {
    final suppliers = FakeSuppliers(
      suppliers: const [Supplier(id: 5, name: 'Filamentworld')],
    );
    await openForm(tester, suppliers: suppliers);
    await pickPreset(tester, 'Bambu PLA Basic');
    await tester.tap(byLogId('spool_form.supplier_add'));
    await settle(tester);
    await tester.tap(find.text('Filamentworld'));
    await settle(tester);

    suppliers.failNextWrite = conflict;
    await save(tester);
    expect(sent()['nozzle_temp_min'], 190);

    await tester.tap(byLogId('spool_form.preset.clear'));
    await settle(tester);
    await save(tester);

    final retry = writesOf(server.requests).last.body! as Map<String, dynamic>;
    expect(retry.containsKey('nozzle_temp_min'), isTrue);
    expect(retry['nozzle_temp_min'], isNull);
    expect(retry.containsKey('nozzle_temp_max'), isTrue);
    expect(retry['nozzle_temp_max'], isNull);
  });

  group('a range that cannot be saved', () {
    for (final (name, low, high, message) in [
      ('one end only', '200', '', pl.inventoryNozzleIncomplete),
      ('the wrong way round', '230', '190', pl.inventoryNozzleInvalid),
      ('a fraction', '190.5', '230', pl.inventoryNozzleInvalid),
    ]) {
      testWidgets('$name keeps the sheet and says why', (tester) async {
        await openForm(tester, existing: _spool());
        await tester.enterText(min(), low);
        await tester.enterText(max(), high);
        await save(tester);

        expect(find.text(message), findsOneWidget);
        expect(writesOf(server.requests), isEmpty);

        // Typing takes the complaint away.
        await tester.enterText(max(), '240');
        await settle(tester);
        expect(find.text(message), findsNothing);
      });
    }
  });

  testWidgets('Spoolman keeps one temperature, so there is no range', (
    tester,
  ) async {
    await openForm(
      tester,
      existing: _spool(min: 200, max: 220),
      backend: InventoryBackend.spoolman,
    );

    expect(byLogId('spool_form.nozzle_min'), findsNothing);
    await save(tester);
    expect(sentRange(), isFalse);
  });

  // Empty is the tight case: the label then sits inside the field, unshrunk.
  for (final scale in [1.0, 1.5, 2.0]) {
    for (final filled in [false, true]) {
      testWidgets('both labels are whole at text scale $scale, '
          '${filled ? 'filled' : 'empty'}', (tester) async {
        await openForm(tester, textScale: scale);
        if (filled) await pickPreset(tester, 'Bambu PLA Basic');
        await tester.ensureVisible(min());
        await settle(tester);

        for (final label in [
          pl.inventoryFieldNozzleMin,
          pl.inventoryFieldNozzleMax,
        ]) {
          expect(
            tester
                .renderObject<RenderParagraph>(find.text(label))
                .didExceedMaxLines,
            isFalse,
            reason: label,
          );
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
