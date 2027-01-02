import 'package:app_util/app_util.dart';
import 'package:dio/dio.dart';

import '../core/api/api_exceptions.dart';
import '../core/api/endpoints.dart';
import '../core/api/observed_capability.dart';

/// The server's own `AppSettings` — configuration every user of that server
/// shares, as opposed to the preferences this phone keeps for itself.
class ServerSettingsRepository {
  ServerSettingsRepository(this._dio);

  final Dio _dio;

  /// Whether [other] talks to the same server. A pull to refresh makes a new
  /// repository, so comparing the instances would take it for another server.
  bool sameServerAs(ServerSettingsRepository other) =>
      identical(_dio, other._dio);

  /// Unversioned because `PUT /settings/` is as old as the server: the only
  /// question left to watch is the permission, and a 403 is what answers it.
  final writableCapability = ObservedCapability.unversioned();

  /// Best-effort: most callers are feature gates on screens that render anyway.
  Future<Map<String, dynamic>> fetch() => _bestEffort(Endpoints.appSettings);

  /// [Endpoints.uiFlags], best-effort like [fetch]: empty on an older server
  /// and on any failure.
  Future<Map<String, dynamic>> fetchUiFlags() => _bestEffort(Endpoints.uiFlags);

  /// [Endpoints.uiPreferences], best-effort like [fetch].
  Future<Map<String, dynamic>> fetchUiPreferences() =>
      _bestEffort(Endpoints.uiPreferences);

  Future<Map<String, dynamic>> _bestEffort(String path) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(path);
      final data = res.data;
      return data == null ? const {} : asJsonRecord(data);
    } on DioException {
      return const {};
    }
  }

  /// Partial write: the body is dumped `exclude_unset=True`, so keys not named
  /// keep their rows. Answers the settings the server holds afterwards.
  Future<Map<String, dynamic>> update(Map<String, dynamic> changes) =>
      writableCapability.watching(() => _put(changes));

  /// [update] keeping a 400 or 422's sentence, for a value the server judges.
  Future<Map<String, dynamic>> updateSaying(
    Map<String, dynamic> changes,
  ) async {
    DioException? refused;
    try {
      return await writableCapability.watching(() async {
        try {
          return await _put(changes);
        } on DioException catch (e) {
          refused = e;
          rethrow;
        }
      });
    } on AppApiException {
      final raw = refused;
      if (raw != null) throw mapDioExceptionKeepingDetail(raw);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _put(Map<String, dynamic> changes) async {
    final res = await _dio.put<Map<String, dynamic>>(
      Endpoints.appSettingsUpdate,
      data: changes,
    );
    final data = res.data;
    return data == null ? const <String, dynamic>{} : asJsonRecord(data);
  }
}
