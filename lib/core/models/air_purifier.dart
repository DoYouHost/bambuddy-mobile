import 'package:app_util/app_util.dart';

import 'json_utils.dart';
import 'value_equality.dart';

/// The modes an E1 Air Purifier takes, under the strings the server sends and
/// accepts (`AIR_PURIFIER_GEARS`), in the order the web offers them (Bambu
/// Studio's).
enum AirPurifierMode {
  auto('auto'),
  max('max'),
  standard('standard'),
  silent('silent'),
  off('off');

  const AirPurifierMode(this.wire);
  final String wire;
}

/// What the PM2.5 reading and the mode say about the purifier, as the web
/// colours its button: [high] red, [elevated] orange, [off] muted, [normal]
/// green.
enum AirPurifierTone { high, elevated, off, normal }

/// An E1 Air Purifier attached to a printer (`air_purifier`, server #4064).
/// Every reading is optional: the printer reports them a piece at a time.
class AirPurifierState with ValueEquality {
  const AirPurifierState({
    this.mode,
    this.pm25,
    this.fanRpm,
    this.filterUsed,
    this.filterLife,
    this.filterUsedPercent,
  });

  /// The raw mode string; null until the printer has reported a known gear.
  final String? mode;

  /// PM2.5 of the filtered exhaust, µg/m³.
  final int? pm25;
  final int? fanRpm;
  final int? filterUsed;
  final int? filterLife;

  /// Null without a filter counter: no filter row then.
  final int? filterUsedPercent;

  AirPurifierMode? get knownMode =>
      enumByWire(AirPurifierMode.values, mode, (m) => m.wire);

  /// PM2.5 outranks the mode: a purifier that is off in dirty air still warns.
  AirPurifierTone get tone {
    final reading = pm25 ?? 0;
    if (reading > 100) return AirPurifierTone.high;
    if (reading > 50) return AirPurifierTone.elevated;
    return knownMode == AirPurifierMode.off
        ? AirPurifierTone.off
        : AirPurifierTone.normal;
  }

  @override
  List<Object?> get props => [
    mode,
    pm25,
    fanRpm,
    filterUsed,
    filterLife,
    filterUsedPercent,
  ];
}

/// `air_purifier` out of a status frame: null for the key's absence (an older
/// server) and for the JSON null the server sends when none is attached.
AirPurifierState? airPurifierFromJson(Object? value) {
  if (value is! Map) return null;
  return AirPurifierState(
    mode: toStringOrNull(value['mode']),
    pm25: toIntOrNull(value['pm25']),
    fanRpm: toIntOrNull(value['fan_rpm']),
    filterUsed: toIntOrNull(value['filter_used']),
    filterLife: toIntOrNull(value['filter_life']),
    filterUsedPercent: toIntOrNull(value['filter_used_percent']),
  );
}
