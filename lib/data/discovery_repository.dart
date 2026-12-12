import 'package:dio/dio.dart';

import '../core/api/api_exceptions.dart';
import '../core/api/dio_json.dart';
import '../core/api/endpoints.dart';
import '../core/models/discovery.dart';

/// Network discovery for the Add-Printer flow: environment info, subnet scan,
/// and the list of printers found so far. All endpoints require the
/// `DISCOVERY_SCAN` permission (missing → [AuthException] forbidden).
class DiscoveryRepository {
  DiscoveryRepository(this._dio);

  final Dio _dio;

  Future<DiscoveryInfo> info() => guard(() async {
    return _dio.getObject(Endpoints.discoveryInfo, DiscoveryInfo.fromJson);
  });

  /// Start a background subnet scan; poll [scanStatus] until `running` is false.
  Future<ScanStatus> startScan(
    String subnet, {
    double timeout = 1.0,
    DiscoveryKind kind = DiscoveryKind.bambu,
  }) => guard(() async {
    return _dio.postObject(
      switch (kind) {
        DiscoveryKind.bambu => Endpoints.discoveryScan,
        DiscoveryKind.moonraker => Endpoints.discoveryMoonrakerScan,
        DiscoveryKind.octoprint => Endpoints.discoveryOctoprintScan,
      },
      ScanStatus.fromJson,
      data: {'subnet': subnet, 'timeout': timeout},
    );
  });

  Future<ScanStatus> scanStatus({DiscoveryKind kind = DiscoveryKind.bambu}) =>
      guard(() async {
        return _dio.getObject(switch (kind) {
          DiscoveryKind.bambu => Endpoints.discoveryScanStatus,
          DiscoveryKind.moonraker => Endpoints.discoveryMoonrakerScanStatus,
          DiscoveryKind.octoprint => Endpoints.discoveryOctoprintScanStatus,
        }, ScanStatus.fromJson);
      });

  /// Start SSDP multicast discovery (native installs). Poll [discoveredPrinters]
  /// and call [stopSsdp] when done.
  Future<void> startSsdp({double duration = 10.0}) => guard(() async {
    await _dio.post<Map<String, dynamic>>(
      Endpoints.discoveryStart,
      queryParameters: {'duration': duration},
    );
  });

  Future<void> stopSsdp() => guard(() async {
    await _dio.post<Map<String, dynamic>>(Endpoints.discoveryStop);
  });

  Future<List<DiscoveredPrinter>> discoveredPrinters({
    DiscoveryKind kind = DiscoveryKind.bambu,
  }) => guard(() async {
    final res = await _dio.get<List<dynamic>>(switch (kind) {
      DiscoveryKind.bambu => Endpoints.discoveryPrinters,
      DiscoveryKind.moonraker => Endpoints.discoveryMoonrakerPrinters,
      DiscoveryKind.octoprint => Endpoints.discoveryOctoprintPrinters,
    });
    return [
      for (final e in res.data ?? const [])
        if (e is Map) DiscoveredPrinter.fromJson(Map<String, dynamic>.from(e)),
    ];
  });
}
