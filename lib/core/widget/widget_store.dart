import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:home_widget/home_widget.dart';

import 'widget_config.dart';

/// The widgets' storage: `home_widget`'s preferences file, which Kotlin reads.
abstract final class WidgetStore {
  static const _package = 'page.codeberg.morganmlgman.bambuddy_mobile';

  /// The launcher keeps these class names for every widget already placed, so
  /// renaming one removes it from the home screen.
  static const singleProvider = 'BambuddyWidgetProvider';
  static const fleetProvider = 'BambuddyMultiWidgetProvider';

  static const _fleet = 'fleet';
  static const _seenAt = 'fleet_seen_at';
  static const _palette = 'palette';
  static const _configRevision = 'widget_config_revision';
  static String _config(int widgetId) => 'widget_config_$widgetId';

  static Future<void> saveFleet(Map<String, Object?>? fleet) =>
      HomeWidget.saveWidgetData<String>(
        _fleet,
        fleet == null ? null : jsonEncode(fleet),
      );

  static Future<Map<String, dynamic>?> loadFleet() => _json(_fleet);

  /// As text: the channel sends a number this long as a `Long` and a small one
  /// as an `Int`, and `SharedPreferences` throws on the wrong getter.
  static Future<void> saveSeenAt(DateTime at) =>
      HomeWidget.saveWidgetData<String>(
        _seenAt,
        '${at.millisecondsSinceEpoch}',
      );

  static Future<void> savePalette(Map<String, Map<String, int>> palette) =>
      HomeWidget.saveWidgetData<String>(_palette, jsonEncode(palette));

  static Future<void> saveConfig(int widgetId, WidgetConfig config) async {
    await HomeWidget.saveWidgetData<String>(
      _config(widgetId),
      jsonEncode(config.toJson()),
    );
    await HomeWidget.saveWidgetData<String>(
      _configRevision,
      '${clock.now().microsecondsSinceEpoch}',
    );
  }

  /// Another one after every [saveConfig]. The settings run in an engine of
  /// their own, so this is how a publisher hears that a widget shows another
  /// printer, whose cover it has not fetched.
  static Future<String?> configRevision() =>
      HomeWidget.getWidgetData<String>(_configRevision);

  static Future<WidgetConfig> loadConfig(int widgetId) async {
    final json = await _json(_config(widgetId));
    return json == null ? const WidgetConfig() : WidgetConfig.fromJson(json);
  }

  static Future<Map<String, dynamic>?> _json(String key) async {
    final raw = await HomeWidget.getWidgetData<String>(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } on Object {
      return null;
    }
  }

  static Future<List<HomeWidgetInfo>> installed() =>
      HomeWidget.getInstalledWidgets();

  /// The ids of the placed single-printer widgets among [installed].
  static List<int> singleIds(List<HomeWidgetInfo> installed) => [
    for (final w in installed)
      if (w.androidClassName?.endsWith('.$singleProvider') ?? false)
        ?w.androidWidgetId,
  ];

  /// Has the launcher redraw every placed widget with what is stored.
  static Future<void> redraw() async {
    for (final provider in const [singleProvider, fleetProvider]) {
      await HomeWidget.updateWidget(
        androidName: provider,
        // Must carry the applicationId, or the update goes nowhere.
        qualifiedAndroidName: '$_package.$provider',
      );
    }
  }
}
