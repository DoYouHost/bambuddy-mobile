import 'package:app_gateway/app_gateway.dart' show BrowserSession;
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/serial_queue.dart';
import '../../core/settings/server_keys.dart';
import '../../core/settings/server_profile.dart';
import '../../providers.dart';
import '../setup/address_draft.dart';
import '../setup/gateway_access.dart' show credentialFor;

typedef SavedAddresses = ({
  String baseUrl,
  String? localUrl,
  List<String> networks,
});

/// A saved server by its id, the selected one or not; null once it is removed.
final savedServerProvider = Provider.autoDispose.family<ServerProfile?, String>(
  (ref, id) => switch (ref.watch(serverProfileProvider)) {
    final selected? when selected.id == id => selected,
    _ => ref.watch(serversProvider).firstWhereOrNull((s) => s.id == id),
  },
);

/// The home networks of a server that is not the selected one, whose own are
/// [homeNetworksProvider].
final _storedNetworksProvider = FutureProvider.autoDispose
    .family<List<String>, String>(
      (ref, id) => ref.watch(homeNetworksStoreProvider).read(id),
    );

/// The addresses of a saved server, by its id, and its home networks; null without
/// it, and until they are read. The demo's local address lives here, in memory:
/// nothing is ever sent to it.
final serverAddressesProvider =
    NotifierProvider.family<ServerAddressesNotifier, SavedAddresses?, String>(
      ServerAddressesNotifier.new,
    );

class ServerAddressesNotifier extends Notifier<SavedAddresses?> {
  ServerAddressesNotifier(this.serverId);

  final String serverId;
  SavedAddresses? _demo;

  /// Each change is made to what the one before it left: two networks removed in
  /// a row are both gone.
  final _writes = SerialQueue();

  @override
  SavedAddresses? build() {
    final profile = ref.watch(savedServerProvider(serverId));
    if (profile == null) return _demo = null;
    final networks = profile.isDemo
        ? const <String>[]
        : _isSelected(ref.watch(serverProfileProvider.select((p) => p?.id)))
        ? ref.watch(homeNetworksProvider)
        : ref.watch(_storedNetworksProvider(serverId)).value;
    if (networks == null) return null;
    return _demo ??
        (
          baseUrl: profile.baseUrl,
          localUrl: profile.localUrl,
          networks: networks,
        );
  }

  bool _isSelected(String? selected) => selected == serverId;

  /// Nothing when the server was removed meanwhile.
  Future<void> edit(SavedAddresses Function(SavedAddresses now) change) =>
      _writes.run(() => _edit(change));

  Future<void> _edit(SavedAddresses Function(SavedAddresses now) change) async {
    final ref = this.ref;
    if (!ref.mounted) return;
    final profile = ref.read(savedServerProvider(serverId));
    if (profile == null) return;
    if (profile.isDemo) {
      if (state case final now?) state = _demo = change(now);
      return;
    }
    final selected = _isSelected(ref.read(serverProfileProvider)?.id);
    final networks = selected
        ? ref.read(homeNetworksProvider)
        : await ref.read(homeNetworksStoreProvider).read(serverId);
    if (!ref.mounted) return;
    final next = change((
      baseUrl: profile.baseUrl,
      localUrl: profile.localUrl,
      networks: networks,
    ));
    await ref
        .read(serverProfileProvider.notifier)
        .setAddresses(
          serverId: serverId,
          baseUrl: next.baseUrl,
          localUrl: next.localUrl,
          homeNetworks: next.networks,
        );
    if (ref.mounted) ref.invalidate(_storedNetworksProvider(serverId));
  }

  /// Keeps the address of [slot] with what its sheet changed in [draft]. An
  /// address that cannot be stored leaves the old one with its own certificates.
  Future<void> saveAddress(
    TlsSlot slot,
    String url,
    AddressDraft draft,
  ) => _writes.run(() async {
    if (ref.read(savedServerProvider(serverId)) == null) return;
    final tls = ref.read(addressTlsProvider(slot).notifier);
    final cookies = ref.read(edgeCookieJarProvider);
    final saved = draft.saved;
    // A credential is one host's, and the address reached may be at another
    // than the one typed: the saved one stays where the new one does not fit.
    final host = Uri.parse(url).host;
    final given = draft.value.edge;
    final edge =
        credentialFor(given, host) ??
        (given == null ? null : credentialFor(saved.edge, host));
    try {
      if (draft.certificatesChanged) {
        await tls.setBoth(draft.value.ca, draft.value.cert);
      }
      // The same one given again too: it answers "your sign-in ended".
      if (edge != saved.edge || (draft.edgeGiven && edge == given)) {
        await tls.setEdge(edge);
      }
      await _edit(
        (now) => slot.local
            ? (baseUrl: now.baseUrl, localUrl: url, networks: now.networks)
            : (baseUrl: url, localUrl: now.localUrl, networks: now.networks),
      );
    } on Object {
      try {
        await tls.setAll(saved.ca, saved.cert, saved.edge);
      } on Object {
        // The first error is the one to report.
      }
      rethrow;
    }
    if (saved.edge is BrowserSession && edge is! BrowserSession) {
      await cookies.clear();
    }
  });
}
