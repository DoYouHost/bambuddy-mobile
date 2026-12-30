import 'package:bambuddy_mobile/data/spoolbuddy_repository.dart';
import 'package:bambuddy_mobile/features/settings/spoolbuddy_providers.dart';
import 'package:bambuddy_mobile/features/settings/spoolbuddy_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';

/// A server that stores what is written, or refuses it.
class _Server {
  final weights = <String, int?>{'sb-1': 20, 'sb-2': 250};
  bool refuses = false;
  bool down = false;

  ResponseBody answer(RequestOptions o) {
    if (down) return jsonReply({'detail': 'boom'}, 500);
    if (o.method == 'PUT') {
      if (refuses) return jsonReply({'detail': 'no'}, 500);
      final id = o.uri.pathSegments[o.uri.pathSegments.length - 2];
      final grams = (o.data as Map)['scan_start_weight'] as int;
      weights[id] = grams;
      return jsonReply({'scan_start_weight': grams});
    }
    return jsonReply([
      for (final MapEntry(:key, :value) in weights.entries)
        {
          'device_id': key,
          'hostname': key == 'sb-1' ? 'spoolbuddy-bench' : '',
          'online': true,
          'scan_start_weight': ?value,
        },
    ]);
  }
}

void main() {
  late _Server server;
  late RequestLog log;
  setUp(() => server = _Server());

  Future<void> pump(WidgetTester tester, {double scale = 1}) async {
    final dio = testDio()..httpClientAdapter = ScriptedAdapter(server.answer);
    log = captureRequests(dio);
    await pumpPhone(
      tester,
      const SpoolBuddyScreen(),
      builder: textScaled(scale),
      overrides: [
        fakeServerProfileOverride(),
        spoolbuddyRepositoryProvider.overrideWithValue(
          SpoolBuddyRepository(dio),
        ),
      ],
    );
    await tester.pumpAndSettle();
  }

  final more = byLogId('spoolbuddy.weight_more');
  final less = byLogId('spoolbuddy.weight_less');
  Future<void> saved(WidgetTester tester) async {
    await tester.pump(ScanStartWeightNotifier.debounce);
    await tester.pump();
    await tester.pump();
  }

  testWidgets('each device shows its weight; one without a name its id', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('spoolbuddy-bench'), findsOneWidget);
    expect(find.text('sb-2'), findsOneWidget);
    expect(find.text('20\u00a0g'), findsOneWidget);
    expect(find.text('250\u00a0g'), findsOneWidget);
  });

  testWidgets('quick taps are one write, answered with "Saved" and then the '
      'hint again', (tester) async {
    await pump(tester);

    await tester.tap(more.first);
    await tester.pump();
    await tester.tap(more.first);
    await tester.pump();
    expect(find.text('30\u00a0g'), findsOneWidget);
    await saved(tester);

    expect(find.text(pl.maintenanceSaved), findsOneWidget);
    // Replayed by `spoolbuddy_scale_contract_test.dart`.
    expectSentAsRecorded('spoolbuddy_weight', writesOf(log.requests));

    await tester.pump(ScanStartWeightNotifier.savedShownFor);
    expect(find.text(pl.maintenanceSaved), findsNothing);
    expect(find.text('30\u00a0g'), findsOneWidget);
  });

  testWidgets('a refused weight says so and goes back to the stored one', (
    tester,
  ) async {
    server.refuses = true;
    await pump(tester);

    await tester.tap(less.first);
    await saved(tester);
    await tester.pump();

    expect(find.text(pl.scanStartWeightFailed), findsOneWidget);
    expect(find.text('20\u00a0g'), findsOneWidget);
    await tester.pump(ScanStartWeightNotifier.failureShownFor);
    expect(find.text(pl.scanStartWeightFailed), findsNothing);
  });

  testWidgets('the ends of the range switch their button off', (tester) async {
    server.weights
      ..['sb-1'] = scanStartWeightMin
      ..['sb-2'] = scanStartWeightMax;
    await pump(tester);

    bool enabled(Finder f) =>
        tester
            .widget<IconButton>(
              find.descendant(of: f, matching: find.byType(IconButton)),
            )
            .onPressed !=
        null;
    expect(enabled(less.first), isFalse);
    expect(enabled(more.first), isTrue);
    expect(enabled(less.last), isTrue);
    expect(enabled(more.last), isFalse);
  });

  testWidgets('leaving right after a tap still saves it', (tester) async {
    await pump(tester);
    await tester.tap(more.first);
    await tester.pump();
    await tester.pumpAndSettle(const Duration(milliseconds: 10));

    Navigator.of(tester.element(find.byType(SpoolBuddyScreen))).pop();
    await saved(tester);
    await tester.pumpAndSettle();

    expect(server.weights['sb-1'], 25);
    await tester.pump(ScanStartWeightNotifier.failureShownFor);
  });

  testWidgets('devices without the setting leave an explanation', (
    tester,
  ) async {
    server.weights.updateAll((_, _) => null);
    await pump(tester);
    expect(find.text(pl.spoolbuddyNone), findsOneWidget);
  });

  testWidgets('a failed read can be tried again', (tester) async {
    server.down = true;
    await pump(tester);
    expect(find.text('spoolbuddy-bench'), findsNothing);

    server.down = false;
    await tester.tap(find.text(pl.retry));
    await tester.pumpAndSettle();
    expect(find.text('spoolbuddy-bench'), findsOneWidget);
  });

  for (final scale in testTextScales) {
    testWidgets('fits at $scale', (tester) async {
      usePhoneWindow(tester);
      await pump(tester, scale: scale);
      expect(tester.takeException(), isNull);
      expect(more, findsWidgets);
    });
  }
}
