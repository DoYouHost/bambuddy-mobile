/// A spool's optional nozzle temperature range (`nozzle_temp_min`/`max`), the
/// web's rules (`spool-form/utils.ts::readNozzleTemps`, #3769).
library;

typedef NozzleRange = ({int min, int max});

enum NozzleRangeError { incomplete, invalid }

/// Where the form's two numbers came from. Only a range the user typed or
/// picked a preset for is written on an edit: sending a null for one nobody
/// touched wiped what a tag or an import had set (#3768).
enum NozzleRangeSource { none, own, typed, preset }

/// The web's ceiling, room above PEEK and PEI.
const _maxNozzleC = 500;

/// What the two fields hold, or why it cannot be saved. Both blank is no range
/// and no error.
({NozzleRange? range, NozzleRangeError? error}) readNozzleRange(
  String min,
  String max,
) {
  final (low, high) = (min.trim(), max.trim());
  if (low.isEmpty && high.isEmpty) return (range: null, error: null);
  if (low.isEmpty || high.isEmpty) {
    return (range: null, error: NozzleRangeError.incomplete);
  }
  final a = int.tryParse(low);
  final b = int.tryParse(high);
  if (a == null || b == null || a < 1 || b > _maxNozzleC || a > b) {
    return (range: null, error: NozzleRangeError.invalid);
  }
  return (range: (min: a, max: b), error: null);
}
