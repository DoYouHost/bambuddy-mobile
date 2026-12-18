/// How a printer card on the dashboard is laid out. A stored value this version
/// does not know (a later one wrote it) reads as [standard], the only look every
/// earlier version drew.
enum PrinterCardLayout {
  /// The original card: header chip, firmware line, the light switch, and the
  /// movement tile, fans and filament behind "Details".
  standard('standard'),

  /// One screen for a printer with an AMS: the state is the printer glyph, the
  /// tools are a row of icons and the filament is always shown.
  dense('dense');

  const PrinterCardLayout(this.wire);

  /// The value stored in the preferences.
  final String wire;

  static PrinterCardLayout fromWire(String? wire) => values.firstWhere(
    (l) => l.wire == wire,
    orElse: () => PrinterCardLayout.standard,
  );
}
