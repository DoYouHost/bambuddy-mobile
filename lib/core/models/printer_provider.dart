/// Which kind of machine a printer row is, as Printbuddy names it (`provider` on
/// `PrinterResponse`): a Bambu over MQTT, or one of the HTTP firmwares. An open
/// registry like `ServerFlavor` (the ids are
/// `printbuddy/services/printer_providers/factory.py::SUPPORTED_PROVIDERS`): a ninth provider is an entry here, and a value
/// this build has never seen keeps its raw string instead of crashing or being
/// guessed (docs/20-printbuddy-support.md §4.3).
///
/// A Bambuddy sends no `provider` at all, and every printer on it is a Bambu — so
/// absent reads as [bambu].
library;

final class PrinterProvider {
  const PrinterProvider._(this.id, {required this.known});

  /// The wire value (`elegoo_sdcp`, mapped explicitly — not derived from a name).
  final String id;

  /// Whether this build has an entry for it. An unknown provider is shown as what
  /// it is and offered nothing it has not been measured to take.
  final bool known;

  static const bambu = PrinterProvider._('bambu', known: true);
  static const klipper = PrinterProvider._('klipper', known: true);
  static const mainsail = PrinterProvider._('mainsail', known: true);
  static const fluidd = PrinterProvider._('fluidd', known: true);
  static const prusalink = PrinterProvider._('prusalink', known: true);
  static const prusaconnect = PrinterProvider._('prusaconnect', known: true);
  static const elegooSdcp = PrinterProvider._('elegoo_sdcp', known: true);
  static const octoprint = PrinterProvider._('octoprint', known: true);

  static const registry = [
    bambu,
    klipper,
    mainsail,
    fluidd,
    prusalink,
    prusaconnect,
    elegooSdcp,
    octoprint,
  ];

  /// What a row's `provider` means. `null`, empty and blank are a Bambu (every
  /// printer of a Bambuddy, and the default of a Printbuddy row too); a string
  /// no entry answers to is unknown and keeps its spelling, lower-cased and
  /// trimmed the way the server compares it.
  static PrinterProvider fromWire(Object? raw) {
    if (raw is! String) return bambu;
    final id = raw.trim().toLowerCase();
    if (id.isEmpty) return bambu;
    for (final provider in registry) {
      if (provider.id == id) return provider;
    }
    return PrinterProvider._(id, known: false);
  }

  bool get isBambu => this == bambu;

  /// Moonraker-based: one firmware reached three ways.
  bool get isMoonraker => this == klipper || this == mainsail || this == fluidd;

  @override
  bool operator ==(Object other) => other is PrinterProvider && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'PrinterProvider($id)';
}
