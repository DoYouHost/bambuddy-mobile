import 'package:app_util/app_util.dart';
import 'package:dio/dio.dart';

import '../core/api/api_exceptions.dart';
import '../core/api/endpoints.dart';
import '../core/api/observed_capability.dart';
import '../core/models/threedfp.dart';

/// 3D Filament Profiles through the server (#2981). Each user connects their
/// own account; the server holds the token.
///
/// Refusals reach the caller as [AppApiException] with the status the server
/// chose: 409 not connected (or 3DFP dropped the connection), 402 not in the
/// plan, 429 the monthly limit, 400 a query it cannot read.
class ThreeDfpRepository {
  ThreeDfpRepository(this._dio);

  final Dio _dio;

  /// Whether this session may use an account at all: an older server has no
  /// route (404), and a user or key without the right is refused (403).
  late final capability = ObservedCapability.unversioned(
    whenUnknown: false,
    probe: status,
  );

  /// Null where [capability] is not there.
  Future<ThreeDfpStatus?> status() => capability.watching(
    () async {
      final res = await _dio.get<Map<String, dynamic>>(
        Endpoints.threedfpStatus,
      );
      return ThreeDfpStatus.fromJson(res.data ?? const {});
    },
    absent: () => null,
    absentOn: treat404AsAbsent,
    observing: treat404AsAbsent,
  );

  /// [guard] for the account's routes: a 403 on any of them, a right taken
  /// away mid-session, settles [capability] too. 3DFP's own refusals reach the
  /// app as other statuses, and a 404 here can be a filament that is not there.
  Future<T> _asked<T>(Future<T> Function() request) =>
      capability.watching(request);

  Future<ThreeDfpAccount> account() => _asked(() async {
    final res = await _dio.get<Map<String, dynamic>>(Endpoints.threedfpAccount);
    return ThreeDfpAccount.fromJson(res.data ?? const {});
  });

  Future<ThreeDfpDeviceCode> deviceStart() => _asked(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      Endpoints.threedfpDeviceStart,
    );
    return ThreeDfpDeviceCode.fromJson(res.data ?? const {});
  });

  Future<ThreeDfpPoll> devicePoll() => _asked(() async {
    final res = await _dio.post<Map<String, dynamic>>(
      Endpoints.threedfpDevicePoll,
    );
    return ThreeDfpPoll.fromWire(res.data?['status']);
  });

  Future<void> disconnect() =>
      _asked(() => _dio.post<dynamic>(Endpoints.threedfpDisconnect));

  /// A barcode answers every filament carrying it, as summaries; an id or a
  /// link to a filament's page answers that one, whole.
  Future<List<ThreeDfpFilament>> lookup(String query) => _asked(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      Endpoints.threedfpLookup,
      queryParameters: {'q': query},
    );
    final results = res.data?['results'];
    return [
      if (results is List)
        for (final row in results.whereType<Map<String, dynamic>>())
          ?ThreeDfpFilament.fromJson(row),
    ];
  });

  Future<ThreeDfpFilament> filament(int id) => _asked(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      Endpoints.threedfpFilament(id),
    );
    final filament = ThreeDfpFilament.fromJson(res.data ?? const {});
    if (filament == null) {
      throw ApiException(AppErrorCode.badResponse, statusCode: res.statusCode);
    }
    return filament;
  });

  /// Which filament a spool is linked to; the outer null is a server with no
  /// links. Asks nothing of the caller's 3DFP account.
  Future<({int? filamentId})?> spoolLink({
    required bool spoolman,
    required int spoolId,
  }) => guardAbsent(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      Endpoints.threedfpSpoolLink(spoolman: spoolman, spoolId: spoolId),
    );
    return (filamentId: toIntOrNull(res.data?['filament_id']));
  }, null);

  /// A null [filamentId] unlinks.
  Future<void> setSpoolLink({
    required bool spoolman,
    required int spoolId,
    required int? filamentId,
  }) => guard(
    () => _dio.put<dynamic>(
      Endpoints.threedfpSpoolLink(spoolman: spoolman, spoolId: spoolId),
      data: {'filament_id': filamentId},
    ),
  );
}
