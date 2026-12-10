import 'package:bambuddy_mobile/core/settings/ams_view.dart';
import 'package:bambuddy_mobile/features/dashboard/card_collapse_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _container([
  Map<String, Object> initial = const {},
]) async {
  SharedPreferences.setMockInitialValues(initial);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    retry: neverRetry,
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('an install that never chose keeps its cards expanded', () async {
    final container = await _container();

    expect(container.read(printerCardCollapseProvider).isCollapsed(1), isFalse);
  });

  test('the setting is read from the key it is written to', () async {
    final container = await _container({'printer_cards_collapsed': true});

    expect(container.read(printerCardCollapseProvider).isCollapsed(1), isTrue);
  });

  test('toggling one card leaves the others on the setting', () async {
    final container = await _container({'printer_cards_collapsed': true});

    container.read(printerCardCollapseProvider.notifier).set(1, false);

    final collapse = container.read(printerCardCollapseProvider);
    expect(collapse.isCollapsed(1), isFalse);
    expect(collapse.isCollapsed(2), isTrue);
  });

  test('changing the setting puts every card back on it', () async {
    final container = await _container();
    container.read(printerCardCollapseProvider.notifier).set(1, false);
    container.read(printerCardCollapseProvider.notifier).set(2, true);

    await container
        .read(printerCardsCollapsedByDefaultProvider.notifier)
        .set(true);

    final collapse = container.read(printerCardCollapseProvider);
    expect(collapse.isCollapsed(1), isTrue);
    expect(collapse.isCollapsed(2), isTrue);
    expect(
      container.read(settingsRepositoryProvider).loadPrinterCardsCollapsed(),
      isTrue,
    );
  });

  test('a hand toggle is not written down', () async {
    final container = await _container();

    container.read(printerCardCollapseProvider.notifier).set(1, true);

    final prefs = container.read(sharedPreferencesProvider);
    expect(prefs.getKeys(), isEmpty);
  });

  group('AMS view', () {
    AmsView read(ProviderContainer c) => c.read(amsViewProvider);

    test('an install that never chose keeps the detailed rows', () async {
      expect(read(await _container()), AmsView.list);
    });

    test('an install that turned the old switch on keeps its tiles', () async {
      expect(
        read(await _container({'compact_ams_layout': true})),
        AmsView.tiles,
      );
    });

    test('an install that turned the old switch off keeps its rows', () async {
      expect(
        read(await _container({'compact_ams_layout': false})),
        AmsView.list,
      );
    });

    test('a choice made since wins over the old switch', () async {
      final container = await _container({
        'compact_ams_layout': true,
        'ams_view': 'short',
      });

      expect(read(container), AmsView.short);
    });

    test('a value a later version wrote reads as the list, not the old '
        'switch', () async {
      final container = await _container({
        'compact_ams_layout': true,
        'ams_view': 'grid',
      });

      expect(read(container), AmsView.list);
    });

    test(
      'choosing forgets the old compact flag, so it cannot come back',
      () async {
        final container = await _container({'compact_ams_layout': true});

        await container.read(amsViewProvider.notifier).set(AmsView.list);

        expect(
          container
              .read(sharedPreferencesProvider)
              .containsKey('compact_ams_layout'),
          isFalse,
        );
      },
    );

    test('the choice is read from the key it is written to', () async {
      final container = await _container();

      await container.read(amsViewProvider.notifier).set(AmsView.short);

      expect(
        container.read(sharedPreferencesProvider).getString('ams_view'),
        'short',
      );
      container.invalidate(amsViewProvider);
      expect(read(container), AmsView.short);
    });

    test('choosing forgets the stored per-printer switches', () async {
      final container = await _container({
        'compact_ams_printers': '{"1":true}',
      });

      await container.read(amsViewProvider.notifier).set(AmsView.tiles);

      expect(
        container
            .read(sharedPreferencesProvider)
            .containsKey('compact_ams_printers'),
        isFalse,
      );
    });

    test('a choice that outlives its container does not throw', () async {
      final container = await _container();

      final pending = container
          .read(amsViewProvider.notifier)
          .set(AmsView.short);
      container.dispose();

      await expectLater(pending, completes);
    });

    test('the choice does not share a key with another setting', () async {
      final container = await _container({'printer_cards_collapsed': true});

      expect(read(container), AmsView.list);
    });
  });
}
