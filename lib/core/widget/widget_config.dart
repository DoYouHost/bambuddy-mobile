import 'package:app_util/app_util.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;

import '../models/json_utils.dart';
import '../models/value_equality.dart';
import '../settings/server_profile.dart' show serverIdFromStored;

/// What one placed widget was set to. Read by `WidgetConfig` in Kotlin too, so
/// the keys and the values are wire values.
class WidgetConfig with ValueEquality {
  const WidgetConfig({
    this.printerId,
    this.server,
    this.theme = ThemeMode.system,
  });

  /// The printer the widget always shows; null follows the one printing.
  final int? printerId;

  /// The server [printerId] was picked on. Another server numbers its printers
  /// from one again, so there the pick would name a stranger.
  /// By its id.
  final String? server;

  final ThemeMode theme;

  factory WidgetConfig.fromJson(Map<String, dynamic> json) => WidgetConfig(
    printerId: toIntOrNull(json['printer']),
    server: serverIdFromStored(json['server']),
    theme: enumByName(ThemeMode.values, json['theme']) ?? ThemeMode.system,
  );

  Map<String, dynamic> toJson() => {
    if (printerId != null) 'printer': printerId,
    if (server != null) 'server': server,
    'theme': theme.name,
  };

  /// The printer to show out of the fleet of [server], null to follow the one
  /// printing.
  int? pinnedOn(String? server) => server == this.server ? printerId : null;

  @override
  List<Object?> get props => [printerId, server, theme];
}
