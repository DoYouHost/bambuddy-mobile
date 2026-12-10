import 'dart:convert';
import 'dart:typed_data';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/server_label_printer.dart';
import 'package:bambuddy_mobile/core/models/spool_label.dart';
import 'package:bambuddy_mobile/data/server_label_printer_repository.dart';
import 'package:bambuddy_mobile/data/server_settings_repository.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers each request with the next entry, repeating the last: a status and
/// a body, or null for a request that never gets through.
class _Server implements HttpClientAdapter {
  _Server(this.answers);

  final List<(int, Object?)?> answers;
  final asked = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    asked.add('${options.method} ${options.path}');
    final answer = answers.length > 1 ? answers.removeAt(0) : answers.single;
    if (answer == null) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'down',
      );
    }
    return ResponseBody.fromString(
      jsonEncode(answer.$2),
      answer.$1,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

ServerLabelPrinterRepository _repo(_Server server) =>
    ServerLabelPrinterRepository(Dio()..httpClientAdapter = server);

(int, Object?) _job(String state, {int printed = 0, String? error}) =>
    (200, {'state': state, 'printed': printed, 'total': 3, 'error': error});

/// Follows a job to its end on a fake clock; [wait] is how long it may take.
LabelJobOutcome _follow(
  _Server server, {
  Duration wait = const Duration(minutes: 1),
}) {
  LabelJobOutcome? outcome;
  fakeAsync((async) {
    withClock(async.getClock(DateTime(2026, 12, 8)), () {
      _repo(server).follow('j1').then((o) => outcome = o);
      async.elapse(wait);
    });
  });
  return outcome!;
}

void main() {
  test('a tape changed on the server arrives though the shared flags are '
      'still held', () async {
    // Without `settings:read` the low-stock threshold keeps the shared flags
    // alive for the whole session.
    var tape = '62';
    final container = ProviderContainer(
      overrides: [
        serverSettingsRepositoryProvider.overrideWithValue(
          ServerSettingsRepository(
            Dio()
              ..httpClientAdapter = _Server([
                (200, {'label_printer_configured': true}),
              ]),
          ),
        ),
        serverLabelFlagsProvider.overrideWith(
          (ref) async => {
            'label_printer_configured': true,
            'label_printer_tape': tape,
          },
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(serverUiFlagsProvider, (_, _) {});

    Future<String?> held() async {
      final screen = container.listen(serverLabelPrinterProvider, (_, _) {});
      await container.read(serverLabelFlagsProvider.future);
      final value = screen.read()?.tape;
      screen.close();
      await container.pump();
      return value;
    }

    expect(await held(), '62');
    tape = '29';
    expect(await held(), '29');
  });

  group('the flags', () {
    test('a server without the feature says nothing', () {
      expect(serverLabelPrinterFrom(null), isNull);
      expect(serverLabelPrinterFrom(const {}), isNull);
    });

    test('configured, tape, and odd values', () {
      expect(
        serverLabelPrinterFrom({
          'label_printer_configured': true,
          'label_printer_tape': '62',
        }),
        (configured: true, tape: '62'),
      );
      expect(
        serverLabelPrinterFrom({
          'label_printer_configured': 'yes',
          'label_printer_tape': '',
        }),
        (configured: false, tape: null),
      );
    });
  });

  group('the roll', () {
    test('a length within the server\'s range, comma or dot', () {
      expect(parseRollLength('40'), 40);
      expect(parseRollLength(' 62,5 '), 62.5);
      expect(parseRollLength('20'), 20);
      expect(parseRollLength('200'), 200);
      for (final bad in [
        '19.9',
        '200.1',
        '',
        '  ',
        'abc',
        '1e9',
        'NaN',
        '-40',
      ]) {
        expect(parseRollLength(bad), isNull, reason: bad);
      }
    });

    test('die-cut keeps its own length, whatever was typed', () {
      expect(RollSpec.from('29x90', '')!.lengthMm, 90);
      expect(RollSpec.from('62', ''), isNull);
      expect(RollSpec.from('62', '40')!.toJson(), {
        'tape': '62',
        'length_mm': 40.0,
      });
    });

    test('the tape starts on the choice, then the printer\'s', () {
      const holds62 = (configured: true, tape: '62');
      expect(rollTapeFor('29', holds62), '29');
      expect(rollTapeFor(null, holds62), '62');
      expect(rollTapeFor('99', holds62), '62');
      expect(rollTapeFor(null, (configured: true, tape: null)), '50');
      expect(rollTapeFor(null, (configured: false, tape: null)), '62');
      expect(rollTapeFor(null, null), '62');
    });

    test('one print stays within both caps', () {
      expect(printCapProblem(100, 40), isNull);
      expect(printCapProblem(101, 20), PrintCapProblem.tooMany);
      expect(printCapProblem(100, 40.1), PrintCapProblem.tooLong);
      final ids = [for (var i = 0; i < 250; i++) i];
      expect(
        [for (final c in chunksForPrint(ids, 20)) c.length],
        [100, 100, 50],
      );
      expect(chunksForPrint(ids, 200).first, hasLength(20));
      expect(chunksForPrint(const [], 40), isEmpty);
    });

    test('a print goes out black on white, without a file\'s options', () {
      final request = SpoolLabelRequest(
        spoolIds: const [3, 1],
        template: SpoolLabelTemplate.roll,
        roll: const RollSpec('62', 40),
        format: SpoolLabelFormat.png,
        fields: const {SpoolLabelField.qr},
      );

      expect(request.toPrintJson(), {
        'spool_ids': [3, 1],
        'template': 'roll',
        'roll': {'tape': '62', 'length_mm': 40.0},
        'monochrome': true,
        'fields': ['qr'],
      });
      expect(request.toJson()['roll'], {'tape': '62', 'length_mm': 40.0});
    });
  });

  group('the settings rows', () {
    test('absent on a server without the feature', () {
      expect(ServerLabelPrinterSettings.fromSettings(const {}), isNull);
    });

    test('empty values read as the server\'s defaults', () {
      final read = ServerLabelPrinterSettings.fromSettings({
        'label_printer_type': '',
        'label_printer_host': null,
        'label_printer_model': '',
        'label_printer_tape': '',
      })!;

      expect(read.isOn, isFalse);
      expect(read.model, 'QL-820NWB');
      expect(read.tape, '50');
    });

    test('a save writes only what changed, the address trimmed', () {
      const saved = ServerLabelPrinterSettings(
        type: brotherQlType,
        host: '10.0.0.5',
      );

      expect(saved.changesFrom(saved), isEmpty);
      expect(saved.copyWith(host: ' 10.0.0.5 ').changesFrom(saved), isEmpty);
      expect(saved.copyWith(tape: '62', host: 'a.local').changesFrom(saved), {
        'label_printer_host': 'a.local',
        'label_printer_tape': '62',
      });
    });

    test('a test result with and without a status', () {
      final full = LabelPrinterTestResult.fromJson({
        'status': {
          'media_width_mm': 62,
          'media_type': 'continuous',
          'errors': ['cover open'],
        },
      });
      expect(full.mediaWidthMm, 62);
      expect(full.errors, ['cover open']);
      for (final none in [
        null,
        'ok',
        {'status': null},
      ]) {
        expect(LabelPrinterTestResult.fromJson(none).errors, isEmpty);
        expect(LabelPrinterTestResult.fromJson(none).mediaWidthMm, isNull);
      }
    });
  });

  group('queueing', () {
    test('a 202 without a job id is not a queued print', () async {
      final dio = Dio()
        ..httpClientAdapter = _Server([
          (202, {'total': 1}),
        ]);

      await expectLater(
        queueLabelPrint(dio, '/x', const {}),
        throwsA(isA<ApiException>()),
      );
    });

    test('the job id and count are what the server says', () async {
      final dio = Dio()
        ..httpClientAdapter = _Server([
          (202, {'job_id': 'ab', 'total': 2}),
        ]);

      expect(await queueLabelPrint(dio, '/x', const {}), (id: 'ab', total: 2));
    });
  });

  group('following a job', () {
    test('until it is done', () {
      final server = _Server([
        _job('queued'),
        _job('printing', printed: 1),
        _job('done', printed: 3),
      ]);

      final outcome = _follow(server);

      expect(outcome.problem, isNull);
      expect(outcome.printed, 3);
      expect(server.asked, hasLength(3));
      expect(server.asked.first, 'GET /api/v1/labels/print-jobs/j1');
    });

    test('a failure carries the server\'s sentence and the count', () {
      final outcome = _follow(
        _Server([_job('failed', printed: 1, error: 'Cover open')]),
      );

      expect(outcome.problem, LabelJobProblem.failed);
      expect(outcome.message, 'Cover open');
      expect(outcome.printed, 1);
    });

    test('a job the server forgot', () {
      expect(
        _follow(
          _Server([
            (404, {'detail': 'gone'}),
          ]),
        ).problem,
        LabelJobProblem.unknown,
      );
    });

    test('a blip is ridden out, five failures in a row are not', () {
      final blip = _Server([null, null, null, null, _job('done', printed: 3)]);
      expect(_follow(blip).problem, isNull);

      final down = _Server([null]);
      expect(_follow(down).problem, LabelJobProblem.unreachable);
      expect(down.asked, hasLength(5));
    });

    test('waiting in the queue does not count against the time limit', () {
      final queued = _Server([
        for (var i = 0; i < 40 * 60; i++) _job('queued'),
        _job('done', printed: 3),
      ]);

      expect(_follow(queued, wait: const Duration(hours: 1)).problem, isNull);
    });

    test('a state this app does not know cannot run for ever', () {
      expect(
        _follow(
          _Server([_job('cancelled')]),
          wait: const Duration(minutes: 31),
        ).problem,
        LabelJobProblem.timedOut,
      );
    });

    test('a sign-in refusal is not asked again, and is said', () {
      final server = _Server([
        (401, {'detail': 'Not authenticated'}),
      ]);

      final outcome = _follow(server);

      expect(outcome.problem, LabelJobProblem.refused);
      expect(outcome.error, isA<AuthException>());
      expect(server.asked, hasLength(1));
    });

    test('an answer that is no job is a failure, not a crash', () {
      expect(
        _follow(
          _Server([
            (200, ['nope']),
          ]),
        ).problem,
        LabelJobProblem.unreachable,
      );
    });

    test('printing for half an hour is given up on', () {
      expect(
        _follow(
          _Server([_job('printing', printed: 2)]),
          wait: const Duration(minutes: 31),
        ).problem,
        LabelJobProblem.timedOut,
      );
    });
  });
}
