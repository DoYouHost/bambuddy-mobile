import 'dart:async';
import 'dart:ui' show CheckedState, SemanticsAction;

import 'package:bambuddy_mobile/core/settings/ams_view.dart';
import 'package:bambuddy_mobile/core/settings/printer_card_layout.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/card_collapse_providers.dart';
import 'package:bambuddy_mobile/features/settings/printer_card_layout_picker.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

/// Preferences whose write comes back `false`, as an Android disk-full does.
class _RefusingPrefs implements SharedPreferences {
  @override
  String? getString(String key) => null;

  @override
  Future<bool> setString(String key, String value) async => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Writes that stay open until the test completes them, in the order asked.
class _HeldWrites extends SettingsRepository {
  _HeldWrites(super.prefs, this.writes);

  final List<Completer<void>> writes;

  /// The layouts asked for, in the order the writes started.
  final asked = <PrinterCardLayout>[];

  @override
  Future<void> savePrinterCardLayout(PrinterCardLayout layout) {
    final write = Completer<void>();
    writes.add(write);
    asked.add(layout);
    return write.future;
  }
}

/// Preferences whose write lands but whose clean-up of an old key fails.
class _BrokenCleanupPrefs implements SharedPreferences {
  final stored = <String, Object>{};

  @override
  String? getString(String key) => stored[key] as String?;

  @override
  bool? getBool(String key) => stored[key] as bool?;

  @override
  Future<bool> setString(String key, String value) async {
    stored[key] = value;
    return true;
  }

  @override
  Future<bool> remove(String key) => Future.error(StateError('no'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FailingWrites extends SettingsRepository {
  _FailingWrites(super.prefs);

  @override
  Future<void> savePrinterCardLayout(PrinterCardLayout layout) =>
      Future.error(StateError('disk full'));
}

void main() {
  group('what is stored', () {
    Future<ProviderContainer> container(Map<String, Object> stored) async {
      SharedPreferences.setMockInitialValues(stored);
      final prefs = await SharedPreferences.getInstance();
      final c = ProviderContainer(
        retry: neverRetry,
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('an install that never chose keeps the standard card', () async {
      final c = await container({});

      expect(c.read(printerCardLayoutProvider), PrinterCardLayout.standard);
    });

    test('reads what it wrote', () async {
      final c = await container({'printer_card_layout': 'dense'});

      expect(c.read(printerCardLayoutProvider), PrinterCardLayout.dense);
    });

    test('a value from a later version reads as the standard card', () async {
      final c = await container({'printer_card_layout': 'ultra'});

      expect(c.read(printerCardLayoutProvider), PrinterCardLayout.standard);
    });

    test('a write that fails puts the choice back and says so', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final c = ProviderContainer(
        retry: neverRetry,
        overrides: [
          settingsRepositoryProvider.overrideWithValue(_FailingWrites(prefs)),
        ],
      );
      addTearDown(c.dispose);
      final notifier = c.read(printerCardLayoutProvider.notifier);

      await expectLater(
        notifier.set(PrinterCardLayout.dense),
        throwsA(isA<StateError>()),
      );

      expect(c.read(printerCardLayoutProvider), PrinterCardLayout.standard);
      // And the same tap can be made again.
      await expectLater(
        notifier.set(PrinterCardLayout.dense),
        throwsA(isA<StateError>()),
      );
    });

    test('a write that comes back false is a failure too', () async {
      final c = ProviderContainer(
        retry: neverRetry,
        overrides: [
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(_RefusingPrefs()),
          ),
        ],
      );
      addTearDown(c.dispose);

      await expectLater(
        c.read(printerCardLayoutProvider.notifier).set(PrinterCardLayout.dense),
        throwsA(isA<StateError>()),
      );

      expect(c.read(printerCardLayoutProvider), PrinterCardLayout.standard);
    });

    group('two taps before the first write lands', () {
      late _HeldWrites repo;
      Future<(ProviderContainer, List<Completer<void>>)> held() async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final writes = <Completer<void>>[];
        repo = _HeldWrites(prefs, writes);
        final c = ProviderContainer(
          retry: neverRetry,
          overrides: [settingsRepositoryProvider.overrideWithValue(repo)],
        );
        addTearDown(c.dispose);
        return (c, writes);
      }

      test('both failing leave the card on what is stored, not on the '
          'first tap', () async {
        final (c, writes) = await held();
        final notifier = c.read(printerCardLayoutProvider.notifier);
        final first = notifier.set(PrinterCardLayout.dense);
        final second = notifier.set(PrinterCardLayout.standard);
        // One at a time: the second write waits for the first.
        expect(writes, hasLength(1));

        writes[0].completeError(StateError('disk full'));
        await expectLater(first, throwsA(isA<StateError>()));
        await pumpEventQueue();
        expect(writes, hasLength(2));
        writes[1].completeError(StateError('disk full'));
        await expectLater(second, throwsA(isA<StateError>()));

        expect(c.read(printerCardLayoutProvider), PrinterCardLayout.standard);
      });

      test('an older write failing does not undo a newer choice that '
          'went through', () async {
        final (c, writes) = await held();
        final notifier = c.read(printerCardLayoutProvider.notifier);
        final first = notifier.set(PrinterCardLayout.dense);
        final second = notifier.set(PrinterCardLayout.standard);
        final third = notifier.set(PrinterCardLayout.dense);

        writes[0].completeError(StateError('disk full'));
        await expectLater(first, throwsA(isA<StateError>()));
        await pumpEventQueue();
        writes[1].complete();
        await pumpEventQueue();
        writes[2].complete();
        await second;
        await third;

        expect(writes, hasLength(3));
        expect(c.read(printerCardLayoutProvider), PrinterCardLayout.dense);
      });

      test('a tap made by a listener of the change queues behind the tap that '
          'changed it', () async {
        final (c, writes) = await held();
        final notifier = c.read(printerCardLayoutProvider.notifier);
        c.listen(printerCardLayoutProvider, (_, next) {
          if (next == PrinterCardLayout.dense) {
            unawaited(notifier.set(PrinterCardLayout.standard));
          }
        });

        unawaited(notifier.set(PrinterCardLayout.dense));
        expect(writes, hasLength(1));
        writes[0].complete();
        await pumpEventQueue();
        writes[1].complete();
        await pumpEventQueue();

        expect(repo.asked, [
          PrinterCardLayout.dense,
          PrinterCardLayout.standard,
        ]);
        expect(c.read(printerCardLayoutProvider), PrinterCardLayout.standard);
      });

      test('a write waiting behind another still lands when the provider goes '
          'away meanwhile', () async {
        final (c, writes) = await held();
        final notifier = c.read(printerCardLayoutProvider.notifier);
        unawaited(notifier.set(PrinterCardLayout.dense));
        final second = notifier.set(PrinterCardLayout.standard);

        c.dispose();
        writes[0].complete();
        await pumpEventQueue();
        expect(writes, hasLength(2), reason: 'the last tap is not dropped');
        writes[1].complete();
        await expectLater(second, completes);
      });

      test('writes land in the order of the taps, so the stored value is the '
          'last one', () async {
        final (c, writes) = await held();
        final notifier = c.read(printerCardLayoutProvider.notifier);
        unawaited(notifier.set(PrinterCardLayout.dense));
        unawaited(notifier.set(PrinterCardLayout.standard));

        // The second cannot start, let alone finish, before the first.
        expect(writes, hasLength(1));
        writes[0].complete();
        await pumpEventQueue();
        expect(writes, hasLength(2));
        writes[1].complete();
        await pumpEventQueue();
        // A failure of the third now rolls back to the second, not the first.
        final third = notifier.set(PrinterCardLayout.dense);
        writes[2].completeError(StateError('disk full'));
        await expectLater(third, throwsA(isA<StateError>()));

        expect(c.read(printerCardLayoutProvider), PrinterCardLayout.standard);
      });
    });

    test('a failing clean-up of an old key does not undo a choice that was '
        'written', () async {
      final prefs = _BrokenCleanupPrefs();
      final c = ProviderContainer(
        retry: neverRetry,
        overrides: [
          settingsRepositoryProvider.overrideWithValue(
            SettingsRepository(prefs),
          ),
        ],
      );
      addTearDown(c.dispose);

      await c.read(amsViewProvider.notifier).set(AmsView.short);

      expect(c.read(amsViewProvider), AmsView.short);
      expect(prefs.stored['ams_view'], 'short');
    });

    test('a choice is kept in the preferences', () async {
      final c = await container({});
      final notifier = c.read(printerCardLayoutProvider.notifier);

      await notifier.set(PrinterCardLayout.dense);

      expect(c.read(printerCardLayoutProvider), PrinterCardLayout.dense);
      expect(
        c.read(settingsRepositoryProvider).loadPrinterCardLayout(),
        PrinterCardLayout.dense,
      );
    });
  });

  group('the filament tile the pictures draw', () {
    test(
      'the dense card draws the list as rows, the standard one does not',
      () {
        expect(
          previewDrawsRows(layout: PrinterCardLayout.dense, view: AmsView.list),
          isTrue,
        );
        for (final (layout, view) in [
          (PrinterCardLayout.standard, AmsView.list),
          (PrinterCardLayout.dense, AmsView.tiles),
          (PrinterCardLayout.dense, AmsView.short),
        ]) {
          expect(previewDrawsRows(layout: layout, view: view), isFalse);
        }
      },
    );

    test('is taller for tiles than for short tiles, on either card', () {
      for (final layout in PrinterCardLayout.values) {
        expect(
          previewSlotHeight(layout: layout, view: AmsView.tiles),
          greaterThan(previewSlotHeight(layout: layout, view: AmsView.short)),
        );
      }
    });
  });

  group('the picker', () {
    late ProviderContainer container;

    Future<void> pump(WidgetTester tester, {double scale = 1}) async {
      useLogicalWindow(tester, const Size(411, 1400));
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await pumpPhone(
        tester,
        Scaffold(
          body: SingleChildScrollView(
            child: Consumer(
              builder: (context, ref, _) {
                container = ProviderScope.containerOf(context, listen: false);
                return const PrinterCardLayoutPicker();
              },
            ),
          ),
        ),
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        builder: textScaled(scale),
      );
      await tester.pumpAndSettle();
    }

    // The tile's own node, which its texts, its tap and its mark are merged into.
    Finder tile(String id) =>
        find.descendant(of: byLogId(id), matching: find.byType(InkWell));

    bool selected(WidgetTester tester, String id) =>
        tester
            .getSemantics(tile(id))
            .getSemanticsData()
            .flagsCollection
            .isChecked ==
        CheckedState.isTrue;

    testWidgets('shows both layouts, each as a picture of the screen', (
      tester,
    ) async {
      await pump(tester);

      expect(find.byType(PrinterCardLayoutPreview), findsNWidgets(2));
      expect(find.text(pl.printerCardLayoutStandard), findsOneWidget);
      expect(find.text(pl.printerCardLayoutDense), findsOneWidget);
      expect(find.text(pl.printerCardLayoutDenseDesc), findsOneWidget);
    });

    testWidgets('starts on the standard card', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester);

      expect(
        selected(tester, 'app_settings.printer_card_layout.standard'),
        isTrue,
      );
      expect(
        selected(tester, 'app_settings.printer_card_layout.dense'),
        isFalse,
      );
      handle.dispose();
    });

    testWidgets('a tile is named by its title and its description, and is a '
        'button in a group of two', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester);

      final data = tester
          .getSemantics(tile('app_settings.printer_card_layout.dense'))
          .getSemanticsData();
      expect(data.label, contains(pl.printerCardLayoutDense));
      expect(data.label, contains(pl.printerCardLayoutDenseDesc));
      expect(data.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      handle.dispose();
    });

    testWidgets('a tap chooses a layout, saves it and moves the mark', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester);

      await tester.tap(byLogId('app_settings.printer_card_layout.dense'));
      await tester.pumpAndSettle();

      expect(
        container.read(printerCardLayoutProvider),
        PrinterCardLayout.dense,
      );
      expect(
        container.read(settingsRepositoryProvider).loadPrinterCardLayout(),
        PrinterCardLayout.dense,
      );
      expect(
        selected(tester, 'app_settings.printer_card_layout.dense'),
        isTrue,
      );
      expect(
        selected(tester, 'app_settings.printer_card_layout.standard'),
        isFalse,
      );

      await tester.tap(byLogId('app_settings.printer_card_layout.standard'));
      await tester.pumpAndSettle();

      expect(
        container.read(printerCardLayoutProvider),
        PrinterCardLayout.standard,
      );
      handle.dispose();
    });

    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('holds at text ${(scale * 100).round()} %', (tester) async {
        await pump(tester, scale: scale);

        expect(tester.takeException(), isNull);
        for (final id in [
          'app_settings.printer_card_layout.standard',
          'app_settings.printer_card_layout.dense',
        ]) {
          final rect = tester.getRect(byLogId(id));
          expect(rect.height, greaterThanOrEqualTo(48), reason: id);
          expect(rect.right, lessThanOrEqualTo(411), reason: id);
        }
      });
    }
  });
}
