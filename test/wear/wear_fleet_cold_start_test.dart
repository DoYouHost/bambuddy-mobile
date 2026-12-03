import 'dart:async';

import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/watch/watch_config_sync.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:bambuddy_mobile/wear/screens/wear_home.dart';
import 'package:bambuddy_mobile/wear/wear_app.dart';
import 'package:bambuddy_mobile/wear/screens/wear_printer_control_screen.dart';
import 'package:bambuddy_mobile/wear/wear_fleet_cache.dart';
import 'package:bambuddy_mobile/wear/wear_providers.dart';
import 'package:bambuddy_mobile/wear/wear_transport.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers.dart';

/// A relay that has been asked but has not answered — the 4 s the phone gets
/// before the watch gives up on it, which is the whole window this feature
/// exists to fill.
class _HangingTransport implements WearTransport {
  @override
  Future<Never?> getPlug(int printerId) async => null;

  final _answers = <Completer<WearFleet>>[];
  int calls = 0;

  /// Answers everything asked so far and not yet answered — one reply for the
  /// poll a rebuild left out as well as the one it started.
  void answerWith(WearFleet fleet) => _settle((c) => c.complete(fleet));

  void failWith(Object error) => _settle((c) => c.completeError(error));

  void _settle(void Function(Completer<WearFleet>) how) {
    for (final answer in _answers) {
      if (!answer.isCompleted) how(answer);
    }
  }

  @override
  Future<WearFleet> getFleet() {
    calls++;
    final answer = Completer<WearFleet>();
    _answers.add(answer);
    return answer.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not this test\'s');
}

const _printerName = 'X1C';

/// `pumpWear` runs the tree in Polish, so this is the error screen on screen.
const plWearConnectionFailed = 'Błąd połączenia';
const plWearPrinterUnavailable = 'Drukarka niedostępna';
const plRetry = 'Spróbuj ponownie';

Map<String, dynamic> _wire({int progress = 42}) => {
  'printers': [
    {
      'printer': {'id': 7, 'name': _printerName},
      'status': {
        'id': 7,
        'connected': true,
        'state': 'RUNNING',
        'progress': progress,
      },
    },
  ],
  'queuePending': 0,
};

/// A cache already holding last run's fleet.
///
/// A stub rather than a seeded `SharedPreferences`, because [pumpWear] resets
/// the mock store to empty on its way in — and what these tests are about is
/// what the notifier and the screen do *given* a cache. That the real one reads
/// and writes prefs correctly is `wear_fleet_cache_test.dart`.
class _SeededCache implements WearFleetCache {
  _SeededCache([this._fleet]);

  final WearFleet? _fleet;

  /// Answered only for the server it was seeded against, exactly as the real
  /// cache is: what one server said is not an answer about another.
  @override
  WearFleet? load(ServerProfile? profile) =>
      profile?.baseUrl == fakeServerBaseUrl ? _fleet : null;

  @override
  Future<void> save(WearFleet fleet, ServerProfile? profile) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not this test\'s');
}

/// The stored profile, re-read as a fresh instance every time — which is what
/// an invalidate costs and what rebuilds everything watching it. A notifier
/// answering with one constant cannot show this: Riverpod compares with
/// `identical`, so the rebuild would stop at the profile and never reach the
/// fleet.
class _FreshProfile extends ServerProfileNotifier {
  @override
  ServerProfile? build() =>
      ServerProfile(baseUrl: fakeServerBaseUrl, authMode: AuthMode.none);
}

/// A profile the test can change under the app, the way adopting a pushed
/// config does.
class _SwitchableProfile extends ServerProfileNotifier {
  _SwitchableProfile(this._profile);

  ServerProfile? _profile;

  void switchTo(ServerProfile next) {
    _profile = next;
    state = next;
  }

  @override
  ServerProfile? build() => _profile;
}

/// The cache override plus the hanging relay behind it — the cold-start shape
/// all three widget tests set up.
List<Override> _coldStart(WearTransport transport, {WearFleet? cached}) => [
  fakeServerProfileOverride(),
  wearFleetCacheProvider.overrideWithValue(_SeededCache(cached)),
  wearTransportProvider.overrideWithValue(
    HybridWearTransport.restOnly(transport),
  ),
];

void main() {
  testWidgets('cold start paints the cached fleet instead of a spinner, '
      'dimmed until the poll lands', (tester) async {
    final transport = _HangingTransport();

    await pumpWear(
      tester,
      const WearPrinterControlBody(printerId: 7),
      overrides: _coldStart(
        transport,
        cached: wearFleetFromJson(_wire(progress: 42), stale: true),
      ),
    );

    // The poll is still out — and the printer is already on screen.
    expect(transport.calls, 1);
    expect(find.text(_printerName), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(_dimOpacity(tester), 0.6);

    transport.answerWith(wearFleetFromJson(_wire(progress: 80)));
    await tester.pumpAndSettle();

    // Fresh data: same screen, no longer dimmed.
    expect(find.text(_printerName), findsOneWidget);
    expect(_dimOpacity(tester), isNull);
  });

  testWidgets('a failed poll takes the cached frame down with it', (
    tester,
  ) async {
    final transport = _HangingTransport();

    await pumpWear(
      tester,
      const WearPrinterControlBody(printerId: 7),
      overrides: _coldStart(
        transport,
        cached: wearFleetFromJson(_wire(), stale: true),
      ),
    );
    expect(transport.calls, 1, reason: 'the poll is actually out');
    expect(find.text(_printerName), findsOneWidget);

    transport.failWith(StateError('phone unreachable'));
    await tester.pumpAndSettle();

    // The cache buys a first frame, not a licence to keep last run's printers
    // on screen while nothing can be reached. Nothing was ever confirmed this
    // run, so the failure is the answer — dimming it and disabling every button
    // would leave the user looking at a screen with no way to tell why.
    expect(find.text(_printerName), findsNothing);
  });

  testWidgets('no command may be sent from a cached frame', (tester) async {
    final transport = _HangingTransport();

    await pumpWear(
      tester,
      const WearPrinterControlBody(printerId: 7),
      overrides: _coldStart(
        transport,
        cached: wearFleetFromJson(_wire(), stale: true),
      ),
    );

    // A printing X1C: Pause and Stop are both on offer, and both act on a job
    // this frame only remembers.
    expect(find.byType(FilledButton, skipOffstage: false), findsWidgets);
    expect(
      _enabledButtons(tester),
      isEmpty,
      reason: 'a Stop aimed at the last run can land on whatever prints now',
    );
    // And it says why, rather than greying out with no explanation.
    expect(find.text(plWearWaitingForState), findsOneWidget);

    transport.answerWith(wearFleetFromJson(_wire(progress: 80)));
    await tester.pumpAndSettle();

    // Live again: the buttons come back and the line goes away.
    expect(_enabledButtons(tester), isNotEmpty);
    expect(find.text(plWearWaitingForState), findsNothing);
  });

  testWidgets('a cached frame gives way when the connection fails', (
    tester,
  ) async {
    final transport = _HangingTransport();

    await pumpWear(
      tester,
      const WearHome(),
      overrides: _coldStart(
        transport,
        cached: wearFleetFromJson(_wire(), stale: true),
      ),
    );
    expect(find.text(_printerName), findsOneWidget);

    // A frame the cache supplied has never been confirmed by this run, so a
    // failed poll is a failed connection and has to read as one — not as a
    // dimmed screen with every button disabled and nothing said about why.
    transport.failWith(StateError('phone unreachable'));
    await tester.pumpAndSettle();

    expect(find.text(_printerName), findsNothing);
    expect(find.text(plWearConnectionFailed), findsOneWidget);
  });

  testWidgets('confirmed data still survives a dropped poll', (tester) async {
    final transport = _HangingTransport();

    await pumpWear(
      tester,
      const WearHome(),
      overrides: _coldStart(
        transport,
        cached: wearFleetFromJson(_wire(), stale: true),
      ),
    );
    transport.answerWith(wearFleetFromJson(_wire(progress: 80)));
    await tester.pumpAndSettle();
    expect(find.text(_printerName), findsOneWidget);

    // Once a poll has confirmed the fleet, one bad tick must not blank a screen
    // that was right a moment ago — the rule that predates the cache.
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    expect(find.text(_printerName), findsOneWidget);
  });

  testWidgets('a server switch empties the fleet rather than keeping the old '
      'one', (tester) async {
    final transport = _HangingTransport();
    final profile = _SwitchableProfile(
      ServerProfile(baseUrl: fakeServerBaseUrl, authMode: AuthMode.none),
    );

    await pumpWear(
      tester,
      const WearHome(),
      overrides: [
        serverProfileProvider.overrideWith(() => profile),
        wearFleetCacheProvider.overrideWithValue(
          _SeededCache(wearFleetFromJson(_wire(), stale: true)),
        ),
        wearTransportProvider.overrideWithValue(
          HybridWearTransport.restOnly(transport),
        ),
      ],
    );
    expect(find.text(_printerName), findsOneWidget);

    // The watch adopts whatever server the phone pushes at it. What the old one
    // said is not an answer about the new one, so it goes — the cache is keyed
    // by base URL and has nothing for it either.
    profile.switchTo(
      ServerProfile(baseUrl: 'http://other.local', authMode: AuthMode.none),
    );
    await tester.pump();

    expect(find.text(_printerName), findsNothing);
  });

  testWidgets('a cold start that adopts a pushed config still goes live', (
    tester,
  ) async {
    final transport = _HangingTransport();
    // The phone pushes on every launch, and the watch reads that latch in
    // `initState`. This one renames the server it is already on — same host,
    // same auth — so it is adopted with nobody asked, and the profile really
    // does change, which is the rebuild the whole cold start then runs into.
    final pushed = WatchConfig(
      profile: const ServerProfile(
        baseUrl: fakeServerBaseUrl,
        authMode: AuthMode.none,
        label: 'Workshop',
      ),
    );

    await pumpWear(
      tester,
      const WearApp(),
      // `WearApp` builds its own MaterialApp, so it runs in the system locale.
      wrapInApp: false,
      overrides: [
        serverProfileProvider.overrideWith(_FreshProfile.new),
        watchConfigSyncProvider.overrideWithValue(
          FakeWatchConfigSync(pending: pushed),
        ),
        wearFleetCacheProvider.overrideWithValue(
          _SeededCache(wearFleetFromJson(_wire(), stale: true)),
        ),
        wearTransportProvider.overrideWithValue(
          HybridWearTransport.restOnly(transport),
        ),
      ],
    );

    // Last run's fleet, dimmed, while the first poll is out — the point of the
    // cache, and the state the watch used to be stuck in for good.
    expect(find.text(_printerName), findsOneWidget);
    expect(_dimOpacity(tester), 0.6);

    // The adoption lands, the provider is rebuilt under the frame, and the
    // poll that rebuild starts answers.
    await tester.pump();
    await tester.pump();
    transport.answerWith(wearFleetFromJson(_wire()));
    await tester.pumpAndSettle();

    expect(find.text(_printerName), findsOneWidget);
    expect(_dimOpacity(tester), isNull, reason: 'the frame went live');
  });

  testWidgets('a pushed control screen names the failure and offers a retry', (
    tester,
  ) async {
    final transport = _HangingTransport();

    // The picker pushed this, so the home screen that would report the failure
    // is underneath it and the user cannot see it.
    await pumpWear(
      tester,
      const WearPrinterControlBody(printerId: 7),
      overrides: _coldStart(
        transport,
        cached: wearFleetFromJson(_wire(), stale: true),
      ),
    );
    transport.failWith(StateError('phone unreachable'));
    await tester.pumpAndSettle();

    // "Printer unavailable" names a printer that is gone, which is not what
    // happened, and leaves nothing to press.
    expect(find.text(plWearPrinterUnavailable), findsNothing);
    expect(find.text(plWearConnectionFailed), findsOneWidget);
    expect(find.text(plRetry), findsOneWidget);
  });

  testWidgets('the retry on the error screen brings the frame back to life', (
    tester,
  ) async {
    final transport = _HangingTransport();

    await pumpWear(
      tester,
      const WearHome(),
      overrides: _coldStart(
        transport,
        cached: wearFleetFromJson(_wire(), stale: true),
      ),
    );
    transport.failWith(StateError('phone unreachable'));
    await tester.pumpAndSettle();
    expect(find.text(plWearConnectionFailed), findsOneWidget);

    // The retry invalidates the provider, which rebuilds it on the notifier it
    // already has — not a fresh one, which is what the comment here used to
    // claim. Everything the rebuild starts has to reach the screen, or the
    // button is a way into the dimmed frame rather than out of it.
    await tapOnWatch(tester, find.text(plRetry));
    // `pump()` with no duration does not move the clock, and the poll a rebuild
    // starts hangs off a zero-length timer — which only a pump that elapses
    // something runs.
    await tester.pump(Duration.zero);
    expect(transport.calls, 2, reason: 'the rebuild polls again');

    transport.answerWith(wearFleetFromJson(_wire()));
    await tester.pumpAndSettle();

    expect(find.text(plWearConnectionFailed), findsNothing);
    expect(find.text(_printerName), findsOneWidget);
    expect(_dimOpacity(tester), isNull, reason: 'and it went live');
  });

  testWidgets('with no cache the first frame is the spinner it always was', (
    tester,
  ) async {
    final transport = _HangingTransport();

    // No cache: `_SeededCache` answers null, exactly as the real one does on a
    // first run or after a server switch.
    await pumpWear(
      tester,
      const WearPrinterControlBody(printerId: 7),
      overrides: _coldStart(transport),
    );

    expect(find.text(_printerName), findsNothing);

    transport.answerWith(wearFleetFromJson(_wire()));
    await tester.pumpAndSettle();

    expect(find.text(_printerName), findsOneWidget);
    expect(_dimOpacity(tester), isNull);
  });

  test(
    'a successful poll writes the cache the next cold start reads',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final transport = _HangingTransport();
      final container = ProviderContainer(
        retry: neverRetry,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          fakeServerProfileOverride(),
          wearTransportProvider.overrideWithValue(
            HybridWearTransport.restOnly(transport),
          ),
        ],
      );
      addTearDown(container.dispose);

      final first = container.listen(wearFleetProvider, (_, _) {});
      transport.answerWith(wearFleetFromJson(_wire()));
      await container.read(wearFleetProvider.future);
      // The write is deliberately not awaited by the poll, so let it land.
      await pumpEventQueue();
      first.close();

      expect(
        container
            .read(wearFleetCacheProvider)
            .load(container.read(serverProfileProvider)),
        isNotNull,
      );
    },
  );
}

/// `pumpWear` runs the tree in Polish (`plApp`), so this is what the waiting
/// line reads as on screen.
const plWearWaitingForState = 'Oczekiwanie na aktualny stan';

/// Every command button that would actually fire if tapped. `FilledButton` is
/// what every action on this screen is built from — the disabled placeholders
/// among them are exactly the ones this counts as off.
/// Offstage included: a button below the fold is still one the user can reach.
Iterable<FilledButton> _enabledButtons(WidgetTester tester) => tester
    .widgetList<FilledButton>(find.byType(FilledButton, skipOffstage: false))
    .where((b) => b.onPressed != null);

/// The opacity `wearDimIfStale` applied, or null when it applied none. Read off
/// the tree rather than asserted as a widget type, so the test says what the
/// user sees rather than which widget was used to say it.
double? _dimOpacity(WidgetTester tester) {
  final opacities = tester.widgetList<Opacity>(find.byType(Opacity));
  for (final o in opacities) {
    if (o.opacity < 1.0) return o.opacity;
  }
  return null;
}
