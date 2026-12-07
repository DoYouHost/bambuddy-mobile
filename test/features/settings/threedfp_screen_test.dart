import 'dart:async';
import 'dart:convert';

import 'package:bambuddy_mobile/data/threedfp_repository.dart';
import 'package:bambuddy_mobile/features/settings/threedfp_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';

ResponseBody _json(Object? body, [int status = 200]) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

class _Server {
  bool connected = false;

  /// One answer per poll; the last one stands.
  List<String> polls = ['complete'];
  int polled = 0;

  /// Holds the answer of the first poll back until completed.
  Completer<void>? holdFirstPoll;

  ResponseBody answer(RequestOptions o) {
    switch (o.path.replaceFirst('/api/v1/threedfp/', '')) {
      case 'status':
        return _json({'connected': connected});
      case 'account':
        return _json({
          'email': 'jan@example.com',
          'plan': 'free',
          'active_scopes': ['filaments:read'],
          'quota': {'limit': 100, 'remaining': 97},
          'upgrade_url': 'https://3dfilamentprofiles.com/upgrade',
        });
      case 'device/start':
        return _json({
          'user_code': 'ABCD-1234',
          'verification_uri_complete': 'https://3dfilamentprofiles.com/device',
          'interval': 2,
          'expires_in': 60,
        });
      case 'device/poll':
        final status = polls[polled < polls.length ? polled : polls.length - 1];
        polled++;
        if (status == 'complete') connected = true;
        final held = holdFirstPoll;
        if (held != null && polled == 1) {
          return ResponseBody(
            Stream.fromFuture(
              held.future.then(
                (_) => utf8.encode(jsonEncode({'status': status})),
              ),
            ),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        return _json({'status': status});
      case 'disconnect':
        connected = false;
        return _json({'success': true});
    }
    return _json({'detail': 'Not Found'}, 404);
  }
}

void main() {
  late _Server server;
  late ScriptedAdapter adapter;
  setUp(() => server = _Server());

  Future<void> pump(WidgetTester tester, {double textScale = 1}) async {
    usePhoneWindow(tester, dp: 1200);
    adapter = ScriptedAdapter(server.answer);
    final dio = testDio()..httpClientAdapter = adapter;
    await pumpPhone(
      tester,
      const ThreeDfpScreen(),
      builder: textScaled(textScale),
      overrides: [
        noServerProfileOverride,
        threedfpRepositoryProvider.overrideWithValue(ThreeDfpRepository(dio)),
      ],
    );
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, String id) async {
    await tester.ensureVisible(byLogId(id));
    await settle(tester);
    await tester.tap(byLogId(id));
    await settle(tester);
  }

  Future<void> wait(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await settle(tester);
  }

  testWidgets('connecting: the code, a poll, then the account', (tester) async {
    server.polls = ['authorization_pending', 'complete'];
    await pump(tester);

    await tap(tester, 'threedfp.connect');
    expect(find.text('ABCD-1234'), findsOneWidget);

    await wait(tester, 4);

    expect(server.polled, 2);
    expect(
      find.text(pl.threedfpConnectedAs('jan@example.com')),
      findsOneWidget,
    );
    expect(find.text(pl.threedfpQuota(97, 100)), findsOneWidget);
    expect(find.text(pl.threedfpSyncNeedsApi), findsOneWidget);

    await tap(tester, 'threedfp.disconnect');

    expect(byLogId('threedfp.connect'), findsOneWidget);
    expectSentAsRecorded('threedfp_connect', writesOf(adapter.requests));
  });

  testWidgets('cancelling stops asking', (tester) async {
    server.polls = ['authorization_pending'];
    await pump(tester);
    await tap(tester, 'threedfp.connect');

    await tap(tester, 'threedfp.cancel');
    final asked = server.polled;
    // Past the code's lifetime: a countdown left running would report it.
    await wait(tester, 61);

    expect(server.polled, asked);
    expect(find.text(pl.threedfpExpired), findsNothing);
    expect(byLogId('threedfp.connect'), findsOneWidget);
  });

  testWidgets('a poll left over from a cancelled code does not stop the next', (
    tester,
  ) async {
    server.polls = ['authorization_pending'];
    final held = server.holdFirstPoll = Completer<void>();
    await pump(tester);
    await tap(tester, 'threedfp.connect');
    await wait(tester, 2);
    await tap(tester, 'threedfp.cancel');
    await tap(tester, 'threedfp.connect');
    // The new code's first poll falls due while the old one is still out.
    await wait(tester, 3);
    held.complete();
    await wait(tester, 1);
    final asked = server.polled;

    await wait(tester, 6);

    expect(server.polled, greaterThan(asked));
    await tap(tester, 'threedfp.cancel');
  });

  testWidgets('slow_down asks five seconds less often', (tester) async {
    server.polls = ['slow_down', 'authorization_pending'];
    await pump(tester);
    await tap(tester, 'threedfp.connect');

    await wait(tester, 2);
    final first = server.polled;
    // Past the old 2 s interval, short of the new 7 s one.
    await wait(tester, 3);
    expect(server.polled, first);
    await wait(tester, 3);

    expect(server.polled, greaterThan(first));
    await tap(tester, 'threedfp.cancel');
  });

  testWidgets('a refusal says so', (tester) async {
    server.polls = ['access_denied'];
    await pump(tester);
    await tap(tester, 'threedfp.connect');

    await wait(tester, 3);

    expect(find.text(pl.threedfpDenied), findsOneWidget);
    expect(byLogId('threedfp.connect'), findsOneWidget);
  });

  testWidgets('the code runs out', (tester) async {
    server.polls = ['authorization_pending'];
    await pump(tester);
    await tap(tester, 'threedfp.connect');

    await wait(tester, 61);

    expect(find.text(pl.threedfpExpired), findsOneWidget);
  });

  testWidgets('back after the code ran out: expired, not asked', (
    tester,
  ) async {
    server.polls = ['authorization_pending'];
    await pump(tester);
    await tap(tester, 'threedfp.connect');
    final asked = server.polled;

    // The clock moves while the app is away; its timers have not run yet.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    (tester.binding as AutomatedTestWidgetsFlutterBinding).elapseBlocking(
      const Duration(seconds: 90),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);

    expect(server.polled, asked);
    expect(find.text(pl.threedfpExpired), findsOneWidget);
  });

  testWidgets('leaving mid-pairing leaves nothing running', (tester) async {
    server.polls = ['authorization_pending'];
    await pump(tester);
    await tap(tester, 'threedfp.connect');

    await tester.pumpWidget(const SizedBox());
    final asked = server.polled;
    await wait(tester, 10);

    expect(server.polled, asked);
    expect(tester.takeException(), isNull);
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('pairing and account fit (×$scale)', (tester) async {
      await pump(tester, textScale: scale);
      await tap(tester, 'threedfp.connect');
      expect(tester.takeException(), isNull);

      await wait(tester, 3);

      expect(byLogId('threedfp.disconnect'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
