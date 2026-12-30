import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/features/settings/archive_settings_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';
import 'queue_settings_pump.dart';

/// `delete_timelapse_from_printer` (server #2842): irreversible on the server's
/// side, so the switch must write exactly its own key, never look on when the
/// server does not have it, and never move for a session that may not write.
void main() {
  Map<String, dynamic> served({bool? on = false}) => {
    'delete_timelapse_from_printer': ?on,
    'queue_shortest_first': true,
  };

  Future<RequestLog> pump(
    WidgetTester tester,
    Map<String, dynamic> settings, {
    AuthMode authMode = AuthMode.none,
    double textScale = 1,
    int putStatus = 200,
    CurrentUser? user,
  }) => pumpQueueSettings(
    tester,
    settings,
    authMode: authMode,
    textScale: textScale,
    screen: const ArchiveSettingsScreen(),
    user: user,
    routes: (server) => server.onPut(
      Endpoints.appSettingsUpdate,
      (s) => putStatus == 200
          ? s.reply(200, served(on: true))
          : s.reply(putStatus, {'detail': 'Missing required permissions'}),
      data: {'delete_timelapse_from_printer': true},
    ),
  );

  testWidgets('a server without the key offers nothing to switch', (
    tester,
  ) async {
    await pump(tester, served(on: null));

    expect(find.text(pl.archiveDeleteTimelapseTitle), findsNothing);
    expect(find.text(pl.queueSettingsUnavailable), findsOneWidget);
  });

  testWidgets('shows what the server holds, and says that off keeps the '
      'videos', (tester) async {
    await pump(tester, served(on: true));

    expect(switchFor(tester, pl.archiveDeleteTimelapseTitle).value, isTrue);
    expect(find.text(pl.archiveDeleteTimelapseDesc), findsOneWidget);
  });

  testWidgets('turning it on sends that key alone', (tester) async {
    final log = await pump(tester, served());

    await tester.tap(find.text(pl.archiveDeleteTimelapseTitle));
    await tester.pumpAndSettle();

    expect(log.statuses.last, 200, reason: 'the exact-body mock matched');
    expect(switchFor(tester, pl.archiveDeleteTimelapseTitle).value, isTrue);
    // Replayed by `settings_contract_test.dart`.
    expectSentAsRecorded(
      'archive_delete_timelapse',
      writesOf(log.requests.where((r) => r.method == 'PUT')),
    );
  });

  testWidgets('a refusal puts the switch back, says why and locks it', (
    tester,
  ) async {
    await pump(
      tester,
      served(),
      putStatus: 403,
      authMode: AuthMode.jwt,
      user: const CurrentUser(id: 1, username: 'ola', isAdmin: true),
    );

    await tester.tap(find.text(pl.archiveDeleteTimelapseTitle));
    await tester.pumpAndSettle();

    final row = switchFor(tester, pl.archiveDeleteTimelapseTitle);
    expect(row.value, isFalse);
    expect(row.onChanged, isNull, reason: 'a refused session stays read-only');
    expect(find.textContaining('Missing required permissions'), findsOneWidget);
  });

  testWidgets('a 400 is told in the server\'s own words', (tester) async {
    await pump(tester, served(), putStatus: 400);

    await tester.tap(find.text(pl.archiveDeleteTimelapseTitle));
    await tester.pumpAndSettle();

    expect(find.text('Missing required permissions'), findsOneWidget);
    expect(find.text(pl.errBadResponse(400)), findsNothing);
    expect(switchFor(tester, pl.archiveDeleteTimelapseTitle).value, isFalse);
  });

  testWidgets('an API key reads it and cannot change it', (tester) async {
    final log = await pump(tester, served(on: true), authMode: AuthMode.apiKey);

    final row = switchFor(tester, pl.archiveDeleteTimelapseTitle);
    expect(row.value, isTrue);
    expect(row.onChanged, isNull);
    expect(find.text(pl.queueSettingsReadOnlyApiKey), findsOneWidget);
    expect(log.requests.where((r) => r.method == 'PUT'), isEmpty);
  });

  for (final scale in testTextScales) {
    testWidgets('lays out at ${scale}x text', (tester) async {
      await pump(tester, served(), textScale: scale);

      expect(find.text(pl.archiveDeleteTimelapseDesc), findsOneWidget);
    });
  }
}
