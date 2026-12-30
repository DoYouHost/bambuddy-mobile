import 'package:app_gateway/app_gateway.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../setup/gateway_access.dart';

/// The login gateway's credential outside the setup screen (#72, #92), where one
/// that was revoked or reissued is replaced or removed. Only there when one is
/// saved: a person whose server has no gateway never sees it.
class EdgeAccessTile extends ConsumerWidget {
  const EdgeAccessTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(edgeAccessProvider);
    if (access == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.sm),
      child: SettingsEntryTile(
        icon: Icons.shield_outlined,
        title: l10n.gatewayTitle,
        subtitle: switch (access) {
          ServiceToken() ||
          HeaderCredential() => l10n.gatewayFixedFor(access.host),
          BrowserSession() => l10n.gatewaySignedInBy(access.host),
        },
        onTap: () => showGatewaySheet(context, area: 'app_settings'),
        id: 'app_settings.edge_access',
      ),
    );
  }
}
