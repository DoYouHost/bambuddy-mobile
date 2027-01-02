import 'dart:async';

import 'package:bambuddy_mobile/core/ams/preset_colours.dart';
import 'package:bambuddy_mobile/core/ams/slot_configuration.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/format/filament_colour.dart';
import 'package:bambuddy_mobile/core/models/ams_filament_preset.dart';
import 'package:bambuddy_mobile/core/models/inventory_reference.dart';
import 'package:bambuddy_mobile/core/models/k_profile.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/printers/nozzle_rack.dart';
import 'package:bambuddy_mobile/features/inventory/inventory_providers.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/data/ams_slot_config_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/widgets/ams_slot_config_sheet.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';
import '../common/colour_catalogue_kit.dart';

/// Records what the sheet writes and can be told to withhold each source.
class _FakeRepo implements AmsSlotConfigRepository {
  final List<String> calls = [];
  Object? cloudError;
  Object? saveError;

  /// Overrides the cloud tier, for the printer-filter tests.
  List<AmsFilamentPreset>? cloudPresets;
  SlotConfiguration? written;
  String? cloudDetailId;

  @override
  Future<List<AmsFilamentPreset>> cloudFilaments() async {
    if (cloudError != null) throw cloudError!;
    if (cloudPresets != null) return cloudPresets!;
    return const [
      AmsFilamentPreset(
        source: AmsPresetSource.cloud,
        id: 'GFSL05_09',
        name: 'Bambu PLA Basic',
      ),
    ];
  }

  @override
  Future<List<AmsFilamentPreset>> localFilaments() async => const [
    AmsFilamentPreset(
      source: AmsPresetSource.local,
      id: '7',
      name: 'eSUN PETG',
      filamentType: 'PETG',
    ),
  ];

  @override
  Future<List<AmsFilamentPreset>> builtinFilaments() async => const [
    AmsFilamentPreset(
      source: AmsPresetSource.builtin,
      id: 'GFL99',
      name: 'Generic PLA',
    ),
  ];

  @override
  Future<Map<String, String>> printerModels() async => const {
    'Bambu Lab X1 Carbon': 'X1C',
  };

  /// The printer's calibration table, and the nozzle it was asked about.
  List<KProfile> profiles = const [];
  String? profilesNozzle;

  Object? profilesError;

  @override
  Future<List<KProfile>> kProfiles(
    int printerId, {
    required String nozzleDiameter,
  }) async {
    profilesNozzle = nozzleDiameter;
    if (profilesError != null) throw profilesError!;
    return profiles;
  }

  /// What the server remembers for the slot — stale on purpose in one test.
  SlotPreset? saved;

  /// The filament id the mapping was saved with.
  String? savedTrayInfoIdx;

  @override
  Future<SlotPreset?> slotPreset(
    int printerId, {
    required int amsId,
    required int trayId,
  }) async {
    await savedAnswers?.future;
    return saved;
  }

  /// Held to answer the remembered preset late.
  Completer<void>? savedAnswers;

  @override
  Future<String?> cloudFilamentId(String settingId) async {
    cloudDetailId = settingId;
    return 'P285e239';
  }

  @override
  Future<String?> configureSlot(
    int printerId, {
    required int amsId,
    required int trayId,
    required SlotConfiguration configuration,
  }) async {
    calls.add('configure:$printerId:$amsId:$trayId');
    written = configuration;
    return givenTrayInfoIdx;
  }

  /// What the server answers the slot was given; null is an older server.
  String? givenTrayInfoIdx;

  @override
  Future<void> saveSlotPreset(
    int printerId, {
    required int amsId,
    required int trayId,
    required AmsFilamentPreset preset,
    required String presetName,
    String? trayInfoIdx,
  }) async {
    calls.add('save:${preset.pickerId}:$presetName');
    savedTrayInfoIdx = trayInfoIdx;
    if (saveError != null) throw saveError!;
  }

  /// Held to answer the reset late; [resetError] then refuses it.
  Completer<void>? resetGate;
  Object? resetError;

  @override
  Future<void> resetSlot(
    int printerId, {
    required int amsId,
    required int trayId,
  }) async {
    calls.add('reset:$printerId:$amsId:$trayId');
    await resetGate?.future;
    if (resetError != null) throw resetError!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(
    '${invocation.memberName} is not part of this test',
  );
}

void main() {
  const target = AmsSlotTarget(
    printerId: 1,
    amsId: 0,
    trayId: 2,
    label: 'AMS-A · 3',
    printerModel: 'X1C',
    nozzleDiameter: '0.6',
    currentColour: '0ACC38FF',
  );

  /// Opens the sheet the way the card does — as a modal route over a host
  /// screen. Nothing else gives the sheet a route to pop or a Scaffold to show
  /// its result on, which is half of what these tests are checking.
  Future<_FakeRepo> openSheet(
    WidgetTester tester, {
    _FakeRepo? repo,
    AmsSlotTarget? slot,
    List<ColorEntry>? colours,
    Future<List<ColorEntry>>? loadingColours,
    AuthMode authMode = AuthMode.jwt,
    double scale = 1,
    double? dp,
  }) async {
    final fake = repo ?? _FakeRepo();
    // A phone, not the 800x600 default: the sheet is 75% of the window with a
    // pinned action bar, so on the default surface almost no list rows are
    // built and the tests would be measuring the test window rather than the
    // sheet.
    dp == null ? usePhoneWindow(tester) : usePhoneWindow(tester, dp: dp);
    await pumpPhone(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => AmsSlotConfigSheet(target: slot ?? target),
            ),
            child: const Text('open'),
          ),
        ),
      ),
      builder: textScaled(scale),
      overrides: [
        fakeServerProfileOverride(authMode: authMode),
        amsSlotConfigRepositoryProvider.overrideWithValue(fake),
        colorCatalogProvider.overrideWith(
          (ref) => loadingColours ?? Future.value(colours ?? const []),
        ),
      ],
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return fake;
  }

  /// The sheet is a lazily-built list inside a 75%-height panel, so anything
  /// past the first screenful is not in the tree at all until scrolled to.
  Future<Finder> scrollTo(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        120,
        // The list: the last vertical one, below the form band's own.
        scrollable: find
            .descendant(
              of: find.byType(AmsSlotConfigSheet),
              matching: find.byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              ),
            )
            .last,
      );
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    return finder;
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await scrollTo(tester, finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('lists every tier, imported first', (tester) async {
    await openSheet(tester);

    final names = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data)
        .whereType<String>()
        .toList();

    expect(names, containsAll(['eSUN PETG', 'Bambu PLA Basic']));
    expect(
      names.indexOf('eSUN PETG'),
      lessThan(names.indexOf('Bambu PLA Basic')),
      reason: 'imported presets outrank the cloud',
    );
    await scrollTo(tester, find.text('Generic PLA'));
    expect(
      find.text('Generic PLA'),
      findsOneWidget,
      reason: 'the built-in table is the floor, below both',
    );
  });

  testWidgets('scrolling the list leaves the form and the actions in place', (
    tester,
  ) async {
    // The list runs to hundreds of rows; scrolling it must not carry away the
    // colour field, the search or the buttons.
    await openSheet(tester);
    await scrollTo(tester, find.text('Generic PLA'));

    expect(find.text(pl.amsSlotConfigSearch), findsOneWidget);
    expect(find.text(pl.amsSlotConfigColour), findsOneWidget);
    expect(find.text(pl.amsSlotConfigApply), findsOneWidget);
    expect(find.text(pl.amsSlotReset), findsOneWidget);
  });

  testWidgets('writes the picked preset and remembers it', (tester) async {
    final repo = await openSheet(tester);

    await tapVisible(tester, find.text('Generic PLA'));
    await tapVisible(tester, find.text(pl.amsSlotConfigApply));

    expect(repo.calls, ['configure:1:0:2', 'save:builtin_GFL99:Generic PLA']);
    final written = repo.written!;
    expect(written.trayInfoIdx, 'GFL99');
    expect(written.trayType, 'PLA');
    expect(
      written.nozzleDiameter,
      '0.6',
      reason: 'the nozzle the slot feeds, not the 0.4 default',
    );
    expect(
      written.trayColour,
      '0ACC38FF',
      reason: "starts from the slot's current colour",
    );
  });

  testWidgets('a user cloud preset travels with the id from its detail', (
    tester,
  ) async {
    // Deriving it from the setting id would resolve the slot to the generic
    // the preset inherits from (bambuddy #1053).
    final repo = await openSheet(tester);

    await tapVisible(tester, find.text('Bambu PLA Basic'));
    await tapVisible(tester, find.text(pl.amsSlotConfigApply));

    expect(repo.cloudDetailId, 'GFSL05_09');
    expect(repo.written!.trayInfoIdx, 'P285e239');
    expect(repo.written!.settingId, 'GFSL05_09');
    // The mapping records the id the slot was given, so the card can tell a
    // later reconfiguration from elsewhere and stop naming the slot after it.
    expect(repo.savedTrayInfoIdx, 'P285e239');
  });

  testWidgets('the preset is remembered under the filament the server gave', (
    tester,
  ) async {
    // A calibration of another filament moves the slot to it; saved under the
    // id that was asked for, the card stops showing the preset's name.
    final repo = _FakeRepo()..givenTrayInfoIdx = 'P4d64437';
    await openSheet(tester, repo: repo);

    await tapVisible(tester, find.text('Generic PLA'));
    await tapVisible(tester, find.text(pl.amsSlotConfigApply));

    expect(repo.savedTrayInfoIdx, 'P4d64437');
  });

  testWidgets('a refused mapping save is reported, not swallowed', (
    tester,
  ) async {
    // The filament is set, so the write did not fail — but the server kept the
    // *previous* preset name, which is what the sheet will show next time. A
    // silent success there reads as "the app forgot what I picked".
    final repo = _FakeRepo()
      ..saveError = const AuthException(AppErrorCode.forbidden);
    await openSheet(tester, repo: repo);

    await tapVisible(tester, find.text('Generic PLA'));
    await tapVisible(tester, find.text(pl.amsSlotConfigApply));

    expect(repo.calls, ['configure:1:0:2', 'save:builtin_GFL99:Generic PLA']);
    expect(find.textContaining(pl.amsSlotConfigNameNotSaved), findsOneWidget);
  });

  testWidgets('a stale mapping does not win over the loaded filament', (
    tester,
  ) async {
    // Exactly the shape a refused save leaves behind: the server still names
    // the preset the slot had before. The printer's own filament id is the
    // authority, and it says ABS.
    final repo = _FakeRepo()
      ..saved = const SlotPreset(
        amsId: 0,
        trayId: 2,
        presetId: 'GFSL99_01',
        presetName: 'Bambu PLA (stary)',
      )
      ..cloudPresets = [
        const AmsFilamentPreset(
          source: AmsPresetSource.cloud,
          id: 'GFSB00_04',
          name: 'Bambu ABS @BBL X1C',
        ),
      ];

    await pumpPhone(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => const AmsSlotConfigSheet(
                target: AmsSlotTarget(
                  printerId: 1,
                  amsId: 0,
                  trayId: 2,
                  label: 'AMS-A · 3',
                  printerModel: 'X1C',
                  currentFilamentId: 'GFB00',
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
      overrides: [
        fakeServerProfileOverride(),
        amsSlotConfigRepositoryProvider.overrideWithValue(repo),
      ],
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // Nothing was tapped, so a preselection is the only thing that can arm the
    // button — and it must be the ABS the printer reports.
    await scrollTo(tester, find.text(pl.amsSlotConfigApply));
    final button = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text(pl.amsSlotConfigApply),
        matching: find.byType(FilledButton),
      ),
    );
    expect(button.onPressed, isNotNull);

    await tapVisible(tester, find.text(pl.amsSlotConfigApply));
    expect(
      repo.calls,
      contains('save:GFSB00_04:Bambu ABS'),
      reason: 'the ABS the printer reports, not the PLA the server remembers',
    );
    expect(repo.written!.trayType, 'ABS');
  });

  testWidgets('an API key does not even try to save the preset name', (
    tester,
  ) async {
    // bambuddy denies `printers:update` to every API key whatever scopes it
    // was created with (`core/auth.py`, `_APIKEY_DENIED_PERMISSIONS`), so the
    // PUT is a guaranteed 403 — and a warning after every single save that the
    // user cannot act on.
    final repo = await openSheet(tester, authMode: AuthMode.apiKey);

    await tapVisible(tester, find.text('Generic PLA'));
    await tapVisible(tester, find.text(pl.amsSlotConfigApply));

    expect(repo.calls, ['configure:1:0:2'], reason: 'no doomed PUT');
    expect(find.textContaining(pl.amsSlotConfigNameNotSaved), findsNothing);
    expect(find.text(pl.amsSlotConfigStarted), findsOneWidget);
  });

  testWidgets('what the slot is set to sits at the top, labelled', (
    tester,
  ) async {
    // Alphabetically "Generic PLA" is last of the three; as the slot's current
    // filament it has to be the first thing the sheet shows.
    final repo = _FakeRepo()
      ..saved = const SlotPreset(
        amsId: 0,
        trayId: 2,
        presetId: 'builtin_GFL99',
        presetName: 'Generic PLA',
      );
    await openSheet(tester, repo: repo);

    expect(
      find.text('Generic PLA'),
      findsOneWidget,
      reason: 'on screen without scrolling',
    );
    expect(find.textContaining(pl.amsSlotConfigCurrent), findsOneWidget);

    final rows = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data)
        .whereType<String>()
        .toList();
    expect(
      rows.indexOf('Generic PLA'),
      lessThan(rows.indexOf('eSUN PETG')),
      reason: 'above the tier order it would otherwise sit under',
    );
  });

  testWidgets('the pinned row does not move when another preset is tapped', (
    tester,
  ) async {
    // Re-sorting on every tap would slide the list out from under the finger.
    final repo = _FakeRepo()
      ..saved = const SlotPreset(
        amsId: 0,
        trayId: 2,
        presetId: 'builtin_GFL99',
        presetName: 'Generic PLA',
      );
    await openSheet(tester, repo: repo);

    await tapVisible(tester, find.text('eSUN PETG'));

    final rows = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data)
        .whereType<String>()
        .toList();
    expect(rows.indexOf('Generic PLA'), lessThan(rows.indexOf('eSUN PETG')));
  });

  testWidgets('the write waits for a preset to be picked', (tester) async {
    await openSheet(tester);
    await scrollTo(tester, find.text(pl.amsSlotConfigApply));

    final button = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text(pl.amsSlotConfigApply),
        matching: find.byType(FilledButton),
      ),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('reset asks before clearing the slot', (tester) async {
    final repo = await openSheet(tester);

    await tapVisible(tester, find.text(pl.amsSlotReset));
    expect(find.text(pl.amsSlotResetConfirmTitle), findsOneWidget);

    await tester.tap(find.text(pl.cancel));
    await tester.pumpAndSettle();
    expect(
      repo.calls,
      isEmpty,
      reason: 'a cancelled confirmation sends nothing',
    );

    await tapVisible(tester, find.text(pl.amsSlotReset));
    // The dialog's own confirm button carries the same label as the opener.
    await tester.tap(find.text(pl.amsSlotReset).last);
    await tester.pumpAndSettle();

    expect(repo.calls, ['reset:1:0:2']);
  });

  group('dismissed before the reset is answered', () {
    Future<Completer<void>> resetAndDismiss(
      WidgetTester tester, {
      Object? error,
    }) async {
      final held = Completer<void>();
      await openSheet(
        tester,
        repo: _FakeRepo()
          ..resetGate = held
          ..resetError = error,
      );
      await tapVisible(tester, find.text(pl.amsSlotReset));
      await tester.tap(find.text(pl.amsSlotReset).last);
      // The button spins until the answer, so nothing settles.
      await settle(tester);
      await tester.binding.handlePopRoute();
      await tester.pump();
      return held;
    }

    testWidgets('only the sheet goes, not the page under it', (tester) async {
      final held = await resetAndDismiss(tester);
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(AmsSlotConfigSheet), findsOneWidget);
      held.complete();
      await tester.pumpAndSettle();

      expect(find.byType(AmsSlotConfigSheet), findsNothing);
      expect(find.text('open'), findsOneWidget);
      expect(find.text(pl.amsSlotResetStarted), findsOneWidget);
    });

    testWidgets('a refusal is still said', (tester) async {
      final held = await resetAndDismiss(
        tester,
        error: const AuthException(AppErrorCode.forbidden),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AmsSlotConfigSheet), findsNothing);
      held.complete();
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
    });
  });

  group('printer filter', () {
    AmsFilamentPreset cloud(String id, String name) =>
        AmsFilamentPreset(source: AmsPresetSource.cloud, id: id, name: name);

    Future<_FakeRepo> openWith(
      WidgetTester tester, {
      required String? printerModel,
    }) => openSheet(
      tester,
      repo: _FakeRepo()
        ..cloudPresets = [
          cloud('GFSB99', 'Bambu ABS @BBL X1C'),
          cloud('GFSB98', 'Bambu ASA @BBL A1'),
          cloud('GFSB97', 'Bambu ABS @BBL H2C 0.2 nozzle'),
        ],
      slot: AmsSlotTarget(
        printerId: 1,
        amsId: 0,
        trayId: 2,
        label: 'AMS-A · 3',
        printerModel: printerModel,
      ),
    );

    testWidgets('hides presets that name another printer', (tester) async {
      await openWith(tester, printerModel: 'X1C');

      // The count is the assertion that the other two are gone: a lazily-built
      // list has no element for an off-screen row either, so `findsNothing`
      // would pass whether they were filtered or merely scrolled past.
      expect(
        find.text(pl.amsSlotConfigOnlyPrinterHiding('X1C', 2)),
        findsOneWidget,
      );
      await scrollTo(tester, find.text('Bambu ABS @BBL X1C'));
      expect(find.text('Bambu ABS @BBL X1C'), findsOneWidget);
    });

    testWidgets('says how many it is hiding, and shows them on demand', (
      tester,
    ) async {
      // The count is the only honest label for a switch that turns a filter
      // off — "show all" alone says nothing about what is missing.
      await openWith(tester, printerModel: 'X1C');
      expect(
        find.text(pl.amsSlotConfigOnlyPrinterHiding('X1C', 2)),
        findsOneWidget,
      );

      await tapVisible(
        tester,
        find.text(pl.amsSlotConfigOnlyPrinterHiding('X1C', 2)),
      );

      expect(
        find.text(pl.amsSlotConfigOnlyPrinter('X1C')),
        findsOneWidget,
        reason: 'nothing is hidden any more, so the count goes away',
      );
      await scrollTo(tester, find.text('Bambu ASA @BBL A1'));
      expect(find.text('Bambu ASA @BBL A1'), findsOneWidget);
    });

    testWidgets('an unknown printer model is said out loud, not filtered on', (
      tester,
    ) async {
      // Otherwise an unfiltered list looks exactly like a filter that does
      // nothing, and there is no way to tell which one it is.
      await openWith(tester, printerModel: null);

      expect(find.textContaining(pl.amsSlotConfigModelUnknown), findsOneWidget);
      await scrollTo(tester, find.text('Bambu ASA @BBL A1'));
      expect(find.text('Bambu ASA @BBL A1'), findsOneWidget);
    });
  });

  testWidgets('offers a cloud login when that is why the tier is missing', (
    tester,
  ) async {
    final repo = _FakeRepo()
      ..cloudError = const AuthException(AppErrorCode.unauthorized);
    await openSheet(tester, repo: repo);

    expect(find.textContaining(pl.amsSlotConfigCloudHint), findsOneWidget);
    await scrollTo(tester, find.text('Generic PLA'));
    expect(
      find.text('Generic PLA'),
      findsOneWidget,
      reason: 'the other tiers still fill the picker',
    );
  });

  testWidgets('turning the filter off gives preselection another chance', (
    tester,
  ) async {
    // The slot is set to a preset the printer filter hides. Latching
    // preselection on the first list would leave it unmarked for good, so
    // "show everything" would list it as just another row.
    final repo = _FakeRepo()
      ..cloudPresets = const [
        AmsFilamentPreset(
          source: AmsPresetSource.cloud,
          id: 'GFSB99_09',
          name: 'Bambu ABS @BBL A1',
        ),
      ];
    await openSheet(
      tester,
      repo: repo,
      slot: const AmsSlotTarget(
        printerId: 1,
        amsId: 0,
        trayId: 2,
        label: 'AMS-A · 3',
        printerModel: 'X1C',
        currentFilamentId: 'GFB99',
      ),
    );

    expect(
      find.text('Ustawiony teraz · Bambu Cloud'),
      findsNothing,
      reason: 'the filter hides it, so there is nothing to mark yet',
    );

    await tapVisible(
      tester,
      find.textContaining(pl.amsSlotConfigOnlyPrinter('X1C')),
    );

    expect(find.text('Bambu ABS @BBL A1'), findsOneWidget);
    expect(find.text('Ustawiony teraz · Bambu Cloud'), findsOneWidget);
  });

  group('the K profile', () {
    const calibrated = KProfile(
      slotId: 4,
      name: 'PLA basic',
      kValue: '0.035000',
      filamentId: 'GFL99',
      settingId: 'PFUS7',
    );
    const forPetg = KProfile(
      slotId: 9,
      name: 'eSUN PETG dry',
      kValue: '0.048000',
      filamentId: 'GFG99',
    );

    testWidgets('says so when the printer holds no calibrations', (
      tester,
    ) async {
      // Hiding the field instead reads as the app not having the feature —
      // there is no way to tell that from a printer nobody has calibrated.
      await openSheet(tester);

      expect(find.text(pl.amsSlotConfigKProfile), findsOneWidget);
      expect(find.textContaining(pl.amsSlotConfigKProfileNone), findsOneWidget);
    });

    testWidgets('a table that could not be read is not passed off as empty', (
      tester,
    ) async {
      // A disconnected printer answers 400 and a key without kprofiles:read
      // answers 403; neither is "you have no calibrations".
      final repo = _FakeRepo()..profilesError = Exception('nope');
      await openSheet(tester, repo: repo);

      expect(
        find.textContaining(pl.amsSlotConfigKProfileUnavailable),
        findsOneWidget,
      );
    });

    testWidgets('asks about the nozzle the slot feeds', (tester) async {
      final repo = await openSheet(tester);

      expect(repo.profilesNozzle, '0.6');
    });

    testWidgets('follows the preset that is picked', (tester) async {
      final repo = _FakeRepo()..profiles = const [calibrated, forPetg];
      await openSheet(tester, repo: repo);

      await tapVisible(tester, find.text('Generic PLA'));

      expect(
        find.text('PLA basic · K\u00A00,035'),
        findsOneWidget,
        reason: 'the only calibration for this filament arms itself',
      );
    });

    testWidgets('the write carries the selected calibration', (tester) async {
      final repo = _FakeRepo()..profiles = const [calibrated];
      await openSheet(tester, repo: repo);

      await tapVisible(tester, find.text('Generic PLA'));
      await tapVisible(tester, find.text(pl.amsSlotConfigApply));

      final written = repo.written!;
      expect(written.caliIdx, 4);
      expect(written.kProfileFilamentId, 'GFL99');
      expect(written.kProfileSettingId, 'PFUS7');
      expect(written.kValue, 0.035);
    });

    testWidgets('an unreadable table does not wipe the slot calibration', (
      tester,
    ) async {
      // The write always carries a cali_idx, so -1 resets the printer to its
      // default K. Sending that because the table could not be read throws
      // away a calibration nobody was ever shown.
      final repo = _FakeRepo()..profilesError = Exception('nope');
      await openSheet(
        tester,
        repo: repo,
        slot: const AmsSlotTarget(
          printerId: 1,
          amsId: 0,
          trayId: 2,
          label: 'AMS-A · 3',
          printerModel: 'X1C',
          nozzleDiameter: '0.6',
          currentCaliIdx: 6,
          currentK: 0.025,
        ),
      );

      await tapVisible(tester, find.text('Generic PLA'));
      await tapVisible(tester, find.text(pl.amsSlotConfigApply));

      expect(repo.written!.caliIdx, 6);
    });

    testWidgets('choosing the default is honoured over what the slot had', (
      tester,
    ) async {
      // The rule above must not turn into "the user can never clear it".
      final repo = _FakeRepo()..profiles = const [calibrated];
      await openSheet(
        tester,
        repo: repo,
        slot: const AmsSlotTarget(
          printerId: 1,
          amsId: 0,
          trayId: 2,
          label: 'AMS-A · 3',
          printerModel: 'X1C',
          nozzleDiameter: '0.6',
          currentCaliIdx: 6,
        ),
      );

      await tapVisible(tester, find.text('Generic PLA'));
      await tapVisible(tester, find.text('PLA basic · K\u00A00,035'));
      await tapVisible(
        tester,
        find.text(pl.amsSlotConfigKProfileDefault('0,020')).last,
      );
      await tapVisible(tester, find.text(pl.amsSlotConfigApply));

      expect(repo.written!.caliIdx, -1);
    });

    testWidgets('the slot keeps the calibration it is printing with', (
      tester,
    ) async {
      // A profile bound to the slot need not agree with its own filament;
      // dropping it would write the printer back to its default K in silence.
      final repo = _FakeRepo()..profiles = const [calibrated, forPetg];
      await openSheet(
        tester,
        repo: repo,
        slot: const AmsSlotTarget(
          printerId: 1,
          amsId: 0,
          trayId: 2,
          label: 'AMS-A · 3',
          printerModel: 'X1C',
          nozzleDiameter: '0.6',
          currentFilamentId: 'GFL99',
          currentCaliIdx: 9,
        ),
      );

      await tapVisible(tester, find.text('Generic PLA'));
      await tapVisible(tester, find.text(pl.amsSlotConfigApply));

      expect(repo.written!.caliIdx, 9);
    });

    testWidgets('the default clears it back to the printer default', (
      tester,
    ) async {
      final repo = _FakeRepo()..profiles = const [calibrated];
      await openSheet(tester, repo: repo);
      await tapVisible(tester, find.text('Generic PLA'));

      await tapVisible(tester, find.text('PLA basic · K\u00A00,035'));
      await tapVisible(
        tester,
        find.text(pl.amsSlotConfigKProfileDefault('0,020')).last,
      );
      await tapVisible(tester, find.text(pl.amsSlotConfigApply));

      expect(repo.written!.caliIdx, -1);
      expect(repo.written!.kValue, 0);
    });

    testWidgets('changing the filament re-derives it', (tester) async {
      // A calibration belongs to one filament; carrying it across a change of
      // preset would print the wrong pressure advance under the right name.
      final repo = _FakeRepo()..profiles = const [calibrated, forPetg];
      await openSheet(tester, repo: repo);

      await tapVisible(tester, find.text('Generic PLA'));
      expect(find.text('PLA basic · K\u00A00,035'), findsOneWidget);

      await tapVisible(tester, find.text('eSUN PETG'));

      expect(find.text('eSUN PETG dry · K\u00A00,048'), findsOneWidget);
      expect(find.text('PLA basic · K\u00A00,035'), findsNothing);
    });

    testWidgets('a rack slot is written its own hotend\'s calibration', (
      tester,
    ) async {
      // Same name and K on hotends 3 and 4: only the slot\'s own may arm.
      final repo = _FakeRepo()
        ..profiles = const [
          KProfile(
            slotId: 11,
            name: 'PLA basic',
            kValue: '0.035000',
            filamentId: 'GFL99',
            nozzlePos: 18,
          ),
          KProfile(
            slotId: 12,
            name: 'PLA basic',
            kValue: '0.035000',
            filamentId: 'GFL99',
            nozzlePos: 19,
          ),
        ];
      await openSheet(
        tester,
        repo: repo,
        slot: const AmsSlotTarget(
          printerId: 1,
          amsId: 32,
          trayId: 3,
          label: 'AMS 3H · 4',
          printerModel: 'H3C',
          nozzleDiameter: '0.6',
          rackHotend: (position: 3, nozzle: null),
        ),
      );

      await tapVisible(tester, find.text('Generic PLA'));
      await tapVisible(tester, find.text(pl.amsSlotConfigApply));

      expect(repo.written!.caliIdx, 12);
    });

    testWidgets('another filament does not keep the slot\'s calibration', (
      tester,
    ) async {
      // The slot holds PLA on profile 4; configuring PETG must not send it,
      // or the server moves the slot back to PLA (bambuddy #3216).
      final repo = _FakeRepo()..profiles = const [calibrated, forPetg];
      await openSheet(
        tester,
        repo: repo,
        slot: const AmsSlotTarget(
          printerId: 1,
          amsId: 0,
          trayId: 2,
          label: 'AMS-A · 3',
          printerModel: 'X1C',
          nozzleDiameter: '0.6',
          currentFilamentId: 'GFL99',
          currentCaliIdx: 4,
        ),
      );
      expect(find.text('PLA basic · K\u00A00,035'), findsOneWidget);

      await tapVisible(tester, find.text('eSUN PETG'));
      await tapVisible(tester, find.text(pl.amsSlotConfigApply));

      expect(repo.written!.caliIdx, 9);
    });

    testWidgets('a new filament with no calibration goes out on the default', (
      tester,
    ) async {
      // The field says "default", so the old filament's profile must not be
      // what is sent.
      final repo = _FakeRepo()..profiles = const [calibrated];
      await openSheet(
        tester,
        repo: repo,
        slot: const AmsSlotTarget(
          printerId: 1,
          amsId: 0,
          trayId: 2,
          label: 'AMS-A · 3',
          printerModel: 'X1C',
          nozzleDiameter: '0.6',
          currentFilamentId: 'GFL99',
          currentCaliIdx: 4,
        ),
      );

      await tapVisible(tester, find.text('eSUN PETG'));
      await tapVisible(tester, find.text(pl.amsSlotConfigApply));

      expect(repo.written!.caliIdx, -1);
    });

    testWidgets('nor with a table that could not be read', (tester) async {
      final repo = _FakeRepo()..profilesError = Exception('nope');
      await openSheet(
        tester,
        repo: repo,
        slot: const AmsSlotTarget(
          printerId: 1,
          amsId: 0,
          trayId: 2,
          label: 'AMS-A · 3',
          printerModel: 'X1C',
          nozzleDiameter: '0.6',
          currentFilamentId: 'GFL99',
          currentCaliIdx: 4,
        ),
      );

      await tapVisible(tester, find.text('eSUN PETG'));
      await tapVisible(tester, find.text(pl.amsSlotConfigApply));

      expect(repo.written!.caliIdx, -1);
    });

    const hotend3 = KProfile(
      slotId: 11,
      name: 'PLA basic',
      kValue: '0.035000',
      filamentId: 'GFL99',
      flow: NozzleFlow.highFlow,
      nozzlePos: 18,
    );
    const hotend4 = KProfile(
      slotId: 12,
      name: 'PLA basic',
      kValue: '0.035000',
      filamentId: 'GFL99',
      flow: NozzleFlow.highFlow,
      nozzlePos: 19,
    );
    const rackSlot = AmsSlotTarget(
      printerId: 1,
      amsId: 32,
      trayId: 3,
      label: 'AMS 3H · 4',
      printerModel: 'H3C',
      nozzleDiameter: '0.6',
      nozzleFlow: NozzleFlow.highFlow,
      rackHotend: (
        position: 3,
        nozzle: NozzleRackSlot(
          id: 19,
          nozzleDiameter: '0.6',
          nozzleType: 'HH01',
        ),
      ),
    );
    final field = byLogId('ams_slot_config.k_profile');
    String facts(String tail) => 'K\u00A00,035 · $tail';

    for (final scale in testTextScales) {
      testWidgets('a rack slot names its nozzle and each profile\'s, and the '
          'one picked is written, at $scale', (tester) async {
        final repo = _FakeRepo()..profiles = const [hotend3, hotend4];
        await openSheet(tester, repo: repo, slot: rackSlot, scale: scale);
        await tapVisible(tester, find.text('Generic PLA'));

        expect(
          find.text(
            '${pl.tempNozzleNumbered('4')} · '
            '${pl.nozzleDiameterValue('0.6')} HF',
          ),
          findsOneWidget,
        );

        await tapVisible(tester, field);
        expect(find.text(pl.amsSlotConfigKProfileOther), findsWidgets);
        expect(
          find.text(facts('HF · ${pl.tempNozzleNumbered('4')}')),
          findsWidgets,
        );
        // The other nozzle's twin is offered, told apart by its number.
        await tester.tap(
          find.text(facts('HF · ${pl.tempNozzleNumbered('3')}')).last,
        );
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text(pl.amsSlotConfigApply));

        expect(repo.written!.caliIdx, 11);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('an unlisted rack nozzle is named by its number alone', (
      tester,
    ) async {
      await openSheet(
        tester,
        slot: const AmsSlotTarget(
          printerId: 1,
          amsId: 32,
          trayId: 3,
          label: 'AMS 3H · 4',
          printerModel: 'H3C',
          nozzleDiameter: '0.4',
          rackHotend: (position: 3, nozzle: null),
        ),
      );

      // With nothing to pick, the line stands above the reason.
      expect(
        find.text(
          '${pl.tempNozzleNumbered('4')}\n${pl.amsSlotConfigKProfileNone}',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a table of two extruders names the side of each profile', (
      tester,
    ) async {
      final repo = _FakeRepo()
        ..profiles = const [
          KProfile(slotId: 1, name: 'PLA right', kValue: '0.035000'),
          KProfile(
            slotId: 2,
            name: 'PLA left',
            kValue: '0.035000',
            extruderId: 1,
          ),
        ];
      await openSheet(tester, repo: repo);
      await tapVisible(tester, find.text('Generic PLA'));
      await tapVisible(tester, field);

      expect(find.text(facts(pl.sliceSideRight)), findsWidgets);
      expect(find.text(facts(pl.sliceSideLeft)), findsWidgets);
    });

    testWidgets('the remembered preset wins however late it arrives', (
      tester,
    ) async {
      // An imported preset wrote GFG99, which a cloud preset also carries.
      // Matched by that id first, the sheet armed the write with the wrong one.
      final repo = _FakeRepo()
        ..cloudPresets = const [
          AmsFilamentPreset(
            source: AmsPresetSource.cloud,
            id: 'GFSG99_01',
            name: 'Generic PETG cloud',
          ),
        ]
        ..savedAnswers = Completer<void>()
        ..saved = const SlotPreset(
          amsId: 0,
          trayId: 2,
          presetId: 'local_7',
          presetName: 'eSUN PETG',
        )
        ..profilesError = Exception('nope');
      await openSheet(
        tester,
        repo: repo,
        slot: const AmsSlotTarget(
          printerId: 1,
          amsId: 0,
          trayId: 2,
          label: 'AMS-A · 3',
          printerModel: 'X1C',
          nozzleDiameter: '0.6',
          currentFilamentId: 'GFG99',
          currentCaliIdx: 4,
          currentK: 0.025,
        ),
      );
      repo.savedAnswers!.complete();
      await tester.pumpAndSettle();

      await tapVisible(tester, find.text(pl.amsSlotConfigApply));

      // The imported preset has no setting id; the cloud one would send one.
      expect(repo.written!.settingId, '');
      expect(repo.written!.trayInfoIdx, 'GFG99');
      expect(repo.written!.caliIdx, 4);
    });

    const calibratedSlot = AmsSlotTarget(
      printerId: 1,
      amsId: 0,
      trayId: 2,
      label: 'AMS-A · 3',
      printerModel: 'X1C',
      nozzleDiameter: '0.6',
      currentFilamentId: 'GFL99',
      currentCaliIdx: 4,
      currentK: 0.025,
    );

    testWidgets('a kept calibration goes out with its own value', (
      tester,
    ) async {
      // The server records the value with the slot\'s spool: zero would wipe
      // what is stored there.
      final repo = _FakeRepo()..profilesError = Exception('nope');
      await openSheet(tester, repo: repo, slot: calibratedSlot);

      await tapVisible(tester, find.text(pl.amsSlotConfigApply));

      expect(repo.written!.toQuery(), containsPair('cali_idx', 4));
      expect(repo.written!.toQuery(), containsPair('k_value', 0.025));
      expect(repo.written!.toQuery(), isNot(contains('clear_k_profile')));
    });

    testWidgets('"Default" picked by hand drops the stored profile', (
      tester,
    ) async {
      final repo = _FakeRepo()..profiles = const [calibrated];
      await openSheet(tester, repo: repo, slot: calibratedSlot);

      await tapVisible(tester, find.text('PLA basic · K\u00A00,035'));
      await tester.tap(
        find.text(pl.amsSlotConfigKProfileDefault('0,020')).last,
      );
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text(pl.amsSlotConfigApply));

      expect(repo.written!.toQuery(), containsPair('cali_idx', -1));
      expect(repo.written!.toQuery(), containsPair('clear_k_profile', true));
    });

    testWidgets('a default nobody picked leaves the stored profile', (
      tester,
    ) async {
      // Nothing matches the new filament, so the field shows the default.
      final repo = _FakeRepo()..profiles = const [calibrated];
      await openSheet(tester, repo: repo, slot: calibratedSlot);

      await tapVisible(tester, find.text('eSUN PETG'));
      await tapVisible(tester, find.text(pl.amsSlotConfigApply));

      expect(repo.written!.toQuery(), containsPair('cali_idx', -1));
      expect(repo.written!.toQuery(), isNot(contains('clear_k_profile')));
      expect(repo.written!.toQuery(), containsPair('k_value', 0));
    });

    testWidgets('a "Default" on show is what goes out', (tester) async {
      // The slot\'s index is not in the table, so nothing is armed: sending it
      // anyway would write something other than what the field says.
      final repo = _FakeRepo()..profiles = const [forPetg];
      await openSheet(
        tester,
        repo: repo,
        slot: const AmsSlotTarget(
          printerId: 1,
          amsId: 0,
          trayId: 2,
          label: 'AMS-A · 3',
          printerModel: 'X1C',
          nozzleDiameter: '0.6',
          currentFilamentId: 'GFL99',
          currentCaliIdx: 7,
          currentK: 0.025,
        ),
      );

      await tapVisible(tester, find.text(pl.amsSlotConfigApply));

      expect(repo.written!.caliIdx, -1);
      expect(repo.written!.toQuery(), isNot(contains('clear_k_profile')));
    });

    testWidgets('searching does not swap the preset the sheet stands on', (
      tester,
    ) async {
      // The remembered preset is gone, so a cloud one stands in by filament id.
      // A search that hides it must not hand the write to the next match.
      final repo = _FakeRepo()
        ..cloudPresets = const [
          AmsFilamentPreset(
            source: AmsPresetSource.cloud,
            id: 'GFSL99_01',
            name: 'Cloud PLA',
          ),
        ]
        ..saved = const SlotPreset(
          amsId: 0,
          trayId: 2,
          presetId: 'local_99',
          presetName: 'gone',
        );
      await openSheet(
        tester,
        repo: repo,
        slot: const AmsSlotTarget(
          printerId: 1,
          amsId: 0,
          trayId: 2,
          label: 'AMS-A · 3',
          printerModel: 'X1C',
          nozzleDiameter: '0.6',
          currentFilamentId: 'GFL99',
        ),
      );

      await tester.enterText(
        find.descendant(
          of: byLogId('ams_slot_config.search'),
          matching: find.byType(EditableText),
        ),
        'Generic',
      );
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text(pl.amsSlotConfigApply));

      expect(repo.written!.settingId, 'GFSL99_01');
    });

    testWidgets('an unread table and an unknown value send the default', (
      tester,
    ) async {
      // Keeping the index would store 0 as the spool's K.
      final repo = _FakeRepo()..profilesError = Exception('nope');
      await openSheet(
        tester,
        repo: repo,
        slot: const AmsSlotTarget(
          printerId: 1,
          amsId: 0,
          trayId: 2,
          label: 'AMS-A · 3',
          printerModel: 'X1C',
          nozzleDiameter: '0.6',
          currentCaliIdx: 6,
        ),
      );

      await tapVisible(tester, find.text('Generic PLA'));
      await tapVisible(tester, find.text(pl.amsSlotConfigApply));

      expect(repo.written!.caliIdx, -1);
      expect(repo.written!.toQuery(), isNot(contains('clear_k_profile')));
    });

    testWidgets('every calibration the printer holds stays reachable', (
      tester,
    ) async {
      // The match runs on names the user typed, so it will sometimes be
      // wrong — the printer's own table is what can actually be selected.
      final repo = _FakeRepo()..profiles = const [calibrated, forPetg];
      await openSheet(tester, repo: repo);
      await tapVisible(tester, find.text('Generic PLA'));

      await tapVisible(tester, find.text('PLA basic · K\u00A00,035'));

      expect(find.text(pl.amsSlotConfigKProfileOther), findsOneWidget);
      expect(find.text('eSUN PETG dry'), findsWidgets);
      expect(find.text('K\u00A00,048'), findsWidgets);
    });
  });

  testWidgets('on a short screen at large text the form scrolls, not spills', (
    tester,
  ) async {
    await openSheet(tester, scale: testTextScales.last, dp: 560);

    // The overflow is a FlutterError; reaching here without one is the point.
    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(byLogId('ams_slot_config.apply')).bottom,
      lessThanOrEqualTo(560),
    );
  });

  group('the colour picker', () {
    const catalogue = [
      ColorEntry(
        id: 1,
        manufacturer: 'Bambu Lab',
        colorName: 'Bambu Green',
        hexColor: '#00AE42',
        material: 'PLA',
      ),
      ColorEntry(
        id: 2,
        manufacturer: 'Bambu Lab',
        colorName: 'Grey',
        hexColor: '#808080',
        material: 'PETG',
      ),
    ];

    // A known material rides in the id (`ams_slot_colour.color_option@PLA`).
    final options = find.byWidgetPredicate(
      (w) =>
          w is Semantics &&
          (w.properties.identifier?.startsWith(
                'ams_slot_colour.color_option',
              ) ??
              false),
    );
    Finder option(String name) =>
        find.descendant(of: options, matching: find.text(name));

    testWidgets('offers the colours this filament is sold in, named', (
      tester,
    ) async {
      await openSheet(tester, colours: catalogue);
      await tapVisible(tester, find.text('Generic PLA'));
      await tapVisible(tester, byLogId('ams_slot_config.colour_catalog'));

      expect(option('Bambu Green'), findsOneWidget);
      expect(
        option('Grey'),
        findsNothing,
        reason: 'PETG is a different filament',
      );
      expect(tester.getSize(options.first).height, greaterThanOrEqualTo(48));
    });

    testWidgets('a catalogue colour is what gets written', (tester) async {
      final repo = await openSheet(tester, colours: catalogue);
      await tapVisible(tester, find.text('Generic PLA'));
      await tapVisible(tester, byLogId('ams_slot_config.colour_catalog'));
      await tapVisible(tester, option('Bambu Green'));
      await tapVisible(tester, find.text(pl.amsSlotConfigApply));

      expect(
        repo.written!.trayColour,
        '00AE42FF',
        reason: 'opaque, and no leading hash',
      );
    });

    testWidgets('the picked colour is named in the field', (tester) async {
      await openSheet(tester, colours: catalogue);
      await tapVisible(tester, find.text('Generic PLA'));
      await tapVisible(tester, byLogId('ams_slot_config.colour_catalog'));
      await tapVisible(tester, option('Bambu Green'));

      expect(
        find.descendant(
          of: byLogId('ams_slot_config.colour_catalog'),
          matching: find.text('Bambu Green'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the field stays while the catalogue loads', (tester) async {
      await openSheet(
        tester,
        loadingColours: Completer<List<ColorEntry>>().future,
      );
      await tapVisible(tester, find.text('Generic PLA'));
      expect(byLogId('ams_slot_config.colour_catalog'), findsOneWidget);
    });

    testWidgets('opened while loading, the slot\'s colour is still ticked', (
      tester,
    ) async {
      final loading = Completer<List<ColorEntry>>();
      await openSheet(
        tester,
        slot: const AmsSlotTarget(
          printerId: 1,
          amsId: 0,
          trayId: 2,
          label: 'AMS-A · 3',
          printerModel: 'X1C',
          nozzleDiameter: '0.6',
          currentColour: '00AE42FF',
        ),
        loadingColours: loading.future,
      );
      await tapVisible(tester, find.text('Generic PLA'));
      // The sheet spins until the catalogue lands, which never settles.
      await tester.tap(byLogId('ams_slot_config.colour_catalog'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      loading.complete(catalogue);
      await tester.pumpAndSettle();

      final green = find.ancestor(
        of: option('Bambu Green'),
        matching: find.byType(ListTile),
      );
      expect(
        find.descendant(of: green, matching: find.byIcon(Icons.check)),
        findsOneWidget,
      );
    });

    testWidgets('a preset the catalogue has no colours for lists all of it', (
      tester,
    ) async {
      await openSheet(tester, colours: catalogue);
      await tapVisible(tester, find.text('eSUN PETG'));
      await tapVisible(tester, byLogId('ams_slot_config.colour_catalog'));

      expect(option('Bambu Green'), findsOneWidget);
      expect(option('Grey'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsNothing);
    });

    for (final scale in testTextScales) {
      testWidgets('the dialog\'s hex code reads in full at ${scale * 100}%', (
        tester,
      ) async {
        await openSheet(tester, colours: catalogue, scale: scale);
        await tapVisible(tester, byLogId('ams_slot_config.colour'));
        final code = tester
            .state<EditableTextState>(find.byType(EditableText).last)
            .renderEditable;
        expect(
          code.getMaxIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(code.size.width + 0.5),
        );
      });
    }

    testWidgets('the slot\'s own colour is ticked in the catalogue', (
      tester,
    ) async {
      await openSheet(tester, colours: catalogue);
      await tapVisible(tester, find.text('Generic PLA'));
      await tapVisible(tester, byLogId('ams_slot_config.colour_catalog'));
      await tapVisible(tester, option('Bambu Green'));
      await tapVisible(tester, byLogId('ams_slot_config.colour_catalog'));

      final green = find.ancestor(
        of: option('Bambu Green'),
        matching: find.byType(ListTile),
      );
      expect(
        find.descendant(of: green, matching: find.byIcon(Icons.check)),
        findsOneWidget,
      );
    });

    testWidgets(
      'without a preset there is no catalogue, the wheel still picks',
      (tester) async {
        final repo = await openSheet(tester, colours: catalogue);
        expect(byLogId('ams_slot_config.colour_catalog'), findsNothing);

        // The field's own label floats above the tappable area, so the tap
        // goes to the row it decorates.
        await tapVisible(
          tester,
          find
              .ancestor(
                of: find.text(pl.amsSlotConfigColour),
                matching: find.byType(InkWell),
              )
              .first,
        );

        expect(find.text(pl.amsSlotConfigColourCatalogue), findsNothing);
        expect(byLogId('ams_slot_colour.confirm'), findsOneWidget);
        await tapVisible(tester, find.text(pl.cancel));
        expect(repo.written, isNull);
      },
    );

    testWidgets('a filament with no catalogue colours offers no field', (
      tester,
    ) async {
      await openSheet(tester, colours: const []);
      await tapVisible(tester, find.text('Generic PLA'));
      expect(byLogId('ams_slot_config.colour_catalog'), findsNothing);
    });

    group('with the catalogue a server seeds', () {
      // Every PLA of every maker, one per hex: the longest list a slot gets.
      final shown = presetColours(realCatalogue, 'Generic PLA');

      Future<_FakeRepo> openCatalogue(
        WidgetTester tester, {
        double scale = 1,
      }) async {
        final repo = await openSheet(
          tester,
          colours: realCatalogue,
          scale: scale,
        );
        await tapVisible(tester, find.text('Generic PLA'));
        await tapVisible(tester, byLogId('ams_slot_config.colour_catalog'));
        return repo;
      }

      /// What a slot stores for [entry]: six hex digits, opaque.
      String written(ColorEntry entry) => '${sixHexDigits(entry.hexColor)}FF';

      testWidgets('the last colour of the list is reachable and written', (
        tester,
      ) async {
        expect(shown.length, greaterThan(100));
        final repo = await openCatalogue(tester);
        await dragCatalogueToEnd(tester);

        final last = lowestOption(tester, options);
        final name = optionName(tester, last);
        expect(name, lastListed(shown));
        await tester.tap(last);
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text(pl.amsSlotConfigApply));

        expect(repo.written!.trayColour, written(listedEntries(shown).last));
      });

      for (final scale in testTextScales) {
        testWidgets(
          'with the keyboard open the search and the last result stay above '
          'it at ${scale * 100}% text',
          (tester) async {
            final repo = await openCatalogue(tester, scale: scale);
            await tester.enterText(
              byLogId('ams_slot_colour.color_search'),
              'white',
            );
            showKeyboard(tester);
            await tester.pumpAndSettle();

            expect(
              tester.getRect(byLogId('ams_slot_colour.color_search')).bottom,
              lessThanOrEqualTo(keyboardTop(tester)),
            );
            await dragCatalogueToEnd(tester);
            final last = lowestOption(tester, options);
            expect(
              tester.getRect(last).bottom,
              lessThanOrEqualTo(keyboardTop(tester)),
              reason: 'the last result hides under the keyboard',
            );
            final name = optionName(tester, last);
            expect(name, lastListed(shown, 'white'));
            await tester.tap(last);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            tester.view.resetViewInsets();
            await tester.pumpAndSettle();
            await tapVisible(tester, find.text(pl.amsSlotConfigApply));
            expect(
              repo.written!.trayColour,
              written(listedEntries(shown, 'white').last),
            );
          },
        );
      }

      testWidgets('dragging the sheet down closes it and keeps the colour', (
        tester,
      ) async {
        final repo = await openCatalogue(tester);
        await tester.fling(
          find.text(pl.inventoryColorPickTitle).last,
          const Offset(0, 500),
          1500,
        );
        await tester.pumpAndSettle();

        expect(options, findsNothing);
        expect(find.byType(AmsSlotConfigSheet), findsOneWidget);
        await tapVisible(tester, find.text(pl.amsSlotConfigApply));
        expect(repo.written!.trayColour, target.currentColour);
      });

      testWidgets('a multi-colour custom colour writes its main colour', (
        tester,
      ) async {
        final repo = await openSheet(tester, colours: catalogueWithCustom);
        await tapVisible(tester, find.text('Generic PLA'));
        await tapVisible(tester, byLogId('ams_slot_config.colour_catalog'));
        await tester.enterText(
          byLogId('ams_slot_colour.color_search'),
          'galaxy night',
        );
        await tester.pumpAndSettle();
        expect(options, findsOneWidget);
        await tester.tap(option('Galaxy Night'));
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text(pl.amsSlotConfigApply));

        expect(repo.written!.trayColour, '1A1A2EFF');
      });

      // The web would send the alpha with another `FF` after it, ten digits
      // (`ConfigureAmsSlotModal.tsx::configureMutation`); a slot takes one
      // opaque colour.
      testWidgets('a colour with an alpha is written opaque', (tester) async {
        final repo = await openSheet(
          tester,
          repo: _FakeRepo()
            ..cloudPresets = const [
              AmsFilamentPreset(
                source: AmsPresetSource.cloud,
                id: 'GFG99',
                name: 'Generic PETG',
              ),
            ],
          colours: catalogueWithCustom,
        );
        await tapVisible(tester, find.text('Generic PETG'));
        await tapVisible(tester, byLogId('ams_slot_config.colour_catalog'));
        await tester.enterText(
          byLogId('ams_slot_colour.color_search'),
          'smoke tint',
        );
        await tester.pumpAndSettle();
        await tester.tap(option('Smoke Tint'));
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text(pl.amsSlotConfigApply));

        expect(repo.written!.trayColour, '404040FF');
      });

      testWidgets(
        'a double tap on a colour picks it and leaves the slot sheet open',
        (tester) async {
          final repo = await openCatalogue(tester);
          final first = options.first;
          expect(
            optionName(tester, first),
            listedEntries(shown).first.colorName,
          );
          await tester.tap(first);
          await tester.pump(const Duration(milliseconds: 80));
          await tester.tap(first, warnIfMissed: false);
          await tester.pumpAndSettle();

          expect(options, findsNothing);
          expect(find.byType(AmsSlotConfigSheet), findsOneWidget);
          await tapVisible(tester, find.text(pl.amsSlotConfigApply));
          expect(repo.written!.trayColour, written(listedEntries(shown).first));
        },
      );
    });
  });
}
