import 'dart:convert';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:bambuddy_mobile/features/common/api_failure_snack.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

/// The screen half of the funnel.
///
/// Most of our error handling never builds an `ActionOutcome` — a widget holds a
/// context, so it words the failure where it catches it. The recording used to
/// ride inside the outcome's constructor, so all of that reached the user and
/// none of the log.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DiagnosticRecorder recorder;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    recorder = testRecorder(
      facts: const SessionFacts(
        app: '0.12.1+1201000',
        extra: {'flavor': 'mobile'},
      ),
    );
    addTearDown(recorder.discard);
    await recorder.start();
  });

  Future<List<Map<String, dynamic>>> failures() async {
    final jsonl = await recorder.stop();
    return [
      for (final line in const LineSplitter().convert(jsonl))
        if (jsonDecode(line) case final Map<String, dynamic> row
            when row['evt'] == 'action_failed')
          row,
    ];
  }

  /// Pumps a screen and hands back its messenger, which every call site
  /// captures before the request it is about to make.
  Future<ScaffoldMessengerState> harness(WidgetTester tester) async {
    late ScaffoldMessengerState messenger;
    await tester.pumpWidget(
      plApp(
        Builder(
          builder: (context) {
            messenger = ScaffoldMessenger.of(context);
            return const Scaffold(body: SizedBox.shrink());
          },
        ),
      ),
    );
    return messenger;
  }

  testWidgets('after the app is gone it is recorded as reaching nobody', (
    tester,
  ) async {
    final messenger = await harness(tester);
    await tester.pumpWidget(const SizedBox.shrink());

    showApiFailure(
      messenger,
      const ApiException(AppErrorCode.serverUnreachable),
      pl,
      action: 'printer.pause',
    );

    expect((await failures()).single['shown'], isFalse);
  });

  testWidgets('the user reads the server\'s own reason, and it is recorded', (
    tester,
  ) async {
    final messenger = await harness(tester);

    showApiFailure(
      messenger,
      const AuthException(
        AppErrorCode.forbidden,
        detail: "API key does not have 'can_control_printer' permission",
        method: 'POST',
        path: '/api/v1/printers/1/print/pause',
      ),
      pl,
      action: 'printer.pause',
    );
    await tester.pump();

    expect(find.textContaining('can_control_printer'), findsOneWidget);

    final rows = await failures();
    expect(rows, hasLength(1));
    expect(rows.single['action'], 'printer.pause');
    expect(rows.single['path'], '/api/v1/printers/1/print/pause');
    expect(rows.single.containsKey('shown'), isFalse);
  });

  testWidgets('a feature may word one status better and still be recorded', (
    tester,
  ) async {
    final messenger = await harness(tester);

    showApiFailure(
      messenger,
      const ApiException(AppErrorCode.badResponse, statusCode: 409),
      pl,
      action: 'tag_manage.rename',
      message: 'A tag with that name exists',
    );
    await tester.pump();

    expect(find.text('A tag with that name exists'), findsOneWidget);

    final rows = await failures();
    expect(rows.single['action'], 'tag_manage.rename');
    expect(rows.single['status'], 409);
  });

  testWidgets(
    'a screen left mid-request records the failure and shows nothing',
    (tester) async {
      await harness(tester);

      // Null messenger is the call site saying "there is nobody to tell". The
      // failure still happened, and without the record it is indistinguishable
      // from a save that worked.
      showApiFailure(
        null,
        const ApiException(AppErrorCode.badResponse, statusCode: 500),
        pl,
        action: 'spool_form.save',
      );
      await tester.pump();

      expect(find.byType(SnackBar), findsNothing);

      final rows = await failures();
      expect(rows, hasLength(1));
      expect(rows.single['action'], 'spool_form.save');
      expect(rows.single['shown'], isFalse);
    },
  );
}
