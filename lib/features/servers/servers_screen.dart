import 'package:app_server_ui/app_server_ui.dart'
    show ServerListSection, ServerLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';
import '../settings/server_screen.dart';
import 'add_server.dart';
import 'server_items.dart';

/// The drawer's entry to the saved servers: the page of the only one, or the list
/// of several.
class ServersScreen extends ConsumerWidget {
  const ServersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servers = ref.watch(serverItemsProvider);
    if (servers case [final only]) {
      return ServerScreen(key: ValueKey(only.id), serverId: only.id);
    }
    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(
          context,
          title: ServerLocalizations.of(context).serverServers,
        ),
        body: ListView(
          padding: screenListPadding(context),
          children: [
            ServerListSection(
              area: 'servers',
              servers: servers,
              onOpen: (id) => _open(context, id),
              onAdd: () => openAddServer(context),
            ),
          ],
        ),
      ),
    );
  }

  void _open(BuildContext context, String id) {
    // The second of two taps.
    if (ModalRoute.of(context)?.isCurrent == false) return;
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => ServerScreen(serverId: id)));
  }
}
