/// How a printer card draws the AMS units and the external spools.
enum AmsView {
  /// One row per slot: the colour, the filament's name, the slot, the amount.
  /// What every version before the tiles drew.
  list('list'),

  /// The colour with its material and slot number, under it the colour's name,
  /// the percent, the grams and a bar.
  tiles('tiles'),

  /// The same tile without the colour's name, which leaves it a short swatch:
  /// colour, material and slot, then the percent, the grams and a bar.
  short('short');

  const AmsView(this.wire);

  /// The value stored in the preferences.
  final String wire;

  /// What the preferences hold: [wire], or, while nothing was chosen since the
  /// three views (`wire` is null), the old `compact_ams_layout` flag
  /// ([legacyCompact]). A value this version does not know (a later one wrote
  /// it) is the list, the look every earlier version drew.
  static AmsView fromStored(String? wire, {required bool legacyCompact}) {
    if (wire == null) return legacyCompact ? tiles : list;
    for (final view in values) {
      if (view.wire == wire) return view;
    }
    return list;
  }
}
