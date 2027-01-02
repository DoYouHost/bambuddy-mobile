import 'dart:async';

import 'package:app_network/app_network.dart' show HomeWifiPermission;
import 'package:app_server/app_server.dart';
import 'package:app_server_ui/app_server_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';

/// Adding a home network, for the two screens that do: the only place in the app
/// that asks for location.
mixin HomeNetworkSteps<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  String get area;
  List<String> get networks;
  Future<void> addNetwork(String ssid);

  /// The phone may be on another network, or the permission another one.
  void onResumed() {}

  late final AppLifecycleListener _lifecycle;

  /// The person is in the system's settings: the network is read on the way back.
  bool _addOnReturn = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (_addOnReturn) {
          _addOnReturn = false;
          unawaited(_addRead());
        }
        onResumed();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Explains, then asks. True when the system's settings were opened instead.
  Future<bool> askForLocation() async {
    var away = false;
    await requestHomeWifiAccess(
      context,
      area: area,
      appName: 'Bambuddy',
      features: AppLocalizations.of(context).homeWifiFeatures,
      status: HomeWifiPermission.status,
      request: HomeWifiPermission.request,
      requestBackground: HomeWifiPermission.requestBackground,
      openAppSettings: () async =>
          away = await HomeWifiPermission.openAppSettings(),
    );
    return away;
  }

  Future<void> addCurrentNetwork() async {
    final away = await askForLocation();
    if (!mounted) return;
    if (away) {
      _addOnReturn = true;
      return;
    }
    await _addRead();
  }

  /// The name first, as it is the person's own; location is what using it takes.
  Future<void> addTypedNetwork(String ssid) async {
    await addNetwork(ssid);
    if (mounted) await askForLocation();
  }

  Future<void> _addRead() async {
    final reading = await ref.read(networkSourceProvider).read();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final server = ServerLocalizations.of(context);
    final problem = switch (reading) {
      OnWifi(:final ssid) when networks.contains(ssid) =>
        server.serverNetworkDuplicate,
      OnWifi() => null,
      NotOnWifi() => l10n.homeNetworkNotOnWifi,
      WifiUnknown(:final reason) => switch (reason) {
        WifiUnknownReason.permission => server.serverNoLocation,
        WifiUnknownReason.backgroundPermission =>
          server.serverNoBackgroundLocation,
        WifiUnknownReason.locationOff => server.serverLocationOff,
        WifiUnknownReason.unavailable => l10n.homeNetworkUnreadable,
      },
    };
    if (problem != null) {
      ScaffoldMessenger.of(context).snack(problem);
    } else if (reading case OnWifi(:final ssid)) {
      await addNetwork(ssid);
    }
  }
}
