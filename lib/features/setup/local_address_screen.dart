import 'package:app_server_ui/app_server_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/tls_overrides.dart' show noTlsIdentity;
import '../../core/theme/dash_theme.dart';
import 'address_check.dart';
import 'gateway_access.dart';
import 'home_network_steps.dart';

/// A local address given while a server is being added: saved with the server.
typedef LocalAddress = ({String url, List<String> networks});

/// The optional step of adding a server. Pops with the [LocalAddress], or null
/// when it was skipped.
class LocalAddressScreen extends ConsumerStatefulWidget {
  const LocalAddressScreen({super.key});

  @override
  ConsumerState<LocalAddressScreen> createState() => _LocalAddressScreenState();
}

class _LocalAddressScreenState extends ConsumerState<LocalAddressScreen>
    with HomeNetworkSteps {
  late final _check = AddressCheck(ref.read(addressProbeProvider));
  LocalAddress? _saved;

  @override
  String get area => 'setup';

  @override
  List<String> networks = const [];

  @override
  Future<void> addNetwork(String ssid) async =>
      setState(() => networks = [...networks, ssid]);

  void _close([LocalAddress? address]) {
    // A second tap lands while the page is on its way out.
    if (ModalRoute.of(context)!.isCurrent) Navigator.of(context).pop(address);
  }

  @override
  Widget build(BuildContext context) => DashBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: dashAppBar(
        context,
        title: ServerLocalizations.of(context).serverLocalTitle,
      ),
      body: LocalAddressStep(
        area: area,
        networks: networks,
        onAddCurrentNetwork: addCurrentNetwork,
        onAddTypedNetwork: addTypedNetwork,
        onRemoveNetwork: (name) => setState(
          () => networks = [
            for (final n in networks)
              if (n != name) n,
          ],
        ),
        check: (url) => _check(url, noTlsIdentity),
        save: (url) async =>
            _saved = (url: _check.toSave(url), networks: networks),
        onSaved: () => _close(_saved),
        onSkip: _close,
      ),
    ),
  );
}
