import 'package:app_util/app_util.dart';
import 'package:dio/dio.dart';

import '../core/api/api_exceptions.dart';
import '../core/api/endpoints.dart';
import '../core/models/spoolbuddy_device.dart';

/// The SpoolBuddy kiosks registered with the server.
class SpoolBuddyRepository {
  SpoolBuddyRepository(this._dio);

  final Dio _dio;

  /// Empty for a server without the route family (404) and for a session the
  /// server refuses (403); anything else is an error.
  Future<List<SpoolBuddyDevice>> devices() => guardAbsent(
    () async {
      final res = await _dio.get<List<dynamic>>(Endpoints.spoolbuddyDevices);
      return [
        for (final row in res.data ?? const [])
          if (row is Map<String, dynamic>) SpoolBuddyDevice.fromJson(row),
      ].where((d) => d.deviceId.isNotEmpty).toList();
    },
    const [],
    statuses: absentOrRefused,
  );

  /// Answers the weight the server stored. It takes 5 to 250 in steps of 5.
  Future<int> setScanStartWeight(String deviceId, int grams) => guard(() async {
    final res = await _dio.put<Map<String, dynamic>>(
      Endpoints.spoolbuddyDeviceScale(deviceId),
      data: {'scan_start_weight': grams},
    );
    return toIntOrNull(res.data?['scan_start_weight']) ?? grams;
  });
}
