import 'package:app_util/app_util.dart';

import '../ams/external_slot_link.dart';
import 'value_equality.dart';

/// The server's bounds on one input's name and link
/// (`schemas/printer.py::ExternalSlotSettingBody`).
const externalSlotNameMax = 50;
const externalSlotLinkMax = 500;

/// The name and link a user gave one external spool input — `GET
/// /printers/{id}/external-slots` (server #3874, `ExternalSlotSetting`).
///
/// Either may be null; the server lists only inputs that have one.
class ExternalSlotSetting with ValueEquality {
  const ExternalSlotSetting({this.name, this.link});

  factory ExternalSlotSetting.fromJson(Map<String, dynamic> json) =>
      ExternalSlotSetting(
        name: _trimmedOrNull(json['name']),
        link: _trimmedOrNull(json['link']),
      );

  final String? name;
  final String? link;

  @override
  List<Object?> get props => [name, link];
}

String? _trimmedOrNull(Object? value) {
  final text = toStringOrNull(value)?.trim();
  return text == null || text.isEmpty ? null : text;
}

/// A printer's settings by the input's global tray id: 254 and 255, or 247 to
/// 255 on a rack printer. A tray without an entry keeps its default label.
class ExternalSlotSettings with ValueEquality {
  const ExternalSlotSettings([this.byTray = const {}]);

  factory ExternalSlotSettings.fromJson(Map<String, dynamic> json) =>
      ExternalSlotSettings({
        for (final MapEntry(:key, :value) in json.entries)
          if (int.tryParse(key) case final id?
              when value is Map<String, dynamic>)
            id: ExternalSlotSetting.fromJson(value),
      });

  final Map<int, ExternalSlotSetting> byTray;

  /// The user's name for input [trayId], or null to keep the default label.
  String? nameOf(int trayId) => byTray[trayId]?.name;

  /// The link of input [trayId] when it is safe to open, else null.
  String? linkOf(int trayId) => safeExternalLink(byTray[trayId]?.link);

  @override
  List<Object?> get props => [byTray];
}
