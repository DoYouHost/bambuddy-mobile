import 'package:app_util/app_util.dart';
import 'package:clock/clock.dart';
import 'package:dio/dio.dart';

import '../core/api/api_exceptions.dart';
import '../core/api/endpoints.dart';
import '../core/models/server_label_printer.dart';

/// [guard] that keeps the server's sentence whatever the status: these routes
/// answer 400, 409, 502, 503 and 504 with what is wrong at the label printer,
/// and nothing else carries it.
Future<T> _saying<T>(Future<T> Function() body) async {
  try {
    return await body();
  } on DioException catch (e) {
    final mapped = mapDioException(e);
    final detail = serverDetailOf(e.response?.data);
    if (mapped is! ApiException || detail == null) throw mapped;
    throw ApiException(
      mapped.code,
      statusCode: mapped.statusCode,
      detail: detail,
      method: mapped.method,
      path: mapped.path,
    );
  }
}

/// The server's own words in [e], or null where its `detail` is the app's note
/// for the log (a malformed answer) or there is a translated message instead.
String? serverSaid(AppApiException e) =>
    e.code == AppErrorCode.badResponse ? e.detail : null;

/// Posts a print to [path]; the server answers before anything is printed.
Future<QueuedLabelJob> queueLabelPrint(
  Dio dio,
  String path,
  Map<String, dynamic> body,
) => _saying(() async {
  final res = await dio.post<dynamic>(path, data: body);
  final data = res.data;
  final id = data is Map ? toStringOrNull(data['job_id']) : null;
  if (id == null) {
    throw ApiException(
      AppErrorCode.malformedResponse,
      statusCode: res.statusCode,
      detail: 'No job_id from $path',
    );
  }
  return (id: id, total: toIntOrNull((data as Map)['total']) ?? 0);
});

/// How a followed print ended, [printed] labels out.
class LabelJobOutcome {
  const LabelJobOutcome(this.printed, {this.problem, this.message, this.error});

  final int printed;

  /// Null for a print that finished.
  final LabelJobProblem? problem;

  /// The server's own sentence, for [LabelJobProblem.failed].
  final String? message;

  /// What the server refused the question with, for [LabelJobProblem.refused].
  final AppApiException? error;
}

enum LabelJobProblem {
  /// The printer or the server said no.
  failed,

  /// The server no longer knows the job (restarted, or kept past 15 minutes).
  unknown,

  /// Printing for longer than anyone should wait.
  timedOut,

  /// The server stopped answering while asked.
  unreachable,

  /// The session may no longer ask about the job.
  refused,
}

/// The server's own label printer (#3612): the test print and the print jobs.
class ServerLabelPrinterRepository {
  ServerLabelPrinterRepository(this._dio);

  final Dio _dio;

  static const pollInterval = Duration(seconds: 1);
  static const _giveUpAfter = Duration(minutes: 30);
  static const _failuresInARow = 5;

  Future<LabelPrinterTestResult> test(ServerLabelPrinterSettings values) =>
      _saying(() async {
        final res = await _dio.post<dynamic>(
          Endpoints.labelPrinterTest,
          data: values.toTestJson(),
          // The server waits for the printer before it answers.
          options: Options(receiveTimeout: const Duration(seconds: 60)),
        );
        return LabelPrinterTestResult.fromJson(res.data);
      });

  Future<LabelPrintJob> job(String id) => guard(() async {
    final res = await _dio.get<dynamic>(Endpoints.labelPrintJob(id));
    final data = res.data;
    if (data is! Map<String, dynamic>) {
      throw ApiException(
        AppErrorCode.malformedResponse,
        statusCode: res.statusCode,
        detail: 'No job object',
      );
    }
    return LabelPrintJob.fromJson(data);
  });

  Future<QueuedLabelJob> printProjectLabels(Map<String, dynamic> body) =>
      queueLabelPrint(_dio, Endpoints.projectLabelsPrint, body);

  /// Asks about [id] once a second until it is over (the web's
  /// `waitForLabelJob`). The time limit starts when the job starts printing:
  /// waiting behind other jobs does not count.
  Future<LabelJobOutcome> follow(String id) async {
    DateTime? deadline;
    var printed = 0;
    var failures = 0;
    for (;;) {
      try {
        final state = await job(id);
        failures = 0;
        printed = state.printed;
        switch (state.state) {
          case LabelJobState.done:
            return LabelJobOutcome(printed);
          case LabelJobState.failed:
            return LabelJobOutcome(
              printed,
              problem: LabelJobProblem.failed,
              message: state.error,
            );
          case LabelJobState.printing:
            deadline ??= clock.now().add(_giveUpAfter);
          case LabelJobState.queued:
        }
        if (deadline != null && !clock.now().isBefore(deadline)) {
          return LabelJobOutcome(printed, problem: LabelJobProblem.timedOut);
        }
      } on AppApiException catch (e) {
        // A sign-in problem does not pass by asking again.
        if (e is AuthException || e is EdgeAccessException) {
          return LabelJobOutcome(
            printed,
            problem: LabelJobProblem.refused,
            error: e,
          );
        }
        if (e is ApiException && e.statusCode == 404) {
          return LabelJobOutcome(printed, problem: LabelJobProblem.unknown);
        }
        if (++failures >= _failuresInARow) {
          return LabelJobOutcome(printed, problem: LabelJobProblem.unreachable);
        }
      }
      await Future<void>.delayed(pollInterval);
    }
  }
}
