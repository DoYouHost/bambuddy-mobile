import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_gateway/app_gateway.dart' show GatewayVerdict;
import 'package:app_network/app_network.dart' as wifi;
import 'package:app_server/app_server.dart';

import '../api/gateway_check.dart';
import '../api/tls_overrides.dart';
import '../settings/server_profile.dart';

const _defaultId = 'default';
const _localId = 'local';

/// The addresses requests to [profile] may go to. The local one is among them
/// only with a network to use it on: one that names none counts as usable
/// anywhere.
List<ServerAddress> addressesOf(
  ServerProfile profile,
  List<String> homeNetworks,
) {
  final localUrl = profile.localUrl;
  final wifi = homeNetworks.where((name) => name.trim().isNotEmpty);
  return [
    ServerAddress(id: _defaultId, url: profile.baseUrl),
    if (localUrl != null && wifi.isNotEmpty)
      // Null for a stored URL that is none.
      ?ServerAddress.tryParse({
        'id': _localId,
        'url': localUrl,
        'wifi': wifi.toList(),
      }),
  ];
}

/// The phone's network as `app_network` reads it.
class PhoneNetwork implements NetworkSource {
  const PhoneNetwork();

  @override
  Future<WifiReading> read() async => switch (await wifi.WifiNetwork.read()) {
    wifi.WifiSsid(:final ssid) => OnWifi(ssid),
    wifi.WifiNoSsid(:final reason) => switch (reason) {
      wifi.WifiSsidMissing.notOnWifi => const NotOnWifi(),
      wifi.WifiSsidMissing.permission => const WifiUnknown(
        WifiUnknownReason.permission,
      ),
      wifi.WifiSsidMissing.backgroundPermission => const WifiUnknown(
        WifiUnknownReason.backgroundPermission,
      ),
      wifi.WifiSsidMissing.locationOff => const WifiUnknown(
        WifiUnknownReason.locationOff,
      ),
      wifi.WifiSsidMissing.unavailable => const WifiUnknown(
        WifiUnknownReason.unavailable,
      ),
    },
  };

  @override
  Stream<void> get changes => wifi.WifiNetwork.changes;
}

/// Chooses between [profile]'s addresses in one isolate, started. With a single
/// address it asks the network nothing.
AddressSelector startAddressSelector(
  ServerProfile profile,
  List<String> homeNetworks, {
  NetworkSource network = const PhoneNetwork(),
  void Function(ServerAddress address)? onChange,
}) => AddressSelector(
  addresses: addressesOf(profile, homeNetworks),
  network: network,
  probe: _isOurServer,
  onChange: (address) {
    // Which of the two, and nothing that says where it is.
    DiagnosticRecorder.active?.add(
      LogSource.app,
      'address',
      fields: {'slot': address.id},
    );
    onChange?.call(address);
  },
)..start().ignore();

/// Asks the address who is there with its own certificate and gateway credential
/// and nothing of the sign-in. A redirect is no: a write would not follow it.
Future<bool> _isOurServer(ServerAddress address) async {
  final url = Uri.parse(address.url);
  return await identifyServer(
        url,
        presentedEdgeAccess(url),
        limit: const Duration(seconds: 3),
        follow: false,
      ) ==
      GatewayVerdict.server;
}

extension AddressInUse on AddressSelector {
  Uri get url => Uri.parse(current.url);

  bool get onLocal => current.isConditional;

  /// The base URL for a request made now, once a new network has been judged.
  Future<String> settledUrl() async {
    while (settling != null) {
      await settling;
    }
    return current.url;
  }

  /// A socket to [url], made by [toSocket] from an address, got no answer there.
  void reportSocketFailure(Uri url, Uri Function(String baseUrl) toSocket) {
    final used = current;
    if (toSocket(used.url) == url) reportFailure(used).ignore();
  }
}
