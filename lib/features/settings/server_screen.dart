import 'dart:async';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_gateway/app_gateway.dart';
import 'package:app_network/app_network.dart'
    show HomeWifiPermission, LocationAccess;
import 'package:app_server/app_server.dart';
import 'package:app_server_ui/app_server_ui.dart';
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/tls_overrides.dart' show TlsIdentity;
import '../../core/network/server_address.dart';
import '../../core/settings/server_profile.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../servers/add_server.dart';
import '../servers/server_items.dart';
import '../setup/address_check.dart';
import '../setup/address_draft.dart';
import '../setup/certificate_rows.dart';
import '../setup/gateway_access.dart';
import '../setup/home_network_steps.dart';
import 'server_addresses.dart';

const _area = 'server';

/// Everything about how this phone reaches [serverId]: its addresses, their
/// certificates and gateway credentials, the home networks, and the way out.
class ServerScreen extends ConsumerStatefulWidget {
  const ServerScreen({super.key, required this.serverId});

  final String serverId;

  @override
  ConsumerState<ServerScreen> createState() => _ServerScreenState();
}

class _ServerScreenState extends ConsumerState<ServerScreen>
    with HomeNetworkSteps {
  late final _addresses = serverAddressesProvider(widget.serverId);
  late final _server = savedServerProvider(widget.serverId);

  /// Whether requests go to this server now.
  bool get _selected => ref.read(serverProfileProvider)?.id == widget.serverId;

  /// Location is granted only while the app is open.
  bool _backgroundMissing = false;

  /// A name still being typed: each one saved is a new profile to the whole app.
  Timer? _naming;
  VoidCallback? _saveName;

  /// Null until the network was read and the address chosen on it.
  WifiReading? _wifi;
  StreamSubscription<void>? _network;
  int _reads = 0;

  /// A second tap while the sheet is being prepared.
  bool _opening = false;

  @override
  String get area => _area;

  @override
  List<String> get networks => ref.read(_addresses)?.networks ?? const [];

  @override
  Future<void> addNetwork(String ssid) => ref
      .read(_addresses.notifier)
      .edit(
        (now) => now.networks.contains(ssid)
            ? now
            : (
                baseUrl: now.baseUrl,
                localUrl: now.localUrl,
                networks: [...now.networks, ssid],
              ),
      );

  void _removeNetwork(String ssid) => unawaited(
    ref
        .read(_addresses.notifier)
        .edit(
          (now) => (
            baseUrl: now.baseUrl,
            localUrl: now.localUrl,
            networks: [
              for (final name in now.networks)
                if (name != ssid) name,
            ],
          ),
        ),
  );

  @override
  void initState() {
    super.initState();
    ref.listenManual(
      _addresses,
      (_, _) => unawaited(_readNetwork()),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _network?.cancel();
    _naming?.cancel();
    _saveName?.call();
    super.dispose();
  }

  @override
  void onResumed() => unawaited(_readNetwork());

  /// Only where the answer matters: without a local address and a network to use
  /// it on, the phone is asked nothing.
  Future<void> _readNetwork() async {
    final run = ++_reads;
    final addresses = ref.read(_addresses);
    final source = ref.read(networkSourceProvider);
    if (addresses?.localUrl == null || addresses!.networks.isEmpty) {
      unawaited(_network?.cancel());
      _network = null;
      _wifi = null;
      _backgroundMissing = false;
      return;
    }
    _network ??= source.changes.listen((_) => unawaited(_readNetwork()));
    final (reading, permission) = await (
      source.read(),
      HomeWifiPermission.status(),
    ).wait;
    if (!mounted) return;
    // "It did not answer" is true only once it was asked.
    if (_selected) await ref.read(addressSelectorProvider)?.settledUrl();
    if (!mounted || run != _reads) return;
    setState(() {
      _wifi = reading;
      _backgroundMissing = permission.access == LocationAccess.whileInUse;
    });
  }

  Future<void> _allowLocation() async {
    await askForLocation();
    if (!mounted) return;
    // No signal comes with a permission.
    unawaited(ref.read(addressSelectorProvider)?.refresh());
    await _readNetwork();
  }

  void _rename(String name) {
    final profiles = ref.read(serverProfileProvider.notifier);
    _saveName = () {
      _saveName = null;
      unawaited(profiles.rename(widget.serverId, name));
    };
    _naming?.cancel();
    _naming = Timer(const Duration(milliseconds: 600), () => _saveName?.call());
  }

  /// The next server, or the setup, opens by itself (`routerProvider`) when it was
  /// the selected one.
  Future<void> _remove() async {
    final wasSelected = _selected;
    _naming?.cancel();
    _saveName = null;
    await ref.read(serverProfileProvider.notifier).remove(widget.serverId);
    if (!wasSelected && mounted) closeOwnRoute(context);
  }

  Future<void> _openAddress({required bool local}) async {
    final profile = ref.read(_server);
    final addresses = ref.read(_addresses);
    if (_opening || profile == null || addresses == null) return;
    _opening = true;
    try {
      final slot = local ? profile.localSlot : profile.defaultSlot;
      await ref.read(tlsSlotsProvider.notifier).load(slot);
      if (!mounted) return;
      final demo = profile.isDemo;
      final draft = AddressDraft(
        ref.read(addressTlsProvider(slot)),
        authMode: profile.authMode,
      );
      final check = AddressCheck(ref.read(addressProbeProvider));
      final saved = ref.read(_addresses.notifier);
      await showServerAddressSheet(
        context,
        area: _area,
        local: local,
        initialUrl: local ? addresses.localUrl : addresses.baseUrl,
        // The demo has no server to ask: its own address is the only one that
        // is it, and any local one will do.
        check: (url) async => !demo
            ? await check(url, draft.value)
            : local || url == addresses.baseUrl
            ? null
            : AddressCheckProblem.notServer,
        save: (url) => demo
            ? saved.edit(
                (now) => (
                  baseUrl: now.baseUrl,
                  localUrl: local ? url : now.localUrl,
                  networks: now.networks,
                ),
              )
            : saved.saveAddress(slot, check.toSave(url), draft),
        rows: demo
            ? null
            : (_, url) => [_CertificateRow(draft), _GatewayRow(draft, url)],
        remove: local && addresses.localUrl != null ? _removeLocal : null,
      );
    } finally {
      _opening = false;
    }
  }

  Future<void> _removeLocal() async {
    final profile = ref.read(_server);
    final cookies = ref.read(edgeCookieJarProvider);
    final edge = profile == null
        ? null
        : ref.read(addressTlsProvider(profile.localSlot)).edge;
    await ref
        .read(_addresses.notifier)
        .edit(
          (now) => (baseUrl: now.baseUrl, localUrl: null, networks: const []),
        );
    if (edge is BrowserSession) await cookies.clear();
  }

  /// What is set for an address, in one line.
  String? _detail(AppLocalizations l10n, String url, TlsIdentity identity) {
    final parts = [
      if (identity.ca != null || identity.cert != null)
        l10n.addressOwnCertificate,
      if (credentialFor(identity.edge, Uri.tryParse(url)?.host) != null)
        l10n.gatewayTitle,
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(_server);
    final servers = ref.watch(serverItemsProvider);
    final several = servers.length > 1;
    final addresses = ref.watch(_addresses);
    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(
          context,
          title: several
              ? servers
                        .firstWhereOrNull((s) => s.id == widget.serverId)
                        ?.name ??
                    l10n.serverPageTitle
              : l10n.serverPageTitle,
        ),
        // For the frames between signing out and the setup screen.
        body: profile == null || addresses == null
            ? const SizedBox.shrink()
            : _body(l10n, profile, addresses, several: several),
      ),
    );
  }

  Widget _body(
    AppLocalizations l10n,
    ServerProfile profile,
    SavedAddresses addresses, {
    required bool several,
  }) {
    final selected = ref.watch(
      serverProfileProvider.select((p) => p?.id == widget.serverId),
    );
    // Rebuilds as the address in use changes.
    ref.watch(serverUrlProvider);
    final wifi = _wifi;
    final onListed = wifi is OnWifi && addresses.networks.contains(wifi.ssid);
    final localInUse = !selected
        ? null
        : profile.isDemo
        ? onListed
        : ref.read(addressSelectorProvider)?.onLocal ?? false;
    return ServerPageBody(
      area: _area,
      name: profile.label,
      onNameChanged: several ? _rename : null,
      onAddServer: several ? null : () => openAddServer(context),
      applicationRows: [
        SettingsSwitchRow(
          tag: '$_area.alerts',
          title: l10n.notifSettingsTitle,
          subtitle: l10n.serverAlertsDesc,
          value: !ref.watch(alertsMutedProvider(widget.serverId)),
          onChanged: (on) =>
              ref.read(alertsMutedProvider(widget.serverId).notifier).set(!on),
        ),
      ],
      defaultAddress: AddressSummary(
        addresses.baseUrl,
        detail: _detail(
          l10n,
          addresses.baseUrl,
          ref.watch(addressTlsProvider(profile.defaultSlot)),
        ),
      ),
      localAddress: switch (addresses.localUrl) {
        null => null,
        final url => AddressSummary(
          url,
          detail: _detail(
            l10n,
            url,
            ref.watch(addressTlsProvider(profile.localSlot)),
          ),
        ),
      },
      localInUse: localInUse,
      wifi: wifi,
      localDidNotAnswer: onListed && localInUse == false,
      backgroundLocationMissing: _backgroundMissing,
      networks: addresses.networks,
      onOpenDefault: () => _openAddress(local: false),
      onOpenLocal: () => _openAddress(local: true),
      onAddLocal: () => _openAddress(local: true),
      onAddCurrentNetwork: addCurrentNetwork,
      onAddTypedNetwork: addTypedNetwork,
      onRemoveNetwork: _removeNetwork,
      onAllowLocation: _allowLocation,
      onTurnLocationOn: HomeWifiPermission.openLocationSettings,
      keptNote: l10n.serverKeptNote,
      onSignOutAndRemove: _remove,
    );
  }
}

class _CertificateRow extends StatelessWidget {
  const _CertificateRow(this.draft);

  final AddressDraft draft;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: draft,
    builder: (context, identity, _) {
      final l10n = AppLocalizations.of(context);
      final names = [?identity.ca?.name, ?identity.cert?.name];
      return ServerRow(
        id: '$_area.address_certificates',
        icon: Icons.badge_outlined,
        title: l10n.certificatesTitle,
        value: names.isEmpty ? l10n.addressNothingSet : names.join(' · '),
        chevron: true,
        onTap: () {
          if (!ModalRoute.of(context)!.isCurrent) return;
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AddressCertificatesScreen(draft),
            ),
          );
        },
      );
    },
  );
}

class _GatewayRow extends StatelessWidget {
  const _GatewayRow(this.draft, this.url);

  final AddressDraft draft;

  /// The address as typed so far; null while it is not one.
  final String? url;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: draft,
    builder: (context, identity, _) {
      final l10n = AppLocalizations.of(context);
      final typed = url == null ? null : Uri.parse(url!);
      final edge = credentialFor(identity.edge, typed?.host);
      return ServerRow(
        id: '$_area.address_gateway',
        icon: Icons.shield_outlined,
        title: l10n.gatewayTitle,
        value: switch (edge) {
          null => l10n.addressNothingSet,
          BrowserSession() => l10n.gatewaySignedInBy(edge.host),
          ServiceToken() ||
          HeaderCredential() => l10n.gatewayFixedFor(edge.host),
        },
        chevron: true,
        onTap: typed == null
            ? null
            : () => showGatewaySheet(
                context,
                area: _area,
                draft: draft,
                // A credential goes over https alone.
                server: typed.isScheme('https')
                    ? typed
                    : typed.replace(scheme: 'https', port: 443),
              ),
      );
    },
  );
}

/// The CA (#62) and the client certificate (#65) of an address that is being
/// edited. A page rather than a sheet, so that what an import answers in a snack
/// is not behind it. "Remove all" appears only once there are two, since with one
/// it is that row's own button.
class AddressCertificatesScreen extends StatelessWidget {
  const AddressCertificatesScreen(this.draft, {super.key});

  final AddressDraft draft;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(context, title: l10n.certificatesTitle),
        body: ValueListenableBuilder(
          valueListenable: draft,
          builder: (context, identity, _) => ListView(
            padding: screenListPadding(context),
            children: [
              SettingsCard(
                rows: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: DashSpace.md,
                      vertical: DashSpace.xs,
                    ),
                    child: CertificateRows(area: _area, draft: draft),
                  ),
                  if (identity.ca != null && identity.cert != null)
                    Center(
                      child: TextButton(
                        onPressed: () => _removeAll(context, l10n),
                        style: TextButton.styleFrom(
                          foregroundColor: t.dangerInk,
                        ),
                        child: Text(l10n.certificatesRemoveAll),
                      ).tagged('$_area.certificates_remove_all'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _removeAll(BuildContext context, AppLocalizations l10n) async {
    final yes = await confirmDialog(
      context,
      id: '$_area.certificates_remove_all_confirm',
      title: l10n.certificatesRemoveAllTitle,
      message: l10n.certificatesRemoveAllMessage,
      confirmLabel: l10n.certificateRemoveConfirm,
      destructive: true,
    );
    if (!yes || !context.mounted) return;
    draft
      ..setCa(null)
      ..setCert(null);
  }
}
