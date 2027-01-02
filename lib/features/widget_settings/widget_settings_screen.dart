import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_util/app_util.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app.dart' show appLocalizationsDelegates;
import '../../core/settings/server_profile.dart' show serverIdFromStored;
import '../../core/settings/settings_repository.dart';
import '../../core/theme/app_brand.dart';
import '../../core/theme/appearance_providers.dart' show readSystemSchemes;
import '../../core/theme/dash_theme.dart';
import '../../core/widget/widget_config.dart';
import '../../core/widget/widget_store.dart';
import '../../l10n/app_localizations.dart';
import 'widget_preview.dart';

/// Runs the settings of one home-screen widget in `WidgetSettingsActivity`'s own
/// engine. It reads what the widgets were last given and connects to nothing,
/// so it opens at once and works with the server down.
Future<void> runWidgetSettings() async {
  WidgetsFlutterBinding.ensureInitialized();
  final target = WidgetTarget.parse(
    PlatformDispatcher.instance.defaultRouteName,
  );
  final appearance = SettingsRepository(
    await SharedPreferences.getInstance(),
  ).loadAppearancePrefs();
  final brand = resolveBrand(appearance.accent, await readSystemSchemes());
  final fleet = await WidgetStore.loadFleet();
  final config = await WidgetStore.loadConfig(target.id);
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildDashThemeData(Brightness.light, brand: brand),
      darkTheme: buildDashThemeData(Brightness.dark, brand: brand),
      themeMode: appearance.mode,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // `home`, not a route: the engine's first route carries the widget's id.
      onGenerateInitialRoutes: (_) => [
        MaterialPageRoute<void>(
          builder: (_) => WidgetSettingsScreen(
            target: target,
            fleet: fleet,
            initial: config,
            brand: brand,
          ),
        ),
      ],
      onGenerateRoute: (_) => null,
    ),
  );
}

/// Which widget the launcher asked about: `/<id>/single` or `/<id>/fleet`, as
/// `WidgetSettingsActivity` spells it.
class WidgetTarget {
  const WidgetTarget({required this.id, required this.single});

  factory WidgetTarget.parse(String route) {
    final parts = Uri.parse(route).pathSegments;
    return WidgetTarget(
      id: parts.isEmpty ? 0 : int.tryParse(parts.first) ?? 0,
      single: parts.length > 1 && parts[1] == 'single',
    );
  }

  final int id;

  /// One printer, which can be picked; otherwise the list of all.
  final bool single;
}

class WidgetSettingsScreen extends StatefulWidget {
  const WidgetSettingsScreen({
    super.key,
    required this.target,
    required this.fleet,
    required this.initial,
    required this.brand,
  });

  final WidgetTarget target;

  /// The fleet as last given to the widgets, null before the app has seen one.
  final Map<String, dynamic>? fleet;

  final WidgetConfig initial;
  final DashBrand brand;

  @override
  State<WidgetSettingsScreen> createState() => _WidgetSettingsScreenState();
}

class _WidgetSettingsScreenState extends State<WidgetSettingsScreen> {
  late final String? _server = widget.fleet == null
      ? widget.initial.server
      : serverIdFromStored(widget.fleet!['server']);
  late final List<Map<String, dynamic>> _printers = [
    for (final p in (widget.fleet?['printers'] as List?) ?? const [])
      if (p is Map<String, dynamic>) p,
  ];
  // A pick that is gone from the server falls back to the one printing: the
  // select has no row to show it with.
  // With no fleet to look in, the pick is kept as it is.
  late int? _printer = widget.fleet == null
      ? widget.initial.printerId
      : _find(widget.initial.pinnedOn(_server))?['id'] as int?;
  late ThemeMode _theme = widget.initial.theme;
  bool _saving = false;

  /// Room above for the field's label, which sits on its top edge.
  static const _fieldPadding = EdgeInsets.fromLTRB(
    DashSpace.sm,
    DashSpace.md,
    DashSpace.sm,
    DashSpace.sm,
  );

  Map<String, dynamic>? _find(int? id) =>
      _printers.where((p) => p['id'] == id).firstOrNull;

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await WidgetStore.saveConfig(
        widget.target.id,
        WidgetConfig(
          printerId: _printer,
          server: _printer == null ? null : _server,
          theme: _theme,
        ),
      );
      await WidgetStore.redraw();
      // Closes the activity, and tells the launcher to keep the widget.
      await HomeWidget.finishHomeWidgetConfigure();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Leaving tells the launcher "cancelled", which a save under way would belie.
    return PopScope(
      canPop: !_saving,
      child: DashBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            leading: logTag(
              'widget_settings.back',
              BackButton(
                // The only route here, so there is nothing to pop but the activity.
                onPressed: _saving
                    ? null
                    : () => unawaited(SystemNavigator.pop()),
              ),
            ),
            title: Text(l10n.widgetSettingsTitle),
          ),
          body: ListView(
            padding: const EdgeInsets.all(DashSpace.gutter),
            children: [
              _preview(context),
              const SizedBox(height: DashSpace.xl),
              SettingsCard(
                rows: [
                  if (widget.target.single && widget.fleet != null)
                    Padding(
                      padding: _fieldPadding,
                      child: _printerField(context, l10n),
                    ),
                  Padding(
                    padding: _fieldPadding,
                    child: _themeField(context, l10n),
                  ),
                ],
              ),
              const SizedBox(height: DashSpace.xl),
              logTag(
                'widget_settings.save',
                FilledButton(
                  onPressed: _saving ? null : () => unawaited(_save()),
                  child: Text(l10n.widgetSettingsSave),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _preview(BuildContext context) {
    final brightness = switch (_theme) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system => MediaQuery.platformBrightnessOf(context),
    };
    final auto = toIntOrNull(widget.fleet?['auto']);
    return Theme(
      data: buildDashThemeData(brightness, brand: widget.brand),
      child: widget.target.single
          ? WidgetPreview.single(printer: _find(_printer ?? auto))
          : WidgetPreview.fleet(fleet: widget.fleet, printers: _printers),
    );
  }

  Widget _printerField(BuildContext context, AppLocalizations l10n) =>
      // Zero stands for "the one printing": server ids start at one, and a
      // null value reads as nothing picked.
      dashCombo<int>(
        context,
        id: 'widget_settings.printer',
        label: Text(l10n.widgetSettingsPrinter),
        initialSelection: _printer ?? 0,
        onSelected: (id) => setState(() => _printer = id == 0 ? null : id),
        entries: [
          DropdownMenuEntry(
            value: 0,
            label: l10n.widgetSettingsAuto,
            labelWidget: logTag(
              'widget_settings.printer.auto',
              Text(l10n.widgetSettingsAuto),
            ),
          ),
          for (final p in _printers)
            DropdownMenuEntry(
              value: p['id'] as int,
              label: p['name'] as String,
              labelWidget: logTag(
                'widget_settings.printer.one',
                Text(p['name'] as String),
              ),
            ),
        ],
      );

  Widget _themeField(BuildContext context, AppLocalizations l10n) =>
      dashCombo<ThemeMode>(
        context,
        id: 'widget_settings.theme_mode',
        label: Text(l10n.appearanceMode),
        initialSelection: _theme,
        onSelected: (mode) {
          if (mode != null) setState(() => _theme = mode);
        },
        entries: [
          for (final (mode, id, label) in [
            (
              ThemeMode.system,
              'widget_settings.theme_mode.system',
              l10n.appearanceModeSystem,
            ),
            (
              ThemeMode.light,
              'widget_settings.theme_mode.light',
              l10n.appearanceModeLight,
            ),
            (
              ThemeMode.dark,
              'widget_settings.theme_mode.dark',
              l10n.appearanceModeDark,
            ),
          ])
            DropdownMenuEntry(
              value: mode,
              label: label,
              labelWidget: logTag(id, Text(label)),
            ),
        ],
      );
}
