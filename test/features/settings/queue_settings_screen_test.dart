import 'dart:async';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/data/server_settings_repository.dart';
import 'package:bambuddy_mobile/features/settings/queue_settings_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';
import 'queue_settings_pump.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';

/// The screen answers two questions the wire cannot: which rows this server
/// has, and whether this session may write them. Both are gates that fail
/// silently when wrong — an unknown key is written and dropped, a refused write
/// leaves a row reading the opposite of the truth — so both are pinned here.
void main() {
  group('inventory colours', () {
    Future<RequestLog> pumpColours(
      WidgetTester tester,
      Map<String, dynamic> served, {
      AuthMode authMode = AuthMode.none,
      double textScale = 1,
    }) => pumpQueueSettings(
      tester,
      served,
      authMode: authMode,
      textScale: textScale,
      routes: (server) => server.onPut(
        Endpoints.appSettingsUpdate,
        (s) => s.reply(200, {...served, 'filament_override_inventory': true}),
        data: {'filament_override_inventory': true},
      ),
    );

    final row = find.text(pl.queueSettingsInventoryColoursTitle);
    const off = {'filament_override_inventory': false};

    for (final scale in testTextScales) {
      testWidgets('turning them on sends that key alone, at $scale', (
        tester,
      ) async {
        final log = await pumpColours(tester, off, textScale: scale);

        await tester.ensureVisible(row);
        await tester.tap(row);
        await tester.pumpAndSettle();

        expect(log.statuses.last, 200, reason: 'the exact-body mock matched');
        expect(tester.takeException(), isNull);
        // Replayed by `inventory_colours_contract_test.dart`.
        expectSentAsRecorded(
          'queue_inventory_colours',
          writesOf(log.requests.where((r) => r.method == 'PUT')),
        );
      });
    }

    testWidgets('a server before them has no such switch', (tester) async {
      await pumpColours(tester, const {'queue_shortest_first': false});

      expect(row, findsNothing);
    });

    // The web hides it too: the built-in inventory is not used there.
    testWidgets('neither does a Spoolman install', (tester) async {
      await pumpColours(tester, const {...off, 'spoolman_enabled': 'true'});

      expect(row, findsNothing);
    });

    testWidgets('an API key sees the state and cannot change it', (
      tester,
    ) async {
      await pumpColours(tester, const {
        'filament_override_inventory': true,
      }, authMode: AuthMode.apiKey);

      final toggle = tester.widget<Switch>(
        find.descendant(
          of: find.ancestor(of: row, matching: find.byType(Row)),
          matching: find.byType(Switch),
        ),
      );
      expect(toggle.value, isTrue);
      expect(toggle.onChanged, isNull);
    });
  });

  /// The queue block as a current server answers it. `GET /settings` always
  /// carries every field the schema knows, so a modern server has all of them.
  Map<String, dynamic> modernSettings({
    bool keepWarm = true,
    bool preheat = true,
  }) => {
    'require_plate_clear': false,
    'queue_shortest_first': true,
    'queue_max_concurrent_uploads': 4,
    'preheat_enabled': preheat,
    'preheat_max_wait_seconds': 900,
    'preheat_soak_seconds': 300,
    'queue_keep_bed_warm': keepWarm,
    'queue_keep_warm_bed_temp': 90,
    'queue_keep_warm_max_minutes': 120,
  };

  Future<_FakeSettingsRepo> pumpScreen(
    WidgetTester tester,
    Map<String, dynamic> settings, {
    AuthMode authMode = AuthMode.none,
    AppApiException? failWith,
    CurrentUser? user,
    double viewHeight = 5400,
  }) async {
    // The default 800x600 window builds only the first section of the list,
    // and every gate this file is about sits further down it. A phone-shaped
    // window puts the whole screen on one page.
    usePhoneWindow(tester, dp: viewHeight / 3);

    final repo = _FakeSettingsRepo(settings, failWith: failWith);
    var built = 0;
    await pumpPhone(
      tester,
      const QueueSettingsScreen(),
      overrides: [
        fakeServerProfileOverride(authMode: authMode),
        currentUserOverride(user),
        serverSettingsRepositoryProvider.overrideWith(
          (ref) => built++ == 0 ? repo : repo.reconnected(),
        ),
      ],
    );
    await tester.pumpAndSettle();
    return repo;
  }

  /// The provider container behind the pumped screen.
  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(
        tester.element(find.byType(QueueSettingsScreen)),
        listen: false,
      );

  /// The switch belonging to the row titled [title].
  Switch switchFor(WidgetTester tester, String title) => tester.widget<Switch>(
    find.descendant(
      of: find.ancestor(of: find.text(title), matching: find.byType(Row)),
      matching: find.byType(Switch),
    ),
  );

  group('what the server has', () {
    testWidgets('a server that knows none of them shows no section at all', (
      tester,
    ) async {
      await pumpScreen(tester, const {'use_slicer_api': true});

      expect(
        find.text(pl.queueSettingsQueueHeader.toUpperCase()),
        findsNothing,
      );
      expect(
        find.text(pl.queueSettingsKeepWarmHeader.toUpperCase()),
        findsNothing,
      );
      expect(find.byType(Switch), findsNothing);
      expect(find.byType(Slider), findsNothing);
      // Not a blank grey page: a settings map that came back empty means
      // either an old server or a read that failed, and the user is owed the
      // sentence and a way to retry.
      expect(find.text(pl.queueSettingsUnavailable), findsOneWidget);
    });

    testWidgets('a modern server shows all three sections', (tester) async {
      await pumpScreen(tester, modernSettings());

      for (final header in [
        pl.queueSettingsQueueHeader,
        pl.queueSettingsPreheatHeader,
        pl.queueSettingsKeepWarmHeader,
      ]) {
        expect(find.text(header.toUpperCase()), findsOneWidget);
      }
      expect(find.text(pl.queueSettingsKeepWarmTitle), findsOneWidget);
    });

    testWidgets('every slider says what its number changes', (tester) async {
      await pumpScreen(tester, modernSettings());

      // A switch reads on/off; a slider reads "4", which says nothing on its
      // own. "Files uploaded to 2 printers at once" was the row that proved it.
      final sliders = tester.widgetList<SettingsSlider>(
        find.byType(SettingsSlider),
      );
      expect(sliders, hasLength(5));
      for (final slider in sliders) {
        expect(slider.subtitle, isNotNull, reason: slider.tag);
        expect(find.text(slider.subtitle!), findsOneWidget);
      }
    });

    testWidgets('a server with only part of the block shows only that part', (
      tester,
    ) async {
      // Keep-warm without preheat is not a shape any release has, but a partial
      // response is exactly what the per-key gate exists to survive.
      await pumpScreen(tester, const {
        'require_plate_clear': false,
        'queue_keep_bed_warm': false,
        'queue_keep_warm_bed_temp': 90,
      });

      expect(
        find.text(pl.queueSettingsQueueHeader.toUpperCase()),
        findsOneWidget,
      );
      expect(
        find.text(pl.queueSettingsKeepWarmHeader.toUpperCase()),
        findsOneWidget,
      );
      expect(
        find.text(pl.queueSettingsPreheatHeader.toUpperCase()),
        findsNothing,
        reason: 'no preheat key answered, so no preheat row to write',
      );
      expect(
        find.text(pl.queueSettingsKeepWarmOffNote),
        findsOneWidget,
        reason:
            'the note is about the bed-temperature row, and this server '
            'has that one',
      );
      // The keep-warm section is there, minus the row the server lacks: the
      // bed temperature has a slider, the hold duration has none.
      expect(find.text(pl.queueSettingsKeepWarmTitle), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);
    });
  });

  testWidgets('a note is not shown for rows the server does not have', (
    tester,
  ) async {
    // The master switch without any of the rows under it: an explanation of
    // why those rows are greyed explains nothing when there are none.
    await pumpScreen(tester, const {
      'preheat_enabled': false,
      'queue_keep_bed_warm': false,
    });

    expect(find.text(pl.queueSettingsPreheatTitle), findsOneWidget);
    expect(find.text(pl.queueSettingsPreheatOffNote), findsNothing);
    expect(find.text(pl.queueSettingsKeepWarmTitle), findsOneWidget);
    expect(find.text(pl.queueSettingsKeepWarmOffNote), findsNothing);
  });

  // #1898, from 1.2.6 on. A server before it sends none of the three keys,
  // and the section goes with them.
  group('print outcome', () {
    final outcome = {
      'default_confirm_outcome': false,
      'confirm_outcome_external_prints': true,
      'confirm_default_good_on_plate_clear': false,
    };

    testWidgets('a server that knows them shows the section', (tester) async {
      await pumpScreen(tester, {
        ...modernSettings(),
        ...outcome,
      }, viewHeight: 9000);

      expect(
        find.text(pl.queueSettingsOutcomeHeader.toUpperCase()),
        findsOneWidget,
      );
      expect(
        switchFor(tester, pl.queueSettingsOutcomeExternalTitle).value,
        isTrue,
      );
    });

    testWidgets('an older server has no such section', (tester) async {
      await pumpScreen(tester, modernSettings());

      expect(
        find.text(pl.queueSettingsOutcomeHeader.toUpperCase()),
        findsNothing,
      );
    });

    testWidgets('each switch writes its own key', (tester) async {
      final repo = await pumpScreen(tester, {
        ...modernSettings(),
        ...outcome,
      }, viewHeight: 9000);

      await tester.tap(find.text(pl.queueSettingsOutcomeDefaultTitle));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.queueSettingsOutcomeExternalTitle));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pl.queueSettingsOutcomePlateClearTitle));
      await tester.pumpAndSettle();

      expect(repo.writes, [
        {'default_confirm_outcome': true},
        {'confirm_outcome_external_prints': false},
        {'confirm_default_good_on_plate_clear': true},
      ]);
    });
  });

  group('reading new spools before a job (server #3131)', () {
    Map<String, dynamic> served({bool? on = false}) => {
      ...modernSettings(),
      'queue_reread_unidentified_spools': ?on,
    };

    Future<RequestLog> pumpReal(
      WidgetTester tester,
      Map<String, dynamic> settings, {
      AuthMode authMode = AuthMode.none,
      double textScale = 1,
    }) => pumpQueueSettings(
      tester,
      settings,
      authMode: authMode,
      textScale: textScale,
      routes: (server) => server.onPut(
        Endpoints.appSettingsUpdate,
        (s) => s.reply(200, served(on: true)),
        data: {'queue_reread_unidentified_spools': true},
      ),
    );

    testWidgets('a server without the key has no such switch', (tester) async {
      await pumpReal(tester, served(on: null));

      expect(find.text(pl.queueSettingsRereadSpoolsTitle), findsNothing);
      expect(find.text(pl.queueSettingsShortestFirstTitle), findsOneWidget);
    });

    testWidgets('turning it on sends that key alone', (tester) async {
      final log = await pumpReal(tester, served());

      await tester.tap(find.text(pl.queueSettingsRereadSpoolsTitle));
      await tester.pumpAndSettle();

      expect(log.statuses.last, 200, reason: 'the exact-body mock matched');
      expect(
        switchFor(tester, pl.queueSettingsRereadSpoolsTitle).value,
        isTrue,
      );
      // Replayed by `settings_contract_test.dart`.
      expectSentAsRecorded(
        'queue_reread_spools',
        writesOf(log.requests.where((r) => r.method == 'PUT')),
      );
    });

    testWidgets('an API key reads it and cannot change it', (tester) async {
      await pumpReal(tester, served(on: true), authMode: AuthMode.apiKey);

      final row = switchFor(tester, pl.queueSettingsRereadSpoolsTitle);
      expect(row.value, isTrue);
      expect(row.onChanged, isNull);
    });

    for (final scale in testTextScales) {
      testWidgets('lays out at ${scale}x text', (tester) async {
        // An overflow is a FlutterError, which fails the test on its own.
        await pumpReal(tester, served(), textScale: scale);

        expect(find.text(pl.queueSettingsRereadSpoolsDesc), findsOneWidget);
      });
    }
  });

  group('switching on a printer that waits for its plate (server #3345)', () {
    Map<String, dynamic> served({bool? on = false}) => {
      ...modernSettings(),
      'queue_wake_awaiting_plate_clear': ?on,
    };

    Future<RequestLog> pumpReal(
      WidgetTester tester,
      Map<String, dynamic> settings, {
      AuthMode authMode = AuthMode.none,
      double textScale = 1,
    }) => pumpQueueSettings(
      tester,
      settings,
      authMode: authMode,
      textScale: textScale,
      routes: (server) => server.onPut(
        Endpoints.appSettingsUpdate,
        (s) => s.reply(200, served(on: true)),
        data: {'queue_wake_awaiting_plate_clear': true},
      ),
    );

    testWidgets('a server without the key has no such switch', (tester) async {
      await pumpReal(tester, served(on: null));

      expect(find.text(pl.queueSettingsWakeTitle), findsNothing);
      expect(find.text(pl.queueSettingsPlateClearTitle), findsOneWidget);
    });

    testWidgets('turning it on sends that key alone', (tester) async {
      final log = await pumpReal(tester, served());

      await tester.tap(find.text(pl.queueSettingsWakeTitle));
      await tester.pumpAndSettle();

      expect(log.statuses.last, 200, reason: 'the exact-body mock matched');
      expect(switchFor(tester, pl.queueSettingsWakeTitle).value, isTrue);
      // Replayed by `settings_contract_test.dart`.
      expectSentAsRecorded(
        'queue_wake_awaiting_plate',
        writesOf(log.requests.where((r) => r.method == 'PUT')),
      );
    });

    testWidgets('an API key reads it and cannot change it', (tester) async {
      await pumpReal(tester, served(on: true), authMode: AuthMode.apiKey);

      final row = switchFor(tester, pl.queueSettingsWakeTitle);
      expect(row.value, isTrue);
      expect(row.onChanged, isNull);
    });

    for (final scale in testTextScales) {
      testWidgets('lays out at ${scale}x text', (tester) async {
        await pumpReal(tester, served(), textScale: scale);

        expect(find.text(pl.queueSettingsWakeDesc), findsOneWidget);
      });
    }
  });

  group('writing', () {
    testWidgets('a switch writes exactly its own key', (tester) async {
      final repo = await pumpScreen(tester, modernSettings());

      await tester.tap(find.text(pl.queueSettingsKeepWarmTitle));
      await tester.pumpAndSettle();

      expect(repo.writes, [
        {'queue_keep_bed_warm': false},
      ]);
    });

    testWidgets('a refusal puts the switch back and says why', (tester) async {
      final repo = await pumpScreen(
        tester,
        modernSettings(keepWarm: false),
        // A named account the server told us holds everything, and a route that
        // disagrees. That is the case `/auth/me` has been wrong about before.
        authMode: AuthMode.jwt,
        user: const CurrentUser(id: 1, username: 'ola', isAdmin: true),
        failWith: const AuthException(
          AppErrorCode.forbidden,
          detail: 'Missing required permissions: settings:update',
        ),
      );

      expect(
        find.text(pl.queueSettingsReadOnlyPermission),
        findsNothing,
        reason: 'nothing refused yet, so the form is offered',
      );

      await tester.tap(find.text(pl.queueSettingsKeepWarmTitle));
      await tester.pumpAndSettle();

      expect(repo.writes, hasLength(1), reason: 'it did try');
      expect(
        find.text(pl.queueSettingsReadOnlyPermission),
        findsOneWidget,
        reason: 'the refusal closes the form instead of failing every tap',
      );
      final keepWarm = tester.widget<Switch>(
        find.descendant(
          of: find.ancestor(
            of: find.text(pl.queueSettingsKeepWarmTitle),
            matching: find.byType(Row),
          ),
          matching: find.byType(Switch),
        ),
      );
      expect(
        keepWarm.value,
        isFalse,
        reason: 'reverted to what the server has',
      );
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('dragging a slider writes once, on release', (tester) async {
      final repo = await pumpScreen(tester, modernSettings());

      // Held down and moved, not `drag`, which lifts the finger for you and
      // would assert after the release it is meant to be testing.
      final finger = await tester.startGesture(
        tester.getCenter(find.byType(Slider).first),
      );
      await finger.moveBy(const Offset(60, 0));
      await tester.pump();
      expect(repo.writes, isEmpty, reason: 'still dragging');

      await finger.up();
      await tester.pumpAndSettle();
      expect(repo.writes, hasLength(1));
      expect(repo.writes.single.keys, ['queue_max_concurrent_uploads']);
      expect(
        repo.writes.single['queue_max_concurrent_uploads'],
        greaterThan(4),
        reason: 'dragged right from the 4 the server holds',
      );
    });

    testWidgets('a dependent slider is greyed while its master is off', (
      tester,
    ) async {
      await pumpScreen(tester, modernSettings(preheat: false));

      expect(find.text(pl.queueSettingsPreheatOffNote), findsOneWidget);
      final sliders = tester
          .widgetList<Slider>(find.byType(Slider))
          .where((s) => s.onChanged == null);
      expect(
        sliders,
        hasLength(2),
        reason: 'the two preheat durations, and nothing else',
      );
    });
  });

  group('one write does not undo another', () {
    testWidgets('a failing write reverts only its own row', (tester) async {
      final repo = await pumpScreen(tester, modernSettings(keepWarm: false));
      // One write left hanging and another failing under it. The first is held
      // open deliberately: letting it finish would refetch the settings and
      // repair the state, hiding the very thing this asserts.
      final holding = Completer<void>();
      repo.gates['require_plate_clear'] = holding;
      repo.failKey = 'queue_keep_bed_warm';

      await tester.tap(find.text(pl.queueSettingsPlateClearTitle));
      await tester.pump();
      await tester.tap(find.text(pl.queueSettingsKeepWarmTitle));
      await tester.pumpAndSettle();

      expect(repo.writes, hasLength(2));
      expect(
        switchFor(tester, pl.queueSettingsPlateClearTitle).value,
        isTrue,
        reason: 'its own write is still on its way; nothing reverted it',
      );
      expect(
        switchFor(tester, pl.queueSettingsKeepWarmTitle).value,
        isFalse,
        reason: 'the write that failed is the one that goes back',
      );

      holding.complete();
      await tester.pumpAndSettle();
    });
  });

  group('two writes to one row', () {
    testWidgets('a refusal puts back what the server confirmed, not the '
        'value before the first write', (tester) async {
      final repo = await pumpScreen(tester, modernSettings());
      await tester.tap(find.text(pl.queueSettingsPlateClearTitle));
      await tester.pumpAndSettle();
      expect(switchFor(tester, pl.queueSettingsPlateClearTitle).value, isTrue);

      repo.failKey = 'require_plate_clear';
      await tester.tap(find.text(pl.queueSettingsPlateClearTitle));
      await tester.pumpAndSettle();

      expect(
        switchFor(tester, pl.queueSettingsPlateClearTitle).value,
        isTrue,
        reason: 'the first write was confirmed, so that is what goes back',
      );
    });

    testWidgets('a second write refused after the first was confirmed ends on '
        'what the server holds', (tester) async {
      final repo = await pumpScreen(tester, modernSettings());
      final holdingFirst = Completer<void>();
      final holdingRefusal = Completer<void>();
      repo.gates['require_plate_clear'] = holdingFirst;
      repo.failIf = (body) => body['require_plate_clear'] == false;
      repo.refuseAfter = holdingRefusal;

      await tester.tap(find.text(pl.queueSettingsPlateClearTitle));
      await tester.pump();
      await tester.tap(find.text(pl.queueSettingsPlateClearTitle));
      await tester.pump();
      // The first lands while the second is still out, then the second fails.
      holdingFirst.complete();
      await tester.pumpAndSettle();
      holdingRefusal.complete();
      await tester.pumpAndSettle();

      expect(repo.writes, hasLength(2));
      expect(
        switchFor(tester, pl.queueSettingsPlateClearTitle).value,
        isTrue,
        reason: 'the first write was confirmed while the second was in flight',
      );
    });
  });

  testWidgets('nothing is writable until the verdict is in', (tester) async {
    // `permissionProvider` answers "yes" for an identity it does not know yet,
    // so the lock waits for `/auth/me`. Until it answers the controls stay off:
    // lighting them up invites a tap that can only end in a 403, and the lock
    // banner then lands on top of it.
    final repo = _FakeSettingsRepo(modernSettings());
    final verdict = Completer<CurrentUser?>();
    usePhoneWindow(tester, dp: 1800);
    addTearDown(tester.view.reset);

    await pumpPhone(
      tester,
      const QueueSettingsScreen(),
      overrides: [
        fakeServerProfileOverride(authMode: AuthMode.jwt),
        currentUserProvider.overrideWith(() => _HeldUser(verdict.future)),
        serverSettingsRepositoryProvider.overrideWithValue(repo),
      ],
    );
    // The settings are in; the verdict is still out.
    await tester.pumpAndSettle();

    for (final s in tester.widgetList<Switch>(find.byType(Switch))) {
      expect(s.onChanged, isNull, reason: 'unresolved is not writable');
    }
    expect(
      find.text(pl.queueSettingsReadOnlyPermission),
      findsNothing,
      reason: 'and no banner flashes up for a session that turns out allowed',
    );

    verdict.complete(const CurrentUser(id: 1, username: 'ola', isAdmin: true));
    await tester.pumpAndSettle();
    expect(
      tester.widgetList<Switch>(find.byType(Switch)).first.onChanged,
      isNotNull,
      reason: 'the admin can write once the verdict lands',
    );
  });

  group('after a write', () {
    testWidgets('the reply is taken as the answer, with no second read', (
      tester,
    ) async {
      final repo = await pumpScreen(tester, modernSettings(keepWarm: false));
      final readsAfterLoad = repo.reads;

      await tester.tap(find.text(pl.queueSettingsKeepWarmTitle));
      await tester.pumpAndSettle();

      expect(repo.writes, hasLength(1));
      expect(
        repo.reads,
        readsAfterLoad,
        reason:
            'PUT answers with the whole of AppSettings; asking again is a '
            'request that can only agree, or fail',
      );
      expect(switchFor(tester, pl.queueSettingsKeepWarmTitle).value, isTrue);
    });

    testWidgets('a read that fails afterwards cannot blank the screen', (
      tester,
    ) async {
      final repo = await pumpScreen(tester, modernSettings(keepWarm: false));

      await tester.tap(find.text(pl.queueSettingsKeepWarmTitle));
      await tester.pumpAndSettle();

      // Whatever else asks for the settings next, a dropped answer must not
      // take the rows away under a save that worked.
      repo.readFails = true;
      await containerOf(tester).read(serverSettingsProvider.notifier).refresh();
      await tester.pumpAndSettle();

      expect(find.text(pl.queueSettingsUnavailable), findsNothing);
      expect(switchFor(tester, pl.queueSettingsKeepWarmTitle).value, isTrue);
    });
  });

  testWidgets('pull-to-refresh re-asks whether this session may write', (
    tester,
  ) async {
    // A 403 latches the form shut. The controls that would prove the
    // permission came back are the ones being greyed, so without the refresh
    // re-reading the verdict there is no way out short of restarting the app.
    final repo = await pumpScreen(
      tester,
      modernSettings(keepWarm: false),
      authMode: AuthMode.jwt,
      user: const CurrentUser(id: 1, username: 'ola', isAdmin: true),
      failWith: const AuthException(AppErrorCode.forbidden),
      // Short enough that the list really overscrolls, which is what the
      // refresh gesture needs.
      viewHeight: 1500,
    );

    // The top row, because the short window this test needs to overscroll at
    // all does not build the ones further down.
    await tester.tap(find.text(pl.queueSettingsPlateClearTitle));
    await tester.pumpAndSettle();
    expect(find.text(pl.queueSettingsReadOnlyPermission), findsOneWidget);

    repo.allowAgain();
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(find.text(pl.queueSettingsReadOnlyPermission), findsNothing);
    expect(
      switchFor(tester, pl.queueSettingsPlateClearTitle).onChanged,
      isNotNull,
      reason: 'the form reopens without restarting the app',
    );
  });

  group('who may write', () {
    testWidgets('an API-key session reads the values and cannot change them', (
      tester,
    ) async {
      final repo = await pumpScreen(
        tester,
        modernSettings(),
        authMode: AuthMode.apiKey,
      );

      expect(find.text(pl.queueSettingsReadOnlyApiKey), findsOneWidget);
      expect(
        find.text(pl.queueSettingsKeepWarmTitle),
        findsOneWidget,
        reason: 'the value stays readable — the verdict is on the write',
      );
      for (final s in tester.widgetList<Switch>(find.byType(Switch))) {
        expect(s.onChanged, isNull);
      }

      await tester.tap(find.text(pl.queueSettingsKeepWarmTitle));
      await tester.pumpAndSettle();
      expect(repo.writes, isEmpty);
    });

    testWidgets('an account without settings:update is told which one it is', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        modernSettings(),
        authMode: AuthMode.jwt,
        user: const CurrentUser(
          id: 1,
          username: 'ola',
          isAdmin: false,
          permissions: {'queue:read'},
          permissionsKnown: true,
        ),
      );

      expect(find.text(pl.queueSettingsReadOnlyPermission), findsOneWidget);
      expect(find.text(pl.queueSettingsReadOnlyApiKey), findsNothing);
    });

    testWidgets('a server with authentication off is writable, not locked', (
      tester,
    ) async {
      // The case the administration gate gets wrong: nobody is signed in, and
      // `RequirePermissionIfAuthEnabled` has nobody to refuse.
      final repo = await pumpScreen(tester, modernSettings());

      expect(find.text(pl.queueSettingsReadOnlyApiKey), findsNothing);
      expect(find.text(pl.queueSettingsReadOnlyPermission), findsNothing);

      await tester.tap(find.text(pl.queueSettingsPlateClearTitle));
      await tester.pumpAndSettle();
      expect(repo.writes, [
        {'require_plate_clear': true},
      ]);
    });
  });
}

/// `/auth/me` answering when the test says so.
class _HeldUser extends CurrentUserNotifier {
  _HeldUser(this._answer);
  final Future<CurrentUser?> _answer;

  @override
  Future<CurrentUser?> build() => _answer;
}

/// The settings route with nothing behind it. Extends the real repository so
/// the screen's own provider wiring is what is under test.
class _FakeSettingsRepo extends ServerSettingsRepository {
  _FakeSettingsRepo(this._settings, {this.failWith}) : super(Dio());

  Map<String, dynamic> _settings;
  AppApiException? failWith;

  /// A write naming one of these keys waits for its completer. Held per key,
  /// not one for all of them: the point of the test below is a write that is
  /// still in flight while another one has already failed.
  final Map<String, Completer<void>> gates = {};

  /// A write that is refused when this says so about its body, whatever its key.
  bool Function(Map<String, dynamic> body)? failIf;

  /// A refusal waits for this before it is thrown.
  Completer<void>? refuseAfter;

  /// A write naming this key is refused; every other one succeeds. Lets a test
  /// fail exactly one of two writes that are in flight together.
  String? failKey;

  /// How many times the settings were read. A save must not cause one.
  int reads = 0;

  /// The next read answers with nothing, as a failed one does.
  bool readFails = false;

  /// The bodies `PUT /settings/` was given, in order.
  final List<Map<String, dynamic>> writes = [];

  @override
  Future<Map<String, dynamic>> fetch() async {
    reads++;
    return readFails ? const {} : _settings;
  }

  @override
  Future<Map<String, dynamic>> update(Map<String, dynamic> changes) async {
    writes.add(changes);
    for (final key in changes.keys) {
      // Held once: the write that comes after it on the same key is not.
      final gate = gates.remove(key);
      if (gate != null) await gate.future;
    }
    final failure =
        changes.containsKey(failKey) || (failIf?.call(changes) ?? false)
        ? const ApiException(AppErrorCode.badResponse, statusCode: 500)
        : failWith;
    if (failure == null) return _settings = {..._settings, ...changes};
    await refuseAfter?.future;
    // What `watching` does in the real repository, which this one bypasses.
    if (failure.code == AppErrorCode.forbidden) {
      writableCapability.observeRefusal();
    }
    throw failure;
  }

  /// The permission an administrator just granted back.
  void allowAgain() => failWith = null;

  /// The same server behind a rebuilt repository, as an invalidation gives
  /// the app: the settings carry over, the latch starts fresh.
  _FakeSettingsRepo reconnected() =>
      _FakeSettingsRepo(_settings, failWith: failWith);
}
