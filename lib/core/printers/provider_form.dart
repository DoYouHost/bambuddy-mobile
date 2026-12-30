/// What the add and edit form asks for, per provider (docs/20-printbuddy-support.md
/// §7 stage 4). Read off the server's own create path
/// (`printbuddy/schemas/printer.py::_fill_http_provider_defaults`, `printer_manager.test_connection`,
/// each provider's `create_*_client`), not guessed from the name: the providers
/// disagree on what `ip_address` and `auth_token` hold.
library;

import '../models/discovery.dart' show DiscoveryKind;
import '../models/printer_provider.dart';

/// What `ip_address` carries.
enum ProviderAddress {
  /// A host name or an IP, as for a Bambu.
  host,

  /// A Prusa Connect printer's UUID: the server keeps it in `ip_address`.
  uuid,

  /// Nothing the user types: an OctoPrint's host is taken from its URL.
  fromUrl,
}

/// What `auth_token` is for this provider.
enum ProviderSecret {
  /// Moonraker's token, only when its authentication is on.
  optionalToken,

  /// An OctoPrint API key: the connection test needs it.
  apiKey,

  /// A PrusaLink password or API key.
  password,

  /// A Prusa Connect mobile-API token: the connection test needs it.
  accessToken,

  /// An Elegoo SDCP printer has none.
  none,
}

final class ProviderFormSpec {
  const ProviderFormSpec({
    required this.provider,
    required this.address,
    required this.secret,
    this.urlRequired = false,
    this.urlOptional = false,
    this.username = false,
  });

  final PrinterProvider provider;
  final ProviderAddress address;
  final ProviderSecret secret;

  /// The URL is the only address (OctoPrint).
  final bool urlRequired;

  /// An address that overrides the one the server derives from the host
  /// (`http://host:7125` for Moonraker, `http://host` for PrusaLink): a port or
  /// a reverse proxy the default would miss.
  final bool urlOptional;

  /// A user name kept in `provider_options` (PrusaLink's, `maker` unless set).
  final bool username;

  bool get showsUrl => urlRequired || urlOptional;
  bool get showsSecret => secret != ProviderSecret.none;
  bool get secretRequired =>
      secret == ProviderSecret.apiKey || secret == ProviderSecret.accessToken;
}

/// The form of [provider], or null for one this build does not know (a Bambu has
/// the original form, not a spec): it is offered nothing it has not been
/// measured to take.
ProviderFormSpec? formSpecOf(PrinterProvider provider) {
  if (provider.isMoonraker) {
    return ProviderFormSpec(
      provider: provider,
      address: ProviderAddress.host,
      secret: ProviderSecret.optionalToken,
      urlOptional: true,
    );
  }
  if (provider == PrinterProvider.octoprint) {
    return const ProviderFormSpec(
      provider: PrinterProvider.octoprint,
      address: ProviderAddress.fromUrl,
      secret: ProviderSecret.apiKey,
      urlRequired: true,
    );
  }
  if (provider == PrinterProvider.prusalink) {
    return const ProviderFormSpec(
      provider: PrinterProvider.prusalink,
      address: ProviderAddress.host,
      secret: ProviderSecret.password,
      urlOptional: true,
      username: true,
    );
  }
  if (provider == PrinterProvider.prusaconnect) {
    return const ProviderFormSpec(
      provider: PrinterProvider.prusaconnect,
      address: ProviderAddress.uuid,
      secret: ProviderSecret.accessToken,
    );
  }
  if (provider == PrinterProvider.elegooSdcp) {
    return const ProviderFormSpec(
      provider: PrinterProvider.elegooSdcp,
      address: ProviderAddress.host,
      secret: ProviderSecret.none,
    );
  }
  return null;
}

/// The scan that finds machines of [provider] on the network, or null where
/// there is none (the server scans for Klipper and OctoPrint only; a Bambu has
/// its own SSDP and subnet scans).
DiscoveryKind? scanKindOf(PrinterProvider provider) {
  if (provider.isBambu) return DiscoveryKind.bambu;
  if (provider.isMoonraker) return DiscoveryKind.moonraker;
  if (provider == PrinterProvider.octoprint) return DiscoveryKind.octoprint;
  return null;
}

/// The providers the add form offers, Bambu first.
List<PrinterProvider> get offeredProviders => [
  for (final p in PrinterProvider.registry)
    if (p.isBambu || formSpecOf(p) != null) p,
];

/// The name a person knows the firmware by; these are product names, not copy.
/// A provider this build has no name for shows its wire id.
String providerName(PrinterProvider provider) => switch (provider.id) {
  'bambu' => 'Bambu Lab',
  'klipper' => 'Klipper',
  'mainsail' => 'Mainsail',
  'fluidd' => 'Fluidd',
  'prusalink' => 'PrusaLink',
  'prusaconnect' => 'Prusa Connect',
  'elegoo_sdcp' => 'Elegoo SDCP',
  'octoprint' => 'OctoPrint',
  final other => other,
};
