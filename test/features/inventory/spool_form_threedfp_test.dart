import 'dart:convert';

import 'package:bambuddy_mobile/core/models/inventory.dart';
import 'package:bambuddy_mobile/core/models/supplier.dart';
import 'package:bambuddy_mobile/core/models/threedfp.dart';
import 'package:bambuddy_mobile/data/ams_slot_config_repository.dart';
import 'package:bambuddy_mobile/data/inventory_repository.dart';
import 'package:bambuddy_mobile/data/inventory_source.dart';
import 'package:bambuddy_mobile/data/threedfp_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/ams_slot_config_providers.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_providers.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_screen.dart';
import 'package:bambuddy_mobile/features/inventory/threedfp_sheets.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';

/// The spool form's 3D Filament Profiles row (#2981), with the real notifier
/// and repositories, so what is recorded is what leaves the phone.

ResponseBody _json(Object? body, [int status = 200]) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

const _summaries = [
  {'id': 101, 'brand_name': 'Prusament', 'material': 'PLA', 'color': 'Black'},
  {'id': 102, 'brand_name': 'Polymaker', 'material': 'PETG', 'color': 'Teal'},
];

Map<String, Object?> _full(int id) => {
  ..._summaries[id - 101],
  'material_type': 'Basic',
  'rgb': '#009999',
  'bambu_filament_id': 'GFG99',
  'url': 'https://3dfilamentprofiles.com/filament/details/$id',
  'nominal_weight': 750,
  'spool_weight': 201,
  'stores': [
    {
      'region': 'eu',
      'price': 29.99,
      'currency': 'EUR',
      'availability': 'in_stock',
      'url': 'https://3dfp.to/a',
    },
  ],
};

class _Server {
  /// Null: a server without the routes.
  bool? connected = true;

  /// What a spool is linked to, by id.
  final links = <int, int?>{};
  bool refuseLink = false;
  final refusedSpools = <int>{};
  bool failLinkRead = false;
  int _nextSpool = 40;

  ResponseBody answer(RequestOptions o) {
    final path = o.path.replaceFirst('/api/v1', '');
    if (path.startsWith('/threedfp') && connected == null) {
      return _json({'detail': 'Not Found'}, 404);
    }
    if (path == '/threedfp/status') {
      return _json({'connected': connected});
    }
    if (path == '/threedfp/lookup') {
      return switch (o.queryParameters['q']) {
        '4012345678901' => _json({'results': _summaries}),
        '429' => _json({'detail': 'limit'}, 429),
        _ => _json({'results': <Object>[]}),
      };
    }
    if (path.startsWith('/threedfp/filaments/')) {
      return _json(_full(int.parse(path.split('/').last)));
    }
    if (path.startsWith('/threedfp/spool-links/')) {
      final spool = int.parse(path.split('/').last);
      if (o.method != 'PUT' && failLinkRead) {
        return _json({'detail': 'down'}, 500);
      }
      if (o.method == 'PUT') {
        if (refuseLink || refusedSpools.contains(spool)) {
          return _json({'detail': 'no'}, 500);
        }
        links[spool] = (o.data as Map)['filament_id'] as int?;
      }
      return _json({'filament_id': links[spool]});
    }
    if (path == '/inventory/spools/bulk') {
      return _json([
        for (var i = 0; i < ((o.data as Map)['quantity'] as int); i++)
          {'id': _nextSpool++, 'material': 'PETG'},
      ]);
    }
    if (o.method == 'GET') return _json(const <Object>[]);
    return _json({
      'id': o.method == 'POST' ? _nextSpool++ : 3,
      ...o.data as Map<String, dynamic>,
    });
  }
}

const _spool = Spool(
  id: 3,
  material: 'PLA',
  slicerFilament: 'GFA00',
  slicerFilamentName: 'Bambu PLA Basic',
  suppliers: <SpoolSupplierLink>[],
);

void main() {
  late _Server server;
  late ScriptedAdapter adapter;
  setUp(() => server = _Server());

  Future<void> openForm(
    WidgetTester tester, {
    Spool? existing,
    Spool? copyOf,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester, dp: 2600);
    adapter = ScriptedAdapter(server.answer);
    final dio = testDio()..httpClientAdapter = adapter;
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
        inventoryRepositoryProvider.overrideWithValue(
          InventoryRepository(NativeInventorySource(dio)),
        ),
        threedfpRepositoryProvider.overrideWithValue(ThreeDfpRepository(dio)),
        amsSlotConfigRepositoryProvider.overrideWithValue(
          AmsSlotConfigRepository(dio),
        ),
        inventoryBackendOverride(),
        noServerProfileOverride,
        presetOverridesSupportedProvider.overrideWithValue(
          const AsyncData(false),
        ),
        printerModelRegistryProvider.overrideWith((_) async => const {}),
      ],
    );
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await settle(tester);
    await tester.tap(finder);
    await settle(tester);
  }

  /// Opens the search, looks [query] up and picks the result named [pick].
  Future<void> lookUp(WidgetTester tester, String query, [String? pick]) async {
    await tester.enterText(
      find.descendant(
        of: byLogId('threedfp.query'),
        matching: find.byType(TextField),
        matchRoot: true,
      ),
      query,
    );
    await tap(tester, byLogId('threedfp.lookup'));
    if (pick != null) await tap(tester, find.text(pick));
  }

  String text(WidgetTester tester, String id) => tester
      .widget<TextField>(
        find.descendant(
          of: byLogId(id),
          matching: find.byType(TextField),
          matchRoot: true,
        ),
      )
      .controller!
      .text;

  List<SentWrite> writes() => writesOf(adapter.requests);

  testWidgets('an older server shows no row', (tester) async {
    server.connected = null;
    await openForm(tester, existing: _spool);

    expect(byLogId('spool_form.threedfp'), findsNothing);
    expect(byLogId('spool_form.threedfp_connect'), findsNothing);
  });

  testWidgets('without an account the row points at connecting', (
    tester,
  ) async {
    server.connected = false;
    await openForm(tester);

    expect(byLogId('spool_form.threedfp_connect'), findsOneWidget);
    expect(find.text(pl.threedfpConnectHint), findsOneWidget);
  });

  testWidgets('a picked filament fills the form and is linked on save', (
    tester,
  ) async {
    await openForm(tester);
    await tap(tester, byLogId('spool_form.threedfp'));
    await lookUp(tester, '4012345678901', 'Polymaker PETG Teal');

    expect(text(tester, 'spool_form.brand'), 'Polymaker');
    expect(text(tester, 'spool_form.material'), 'PETG');
    expect(text(tester, 'spool_form.subtype'), 'Basic');
    expect(text(tester, 'spool_form.color_name'), 'Teal');
    expect(text(tester, 'spool_form.label_weight'), '750');
    // A new spool stays full as its label changes.
    expect(text(tester, 'spool_form.remaining'), '750');
    expect(text(tester, 'spool_form.core_weight_value'), '201');
    expect(find.text('Polymaker PETG Basic Teal'), findsOneWidget);

    await tap(tester, byLogId('spool_form.save'));

    expectSentAsRecorded('spool_threedfp_create', writes());
  });

  testWidgets('a restock links every spool it makes', (tester) async {
    await openForm(tester);
    await tap(tester, byLogId('spool_form.threedfp'));
    await lookUp(tester, '4012345678901', 'Polymaker PETG Teal');
    await tap(tester, find.byIcon(Icons.add).first);

    await tap(tester, byLogId('spool_form.save'));

    expect(server.links, {40: 102, 41: 102});
  });

  testWidgets('one refused link does not stop the others of a restock', (
    tester,
  ) async {
    server.refusedSpools.add(40);
    await openForm(tester);
    await tap(tester, byLogId('spool_form.threedfp'));
    await lookUp(tester, '4012345678901', 'Polymaker PETG Teal');
    await tap(tester, find.byIcon(Icons.add).first);

    await tap(tester, byLogId('spool_form.save'));

    expect(server.links, {41: 102});
  });

  testWidgets('a link that could not be read says so and reads again', (
    tester,
  ) async {
    server.failLinkRead = true;
    server.links[3] = 101;
    await openForm(tester, copyOf: _spool);
    expect(find.text(pl.threedfpLinkReadFailed), findsOneWidget);
    expect(byLogId('spool_form.threedfp'), findsNothing);

    server.failLinkRead = false;
    await tap(tester, byLogId('spool_form.threedfp_retry'));
    await tap(tester, byLogId('spool_form.save'));

    expect(server.links[40], 101);
  });

  testWidgets('a link the server refuses keeps the sheet for a retry', (
    tester,
  ) async {
    server.refuseLink = true;
    await openForm(tester);
    await tap(tester, byLogId('spool_form.threedfp'));
    await lookUp(tester, '4012345678901', 'Polymaker PETG Teal');
    // "Filled from 3D Filament Profiles" leaves first.
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    await tap(tester, byLogId('spool_form.save'));
    expect(find.text(pl.threedfpLinkSaveFailed), findsOneWidget);

    server.refuseLink = false;
    await tap(tester, byLogId('spool_form.save'));

    expect(server.links, {40: 102});
    // The retry edits the spool already made, not a second one.
    expect(writes().where((w) => w.method == 'POST'), hasLength(1));
  });

  testWidgets('a linked spool shows its shops, and can be unlinked', (
    tester,
  ) async {
    server.links[3] = 101;
    await openForm(tester, existing: _spool);
    expect(find.text('Prusament PLA Basic Black'), findsOneWidget);

    await tap(tester, byLogId('spool_form.threedfp_linked'));
    expect(byLogId('threedfp.reorder'), findsOneWidget);
    await tap(tester, byLogId('threedfp.unlink'));
    await tap(tester, byLogId('spool_form.save'));

    expectSentAsRecorded('spool_threedfp_unlink', writes());
  });

  testWidgets('a save that did not touch the link leaves it alone', (
    tester,
  ) async {
    server.links[3] = 101;
    await openForm(tester, existing: _spool);

    await tap(tester, byLogId('spool_form.save'));

    expect(writes().map((w) => w.path), isNot(anyElement(contains('link'))));
  });

  testWidgets('a copy carries the link', (tester) async {
    server.links[3] = 101;
    await openForm(tester, copyOf: _spool);

    await tap(tester, byLogId('spool_form.save'));

    expect(server.links[40], 101);
  });

  testWidgets('a preset the spool has is not replaced', (tester) async {
    await openForm(tester, existing: _spool);
    await tap(tester, byLogId('spool_form.threedfp'));
    await lookUp(tester, '4012345678901', 'Polymaker PETG Teal');

    await tap(tester, byLogId('spool_form.save'));

    final patch = writes().firstWhere((w) => w.method == 'PATCH');
    expect((patch.body! as Map)['slicer_filament'], 'GFA00');
  });

  testWidgets('nothing found and the monthly limit say so', (tester) async {
    await openForm(tester);
    await tap(tester, byLogId('spool_form.threedfp'));

    await lookUp(tester, '00000000');
    expect(find.text(pl.threedfpNoResults), findsOneWidget);
    await lookUp(tester, '429');
    expect(find.text(pl.threedfpErrorRateLimited), findsOneWidget);
    expect(find.text(pl.threedfpNoResults), findsNothing);
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('the row and both sheets fit (×$scale)', (tester) async {
      await openForm(tester, textScale: scale);
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(byLogId('spool_form.threedfp_scan')).height,
        greaterThanOrEqualTo(48),
      );

      await tap(tester, byLogId('spool_form.threedfp'));
      await lookUp(tester, '4012345678901', 'Polymaker PETG Teal');
      await tap(tester, byLogId('spool_form.threedfp_linked'));

      expect(byLogId('threedfp.reorder'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  test('a scanned code is a barcode only as 8 to 14 digits', () {
    expect(gtinOrNull(' 4012345678901 '), '4012345678901');
    expect(gtinOrNull('01234565'), '01234565');
    for (final raw in ['', '1234567', '123456789012345', 'https://x', '4a']) {
      expect(gtinOrNull(raw), isNull, reason: raw);
    }
  });

  test('a price takes its currency, and says nothing without a number', () {
    ThreeDfpStore store(double? price, [String? currency]) =>
        ThreeDfpStore(url: 'https://x', price: price, currency: currency);

    expect(threeDfpPrice(store(29.9, 'EUR'), 'en'), '€29.90');
    expect(threeDfpPrice(store(5), 'en'), '5.00');
    expect(threeDfpPrice(store(null, 'EUR'), 'en'), isNull);
  });
}
