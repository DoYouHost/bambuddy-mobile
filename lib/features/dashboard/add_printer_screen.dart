import 'dart:async';

import 'package:app_util/app_util.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:app_diagnostics/app_diagnostics.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/app_context.dart';
import '../../core/models/discovery.dart';
import '../../core/models/current_user.dart';
import '../../core/models/liveview_camera.dart';
import '../../core/models/printer.dart';
import '../../core/models/printer_create.dart';
import '../../core/models/printer_diagnostic.dart';
import '../../core/models/printer_provider.dart';
import '../../core/models/printer_provider_options.dart';
import '../../core/printers/provider_form.dart';
import '../../core/theme/dash_theme.dart';
import '../../data/printers_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/error_messages.dart';
import '../../providers.dart';
import '../camera/liveview_bar.dart' show liveviewCameraName;
import '../camera/liveview_switch.dart' show detectionCameraPickerApplies;
import '../common/dash_async.dart';
import '../common/plate_changer.dart';
import 'providers.dart';
import '../../core/models/printer_location.dart';
import '../../core/printers/model_registry.dart';
import '../locations/printer_locations_providers.dart';
import 'dashboard_filters.dart';
import 'ws_providers.dart';

/// Bambu Lab model options for the (optional) model dropdown, grouped by series
/// to mirror the web form. `value` is the code stored on the server; `label` is
/// what the user sees (e.g. X1C → "X1 Carbon"). Free-form on the server, but a
/// fixed list avoids typos.
@visibleForTesting
const addPrinterModelGroups = <(String, List<(String, String)>)>[
  ('A1 Series', [('A1', 'A1'), ('A1 Mini', 'A1 Mini')]),
  ('A2 Series', [('A2L', 'A2L')]),
  (
    'H2 Series',
    [('H2C', 'H2C'), ('H2D', 'H2D'), ('H2D Pro', 'H2D Pro'), ('H2S', 'H2S')],
  ),
  ('H3 Series', [('H3C', 'H3C')]),
  (
    'P Series',
    [('P1P', 'P1P'), ('P1S', 'P1S'), ('P2S', 'P2S'), ('P3C', 'P3C')],
  ),
  ('X1 Series', [('X1', 'X1'), ('X1C', 'X1 Carbon'), ('X1E', 'X1E')]),
  ('X2 Series', [('X2D', 'X2D')]),
];

/// Sentinel value for the "Not set" model entry — DropdownMenu is driven with
/// non-null values only (a null-valued entry has edge cases), mapped back to a
/// null model on submit.
const _modelNone = '';

/// All known model codes (flat) — used to decide whether a discovered/prefilled
/// model matches an entry we can show in the dropdown.
Set<String> get _modelCodes => {
  for (final (_, models) in addPrinterModelGroups)
    for (final (v, _) in models) v,
};

/// Form to add a printer via `POST /printers/`. The server tests the connection
/// before saving, so a failure comes back inline. Also offers subnet discovery
/// (prefill from a found printer) and a pre-save connection diagnostic.
///
/// Given a [printer], it edits that one instead (`PATCH /printers/{id}`), the
/// way the web's `EditPrinterModal` does: no discovery, the serial fixed, the
/// access code sent only when typed, maintenance mode and the wear rate added,
/// and a connection check before saving that a failure turns into a question.
class AddPrinterScreen extends ConsumerStatefulWidget {
  const AddPrinterScreen({super.key, this.printer});

  final Printer? printer;

  @override
  ConsumerState<AddPrinterScreen> createState() => _AddPrinterScreenState();
}

class _AddPrinterScreenState extends ConsumerState<AddPrinterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _ip = TextEditingController();
  final _serial = TextEditingController();
  final _accessCode = TextEditingController();
  final _location = TextEditingController();
  final _apiUrl = TextEditingController();
  final _authToken = TextEditingController();
  final _username = TextEditingController();
  final _modelText = TextEditingController();
  final _powerWatts = TextEditingController();
  PrinterProvider _provider = PrinterProvider.bambu;
  bool _obscureToken = true;
  final _wearCost = TextEditingController();
  final _abrasiveWearCost = TextEditingController();
  final _dispatchPriority = TextEditingController();
  final _plateCapacity = TextEditingController();
  _PlateClearPolicy _plateClear = _PlateClearPolicy.follow;
  bool _showPlateCount = true;
  LiveviewCamera _detectionCamera = LiveviewCamera.chamber;
  bool _detectionAtStart = false;
  String _model = _modelNone;
  bool _obscureAccessCode = true;
  bool _autoArchive = true;
  bool _isActive = true;

  /// The failed connection check an edit is waiting on "save anyway" for.
  PrinterDiagnosticResult? _saveWarning;

  bool get _editing => widget.printer != null;

  /// The connection check is a Bambu's (MQTT, FTPS and RTSPS ports plus the
  /// access code). Run against a Klipper or an OctoPrint it can only fail on the
  /// MQTT port, so every edit of one would end in "save anyway".
  bool get _bambuChecks => _provider.isBambu;

  /// What this provider asks for; null for a Bambu and for a provider this
  /// build has no form for.
  ProviderFormSpec? get _spec => formSpecOf(_provider);
  bool _busy = false;
  String? _error;

  // Discovery (SSDP + subnet scan).
  DiscoveryInfo? _discovery;
  String? _subnet;
  final _customSubnet = TextEditingController();
  bool _useCustomSubnet = false;
  bool _scanning = false;
  bool _hasScanned = false;
  ScanStatus? _scanProgress;
  List<DiscoveredPrinter> _found = const [];
  String? _scanError;

  /// Sentinel value in the subnet dropdown that reveals the custom CIDR field.
  static const _customSubnetOption = '__custom__';

  /// Subnet scanning is used for Docker (no multicast) or a custom subnet on a
  /// different L3 segment; otherwise a native install uses SSDP discovery.
  bool get _wantsSubnetScan =>
      !_provider.isBambu ||
      (_discovery?.isDocker ?? false) ||
      _useCustomSubnet ||
      (_discovery?.subnets.isEmpty ?? true);

  // Diagnostic.
  bool _diagnosing = false;
  PrinterDiagnosticResult? _diagnostic;
  String? _diagnosticError;

  @override
  void initState() {
    super.initState();
    final p = widget.printer;
    if (p == null) {
      _loadDiscoveryInfo();
      return;
    }
    _provider = p.provider;
    _name.text = p.name;
    _ip.text = p.ipAddress ?? '';
    _apiUrl.text = p.apiUrl ?? '';
    _username.text = providerOption(p.providerOptions, 'username') ?? '';
    _modelText.text = p.model ?? '';
    final watts = p.powerWatts;
    if (watts != null) _powerWatts.text = fmtRate(watts);
    _serial.text = p.serialNumber ?? '';
    _location.text = p.location ?? '';
    _model = p.model ?? _modelNone;
    _autoArchive = p.autoArchive ?? true;
    _isActive = p.isActive ?? true;
    final rate = p.wearCostPerHour;
    if (rate != null && rate > 0) _wearCost.text = fmtRate(rate);
    final abrasive = p.abrasiveWearCostPerHour;
    if (abrasive != null && abrasive > 0) {
      _abrasiveWearCost.text = fmtRate(abrasive);
    }
    _dispatchPriority.text = p.dispatchPriority?.toString() ?? '';
    _plateClear = _PlateClearPolicy.of(p.requirePlateClear);
    _plateCapacity.text = p.plateCapacity?.toString() ?? '';
    _showPlateCount = p.plateChangerShowCount;
    _detectionCamera = _detectionCameraOf(p);
    _detectionAtStart = p.detectionCameraAtPrintStart ?? false;
  }

  /// Unset is the chamber camera, on the server and on the web.
  static LiveviewCamera _detectionCameraOf(Printer p) =>
      p.detectionCamera ?? LiveviewCamera.chamber;

  @override
  void dispose() {
    _name.dispose();
    _ip.dispose();
    _serial.dispose();
    _accessCode.dispose();
    _location.dispose();
    _apiUrl.dispose();
    _authToken.dispose();
    _username.dispose();
    _modelText.dispose();
    _powerWatts.dispose();
    _wearCost.dispose();
    _abrasiveWearCost.dispose();
    _dispatchPriority.dispose();
    _plateCapacity.dispose();
    _customSubnet.dispose();
    super.dispose();
  }

  /// Best-effort: if discovery isn't permitted (403) or fails, the scan section
  /// simply stays hidden.
  Future<void> _loadDiscoveryInfo() async {
    try {
      final info = await ref.read(discoveryRepositoryProvider).info();
      if (!mounted) return;
      setState(() {
        _discovery = info;
        _subnet = info.subnets.isNotEmpty ? info.subnets.first : null;
      });
    } on AppApiException {
      // No discovery available — leave the section hidden.
    }
  }

  Future<void> _scan() async {
    if (_scanning) return;
    // Custom subnet (or the no-detected-subnets fallback) reads the CIDR field;
    // otherwise the chosen detected subnet.
    final custom = _useCustomSubnet || (_discovery?.subnets.isEmpty ?? true);
    final cidr = custom ? _customSubnet.text.trim() : _subnet;
    if (_wantsSubnetScan && (cidr == null || cidr.isEmpty)) {
      setState(
        () => _scanError = AppLocalizations.of(context).addPrinterRequiredField,
      );
      return;
    }
    final repo = ref.read(discoveryRepositoryProvider);
    final kind = scanKindOf(_provider) ?? DiscoveryKind.bambu;
    setState(() {
      _scanning = true;
      _hasScanned = false;
      _scanError = null;
      _found = const [];
      _scanProgress = null;
    });
    try {
      if (_wantsSubnetScan) {
        await repo.startScan(cidr!, kind: kind);
        // Poll progress + accumulate found printers until the scan stops (cap
        // the loop so a stuck backend can't spin forever).
        for (var i = 0; i < 300 && mounted; i++) {
          await Future<void>.delayed(const Duration(seconds: 1));
          if (!mounted) return;
          final status = await repo.scanStatus(kind: kind);
          final found = await repo.discoveredPrinters(kind: kind);
          if (!mounted) return;
          setState(() {
            _scanProgress = status;
            _found = found;
          });
          if (!status.running) break;
        }
      } else {
        // Native install: SSDP multicast for ~10 s, polling results as they land.
        await repo.startSsdp(duration: 10);
        for (var i = 0; i < 10 && mounted; i++) {
          await Future<void>.delayed(const Duration(seconds: 1));
          if (!mounted) return;
          final found = await repo.discoveredPrinters();
          if (mounted) setState(() => _found = found);
        }
        await repo.stopSsdp();
        if (mounted) {
          final found = await repo.discoveredPrinters();
          if (mounted) setState(() => _found = found);
        }
      }
    } on AppApiException {
      if (mounted) {
        setState(
          () => _scanError = AppLocalizations.of(context).addPrinterScanError,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _scanning = false;
          _hasScanned = true;
        });
      }
    }
  }

  void _applyDiscovered(DiscoveredPrinter p) {
    setState(() {
      if (p.name.isNotEmpty) _name.text = p.name;
      if (!_provider.isBambu) {
        // The serial is made by the server from the address; an OctoPrint is
        // known by its URL alone.
        if (_spec?.address != ProviderAddress.fromUrl) {
          _ip.text = p.ipAddress;
        }
        _apiUrl.text = p.apiUrl ?? '';
        return;
      }
      _ip.text = p.ipAddress;
      _serial.text = p.serial;
      final model = p.model == null ? null : mapModelCode(p.model!);
      if (model != null && _modelCodes.contains(model)) _model = model;
    });
  }

  Future<void> _runDiagnostic() async {
    final l10n = AppLocalizations.of(context);
    final ip = _ip.text.trim();
    if (ip.isEmpty) {
      setState(() => _diagnosticError = l10n.addPrinterRequiredField);
      return;
    }
    setState(() {
      _diagnosing = true;
      _diagnostic = null;
      _diagnosticError = null;
    });
    try {
      final result = await ref
          .read(printersRepositoryProvider)
          .diagnose(
            ipAddress: ip,
            serialNumber: _serial.text.trim(),
            accessCode: _accessCode.text,
          );
      if (mounted) setState(() => _diagnostic = result);
    } on AuthException {
      if (mounted) {
        setState(() => _diagnosticError = l10n.addPrinterErrForbidden);
      }
    } on AppApiException {
      if (mounted) {
        setState(() => _diagnosticError = l10n.addPrinterDiagnosticError);
      }
    } finally {
      if (mounted) setState(() => _diagnosing = false);
    }
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_editing) return _checkThenSave();
    final (:providers, :messenger) = detachFrom(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(printersRepositoryProvider)
          .createPrinter(
            PrinterCreate(
              name: _name.text.trim(),
              serialNumber: _serial.text.trim(),
              // Only what this provider's form shows: a field of the type that
              // was chosen before would otherwise go along (a Klipper's address
              // beside an OctoPrint's URL stops the server taking its host from
              // the URL).
              ipAddress: _spec?.address == ProviderAddress.fromUrl
                  ? ''
                  : _ip.text.trim(),
              accessCode: _accessCode.text,
              model: _modelValue,
              location: _location.text.trim(),
              autoArchive: _autoArchive,
              provider: _provider,
              apiUrl: _spec?.showsUrl == true ? _apiUrl.text : null,
              authToken: _spec?.showsSecret == true ? _authToken.text : null,
              providerOptions: _newProviderOptions(null),
              powerWatts: _showsPowerWatts
                  ? parseUserDecimal(_powerWatts.text)
                  : null,
            ),
          );
      await providers.read(dashboardProvider.notifier).refresh();
      messenger.snack(l10n.addPrinterSuccess);
      if (mounted) closeOwnRoute(context);
    } on CreatePrinterException catch (e) {
      _refused(_failureText(l10n, e), messenger);
    } on AuthException {
      _refused(l10n.addPrinterErrForbidden, messenger);
    } on AppApiException {
      _refused(l10n.addPrinterErrGeneric, messenger);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The web's save path: run the connection check first, and when any check
  /// fails ask before saving — an edit that breaks the connection (a mistyped
  /// IP) is caught here rather than as an offline card. A check that cannot
  /// run at all never blocks the save.
  Future<void> _checkThenSave() async {
    if (!_bambuChecks) return _saveEdit();
    setState(() {
      _busy = true;
      _error = null;
    });
    PrinterDiagnosticResult? failed;
    try {
      final result = await ref
          .read(printersRepositoryProvider)
          .diagnose(
            ipAddress: _ip.text.trim(),
            serialNumber: _serial.text.trim(),
            accessCode: _accessCode.text,
          );
      if (result.checks.any((c) => c.status == 'fail')) failed = result;
    } on AppApiException {
      // Diagnostic infrastructure failed — save without it, as the web does.
    } catch (_) {
      // Anything else still propagates, but must not leave the form locked.
      if (mounted) setState(() => _busy = false);
      rethrow;
    }
    if (!mounted) return;
    if (failed != null) {
      setState(() {
        _busy = false;
        _saveWarning = failed;
      });
      return;
    }
    await _saveEdit();
  }

  Future<void> _saveEdit() async {
    final l10n = AppLocalizations.of(context);
    final (:providers, :messenger) = detachFrom(context);
    final printer = widget.printer!;
    final repository = ref.read(printersRepositoryProvider);
    // "Save anyway" comes from under fields that stayed editable.
    if (!(_formKey.currentState?.validate() ?? false)) return;
    // The warning stays up until the save lands, so a refused save can be
    // retried without running the checks again — as on the web.
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await repository.updatePrinter(
        printer.id,
        PrinterUpdate(
          name: _name.text.trim(),
          // An OctoPrint's address is its URL: the server keeps the host in
          // step, and an old one sent beside a new URL would undo that.
          ipAddress: _spec?.address == ProviderAddress.fromUrl
              ? null
              : _ip.text.trim(),
          accessCode: _accessCode.text,
          apiUrl: _urlChanged(printer) && !_urlCleared(printer)
              ? _apiUrl.text
              : null,
          clearApiUrl: _urlCleared(printer),
          authToken: _authToken.text,
          providerOptions: _newProviderOptions(printer.providerOptions),
          powerWatts: parseUserDecimal(_powerWatts.text),
          model: _modelValue,
          location: _location.text.trim(),
          autoArchive: _autoArchive,
          isActive: _isActive,
          wearCostPerHour: parseUserDecimal(_wearCost.text),
          abrasiveWearCostPerHour: parseUserDecimal(_abrasiveWearCost.text),
          dispatchPriority: parseDispatchPriority(_dispatchPriority.text),
          requirePlateClear: _plateClear.required,
          plateCapacity: parsePlateCapacity(_plateCapacity.text),
          plateChangerShowCount: _showPlateCount,
          served: _keysToSend(printer),
        ),
      );
      await _saveDetection(repository, printer);
      await providers.read(dashboardProvider.notifier).refresh();
      messenger.snack(l10n.editPrinterSaved);
      if (mounted) closeOwnRoute(context);
    } on AppApiException catch (e) {
      // A 403 here can carry its own sentence (moving a printer between
      // locations that groups are tied to is admin-only), which `localized`
      // quotes.
      _refused(e.localized(l10n), messenger);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Above the button while the form is on screen, else at the bottom of
  /// whatever is.
  void _refused(String text, ScaffoldMessengerState messenger) {
    if (mounted) setState(() => _error = text);
    final seen = mounted && ownRouteShown(context);
    if (!seen) {
      messenger.snack(text);
    }
  }

  /// Only what changed, in a request of its own as on the web: both settings
  /// have another editor there, and an untouched one must not undo it.
  Future<void> _saveDetection(
    PrintersRepository repository,
    Printer printer,
  ) async {
    final camera = _detectionCamera == _detectionCameraOf(printer)
        ? null
        : _detectionCamera;
    final atStart =
        _detectionAtStart == (printer.detectionCameraAtPrintStart ?? false)
        ? null
        : _detectionAtStart;
    if (camera == null && atStart == null) return;
    await repository.saveDetectionCamera(
      printer.id,
      camera: camera,
      atPrintStart: atStart,
    );
  }

  /// The model as the server stores it: a Bambu's from the list, any other
  /// machine's as typed (a free-text name nothing looks up).
  String? get _modelValue {
    if (!_provider.isBambu) {
      final typed = _modelText.text.trim();
      return typed.isEmpty ? null : typed;
    }
    return _model == _modelNone ? null : _model;
  }

  bool _urlChanged(Printer printer) =>
      _apiUrl.text.trim() != (printer.apiUrl ?? '').trim();

  /// An optional URL (Moonraker's, PrusaLink's) emptied: back to the default.
  bool _urlCleared(Printer printer) =>
      _spec?.urlOptional == true &&
      _urlChanged(printer) &&
      _apiUrl.text.trim().isEmpty;

  /// `provider_options` to send, or null for "leave it". Only the keys this
  /// form edits change, so a PrusaLink's modes survive a save; an [existing]
  /// value that is not a JSON object is never replaced.
  String? _newProviderOptions(String? existing) {
    if (_spec?.username != true) return null;
    final typed = _username.text.trim();
    if (typed == (providerOption(existing, 'username') ?? '')) return null;
    return withProviderOption(existing, 'username', typed);
  }

  String _failureText(AppLocalizations l10n, CreatePrinterException e) =>
      switch (e.reason) {
        CreatePrinterFailure.connectionFailed =>
          _provider.isBambu
              ? l10n.addPrinterErrConnection
              : l10n.addPrinterErrConnectionHttp,
        CreatePrinterFailure.octoprintKeyRejected =>
          l10n.addPrinterErrOctoprintKey,
        CreatePrinterFailure.octoprintPermissions =>
          l10n.addPrinterErrOctoprintPermissions(e.missing.join(', ')),
        CreatePrinterFailure.duplicateSerial => l10n.addPrinterErrDuplicate,
        CreatePrinterFailure.forbidden => l10n.addPrinterErrForbidden,
        CreatePrinterFailure.generic => l10n.addPrinterErrGeneric,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);

    String? required(String? v) =>
        (v == null || v.trim().isEmpty) ? l10n.addPrinterRequiredField : null;

    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(
          context,
          title: _editing ? l10n.editPrinterTitle : l10n.addPrinterTitle,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(DashSpace.lg),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(DashSpace.lg),
              decoration: t.cardBox,
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!_editing &&
                        ref.watch(printerProvidersProvider).orFalse) ...[
                      _providerSelect(t, l10n),
                      const SizedBox(height: DashSpace.md),
                    ],
                    // Only when the server supports discovery (info request
                    // succeeded — needs the DISCOVERY_SCAN permission).
                    if (_discovery != null &&
                        !_editing &&
                        scanKindOf(_provider) != null) ...[
                      _scanSection(t, l10n),
                      const Divider(height: DashSize.d32),
                    ],
                    _field(
                      t,
                      controller: _name,
                      label: l10n.addPrinterName,
                      validator: required,
                      textInputAction: TextInputAction.next,
                    ),
                    ..._addressFields(t, l10n, required),
                    const SizedBox(height: DashSpace.md),
                    if (_provider.isBambu)
                      _modelDropdown(t, l10n)
                    else
                      _field(
                        t,
                        controller: _modelText,
                        label: l10n.addPrinterModel,
                        helper: l10n.addPrinterModelOptional,
                        textInputAction: TextInputAction.next,
                      ),
                    const SizedBox(height: DashSpace.md),
                    _locationField(t, l10n),
                    const SizedBox(height: DashSpace.xs),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: _autoArchive,
                      onChanged: _busy
                          ? null
                          : (v) => setState(() => _autoArchive = v ?? true),
                      activeColor: t.accentGreen,
                      checkColor: t.onAccent,
                      title: Text(
                        l10n.addPrinterAutoArchive,
                        style: t.bodyStrong,
                      ),
                    ).tagged('add_printer.auto_archive'),
                    if (_showsPowerWatts) ...[
                      const SizedBox(height: DashSpace.md),
                      _field(
                        t,
                        controller: _powerWatts,
                        label: l10n.editPrinterPowerWatts,
                        hint: '0',
                        helper: l10n.editPrinterPowerWattsHelp,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: (v) => powerWattsAreValid(v ?? '')
                            ? null
                            : l10n.editPrinterPowerWattsInvalid,
                      ),
                    ],
                    if (_editing) ..._editFields(t, l10n),
                    const SizedBox(height: DashSpace.xs),
                    if (_bambuChecks) _diagnosticSection(t, l10n),
                    const SizedBox(height: DashSpace.lg),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: DashSpace.md),
                        child: Text(
                          _error!,
                          style: t.body.copyWith(color: t.dangerInk),
                        ),
                      ),
                    if (_saveWarning case final warning?)
                      _saveWarningSection(t, l10n, warning)
                    else
                      FilledButton(
                        style: dashPrimaryButtonStyle(t),
                        onPressed: _busy ? null : _submit,
                        child: _busy
                            ? const DashSpinner(size: DashSize.d20)
                            : Text(
                                _editing
                                    ? l10n.editPrinterSubmit
                                    : l10n.addPrinterSubmit,
                              ),
                      ).tagged('add_printer.submit'),
                    if (!_editing) ...[
                      const SizedBox(height: DashSpace.md),
                      Text(
                        _provider.isBambu
                            ? l10n.addPrinterConnectionNote
                            : l10n.addPrinterConnectionNoteHttp,
                        style: TextStyle(
                          fontFamily: DashTokens.fontUi,
                          fontSize: DashFontSize.label,
                          color: t.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // --- Provider -----------------------------------------------------------

  /// Where the machine is reached and how it signs in, which depends on what it
  /// is (`provider_form.dart`). A Bambu keeps the original three fields.
  List<Widget> _addressFields(
    DashTokens t,
    AppLocalizations l10n,
    String? Function(String?) required,
  ) {
    const gap = SizedBox(height: DashSpace.md);
    if (_provider.isBambu) {
      return [
        gap,
        _field(
          t,
          controller: _ip,
          label: l10n.addPrinterIp,
          hint: '192.168.1.50',
          keyboardType: TextInputType.url,
          validator: required,
          textInputAction: TextInputAction.next,
        ),
        gap,
        _field(
          t,
          controller: _serial,
          label: l10n.addPrinterSerial,
          validator: _editing ? null : required,
          textInputAction: TextInputAction.next,
          readOnly: _editing,
          helper: _editing ? l10n.editPrinterSerialLocked : null,
        ),
        gap,
        _field(
          t,
          controller: _accessCode,
          label: l10n.addPrinterAccessCode,
          obscureText: _obscureAccessCode,
          // Access codes have letters in them.
          keyboardType: TextInputType.visiblePassword,
          hint: _editing ? l10n.editPrinterAccessCodeKeep : null,
          validator: _editing ? null : required,
          suffixIcon: IconButton(
            tooltip: _obscureAccessCode
                ? l10n.addPrinterRevealAccessCode
                : l10n.addPrinterHideAccessCode,
            onPressed: () =>
                setState(() => _obscureAccessCode = !_obscureAccessCode),
            icon: Icon(
              _obscureAccessCode
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: t.textSecondary,
            ),
          ).tagged('add_printer.reveal_access_code'),
        ),
      ];
    }
    final spec = _spec;
    return [
      if (spec?.address != ProviderAddress.fromUrl) ...[
        gap,
        _field(
          t,
          controller: _ip,
          label: spec?.address == ProviderAddress.uuid
              ? l10n.addPrinterPrinterUuid
              : l10n.addPrinterHost,
          hint: spec?.address == ProviderAddress.uuid ? null : '192.168.1.50',
          keyboardType: TextInputType.url,
          validator: required,
          textInputAction: TextInputAction.next,
        ),
      ],
      if (spec != null && spec.showsUrl) ...[
        gap,
        _field(
          t,
          controller: _apiUrl,
          label: spec.urlRequired
              ? l10n.addPrinterOctoprintUrl
              : l10n.addPrinterApiUrl,
          hint: spec.urlRequired ? 'http://octopi.local' : null,
          helper: spec.urlRequired ? null : l10n.addPrinterApiUrlHelp,
          keyboardType: TextInputType.url,
          validator: spec.urlRequired ? required : null,
          textInputAction: TextInputAction.next,
        ),
      ],
      if (spec != null && spec.username) ...[
        gap,
        _field(
          t,
          controller: _username,
          label: l10n.addPrinterUsername,
          helper: l10n.addPrinterUsernameHelp,
          textInputAction: TextInputAction.next,
        ),
      ],
      if (spec != null && spec.showsSecret) ...[
        gap,
        _field(
          t,
          controller: _authToken,
          label: switch (spec.secret) {
            ProviderSecret.apiKey => l10n.addPrinterApiKey,
            ProviderSecret.password => l10n.addPrinterPassword,
            ProviderSecret.accessToken => l10n.addPrinterAccessToken,
            _ => l10n.addPrinterTokenOptional,
          },
          obscureText: _obscureToken,
          hint: _editing ? l10n.editPrinterAccessCodeKeep : null,
          validator: _editing || !spec.secretRequired ? null : required,
          suffixIcon: IconButton(
            tooltip: _obscureToken
                ? l10n.addPrinterRevealSecret
                : l10n.addPrinterHideSecret,
            onPressed: () => setState(() => _obscureToken = !_obscureToken),
            icon: Icon(
              _obscureToken
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              color: t.textSecondary,
            ),
          ).tagged('add_printer.reveal_token'),
        ),
      ],
    ];
  }

  Widget _providerSelect(DashTokens t, AppLocalizations l10n) =>
      dashCombo<PrinterProvider>(
        context,
        id: 'add_printer.provider',
        label: Text(l10n.addPrinterType),
        textStyle: _fieldTextStyle(t),
        initialSelection: _provider,
        enabled: !_busy && !_scanning,
        onSelected: (p) {
          if (p == null || p == _provider) return;
          // What a scan found belongs to the kind it looked for.
          setState(() {
            _provider = p;
            _found = const [];
            _hasScanned = false;
            _scanError = null;
          });
        },
        entries: [
          for (final p in offeredProviders)
            DropdownMenuEntry(
              value: p,
              label: providerName(p),
              labelWidget: logTag(
                'add_printer.provider.${p.id}',
                Text(providerName(p)),
              ),
            ),
        ],
      );

  /// The power field is a Printbuddy one: a new non-Bambu printer, or one whose
  /// row carried the key.
  bool get _showsPowerWatts =>
      _editing ? widget.printer!.servesPowerWatts : !_provider.isBambu;

  // --- Location -----------------------------------------------------------

  /// One location for the whole app: the names the locations screen manages
  /// (empty ones included) and those printers already carry, with a new name
  /// still typed in — the server stores free text and adds it to that list.
  /// The way in to the locations screen sits under it.
  Widget _locationField(DashTokens t, AppLocalizations l10n) {
    final managed = ref.watch(printerLocationsSupportedProvider).orFalse;
    final names = {
      if (managed)
        for (final l
            in ref.watch(printerLocationsProvider).value ??
                const <PrinterLocation>[])
          l.name,
      ...printerLocationsOf([
        for (final p in ref.watch(dashboardProvider).printers ?? const [])
          p.printer.location,
      ]),
    }.toList()..sort(compareLocationNames);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        dashCombo<String>(
          context,
          id: 'add_printer.location',
          controller: _location,
          filterable: true,
          enabled: !_busy,
          label: Text(l10n.addPrinterLocation),
          helperText: l10n.addPrinterLocationOptional,
          textStyle: _fieldTextStyle(t),
          entries: [
            for (final name in names)
              DropdownMenuEntry(
                value: name,
                label: name,
                labelWidget: logTag('add_printer.location_option', Text(name)),
              ),
          ],
        ),
        if (managed && ref.watch(canUpdatePrintersProvider))
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _busy ? null : () => context.push('/locations'),
              icon: const Icon(Icons.place_outlined),
              label: Text(l10n.printerLocationsManage),
            ).tagged('add_printer.manage_locations'),
          ),
      ],
    );
  }

  // --- Edit-only fields ---------------------------------------------------

  List<Widget> _editFields(DashTokens t, AppLocalizations l10n) => [
    CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      // Ticked means "in maintenance", the inverse of the server's flag.
      value: !_isActive,
      onChanged: _busy
          ? null
          : (v) => setState(() => _isActive = !(v ?? false)),
      activeColor: t.accentGreen,
      checkColor: t.onAccent,
      title: Text(l10n.editPrinterMaintenance, style: t.bodyStrong),
      subtitle: Text(l10n.editPrinterMaintenanceHelp, style: t.microSoft),
    ).tagged('add_printer.maintenance'),
    if (widget.printer!.servesWearCost) ...[
      const SizedBox(height: DashSpace.md),
      _field(
        t,
        controller: _wearCost,
        label: l10n.editPrinterWearCost(ref.watch(currencySymbolProvider)),
        hint: '0.00',
        helper: l10n.editPrinterWearCostHelp,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction:
            widget.printer!.servesAbrasiveWearCost || _fieldsFollowWearCosts
            ? TextInputAction.next
            : TextInputAction.done,
        // The abrasive field's hint follows what is typed here.
        onChanged: widget.printer!.servesAbrasiveWearCost
            ? (_) => setState(() {})
            : null,
        validator: (v) =>
            rateIsValid(v ?? '') ? null : l10n.editPrinterWearCostInvalid,
      ),
    ],
    if (widget.printer!.servesAbrasiveWearCost) ...[
      const SizedBox(height: DashSpace.md),
      _field(
        t,
        controller: _abrasiveWearCost,
        label: l10n.editPrinterAbrasiveWearCost(
          ref.watch(currencySymbolProvider),
        ),
        // Empty means the normal rate, which the hint names, as the web does.
        hint: _wearCost.text.trim().isEmpty ? '0.00' : _wearCost.text.trim(),
        helper: l10n.editPrinterAbrasiveWearCostHelp,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: _fieldsFollowWearCosts
            ? TextInputAction.next
            : TextInputAction.done,
        validator: (v) =>
            rateIsValid(v ?? '') ? null : l10n.editPrinterWearCostInvalid,
      ),
    ],
    if (widget.printer!.servesDispatchPriority) ...[
      const SizedBox(height: DashSpace.md),
      _field(
        t,
        controller: _dispatchPriority,
        label: l10n.editPrinterDispatchPriority,
        helper: l10n.editPrinterDispatchPriorityHelp,
        keyboardType: TextInputType.number,
        textInputAction: widget.printer!.servesPlateChanger
            ? TextInputAction.next
            : TextInputAction.done,
        validator: (v) => dispatchPriorityIsValid(v ?? '')
            ? null
            : l10n.editPrinterDispatchPriorityInvalid,
      ),
    ],
    if (widget.printer!.servesRequirePlateClear) ...[
      const SizedBox(height: DashSpace.md),
      _plateClearSelect(t, l10n),
    ],
    if (widget.printer!.servesPlateChanger) ..._plateChangerFields(t, l10n),
    if (widget.printer!.servesDetectionCamera &&
        detectionCameraPickerApplies(
          widget.printer!,
          ref.watch(
            printerStatusesProvider.select((m) => m[widget.printer!.id]),
          ),
        ))
      ..._detectionFields(t, l10n),
  ];

  /// The camera failure detection reads on a printer with two (#3870). The web
  /// keeps it in the detection services' settings, which the app has no screen
  /// for.
  List<Widget> _detectionFields(DashTokens t, AppLocalizations l10n) => [
    const SizedBox(height: DashSpace.md),
    dashCombo<LiveviewCamera>(
      context,
      id: 'add_printer.detection_camera',
      label: Text(l10n.editPrinterDetectionCamera),
      helperText: l10n.editPrinterDetectionCameraHelp,
      textStyle: _fieldTextStyle(t),
      initialSelection: _detectionCamera,
      enabled: !_busy,
      onSelected: (camera) {
        if (camera != null) setState(() => _detectionCamera = camera);
      },
      entries: [
        for (final camera in LiveviewCamera.values)
          DropdownMenuEntry(
            value: camera,
            label: liveviewCameraName(l10n, camera),
            labelWidget: logTag(
              'add_printer.detection_camera.${camera.wire}',
              Text(liveviewCameraName(l10n, camera)),
            ),
          ),
      ],
    ),
    SettingsSwitchRow(
      tag: 'add_printer.detection_at_start',
      title: l10n.editPrinterDetectionAtStart,
      subtitle: l10n.editPrinterDetectionAtStartHelp,
      value: _detectionAtStart,
      onChanged: _busy ? null : (v) => setState(() => _detectionAtStart = v),
    ),
  ];

  /// A field comes after the wear rates (dispatch priority, the plate changer's).
  bool get _fieldsFollowWearCosts =>
      widget.printer!.servesDispatchPriority ||
      widget.printer!.servesPlateChanger;

  /// The keys this save sends: every one the server served, except a plate
  /// changer field left as it was. The server reads a capacity in the body as a
  /// reset when the count is missing, so only a changed one goes out, as on the
  /// web (`EditPrinterModal`).
  Set<String> _keysToSend(Printer printer) => printer.servedKeys.difference({
    if (parsePlateCapacity(_plateCapacity.text) == printer.plateCapacity)
      PrinterKey.plateCapacity,
    if (_showPlateCount == printer.plateChangerShowCount)
      PrinterKey.plateChangerShowCount,
  });

  /// The first row names what the server setting is, as the web does, so
  /// "follow" is a choice with a visible consequence rather than a blank.
  Widget _plateClearSelect(DashTokens t, AppLocalizations l10n) {
    final settingOn = ref.watch(requirePlateClearProvider).orFalse;
    String label(_PlateClearPolicy o) => switch (o) {
      _PlateClearPolicy.follow =>
        settingOn
            ? l10n.editPrinterPlateClearFollowOn
            : l10n.editPrinterPlateClearFollowOff,
      _PlateClearPolicy.on => l10n.editPrinterPlateClearOn,
      _PlateClearPolicy.off => l10n.editPrinterPlateClearOff,
    };
    return dashCombo<_PlateClearPolicy>(
      context,
      id: 'add_printer.plate_clear',
      // The "follow" row spells the setting, which can arrive after the first
      // frame; a menu keeps the label it was built with, so it is rebuilt.
      fieldKey: ValueKey(settingOn),
      label: Text(l10n.editPrinterPlateClear),
      helperText: l10n.editPrinterPlateClearHelp,
      textStyle: _fieldTextStyle(t),
      initialSelection: _plateClear,
      enabled: !_busy,
      onSelected: (o) {
        if (o != null) setState(() => _plateClear = o);
      },
      entries: [
        for (final o in _PlateClearPolicy.values)
          DropdownMenuEntry(
            value: o,
            label: label(o),
            labelWidget: logTag(
              'add_printer.plate_clear.${o.name}',
              Text(label(o)),
            ),
          ),
      ],
    );
  }

  List<Widget> _plateChangerFields(DashTokens t, AppLocalizations l10n) {
    final printer = widget.printer!;
    final typed = parsePlateCapacity(_plateCapacity.text) != null;
    return [
      const SizedBox(height: DashSpace.md),
      _field(
        t,
        controller: _plateCapacity,
        label: l10n.editPrinterPlateCapacity,
        helper: l10n.editPrinterPlateCapacityHelp,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.done,
        onChanged: (_) => setState(() {}),
        validator: (v) => plateCapacityIsValid(v ?? '')
            ? null
            : l10n.editPrinterPlateCapacityInvalid,
      ),
      if (typed)
        SettingsSwitchRow(
          tag: 'add_printer.plate_show_count',
          title: l10n.editPrinterPlateShowCount,
          subtitle: l10n.editPrinterPlateShowCountHelp,
          value: _showPlateCount,
          onChanged: _busy ? null : (v) => setState(() => _showPlateCount = v),
        ),
      // Only a saved capacity can be refilled: the route answers 400 for none.
      if (printer.platesLeft != null)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed:
                _busy ||
                    !ref.watch(
                      permissionProvider(Permissions.printersClearPlate),
                    )
                ? null
                : () => refillPlateChanger(
                    context,
                    ref,
                    printer,
                    action: 'add_printer.plate_refill',
                  ),
            icon: const Icon(Icons.inventory_2_outlined),
            label: Text(l10n.plateRefillAction),
          ).tagged('add_printer.plate_refill'),
        ),
    ];
  }

  Widget _saveWarningSection(
    DashTokens t,
    AppLocalizations l10n,
    PrinterDiagnosticResult warning,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        l10n.editPrinterPreflightWarning,
        style: t.body.copyWith(color: t.warningInk),
      ),
      const SizedBox(height: DashSpace.sm),
      for (final c in warning.checks) _checkRow(t, l10n, c),
      const SizedBox(height: DashSpace.md),
      ButtonPair(
        primaryLabel: l10n.back,
        secondaryLabel: l10n.editPrinterSaveAnyway,
        primaryStyle: OutlinedButtonTheme.of(context).style,
        secondaryStyle: dashPrimaryButtonStyle(t),
        primary: OutlinedButton(
          onPressed: _busy ? null : () => setState(() => _saveWarning = null),
          child: Text(l10n.back),
        ).tagged('add_printer.preflight_back'),
        secondary: FilledButton(
          style: dashPrimaryButtonStyle(t),
          onPressed: _busy ? null : _saveEdit,
          child: Text(l10n.editPrinterSaveAnyway),
        ).tagged('add_printer.preflight_save_anyway'),
      ),
    ],
  );

  // --- Scan section -------------------------------------------------------

  Widget _scanSection(DashTokens t, AppLocalizations l10n) {
    final progress = _scanProgress;
    final subnets = _discovery!.subnets;
    final isDocker = _discovery!.isDocker;
    // Custom entry when the user picked "Custom…" or there are no detected
    // subnets to choose from.
    final custom = _useCustomSubnet || subnets.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionLabel(t, l10n.addPrinterScanTitle),
        const SizedBox(height: DashSpace.sm),
        // Detected subnets → dropdown (+ "Custom…" sentinel). No detected
        // subnets → a plain CIDR field below is the only input.
        if (subnets.isNotEmpty)
          dashCombo<String>(
            context,
            id: 'add_printer.subnet',
            initialSelection: _useCustomSubnet ? _customSubnetOption : _subnet,
            enabled: !_scanning,
            label: Text(l10n.addPrinterSubnet),
            textStyle: _fieldTextStyle(t),
            onSelected: (v) => setState(() {
              if (v == _customSubnetOption) {
                _useCustomSubnet = true;
              } else {
                _useCustomSubnet = false;
                _subnet = v;
              }
            }),
            entries: [
              // The menu is a route of its own, so the field's tag does not
              // reach these — each option carries one on its label widget.
              for (final s in subnets)
                DropdownMenuEntry(
                  value: s,
                  label: s,
                  labelWidget: logTag('add_printer.subnet_option', Text(s)),
                ),
              DropdownMenuEntry(
                value: _customSubnetOption,
                label: l10n.addPrinterSubnetCustomOption,
                labelWidget: logTag(
                  'add_printer.subnet_custom_option',
                  Text(l10n.addPrinterSubnetCustomOption),
                ),
              ),
            ],
          ),
        if (custom) ...[
          if (subnets.isNotEmpty) const SizedBox(height: DashSpace.sm),
          TextField(
            controller: _customSubnet,
            enabled: !_scanning,
            autocorrect: false,
            keyboardType: TextInputType.url,
            style: _fieldTextStyle(t),
            decoration: dashFieldDecoration(
              t,
              labelText: l10n.addPrinterSubnetCustomLabel,
              hintText: '192.168.1.0/24',
            ),
          ).tagged('add_printer.custom_subnet'),
        ],
        const SizedBox(height: DashSpace.sm),
        // The second note is about a Bambu's FTP and MQTT ports.
        if (isDocker || _provider.isBambu) ...[
          Text(
            isDocker
                ? l10n.addPrinterSubnetDockerNote
                : l10n.addPrinterSubnetCustomNote,
            style: t.microSoft,
          ),
          const SizedBox(height: DashSpace.md),
        ] else
          const SizedBox(height: DashSpace.xs),
        OutlinedButton.icon(
          onPressed: _scanning ? null : _scan,
          icon: _scanning
              ? const DashSpinner(size: DashSize.d16)
              : const Icon(Icons.search),
          label: Text(_scanButtonLabel(l10n, progress)),
        ).tagged('add_printer.scan_network'),
        if (_scanError != null)
          Padding(
            padding: const EdgeInsets.only(top: DashSpace.sm),
            child: Text(
              _scanError!,
              style: TextStyle(
                fontFamily: DashTokens.fontUi,
                fontSize: DashFontSize.label,
                color: t.dangerInk,
              ),
            ),
          ),
        if (_found.isNotEmpty) ...[
          const SizedBox(height: DashSpace.sm),
          for (final p in _found) _discoveredTile(t, p),
        ] else if (!_scanning && _hasScanned) ...[
          const SizedBox(height: DashSpace.sm),
          Text(
            l10n.addPrinterScanNoResults,
            style: t.labelSoft.copyWith(color: t.textSecondary),
          ),
        ],
      ],
    );
  }

  String _scanButtonLabel(AppLocalizations l10n, ScanStatus? progress) {
    if (_scanning) {
      return (_wantsSubnetScan && progress != null && progress.total > 0)
          ? l10n.addPrinterScanning(progress.scanned, progress.total)
          : l10n.addPrinterScanningPlain;
    }
    return _wantsSubnetScan
        ? l10n.addPrinterScanButton
        : l10n.addPrinterDiscoverNetwork;
  }

  Widget _discoveredTile(DashTokens t, DiscoveredPrinter p) {
    return Padding(
      padding: const EdgeInsets.only(bottom: DashSpace.sm),
      child: Material(
        color: t.subCard,
        borderRadius: BorderRadius.circular(DashRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(DashRadius.md),
          onTap: () => _applyDiscovered(p),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DashSpace.md,
              vertical: DashSpace.md,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.print_outlined,
                  size: DashIcon.md,
                  color: t.accentGreenInk,
                ),
                const SizedBox(width: DashSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.name.isNotEmpty ? p.name : p.serial,
                        style: t.titleSm,
                      ),
                      Text(
                        [
                          p.ipAddress,
                          if (p.model != null) mapModelCode(p.model!),
                        ].join(' · '),
                        style: t.monoMicro.copyWith(color: t.textSecondary),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.add, size: DashIcon.md, color: t.textTertiary),
              ],
            ),
          ),
        ).tagged('add_printer.discovered'),
      ),
    );
  }

  // --- Diagnostic section -------------------------------------------------

  Widget _diagnosticSection(DashTokens t, AppLocalizations l10n) {
    final result = _diagnostic;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: _diagnosing ? null : _runDiagnostic,
          icon: _diagnosing
              ? const DashSpinner(size: DashSize.d16)
              : const Icon(Icons.troubleshoot),
          label: Text(
            _diagnosing
                ? l10n.addPrinterDiagnosticRunning
                : l10n.addPrinterDiagnostic,
          ),
        ).tagged('add_printer.diagnose'),
        if (_diagnosticError != null)
          Padding(
            padding: const EdgeInsets.only(top: DashSpace.sm),
            child: Text(
              _diagnosticError!,
              style: TextStyle(
                fontFamily: DashTokens.fontUi,
                fontSize: DashFontSize.label,
                color: t.dangerInk,
              ),
            ),
          ),
        if (result != null) ...[
          const SizedBox(height: DashSpace.md),
          Text(
            _overallText(l10n, result.overall),
            style: t.bodyBold.copyWith(color: _overallColor(t, result.overall)),
          ),
          const SizedBox(height: DashSpace.sm),
          for (final c in result.checks) _checkRow(t, l10n, c),
        ],
      ],
    );
  }

  Widget _checkRow(DashTokens t, AppLocalizations l10n, DiagnosticCheck c) {
    final (icon, color) = switch (c.status) {
      'pass' => (Icons.check_circle, t.accentGreenInk),
      'fail' => (Icons.cancel, t.dangerInk),
      'warn' => (Icons.warning_amber_rounded, t.warningInk),
      _ => (Icons.remove_circle_outline, t.textTertiary),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DashSpace.xs),
      child: Row(
        children: [
          Icon(icon, size: DashIcon.md, color: color),
          const SizedBox(width: DashSpace.md),
          Expanded(
            child: Text(
              _checkTitle(l10n, c.id),
              style: t.bodyPlain.copyWith(color: t.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  String _overallText(AppLocalizations l10n, String overall) =>
      switch (overall) {
        'ok' => l10n.diagOverallOk,
        'warnings' => l10n.diagOverallWarnings,
        _ => l10n.diagOverallProblems,
      };

  Color _overallColor(DashTokens t, String overall) => switch (overall) {
    'ok' => t.accentGreenInk,
    'warnings' => t.warningInk,
    _ => t.dangerInk,
  };

  /// Localized title for a diagnostic check id; falls back to the raw id when a
  /// new server check appears that we don't have a string for yet.
  String _checkTitle(AppLocalizations l10n, String id) => switch (id) {
    'port_mqtt' => l10n.diagCheckPortMqtt,
    'port_ftps' => l10n.diagCheckPortFtps,
    'port_rtsps' => l10n.diagCheckPortRtsps,
    'network_mode' => l10n.diagCheckNetworkMode,
    'subnet' => l10n.diagCheckSubnet,
    'mqtt_auth' => l10n.diagCheckMqttAuth,
    'developer_mode' => l10n.diagCheckDeveloperMode,
    _ => id,
  };

  // --- Shared field helpers ----------------------------------------------

  Widget _modelDropdown(DashTokens t, AppLocalizations l10n) {
    return dashCombo<String>(
      context,
      id: 'add_printer.model',
      initialSelection: _model,
      enabled: !_busy,
      label: Text(l10n.addPrinterModel),
      helperText: l10n.addPrinterModelOptional,
      textStyle: _fieldTextStyle(t),
      onSelected: (v) => setState(() => _model = v ?? _modelNone),
      entries: [
        DropdownMenuEntry(
          value: _modelNone,
          label: l10n.addPrinterModelNone,
          labelWidget: logTag(
            'add_printer.model_none',
            Text(l10n.addPrinterModelNone),
          ),
        ),
        // A model the list does not name (the server takes free text) stays
        // selectable, so opening an edit does not quietly change it.
        if (_model != _modelNone && !_modelCodes.contains(_model))
          DropdownMenuEntry(
            value: _model,
            label: _model,
            labelWidget: logTag('add_printer.model_option', Text(_model)),
          ),
        for (final (series, models) in addPrinterModelGroups) ...[
          DropdownMenuEntry(
            value: '::$series',
            label: series,
            enabled: false,
            labelWidget: Text(
              series,
              style: t.label.copyWith(color: t.textSecondary),
            ),
          ),
          for (final (value, label) in models)
            DropdownMenuEntry(
              value: value,
              label: label,
              labelWidget: logTag('add_printer.model_option', Text(label)),
            ),
        ],
      ],
    );
  }

  Widget _field(
    DashTokens t, {
    required TextEditingController controller,
    required String label,
    String? hint,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputAction? textInputAction,
    bool readOnly = false,
    String? helper,
    ValueChanged<String>? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_busy && !readOnly,
      autocorrect: false,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      validator: validator,
      onChanged: onChanged,
      style: _fieldTextStyle(t),
      decoration: dashFieldDecoration(
        t,
        labelText: label,
        hintText: hint,
        helperText: helper,
        suffixIcon: suffixIcon,
      ).copyWith(helperMaxLines: 5),
    ).tagged('add_printer.field');
  }

  TextStyle _fieldTextStyle(DashTokens t) => t.bodyStrong;

  Widget _sectionLabel(DashTokens t, String label) => Align(
    alignment: Alignment.centerLeft,
    child: Text(label, style: t.bodyBold),
  );
}

/// The server's own bound (`Field(ge=0, le=100000)`), checked before it 422s.
/// Empty is allowed and means "off".
bool rateIsValid(String text) {
  if (text.trim().isEmpty) return true;
  final v = parseUserDecimal(text);
  return v != null && v >= 0 && v <= 100000;
}

/// ASCII digits only, so `0x10`, `+5` and `1e3` are not numbers here
/// (`int.tryParse` reads the first as 16). Null for empty or odd input.
int? _asciiInt(String text, {required int maxDigits}) {
  final t = text.trim();
  return t.length <= maxDigits && RegExp(r'^\d+$').hasMatch(t)
      ? int.parse(t)
      : null;
}

/// A priority as typed.
int? parseDispatchPriority(String text) => _asciiInt(text, maxDigits: 6);

/// The server's own bound (`Field(ge=0, le=100000)`) on a whole number, checked
/// before it 422s. Empty is allowed: it clears the priority, which sorts last.
bool dispatchPriorityIsValid(String text) {
  if (text.trim().isEmpty) return true;
  final v = parseDispatchPriority(text);
  return v != null && v <= PrinterUpdate.maxDispatchPriority;
}

/// A capacity as typed. Zero and empty both mean "no changer", as the web reads
/// them, so both give null.
int? parsePlateCapacity(String text) {
  final v = _asciiInt(text, maxDigits: 3);
  return v == 0 ? null : v;
}

/// The server's own bound (`Field(ge=1, le=999)`), checked before it 422s.
/// Empty and 0 are allowed: they turn counting off.
bool plateCapacityIsValid(String text) =>
    text.trim().isEmpty || _asciiInt(text, maxDigits: 3) != null;

/// A printer's own answer to the server's plate-clear setting (#2860): follow
/// it, or decide for itself.
enum _PlateClearPolicy {
  follow,
  on,
  off;

  static _PlateClearPolicy of(bool? stored) => switch (stored) {
    null => follow,
    true => on,
    false => off,
  };

  /// The wire value: null hands the decision back to the setting.
  bool? get required => switch (this) {
    follow => null,
    on => true,
    off => false,
  };
}

/// The server's own bound for `power_watts` (`ge=0, le=10000`); empty is none.
bool powerWattsAreValid(String text) {
  if (text.trim().isEmpty) return true;
  final v = parseUserDecimal(text);
  return v != null && v >= 0 && v <= 10000;
}

/// A stored rate back into the field, without a trailing `.0`.
String fmtRate(double rate) =>
    rate == rate.roundToDouble() ? rate.toInt().toString() : '$rate';
