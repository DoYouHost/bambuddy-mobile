import 'dart:convert';

import 'package:bambuddy_mobile/core/api/action_failure.dart';
import 'package:bambuddy_mobile/core/api/action_outcome.dart';
import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

/// The one vocabulary every feature now answers actions in.
///
/// Four features used to each own an `enum { ok, forbidden, error }`, catch the
/// exception in a notifier that has no `BuildContext`, and hand the widget a
/// code it translated back into wording of its own. The server's explanation
/// died at that flattening, in all four. What these pin is that it no longer
/// does, and that a failure the user is told about leaves a trace a bug report
/// can be read from.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the shape of an outcome', () {
    test('ok is not a failure and has nothing to report', () {
      expect(ActionOutcome.ok.isOk, isTrue);
      expect(ActionOutcome.ok.isForbidden, isFalse);
    });

    test('a refusal is recognisable without reading its text', () {
      // The screens that hide a control rather than complain — smart plugs,
      // AMS drying — branch on this, so it stays a question about the failure
      // and never a string comparison.
      final refused = ActionOutcome.failed(
        const AuthException(AppErrorCode.forbidden, detail: 'nope'),
      );

      expect(refused.isForbidden, isTrue);
      expect(refused.isOk, isFalse);
    });

    test('any other failure is not mistaken for a refusal', () {
      final broken = ActionOutcome.failed(
        const ApiException(AppErrorCode.badResponse, statusCode: 500),
      );

      expect(broken.isForbidden, isFalse);
      expect(broken.isOk, isFalse);
    });

    test('the exception survives intact, which is the whole point', () {
      const original = AuthException(
        AppErrorCode.forbidden,
        detail: "API key does not have 'can_control_printer' permission",
      );

      final outcome = ActionOutcome.failed(original);

      expect(outcome, isA<ActionFailed>());
      expect((outcome as ActionFailed).error, same(original));
    });
  });

  group('runAction', () {
    const boom = ApiException(AppErrorCode.badResponse, statusCode: 400);

    test('a write that lands reports ok', () async {
      expect((await runAction(() async {}, logId: 'x.y')).isOk, isTrue);
    });

    test('a refusal arrives intact rather than as an exception', () async {
      final outcome = await runAction(
        () async => throw boom,
        logId: 'users.save',
      );
      expect(outcome, isA<ActionFailed>());
      expect((outcome as ActionFailed).error, same(boom));
    });

    test('onSuccess runs only when the write landed', () async {
      var refreshed = 0;
      await runAction(
        () async {},
        logId: 'x.y',
        onSuccess: () async => refreshed++,
      );
      expect(refreshed, 1);

      await runAction(
        () async => throw boom,
        logId: 'x.y',
        onSuccess: () async => refreshed++,
      );
      expect(refreshed, 1, reason: 'nothing changed, so nothing to reload');
    });

    test('a reload that fails is the write failing too', () async {
      // Otherwise the screen reports success over a list it could not fetch,
      // and shows the state from before the change as if it were after.
      final outcome = await runAction(
        () async {},
        logId: 'x.y',
        onSuccess: () async => throw boom,
      );
      expect(outcome.isOk, isFalse);
    });

    test('an error that is not from the API is left to blow up', () async {
      // A bug in the app is not something to word for the user.
      await expectLater(
        runAction(() async => throw StateError('bug'), logId: 'x.y'),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('what the report shows', () {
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

    test(
      'a failure the user is told about is recorded with its reason',
      () async {
        // `http` already logs every error response. What it cannot say is which
        // of them stopped somebody — a screen that absorbs a 403 and one that
        // blocks on it look identical there.
        ActionOutcome.failed(
          const AuthException(
            AppErrorCode.forbidden,
            detail: "API key owner does not have 'printers:control' permission",
          ),
          action: 'printer.pause',
        );

        final rows = await failures();
        expect(rows, hasLength(1));
        expect(rows.single['action'], 'printer.pause');
        expect(rows.single['code'], 'forbidden');
        expect(rows.single['reason'], contains('printers:control'));
      },
    );

    test('a 400\'s sentence is not logged, only its status', () async {
      // It echoes what the user sent: `/makerworld/*` bodies stay out of the
      // log, and a reason here would put the host back in.
      ActionOutcome.failed(
        const ApiException(
          AppErrorCode.badResponse,
          statusCode: 400,
          detail:
              "Refusing to download from non-MakerWorld host: 'lan.example'",
        ),
        action: 'makerworld.import_plate',
      );

      final row = (await failures()).single;
      expect(row['status'], 400);
      expect(row['reason'], isNull);
    });

    test('another status keeps its sentence', () async {
      ActionOutcome.failed(
        const ApiException(
          AppErrorCode.badResponse,
          statusCode: 409,
          detail: 'Printer is busy',
        ),
        action: 'queue.start',
      );

      expect((await failures()).single['reason'], 'Printer is busy');
    });

    test('a success writes nothing', () async {
      expect(ActionOutcome.ok.isOk, isTrue);
      expect(await failures(), isEmpty);
    });

    test(
      'a failure is recorded even where the caller named no action',
      () async {
        // The action tag is a nicety; losing the record because a call site did
        // not pass one would be the same silence this replaced.
        ActionOutcome.failed(
          const ApiException(AppErrorCode.badResponse, statusCode: 500),
        );

        final rows = await failures();
        expect(rows, hasLength(1));
        expect(rows.single['status'], 500);
        expect(rows.single.containsKey('action'), isFalse);
      },
    );

    test(
      'the record names the call, so it stands without the http lane',
      () async {
        // Two requests in flight and the `http` record above this one is a coin
        // toss; the method and path make it unambiguous.
        recordActionFailure(
          const AuthException(
            AppErrorCode.forbidden,
            detail: 'nope',
            method: 'POST',
            path: '/api/v1/queue/12/start',
          ),
          action: 'queue.start',
        );

        final rows = await failures();
        expect(rows.single['method'], 'POST');
        expect(rows.single['path'], '/api/v1/queue/12/start');
      },
    );

    test('a message nobody was there to read is marked as such', () async {
      // The screen was left while the request was in flight. Before this the
      // `if (!mounted) return;` dropped it, and a failed save read as a
      // successful one.
      recordActionFailure(
        const ApiException(AppErrorCode.badResponse, statusCode: 500),
        action: 'spool_form.save',
        shown: false,
      );

      final rows = await failures();
      expect(rows.single['shown'], isFalse);
    });

    test('the ordinary row does not carry a shown flag at all', () async {
      // Written only in the negative, like `http`'s `empty` — the row that
      // reached somebody is the common one and stays short.
      recordActionFailure(
        const ApiException(AppErrorCode.badResponse, statusCode: 500),
        action: 'spool_form.save',
      );

      final rows = await failures();
      expect(rows.single.containsKey('shown'), isFalse);
    });
  });
}
