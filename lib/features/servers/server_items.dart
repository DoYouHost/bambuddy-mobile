import 'package:app_server_ui/app_server_ui.dart' show ServerItem;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/server_address.dart';
import '../../core/settings/server_names.dart';
import '../../providers.dart';

/// The saved servers as the drawer and the settings list them, the selected one
/// first.
final serverItemsProvider = Provider<List<ServerItem>>((ref) {
  final now = ref.watch(serverProfileProvider);
  final selected = now?.id;
  final servers = [
    ?now,
    for (final s in ref.watch(serversProvider))
      if (s.id != selected) s,
  ];
  final names = serverNames(servers);
  // Rebuilds as the address in use changes.
  ref.watch(serverUrlProvider);
  return [
    for (final s in servers)
      ServerItem(
        id: s.id,
        name: names[s.id]!,
        host: switch (hostAndPort(s.baseUrl)) {
          final host when host != names[s.id] => host,
          _ => s.baseUrl,
        },
        selected: s.id == selected,
        localInUse: s.id == selected && s.localUrl != null
            ? ref.read(addressSelectorProvider)?.onLocal
            : null,
        muted: ref.watch(alertsMutedProvider(s.id)),
      ),
  ];
});
