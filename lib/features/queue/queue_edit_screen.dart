import 'package:flutter/foundation.dart' show setEquals;
import 'package:app_util/app_util.dart';
import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:app_diagnostics/app_diagnostics.dart';
import '../../core/ams/color_names.dart';
import '../../core/ams/filament_mapping.dart';
import '../../core/ams/filament_scope.dart';
import '../../core/ams/inventory_override.dart';
import '../../core/ams/job_cost.dart';
import '../../core/app_context.dart';
import '../../core/format/datetime_format.dart';
import '../../core/format/filament_colour.dart';
import '../../core/format/duration_format.dart';
import '../../core/models/available_filament.dart';
import '../../core/models/calibration_option.dart';
import '../../core/models/cost_center.dart';
import '../../core/models/current_user.dart';
import '../../core/models/filament_requirement.dart';
import '../../core/models/inventory_filament.dart';
import '../../core/models/printer.dart';
import '../../core/models/plate_list.dart';
import '../../core/models/printer_capabilities.dart';
import '../../core/models/queue_item.dart';
import '../../core/settings/print_options.dart';
import '../../core/printers/gcode_compat.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/same_server.dart';
import '../../core/theme/dash_theme.dart';
import '../../data/queue_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../common/copies_row.dart';
import '../slicer/slice_providers.dart';
import '../common/color_catalog.dart';
import '../common/color_dot.dart';
import '../common/dash_async.dart';
import '../common/section_label.dart';
import '../orders/orders_providers.dart';
import 'job_cost_providers.dart';
import 'queue_cost_center_state.dart';
import 'queue_create_service.dart';
import 'queue_filament_row.dart';
import 'queue_filaments.dart';
import 'queue_form_parts.dart';
import 'queue_item_view.dart';
import 'queue_mapping_sheet.dart';
import 'queue_plate_sheet.dart';
import 'queue_providers.dart';
import 'queue_stock_text.dart';
import 'queue_removal.dart';

/// Full print-job form — mirrors the web PrintModal, which serves both modes
/// from one component.
///
/// [QueueEditMode.edit]: `PATCH /queue/{id}` via [QueueRepository.updateItem].
/// Only pending items are editable (the server rejects the rest), so the entry
/// point is gated on status.
///
/// [QueueEditMode.create]: `POST /queue/` via [QueueRepository.addFromArchive]
/// or [QueueRepository.addFromLibraryFile], carrying the whole configuration.
/// Configuring BEFORE the item exists is what keeps the scheduler from starting
/// a job the user is still setting up.
///
/// Either way the payload follows the web's: printer mode clears
/// `target_model`/`target_location`, model mode clears `printer_id`,
/// `scheduled_time` is set only for Schedule, and `manual_start` is honoured
/// only in Queue mode. ASAP additionally sends `insert_at_top` — create-only,
/// since it is a position at insertion, not a stored field.
class QueueEditScreen extends ConsumerStatefulWidget {
  const QueueEditScreen({
    super.key,
    required this.item,
    this.mode = QueueEditMode.edit,
    this.initialSchedule,
  });

  /// In [QueueEditMode.create] this is a [QueueItem.draft]: it carries the
  /// source, the name and the values the form starts from, and its `id` is
  /// never used.
  final QueueItem item;

  final QueueEditMode mode;

  /// Which schedule segment starts selected. Null derives it from the item
  /// (a real `scheduled_time` = Schedule, else Queue), which is what edit wants.
  final QueueScheduleType? initialSchedule;

  bool get _isCreate => mode == QueueEditMode.create;

  @override
  ConsumerState<QueueEditScreen> createState() => _QueueEditScreenState();
}

/// What Save does: update an existing item, or create one from the form.
enum QueueEditMode { edit, create }

/// One row of a slot's filament list.
typedef _FilamentOption = ({
  String? value,
  String label,
  Color? swatch,
  String? group,
  String? meta,
  bool warns,
  String? blocked,
});

/// When the job should print. Only [QueueScheduleType.queue] can be staged with
/// `manual_start`; the other two dispatch on their own terms.
enum QueueScheduleType { asap, queue, scheduled }

class _QueueEditScreenState extends ConsumerState<QueueEditScreen> {
  // Target
  late bool _modelMode; // false = specific printer, true = "Any <model>"
  late int? _printerId;
  late String? _targetModel;
  late String? _targetLocation;

  /// More models the job may run on (#2590), as the chips or the job name them.
  late final Set<String> _extraModels;

  /// Narrows the printer list only; nothing of it is sent.
  String? _printerLocation;

  // Filament mapping (printer mode). Null = auto/unchanged.
  late List<int>? _amsMapping;

  /// The slots of [_amsMapping] holding a tray the user chose, here or in the
  /// job the form was opened with — the rest were matched for them.
  late final Set<int> _pickedSlots = {
    ...manualPicksFrom(widget.item.amsMapping).keys,
  };

  // Which plate of a multi-plate 3MF to print. Null on a single-plate file and
  // on every server that does not report one, and null is what the print
  // scheduler reads as plate 1.
  late int? _plateId;

  // Filament overrides (model mode): slot_id → chosen filament, and per-slot
  // force-color-match flags. Prefilled from the item's stored overrides.
  final Map<int, OverridePick> _overrides = {};
  final Map<int, bool> _forceColorMatch = {};

  /// Slots whose colour match an inventory pick ticked, so it is unticked again
  /// with the pick unless the user touched the box since.
  final Set<int> _autoForced = {};

  /// The last model actually targeted — nulls skipped — as the web's
  /// `prevTargetModel`, for [_dropOverridesOnRetarget].
  late String? _lastTargetModel = widget.item.targetModel;

  // Nozzle rack (H2C, printer mode): filament group → 1-based rack position.
  // A group with no entry is left to the scheduler, which assigns from the rack
  // as it stands at dispatch.
  final Map<int, int> _nozzleRackChoice = {};

  // Print options
  late CalibrationOption _bedLevelling;
  late CalibrationOption _flowCali;
  late bool _vibrationCali;
  late bool _layerInspect;
  late bool _timelapse;
  late CalibrationOption _nozzleOffsetCali;

  /// Null until the user touches the switch: a new job then follows the
  /// server's default, which may arrive after the form has opened.
  bool? _confirmOutcomeChoice;

  /// Null until the user touches the row (#3576): the job then keeps what its
  /// file or archive says, which the server applies itself when none is sent.
  bool? _clearsPlateChoice;

  // Preheat & heat soak
  late String _preheatOverride; // inherit | on | off

  /// Collapsible sections the user has opened; the cards themselves hold no state.
  final _openSections = <String>{};
  late final TextEditingController _chamberTarget;
  late final TextEditingController _label;

  // When to print
  late QueueScheduleType _scheduleType;
  DateTime? _scheduledTime;

  // Flags
  late bool _requireManualStart;

  /// The cost center the user picked; null until they do, and then the form
  /// follows [_shownCostCenterId]'s fallback. Starts at the item's own.
  late int? _costCenterId = widget.item.costCenterId;

  /// [awaitingReviewProvider] as [_submit] found it, for the payload builders
  /// that run past its first `await`.
  bool _heldForReview = false;
  late bool _requirePreviousSuccess;
  late bool _autoOffAfter;
  late bool _gcodeInjection;

  bool _saving = false;

  /// Copies to queue (create only). See [_copiesSection].
  int _copies = 1;

  /// The order for the copies was refused and they went in as a plain batch:
  /// the form promised an order, so the outcome says it was not one.
  bool _orderRefused = false;
  static const _maxCopies = 999;

  @override
  void initState() {
    super.initState();
    final it = widget.item;
    _modelMode = it.targetModel != null;
    _printerId = it.printerId;
    // The form reads "Any <sliced model>" and offers no other, so a stored
    // target that cannot run the file would be sent unseen, and refused.
    _targetModel = isGcodeCompatible(it.slicedForModel, it.targetModel)
        ? it.targetModel
        : it.slicedForModel;
    _targetLocation = it.targetLocation;
    // They were picked for the stored target, not for a replaced one.
    _extraModels = {
      if (_targetModel == it.targetModel)
        for (final m in it.extraTargetModels) m.toLowerCase(),
    };
    _amsMapping = it.amsMapping;
    _plateId = it.plateId;
    // Editing shows the item's own toggles. A new job has none, so it starts
    // from what the user last printed with — see [PrintOptions].
    final options = widget._isCreate
        ? ref.read(settingsRepositoryProvider).loadPrintOptions()
        : PrintOptions(
            bedLevelling: it.bedLevelling,
            flowCali: it.flowCali,
            vibrationCali: it.vibrationCali,
            layerInspect: it.layerInspect,
            timelapse: it.timelapse,
            nozzleOffsetCali: it.nozzleOffsetCali,
            gcodeInjection: it.gcodeInjection,
          );
    _bedLevelling = options.bedLevelling;
    _flowCali = options.flowCali;
    _vibrationCali = options.vibrationCali;
    _layerInspect = options.layerInspect;
    _timelapse = options.timelapse;
    _nozzleOffsetCali = options.nozzleOffsetCali;
    _gcodeInjection = options.gcodeInjection;
    _preheatOverride = it.preheatOverride;
    _label = TextEditingController(text: it.label);
    _chamberTarget = TextEditingController(
      text: it.preheatChamberTargetOverride?.toString() ?? '',
    );
    // Web maps a null/placeholder scheduled_time to Queue (ASAP is inert in
    // edit — insert_at_top is create-only); only a real timestamp is Schedule.
    // Create passes the segment it wants instead: printing now vs. lining a job
    // up are different intents, and the entry point is the one that knows which.
    _scheduledTime = it.scheduledTime;
    _scheduleType =
        widget.initialSchedule ??
        (it.scheduledTime != null
            ? QueueScheduleType.scheduled
            : QueueScheduleType.queue);
    _requireManualStart = it.manualStart;
    _requirePreviousSuccess = it.requirePreviousSuccess;
    _autoOffAfter = it.autoOffAfter;
    for (final o in it.filamentOverrides ?? const []) {
      final slot = (o['slot_id'] as num?)?.toInt();
      if (slot == null) continue;
      final type = o['type'] as String?;
      final color = o['color'] as String?;
      if (type != null && color != null) {
        // The variant and the colour's name survive an edit (#3590).
        _overrides[slot] = OverridePick(
          type: type,
          color: color,
          idx: toStringOrNull(o['tray_info_idx']) ?? '',
          colorName: toStringOrNull(o['color_name']),
        );
      }
      if (o['force_color_match'] == true) _forceColorMatch[slot] = true;
    }
    _nozzleRackChoice.addAll(it.nozzleRackChoice ?? const {});
    final user = ref.read(currentUserProvider.notifier);
    Future.microtask(user.rereadFilamentRules);
  }

  /// What the job needs that the user may not print with (#3522), judged on
  /// the overrides it would be sent with. Nothing while the file is unread:
  /// the server judges that itself.
  List<String> _blockedFilaments() {
    final policies = ref.watch(filamentPoliciesProvider);
    if (policies == null || widget.item.isCrossModel) return const [];
    final requirements = _parsedRequirements();
    if (requirements.isEmpty) return const [];
    return blockedFilaments(
      requirements,
      _modelMode ? _buildFilamentOverrides() : _buildPrinterOverrides(),
      policies,
    );
  }

  Widget? _blockedNote() {
    final blocked = _blockedFilaments();
    return blocked.isEmpty
        ? null
        : Padding(
            padding: const EdgeInsets.only(bottom: DashSpace.md),
            child: FilamentBlockedNote(blocked),
          );
  }

  @override
  void dispose() {
    _chamberTarget.dispose();
    _label.dispose();
    super.dispose();
  }

  /// [_amsMapping] with only the chosen trays left in: where a new match starts
  /// from, so a slot matched for the user follows the AMS as it changes.
  List<int> get _pickedMapping => [
    for (final (i, tray) in (_amsMapping ?? const <int>[]).indexed)
      _pickedSlots.contains(i + 1) ? tray : -1,
  ];

  bool get _showNozzleOffset =>
      supportsNozzleOffsetCali(widget.item.slicedForModel);

  /// Printer models the server has auto-print snippets for. Empty while
  /// `/settings` has not answered (or could not be read) — the injection
  /// checkbox stays hidden then, exactly as the web hides it.
  ///
  /// [watch] because the save path needs the same answer and `ref.watch` is
  /// build-only: the form watches so the checkbox appears once `/settings`
  /// answers, and [_submit] reads what is already resolved by then.
  Set<String> _snippetModels({required bool watch}) {
    final async = watch
        ? ref.watch(gcodeSnippetModelsProvider)
        : ref.read(gcodeSnippetModelsProvider);
    return async.value ?? const {};
  }

  /// Whether the form may offer G-code injection at all.
  bool get _showGcodeInjection => _snippetModels(watch: true).isNotEmpty;

  /// The model this job will print on, as far as the form knows: the selected
  /// printer's own in printer mode, the chosen target otherwise. Null when the
  /// target is not settled yet, and then there is no snippet to check against.
  /// [watch] as in [_snippetModels].
  String? _resolvedTargetModel({required bool watch}) {
    if (_modelMode) return _targetModel ?? widget.item.slicedForModel;
    final async = watch
        ? ref.watch(printerListProvider)
        : ref.read(printerListProvider);
    for (final p in async.value ?? const []) {
      if (p.id == _printerId) return p.model;
    }
    return null;
  }

  /// Warns that injection is on while the target model has no snippet, so the
  /// job will print exactly as sliced. Null when there is nothing to warn about.
  ///
  /// Shown twice on purpose: next to the checkbox, and again in the target
  /// section. The checkbox lives at the bottom of the form, and someone who came
  /// in only to change the printer never scrolls that far — while a remembered
  /// injection is precisely the setting they configured once and stopped
  /// watching. Same wording in both places, so it reads as one fact.
  Widget? _missingSnippetNote(
    AppLocalizations l10n, {
    required EdgeInsets padding,
    bool announce = false,
  }) {
    final model = _modelMissingSnippet;
    return inlineNote(
      model == null ? null : l10n.queueEditGcodeInjectionNoSnippet(model),
      padding: padding,
      announce: announce,
    );
  }

  /// The target model when injection is asked for but that model has no snippet
  /// — the case where the scheduler silently prints without injecting anything.
  /// Null when there is nothing to warn about.
  String? get _modelMissingSnippet {
    if (!_gcodeInjection) return null;
    // Whichever version is picked is the one injected into.
    if (widget.item.isCrossModel) {
      final models = _snippetModels(watch: true);
      return widget.item.variants
          .map((v) => v.targetModel)
          .where((m) => !models.contains(m))
          .firstOrNull;
    }
    final model = _resolvedTargetModel(watch: true);
    if (model == null || model.isEmpty) return null;
    return _snippetModels(watch: true).contains(model) ? null : model;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    // Loaded with the form, so the overrides name their colours on save.
    ref.watch(colorNameCatalogProvider);
    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(
          context,
          title: widget._isCreate ? l10n.queueCreateTitle : l10n.queueEditTitle,
          actions: [_submitAction(l10n)],
        ),
        body: AbsorbPointer(
          absorbing: _saving,
          child: ListView(
            padding: screenListPadding(context),
            children: [
              _header(l10n, t),
              // The server refuses the job without a cost center and this
              // session has none to pick: say so before the form is filled
              // in rather than after.
              ?_costCenterBlockedNote(l10n),
              const SizedBox(height: DashSpace.lg),
              // A job with versions has its files, plates and filaments fixed:
              // they are shown, and none of the choices below is offered (the
              // web's `hasEditingVariants`; the server refuses a new target).
              if (widget.item.isCrossModel) ...[
                _versionsSection(l10n, t),
                const SizedBox(height: DashSpace.lg),
              ] else ...[
                _targetSection(l10n, t),
                const SizedBox(height: DashSpace.lg),
                ?_plateSection(l10n, t),
                ?_copiesSection(l10n, t),
                if (!_modelMode) ...[
                  _mappingSection(l10n, t),
                  const SizedBox(height: DashSpace.lg),
                ] else ...[
                  _filamentOverrideSection(l10n, t),
                  const SizedBox(height: DashSpace.lg),
                ],
              ],
              _printOptionsSection(l10n, t),
              const SizedBox(height: DashSpace.lg),
              _preheatSection(l10n, t),
              const SizedBox(height: DashSpace.lg),
              if (_costCenterSection(l10n, t) case final section?) ...[
                section,
                const SizedBox(height: DashSpace.lg),
              ],
              _scheduleSection(l10n, t),
            ],
          ),
        ),
      ),
    );
  }

  /// The alternatives of a cross-model job, read only (#3846). A server that
  /// names no plate lists the files alone.
  Widget _versionsSection(AppLocalizations l10n, DashTokens t) {
    final plans = variantPlans(
      widget.item,
      (id) => ref.watch(plateListProvider((false, id))).value,
      l10n.queueEditPlateSelected,
    );
    return QueueSectionCard(
      tone: QueueSectionTone.target,
      title: l10n.queueVersions,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, v) in widget.item.variants.indexed) ...[
            if (i < plans.length)
              QueueVersionLine(plan: plans[i])
            else
              Text(v.targetModel, style: t.titleSm),
            Text(v.filename, style: t.labelSoft),
            const SizedBox(height: DashSpace.md),
          ],
          Text(l10n.queueVersionsNote, style: t.labelSoft),
        ],
      ),
    );
  }

  /// How long the plate the form is set to takes. A job with versions prints one
  /// file of several, so the server's own estimate for it stands.
  String? _timeLabel(AppLocalizations l10n) {
    final item = widget.item;
    final source = _plateSource;
    if (item.isCrossModel || source == null) return queueTimeLabel(l10n, item);
    final seconds = ref
        .watch(plateListProvider(source))
        .value
        ?.estimateFor(_plateId ?? 1, fileSeconds: item.printTimeSeconds)
        .seconds;
    return seconds == null ? null : formatSeconds(l10n, seconds);
  }

  // --- Header (print job name + thumbnail) ---
  Widget _header(AppLocalizations l10n, DashTokens t) {
    final it = widget.item;
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(DashRadius.lg),
          child: QueueThumbnail(item: it, size: DashSize.d56),
        ),
        const SizedBox(width: DashSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Shrinks rather than wraps: the time arrives after the plates and
              // must not push the form down.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  [l10n.queueEditPrintJob, ?_timeLabel(l10n)].join(' · '),
                  style: t.micro,
                ),
              ),
              const SizedBox(height: DashSpace.xs),
              Text(
                it.displayName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.titleMd,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --- Target: Specific Printer / Any <model> ---
  Widget _targetSection(AppLocalizations l10n, DashTokens t) {
    final printers = ref.watch(printerListProvider).value ?? const [];
    final models = distinctPrinterModels(printers);
    final locations = <String>{
      for (final p in printers)
        if (p.location != null && p.location!.isNotEmpty) p.location!,
    }.toList()..sort();
    // Model dropdown mirrors web: hidden when the file has a known sliced model
    // (the target is fixed to it), shown only for model-agnostic files.
    final slicedModel = widget.item.slicedForModel;
    final modelFixed = slicedModel != null && slicedModel.isNotEmpty;
    final anyLabel = modelFixed
        ? l10n.queueEditAnyModel(slicedModel)
        : (_targetModel != null && _targetModel!.isNotEmpty
              ? l10n.queueEditAnyModel(_targetModel!)
              : l10n.queueEditAnyModelGeneric);

    return QueueSectionCard(
      tone: QueueSectionTone.target,
      title: l10n.queueEditTarget,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashSegToggle<bool>(
            id: 'queue_edit.target_mode',
            selected: _modelMode,
            segments: [
              (
                value: false,
                label: l10n.queueEditSpecificPrinter,
                icon: Icons.print_outlined,
              ),
              (value: true, label: anyLabel, icon: Icons.groups_outlined),
            ],
            onChanged: (v) => setState(() {
              // Only the ticks on screen. A model with no chip (its printers
              // off, the gate not settled) is kept while nothing else
              // changes; a changed list drops it, as the server refuses it.
              if (!v) {
                _extraModels.removeAll(
                  _extraCandidates(watch: false).map((m) => m.toLowerCase()),
                );
              }
              _modelMode = v;
              if (v) {
                _targetModel ??= modelFixed
                    ? slicedModel
                    : (models.isNotEmpty ? models.first : null);
                // Remembered here too, or the first change from it would read as
                // a first choice and keep this model's picks.
                _lastTargetModel ??= _targetModel;
              }
            }),
          ),
          const SizedBox(height: DashSpace.md),
          if (!_modelMode)
            _printerList(l10n, t, printers)
          else
            _modelTarget(l10n, t, models, locations, modelFixed),
          ?_missingSnippetNote(
            l10n,
            padding: const EdgeInsets.only(top: DashSpace.md),
          ),
        ],
      ),
    );
  }

  String _printerDetail(Printer p) => [
    if (p.model != null) p.model!,
    if (p.ipAddress != null) p.ipAddress!,
  ].join(' • ');

  Widget _printerList(
    AppLocalizations l10n,
    DashTokens t,
    List<Printer> printers,
  ) {
    if (printers.isEmpty) {
      return Text(
        l10n.queueNoFreePrinters,
        style: t.bodyPlain.copyWith(color: t.textTertiary),
      );
    }
    final sliced = widget.item.slicedForModel;
    final wrong = _wrongPrinterModel(watch: true);
    final locations = _printerLocations(printers);
    final location = locations.contains(_printerLocation)
        ? _printerLocation
        : null;
    // The picked printer stays listed, so a pick is never hidden (web
    // `displayPrinters`).
    final listed = [
      for (final p in printers)
        if (location == null || p.location == location || p.id == _printerId) p,
    ];
    // A select, not a tile per printer: a farm of twenty would be twenty tiles
    // between the toggle and the rest of the form. Typing narrows it by name.
    final picker = dashCombo<int>(
      context,
      id: 'queue_edit.printer_select',
      label: Text(l10n.queueEditPrinter),
      filterable: true,
      // Name, model or IP, as the web's search (`PrinterSelector.tsx`).
      searchText: (id) => [
        for (final p in listed)
          if (p.id == id) ...[p.name, ?p.model, ?p.ipAddress],
      ].join('\n'),
      initialSelection: _printerId,
      errorText: wrong == null
          ? null
          : l10n.queuePrinterWrongGcodeNote(sliced!, wrong),
      decorationTheme: dashInputTheme(t).copyWith(errorMaxLines: 5),
      onSelected: (id) => setState(() {
        if (id == null || id == _printerId) return;
        _nozzleRackChoice.clear();
        // A slot id names another spool on another printer; the web drops its
        // picks on a switch too (`PrintModal/index.tsx`).
        _amsMapping = null;
        _pickedSlots.clear();
        _printerId = id;
      }),
      entries: [for (final p in listed) _printerEntry(l10n, t, p, sliced)],
    );
    if (locations.length < 2) return picker;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        dashAnyOrOne<String>(
          context,
          id: 'queue_edit.printer_location',
          label: Text(l10n.queueEditTargetLocation),
          anyLabel: l10n.queueEditAnyLocation,
          selected: location,
          options: [for (final loc in locations) (loc, loc)],
          onPick: (v) => setState(() => _printerLocation = v),
        ),
        const SizedBox(height: DashSpace.md),
        picker,
      ],
    );
  }

  List<String> _printerLocations(List<Printer> printers) => <String>{
    for (final p in printers)
      if (p.location != null && p.location!.isNotEmpty) p.location!,
  }.toList()..sort();

  /// The models the job may also run on, offered only where the server takes
  /// them: not to a job with versions, which names a model for each.
  List<String> _extraCandidates({required bool watch}) {
    final offered = watch
        ? ref.watch(queueExtraModelsProvider)
        : ref.read(queueExtraModelsProvider);
    if (!offered.orFalse || !_modelMode || widget.item.isCrossModel) {
      return const [];
    }
    final printers = watch
        ? ref.watch(printerListProvider)
        : ref.read(printerListProvider);
    return extraTargetCandidates(
      target: _targetModel,
      slicedFor: widget.item.slicedForModel,
      // The server refuses a model with no active printer.
      models: distinctPrinterModels(
        (printers.value ?? const <Printer>[]).where((p) => p.isActive != false),
      ),
    );
  }

  List<String> _pickedExtras() => [
    for (final m in _extraCandidates(watch: false))
      if (_extraModels.contains(m.toLowerCase())) m,
  ];

  /// Only a change is sent, so saving something else keeps a model whose
  /// printers are off for now.
  Object? get _extraModelsUpdate {
    if (!ref.read(queueExtraModelsProvider).orFalse || !_modelMode) {
      return kQueueUpdateUnset;
    }
    final stored = _targetModel == widget.item.targetModel
        ? {for (final m in widget.item.extraTargetModels) m.toLowerCase()}
        : const <String>{};
    return setEquals(stored, _extraModels)
        ? kQueueUpdateUnset
        : _pickedExtras();
  }

  Widget _extraModelsPicker(AppLocalizations l10n, DashTokens t) {
    final candidates = _extraCandidates(watch: true);
    if (candidates.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: DashSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.queueEditAlsoPrintOn,
            style: t.bodyPlain.copyWith(color: t.textSecondary),
          ),
          Wrap(
            spacing: DashSpace.sm,
            runSpacing: DashSpace.sm,
            children: [
              for (final m in candidates)
                FilterChip(
                  label: Text(m),
                  selected: _extraModels.contains(m.toLowerCase()),
                  onSelected: (on) => setState(
                    () => on
                        ? _extraModels.add(m.toLowerCase())
                        : _extraModels.remove(m.toLowerCase()),
                  ),
                ).tagged('queue_edit.extra_model'),
            ],
          ),
        ],
      ),
    );
  }

  /// A printer that cannot run the file is listed, off, with the reason, as
  /// the web does (`PrinterSelector.tsx`).
  DropdownMenuEntry<int> _printerEntry(
    AppLocalizations l10n,
    DashTokens t,
    Printer p,
    String? sliced,
  ) {
    final ok = isGcodeCompatible(sliced, p.model);
    return DropdownMenuEntry(
      value: p.id,
      label: p.name,
      enabled: ok,
      labelWidget: logTag(
        'queue_edit.printer',
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              p.name,
              style: ok ? t.titleSm : t.titleSm.copyWith(color: t.textTertiary),
            ),
            if (_printerDetail(p) case final detail when detail.isNotEmpty)
              Text(detail, style: t.monoMicro),
            if (!ok)
              Text(
                l10n.queuePrinterWrongGcode(sliced!),
                style: t.monoMicro.copyWith(color: t.dangerInk),
              ),
          ],
        ),
      ),
    );
  }

  Widget _modelTarget(
    AppLocalizations l10n,
    DashTokens t,
    List<String> models,
    List<String> locations,
    bool modelFixed,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!modelFixed && models.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: DashSpace.md),
            child: dashCombo<String>(
              context,
              id: 'queue_edit.target_model',
              label: Text(l10n.queueEditTargetModel),
              initialSelection: models.contains(_targetModel)
                  ? _targetModel
                  : null,
              onSelected: (v) => setState(() {
                if (v != _targetModel) _extraModels.clear();
                _targetModel = v;
                _dropOverridesOnRetarget(plateChanged: false);
              }),
              entries: [
                for (final m in models)
                  DropdownMenuEntry(
                    value: m,
                    label: m,
                    labelWidget: logTag(
                      'queue_edit.target_model.option',
                      Text(m),
                    ),
                  ),
              ],
            ),
          ),
        _extraModelsPicker(l10n, t),
        dashAnyOrOne<String>(
          context,
          id: 'queue_edit.target_location',
          label: Text(l10n.queueEditTargetLocation),
          anyLabel: l10n.queueEditAnyLocation,
          selected: locations.contains(_targetLocation)
              ? _targetLocation
              : null,
          options: [for (final loc in locations) (loc, loc)],
          onPick: (v) => setState(() => _targetLocation = v),
        ),
      ],
    );
  }

  Widget _submitAction(AppLocalizations l10n) => QueueSubmitAction(
    id: widget._isCreate ? 'queue_create.save' : 'queue_edit.save',
    label: widget._isCreate ? l10n.queueCreateSubmit : l10n.queueEditSave,
    onPressed:
        _saving ||
            !_costCenterAllowsSubmit ||
            _printerUnjudged ||
            _wrongPrinterModel(watch: true) != null ||
            _blockedFilaments().isNotEmpty
        ? null
        : _submit,
  );

  /// A named printer whose model is not known yet, for a file that names one.
  /// A list that failed does not count: the form would never unlock.
  bool get _printerUnjudged {
    if (widget.item.isCrossModel ||
        _modelMode ||
        widget.item.slicedForModel == null) {
      return false;
    }
    final printers = ref.watch(printerListProvider);
    return printers.isLoading && !printers.hasValue;
  }

  /// The selected printer's model when its G-code is another's, else null: the
  /// job would be refused (#3843), and on an older server printed as it is.
  String? _wrongPrinterModel({required bool watch}) {
    if (widget.item.isCrossModel || _modelMode) return null;
    final model = _resolvedTargetModel(watch: watch);
    return isGcodeCompatible(widget.item.slicedForModel, model) ? null : model;
  }

  // --- Billing ---

  /// What the form can do about billing, from the flag and the centers this
  /// session may book to. [watch] as in [_snippetModels].
  CostCenterState _costCenterState({required bool watch}) =>
      costCenterStateOf(watch ? ref.watch : ref.read);

  /// A new job, or one queued before billing was on, cannot be saved without a
  /// cost center. An item that already has one keeps it on the server, so an
  /// edit of it never waits for, or depends on, the list.
  bool get _costCenterRequired =>
      widget._isCreate || widget.item.costCenterId == null;

  /// Whether Save may be pressed as far as billing is concerned: every step
  /// that cannot offer a pick leaves a job without a cost center stuck.
  bool get _costCenterAllowsSubmit =>
      costCenterAllowsCreate(_costCenterState(watch: true).step) ||
      !_costCenterRequired;

  /// The center an edit keeps until another is picked.
  int? get _storedCostCenterId =>
      widget._isCreate ? null : widget.item.costCenterId;

  /// The center the form shows: the pick while it is on offer, else the item's
  /// own, else the web's default. The item's own may be missing from [centers]:
  /// the editor need not be allowed to bill it.
  int? _shownCostCenterId(List<CostCenter> centers) =>
      centers.any((c) => c.id == _costCenterId)
      ? _costCenterId
      : _storedCostCenterId ?? selectedCostCenter(centers, null)?.id;

  /// `cost_center_id` for the write, or null to leave the key out: where there
  /// is no center to offer, and on an edit that keeps the item's own. No server
  /// moves the job then; one before 1.4.1 refuses the edit if the editor may not
  /// bill that center.
  int? get _costCenterPayload {
    final id = _shownCostCenterId(_costCenterState(watch: false).centers);
    return id == _storedCostCenterId ? null : id;
  }

  /// Why the job cannot be saved, said before the form is filled in. Only for
  /// a job that needs a center: an item that has one is not blocked by this.
  Widget? _costCenterBlockedNote(AppLocalizations l10n) {
    if (!_costCenterRequired) return null;
    return inlineNote(switch (_costCenterState(watch: true).step) {
      CostCenterStep.refused => l10n.queueBillingCostCentersRefused,
      CostCenterStep.none => l10n.queueBillingNoCostCenter,
      _ => null,
    }, urgent: true);
  }

  /// Folds a section that is rarely touched, closed until the user opens it.
  QueueSectionCollapse _collapse(String id) => (
    id: id,
    open: _openSections.contains(id),
    onToggle: () => setState(() {
      if (!_openSections.remove(id)) _openSections.add(id);
    }),
  );

  /// The web's cost-center select (`PrintModal/CostCenterSelect.tsx`): shown
  /// while billing is on and there is something to choose from.
  Widget? _costCenterSection(AppLocalizations l10n, DashTokens t) {
    final state = _costCenterState(watch: true);
    final body = switch (state.step) {
      CostCenterStep.loading => const LinearProgressIndicator(),
      CostCenterStep.failed => Row(
        children: [
          Expanded(
            child: Text(
              l10n.queueCostCenterLoadFailed,
              style: t.bodyPlain.copyWith(color: t.textTertiary),
            ),
          ),
          TextButton(
            onPressed: () => ref.invalidate(printableCostCentersProvider),
            child: Text(l10n.retry),
          ).tagged('queue_edit.cost_center_retry'),
        ],
      ),
      CostCenterStep.pick => _costCenterPicker(l10n, t, state.centers),
      // As the web: the job's center is shown to an editor with none to offer.
      CostCenterStep.none || CostCenterStep.refused
          when _storedCostCenterId != null =>
        _costCenterPicker(l10n, t, const []),
      _ => null,
    };
    return body == null
        ? null
        : QueueSectionCard(
            tone: QueueSectionTone.cost,
            title: l10n.queueCostCenterTitle,
            child: body,
          );
  }

  Widget _costCenterPicker(
    AppLocalizations l10n,
    DashTokens t,
    List<CostCenter> centers,
  ) {
    final shown = _shownCostCenterId(centers);
    // Null for a kept center that is not listed: nothing is known of its budget.
    final selected = centers.where((c) => c.id == shown).firstOrNull;
    final stored = _storedCostCenterId;
    final storedListed = centers.any((c) => c.id == stored);
    String label(CostCenter c) =>
        c.isPrivate ? l10n.queueCostCenterPersonal(c.name) : c.name;
    DropdownMenuEntry<int> entry(int id, String text) => DropdownMenuEntry(
      value: id,
      label: text,
      // A center's name is the user's own words, so every row is one id — see
      // `dashAnyOrOne`.
      labelWidget: logTag('queue_edit.cost_center.option', Text(text)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        dashCombo<int>(
          context,
          id: 'queue_edit.cost_center',
          // The menu keeps its text while the selection stands, but a refresh
          // that lists the stored center renames its row.
          fieldKey: ValueKey(storedListed),
          initialSelection: shown,
          onSelected: (v) => setState(() => _costCenterId = v),
          entries: [
            if (stored != null && !storedListed)
              entry(stored, widget.item.costCenterName ?? '#$stored'),
            for (final c in centers) entry(c.id, label(c)),
          ],
        ),
        if (selected?.budget == CostCenterBudget.none)
          InlineNote(l10n.queueCostCenterUnlimited, icon: Icons.info_outline),
        ?_budgetWarning(t, selected),
      ],
    );
  }

  /// The job's cost preview, or null where the web draws no mapping panel: a job
  /// aimed at "any printer of a model", no printer yet, no filament in the plate,
  /// or a printer status that has not arrived.
  JobCost? _jobCost() {
    final source = _plateSource;
    final printerId = _printerId;
    if (widget.item.isCrossModel ||
        _modelMode ||
        source == null ||
        printerId == null) {
      return null;
    }
    return ref
        .watch(
          jobCostProvider((
            isArchive: source.$1,
            id: source.$2,
            plate: _plateId ?? 1,
            printerId: printerId,
            mapping: mappingKey(_pickedMapping),
          )),
        )
        .value;
  }

  int get _costCopies => widget._isCreate ? _copies : 1;

  /// What the job is expected to cost, under the mapping it is priced from.
  /// Shown with or without billing, as the web's mapping panel does: the budget
  /// is the billing half, see [_budgetWarning]. The server prices the job itself;
  /// this says so before the form is sent.
  Widget? _costEstimate(AppLocalizations l10n, DashTokens t) {
    final cost = _jobCost();
    if (cost == null) return null;
    final currency = ref.watch(currencySymbolProvider);
    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.xs),
      child: Text(
        jobCostText(l10n, currency, cost, _costCopies),
        style: t.labelSoft,
      ),
    );
  }

  /// A warning where the job, all its copies, is more than the center has left.
  /// The server refuses it when it does not fit; this says so before the form
  /// is sent.
  Widget? _budgetWarning(DashTokens t, CostCenter? selected) {
    if (!jobExceedsBudget(_jobCost(), selected, _costCopies)) return null;
    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.sm),
      child: Text(
        AppLocalizations.of(context).queueInsufficientBudget,
        style: t.labelSoft.copyWith(color: t.dangerInk),
      ),
    );
  }

  /// Name of the printer picked in the Target section, for messages that would
  /// otherwise quote the item's stored (or, on a draft, missing) printer.
  String? _selectedPrinterName(int printerId) {
    for (final p in ref.read(printerListProvider).value ?? const []) {
      if (p.id == printerId) return p.name;
    }
    return null;
  }

  // --- Copies (create only) ---

  /// How many copies to queue. More than one is grouped server-side; with
  /// orders (1.2.5.3+) it becomes an order whose target is the copies, as the
  /// web's print dialog makes it, so a failed copy stays owed.
  ///
  /// Absent below v0.2.3, whose create takes no `quantity` and would queue one
  /// copy without a word — the same row that gates the orders screen.
  Widget? _copiesSection(AppLocalizations l10n, DashTokens t) {
    if (!widget._isCreate || !ref.watch(batchListingProvider).orFalse) {
      return null;
    }
    final order = ref.watch(batchOrdersProvider).orFalse;
    return Column(
      children: [
        QueueSectionCard(
          tone: QueueSectionTone.copies,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CopiesRow(
                lessId: 'queue_edit.copies_down',
                moreId: 'queue_edit.copies_up',
                label: l10n.queueEditCopies,
                value: _copies,
                max: _maxCopies,
                onChanged: (v) => setState(() => _copies = v),
              ),
              // What more than one copy turns into — said only once it does,
              // and across the card rather than squeezed beside the stepper.
              if (_copies > 1)
                Padding(
                  padding: const EdgeInsets.only(top: DashSpace.xs),
                  child: Text(
                    order
                        ? l10n.queueEditCopiesOrder
                        : l10n.queueEditCopiesHint,
                    style: t.bodySoft,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: DashSpace.lg),
      ],
    );
  }

  // --- Filament mapping (printer mode) ---
  // --- Plate (multi-plate 3MF only) ---

  /// Which plate to print, for a file that has more than one.
  ///
  /// Null — the section is absent — for everything else: a single-plate file, a
  /// source the plates route cannot answer for, an older server without that
  /// route, and an item with no file behind it yet. A form that looks exactly as
  /// it did before is the correct answer to all of those.
  ///
  /// Read-only while editing an existing item. The plate decides which filament
  /// slots the job needs, and those are already mapped by then — changing it
  /// here would leave a mapping pointing at another plate's slots without
  /// anything saying so. A reprint is a *new* item, which is where the choice
  /// belongs.
  /// The key [plateListProvider] takes for this item's file, or null.
  (bool, int)? get _plateSource {
    final it = widget.item;
    return it.archiveId != null
        ? (true, it.archiveId!)
        : (it.libraryFileId != null ? (false, it.libraryFileId!) : null);
  }

  Widget? _plateSection(AppLocalizations l10n, DashTokens t) {
    final source = _plateSource;
    if (source == null) return null;
    final plates = ref.watch(plateListProvider(source)).value ?? PlateList.none;
    if (!plates.isMultiPlate) return null;

    final current = plates.byIndex(_plateId);
    final label = current == null
        ? l10n.queueEditPlateSelected(_plateId ?? 1)
        : plateLabel(l10n, current);
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
        child: Row(
          children: [
            Icon(
              Icons.layers_outlined,
              color: t.textSecondary,
              size: DashIcon.md,
            ),
            const SizedBox(width: DashSpace.md),
            Expanded(
              child: Text(
                widget._isCreate
                    ? label
                    : l10n.queueEditPlateFixed(_plateId ?? 1),
                style: t.body,
              ),
            ),
            if (widget._isCreate)
              Icon(Icons.chevron_right, color: t.textTertiary),
          ],
        ),
      ),
    );

    return Column(
      children: [
        QueueSectionCard(
          tone: QueueSectionTone.plate,
          title: l10n.queueEditPlate,
          child: widget._isCreate
              ? InkWell(
                  borderRadius: BorderRadius.circular(DashRadius.md),
                  onTap: () => _pickPlate(plates),
                  child: row,
                ).tagged('queue_edit.plate')
              : row,
        ),
        const SizedBox(height: DashSpace.lg),
      ],
    );
  }

  /// Picking a plate drops the AMS mapping: it maps slot indexes of the plate it
  /// was built for, and another plate's slots are another set. Left in place it
  /// would send the printer to trays the new plate never asked about — better to
  /// fall back to the server's own auto-match, which is what an untouched
  /// mapping means.
  Future<void> _pickPlate(PlateList plates) async {
    final picked = await showQueuePlateSheet(
      context,
      plates: plates,
      selected: _plateId,
    );
    if (picked == null || picked == _plateId || !mounted) return;
    // No plate picked yet is plate 1: choosing it changes no slot.
    final sameSlots = picked == (_plateId ?? 1);
    setState(() {
      _plateId = picked;
      if (sameSlots) return;
      _amsMapping = null;
      _pickedSlots.clear();
      _dropOverridesOnRetarget(plateChanged: true);
      // The pick names filament groups of the plate it was made for; another
      // plate's groups are another set, and a group id that survives means a
      // position chosen for a filament nobody asked about.
      _nozzleRackChoice.clear();
    });
  }

  Widget _mappingSection(AppLocalizations l10n, DashTokens t) {
    final mapped = _amsMapping?.where((v) => v >= 0).length ?? 0;
    final printerId = _printerId;
    return QueueSectionCard(
      tone: QueueSectionTone.filament,
      title: l10n.queueFilamentMapping,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ?_blockedNote(),
          InkWell(
            borderRadius: BorderRadius.circular(DashRadius.md),
            onTap: printerId == null
                ? null
                : () async {
                    // The rows write these back as they change; a sheet dismissed
                    // without saving takes them back, as it does its slot picks.
                    final rackBefore = {..._nozzleRackChoice};
                    final forceBefore = {..._forceColorMatch};
                    final autoBefore = {..._autoForced};
                    final mapping = await showQueueMappingSheet(
                      context,
                      item: widget.item,
                      printerId: printerId,
                      printerName: _selectedPrinterName(printerId),
                      sentOverrides: _buildPrinterOverrides,
                      pickedSlots: _pickedSlots,
                      onPickedSlots: (slots) => _pickedSlots
                        ..clear()
                        ..addAll(slots),
                      confirmLabel: l10n.fmSave,
                      plateId: _plateId,
                      startFrom: _pickedMapping,
                      forceColorMatch: _forceColorMatch,
                      onForceColorMatch: (slotId, value) => setState(() {
                        _autoForced.remove(slotId);
                        if (value) {
                          _forceColorMatch[slotId] = true;
                        } else {
                          _forceColorMatch.remove(slotId);
                        }
                      }),
                      rackChoice: _nozzleRackChoice,
                      onRackChoice: (choice) => setState(
                        () => _nozzleRackChoice
                          ..clear()
                          ..addAll(choice),
                      ),
                    );
                    // Empty: the printer reported nothing to map to, and the web
                    // sends no mapping then — keep the stored one.
                    if (mapping == null) {
                      setState(() {
                        _nozzleRackChoice
                          ..clear()
                          ..addAll(rackBefore);
                        _forceColorMatch
                          ..clear()
                          ..addAll(forceBefore);
                        _autoForced
                          ..clear()
                          ..addAll(autoBefore);
                      });
                    } else if (mapping.isNotEmpty) {
                      setState(() => _amsMapping = mapping);
                    }
                  },
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: kMinInteractiveDimension,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
                child: Row(
                  children: [
                    Icon(
                      Icons.bento_outlined,
                      color: t.textSecondary,
                      size: DashIcon.md,
                    ),
                    const SizedBox(width: DashSpace.md),
                    Expanded(
                      child: Text(
                        printerId == null
                            ? l10n.queueEditMappingNeedsPrinter
                            : (mapped > 0
                                  ? l10n.queueEditMappingSummary(mapped)
                                  : l10n.queueEditMappingAuto),
                        style: t.body,
                      ),
                    ),
                    if (printerId != null)
                      Icon(Icons.chevron_right, color: t.textTertiary),
                  ],
                ),
              ),
            ),
          ).tagged('queue_edit.mapping'),
          ?_costEstimate(l10n, t),
        ],
      ),
    );
  }

  // --- Filament override (model mode) ---

  /// The filament slots the plate prints with, as the server parsed them out of
  /// the 3MF — unused project slots left out, as the web's print dialog reads
  /// them — or empty when the job has no source to parse (a queued reprint
  /// whose archive is created only at print start) and while the request is in
  /// flight.
  ///
  /// Separate from [_requirements] because that one flattens the records down to
  /// what the override rows need, and the rack picker needs the filament-group
  /// table only the parsed form carries.
  ///
  /// [watch] false on the save path and in callbacks, as in [_snippetModels].
  List<FilamentRequirement> _parsedRequirements({bool watch = true}) {
    final key = _requirementsKey;
    if (key == null) return const [];
    final p = printRequirementsProvider(key);
    return (watch ? ref.watch(p) : ref.read(p)).value ?? const [];
  }

  /// Which parse of the job's file the form reads; null for a job without one.
  ({bool isArchive, int id, int plate})? get _requirementsKey {
    final it = widget.item;
    final id = it.archiveId ?? it.libraryFileId;
    return id == null
        ? null
        : (isArchive: it.archiveId != null, id: id, plate: _plateId ?? 1);
  }

  /// Required filament slots for the queued file. Prefers the parsed 3MF
  /// requirements (archive/library source); falls back to the item's own
  /// comma-separated `filament_type`/`filament_color` when there is no source
  /// yet (e.g. a queued reprint whose archive is created only at print start).
  List<({int slotId, String type, String color})> _requirements({
    bool watch = true,
  }) {
    final it = widget.item;
    final reqs = _parsedRequirements(watch: watch);
    if (reqs.isNotEmpty) {
      return [
        for (final r in reqs)
          (slotId: r.slotId, type: r.type ?? '', color: r.color ?? ''),
      ];
    }
    // Paired by position, and the two strings diverge in BOTH directions —
    // which is why the loop runs to the longer of them rather than to either
    // one. Three mechanisms, all server-side and none repairable here, because
    // neither string says which slot a token belonged to:
    //
    //   - Colours shorter. The MQTT fallback joins every type but skips a
    //     filament whose colour is empty (`_extract_filament_data_from_mqtt`
    //     in main.py, where the `if f[1]` sits on the colour join alone), so a
    //     slot with no RFID tag shifts every colour after it by one.
    //   - Colours longer. The archive extractor deduplicates BOTH lists
    //     independently (`services/archive.py`, reading slice_info.config's
    //     `<filament type= color= used_g=>`), so two slots of one material in
    //     two colours collapse to one type while both colours survive. It is
    //     the duplicate value, not the field, that decides which list shortens.
    //     Measured on a live server: over 35 populated values the type string
    //     never once repeated a material.
    //   - Either, at length. The columns cap at 50 characters for the types
    //     and 200 for the colours, so a print with enough filaments loses the
    //     tail of one list before the other.
    //
    // Bounding the loop by the type list used to drop the surplus colour
    // outright — a two-colour print rendered as one filament. A row with no
    // type is not a guess: `_overrideRow` renders it as an em dash, which says
    // "a slot is here and we cannot name its material", where the colour
    // simply vanishing said nothing at all.
    final types = filamentTypeTokens(it.filamentType);
    final colors = filamentColourTokens(it.filamentColor);
    final slots = types.length > colors.length ? types.length : colors.length;
    // When the archive parser (archive.py) deduplicates identical materials across
    // slots, a single-material multi-color print yields 1 type and multiple colors.
    // In that case, every slot shares that single material.
    final singleType = types.length == 1 ? types.first : null;
    return [
      for (var i = 0; i < slots; i++)
        (
          slotId: i + 1,
          type: singleType ?? (i < types.length ? types[i] : ''),
          color: i < colors.length ? colors[i] : '',
        ),
    ];
  }

  Widget _filamentOverrideSection(AppLocalizations l10n, DashTokens t) {
    final model = _targetModel ?? '';
    final available = model.isEmpty
        ? const <AvailableFilament>[]
        : (ref
                  .watch(
                    availableFilamentsProvider((model, _targetLocation ?? '')),
                  )
                  .value ??
              const <AvailableFilament>[]);
    final reqs = _requirements();
    // Until the file, the printers and the shelf have all answered, slots,
    // nozzles and rows are guesses: a list about to change would mislead.
    final key = _requirementsKey;
    final reading = [
      if (key != null) ref.watch(printRequirementsProvider(key)),
      if (model.isNotEmpty)
        ref.watch(availableFilamentsProvider((model, _targetLocation ?? ''))),
      // Whether the shelf is offered at all is the flags' to say.
      ref.watch(serverUiFlagsProvider),
      if (ref.watch(inventoryColoursOnProvider))
        ref.watch(inventoryFilamentsProvider),
    ].any((a) => !a.hasValue && !a.hasError);
    final nozzles = {
      for (final r in _parsedRequirements()) r.slotId: r.nozzleId,
    };
    // Empty unless the server offers them, and while they load or are refused.
    final offered = ref.watch(inventoryColoursOnProvider);
    final inventory = offered
        ? ref.watch(inventoryFilamentsProvider).value ??
              const <InventoryFilament>[]
        : const <InventoryFilament>[];
    final grams = {
      for (final r in _parsedRequirements()) r.slotId: r.usedGrams ?? 0,
    };
    final demand = inventoryDemand(
      inventory: inventory,
      slots: [for (final e in grams.entries) (slotId: e.key, grams: e.value)],
      picks: _overrides,
      copies: _costCopies,
    );
    return QueueSectionCard(
      tone: QueueSectionTone.filament,
      title: l10n.queueEditFilamentOverride,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.queueEditFilamentOverrideDesc, style: t.labelSoft),
          const SizedBox(height: DashSpace.md),
          ?_blockedNote(),
          if (reading)
            const DashLoading()
          else if (reqs.isEmpty)
            Text(
              l10n.queueEditNoFilamentReqs,
              style: t.bodyPlain.copyWith(color: t.textTertiary),
            )
          else
            for (final r in reqs)
              _overrideRow(
                l10n,
                t,
                r,
                slotChoices(
                  slotType: r.type,
                  available: available,
                  inventory: inventory,
                  pick: _overrides[r.slotId],
                  nozzle: nozzles[r.slotId],
                ),
                available: available,
                offered: offered,
                needed: (grams[r.slotId] ?? 0) * _costCopies,
                demand: demand,
              ),
        ],
      ),
    );
  }

  Widget _overrideRow(
    AppLocalizations l10n,
    DashTokens t,
    ({int slotId, String type, String color}) req,
    SlotChoices choices, {
    required List<AvailableFilament> available,
    required bool offered,
    required double needed,
    required Map<String, double> demand,
  }) {
    final override = _overrides[req.slotId];
    final typeLabel = req.type.isEmpty ? '—' : req.type;
    // Headings and colour names only while there is more than the loaded rows,
    // so the list reads as before with the inventory colours off.
    final saved = choices.saved;
    final grouped = offered && (choices.stocked.isNotEmpty || saved != null);
    final names = ref.watchColorNames();
    String named(String hex, String material) =>
        colorDisplayName(l10n, names, hex, material: material);
    final stock = choices.selectedStock;
    final force = _forceColorMatch[req.slotId] ?? false;
    final policies = ref.watch(filamentPoliciesProvider);
    String? refused(String type, String? idx) =>
        filamentAllowed(policies, type, idx)
        ? null
        : l10n.filamentBlockedSlot(filamentName(type, idx));
    // A row can stand for several listings with different preset codes: it is
    // off only when every one of them is.
    String? loadedRefusal(AvailableFilament row) {
      final why = [
        for (final a in available)
          if (loadedValue(a) == loadedValue(row))
            refused(a.type, a.trayInfoIdx),
      ];
      return why.contains(null) ? null : why.firstOrNull;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: DashSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FilamentCombo(
            key: ValueKey(req.slotId),
            label: l10n.queueEditSlotLabel('${req.slotId}', typeLabel),
            value: choices.selected,
            items: [
              (
                value: null,
                label: '${l10n.queueEditOriginal}: $typeLabel',
                swatch: _swatch(req.color),
                group: null,
                meta: null,
                warns: false,
                blocked: null,
              ),
              for (final f in choices.loaded)
                (
                  value: loadedValue(f),
                  label: grouped
                      ? '${f.label} (${named(f.color, f.label)})'
                      : f.label,
                  swatch: _swatch(f.color),
                  group: grouped ? l10n.queueOverrideGroupLoaded : null,
                  meta: null,
                  warns: false,
                  blocked: loadedRefusal(f),
                ),
              for (final f in choices.stocked)
                (
                  value: stockedValue(f.key),
                  label: stockLabel(l10n, names, f),
                  swatch: _swatch(f.rgba ?? f.color),
                  group: l10n.queueOverrideGroupInventory,
                  meta: stockMeta(l10n, f),
                  warns: f.spoolCount <= 0,
                  blocked: refused(f.type, f.trayInfoIdx),
                ),
              if (saved != null)
                (
                  value: choices.selected,
                  label:
                      '${saved.type} '
                      '(${saved.colorName ?? named(saved.color, saved.type)})',
                  swatch: _swatch(saved.color),
                  group: l10n.queueOverrideGroupSaved,
                  meta: null,
                  warns: false,
                  blocked: null,
                ),
            ],
            onChanged: (v) => setState(() => _pickOverride(req, v, choices)),
          ),
          _CheckRow(
            id: 'queue_edit.force_color_match',
            icon: Icons.palette_outlined,
            label: l10n.queueEditForceColorMatch,
            // A box that cannot be unticked does not show as ticked: a slot of
            // unknown type sends nothing without a pick.
            value: force && !(req.type.isEmpty && override == null),
            onChanged: (req.type.isEmpty && override == null)
                ? null
                : (v) => setState(() {
                    _autoForced.remove(req.slotId);
                    if (v) {
                      _forceColorMatch[req.slotId] = true;
                    } else {
                      _forceColorMatch.remove(req.slotId);
                    }
                  }),
          ),
          if (stock != null)
            ?stockWarning(
              l10n,
              stock,
              demand[stockedValue(stock.key)] ?? needed,
              waits: force,
            ),
        ],
      ),
    );
  }

  void _pickOverride(
    ({int slotId, String type, String color}) req,
    String? value,
    SlotChoices choices,
  ) {
    final slot = req.slotId;
    final row = choices.loaded
        .where((f) => loadedValue(f) == value)
        .firstOrNull;
    final stock = choices.stocked
        .where((f) => stockedValue(f.key) == value)
        .firstOrNull;
    // The row shown is the pick already, unless it asks for another variant than
    // the stored one does: tapping it then moves the job to the row's. Null is
    // the saved row, which is the pick itself.
    final variant = row != null ? loadedVariant(row) : stock?.trayInfoIdx;
    if (value != null &&
        value == choices.selected &&
        (variant == null || variant == _overrides[slot]?.idx)) {
      return;
    }
    void release() {
      if (_autoForced.remove(slot)) _forceColorMatch.remove(slot);
    }

    // A box shown unticked and disabled must not turn out ticked by the pick.
    if (req.type.isEmpty && !_overrides.containsKey(slot)) {
      _forceColorMatch.remove(slot);
      _autoForced.remove(slot);
    }

    if (value == null) {
      _overrides.remove(slot);
      release();
      if (req.type.isEmpty) _forceColorMatch.remove(slot);
      return;
    }
    if (stock != null) {
      _overrides[slot] = OverridePick(
        type: stock.type,
        color: stock.color,
        idx: stock.trayInfoIdx,
        colorName: ownColorName(stock),
      );
      // Stock is about a colour, so the pick asks for that colour; a box the
      // user ticked stays theirs.
      if (!(_forceColorMatch[slot] ?? false)) {
        _forceColorMatch[slot] = true;
        _autoForced.add(slot);
      }
      return;
    }
    _overrides[slot] = OverridePick(
      type: row!.type,
      color: row.color,
      idx: loadedVariant(row),
      row: value,
    );
    release();
  }

  /// The web's `printerOverridesForPlate`: a job for one printer carries the
  /// slots whose filament was changed (#3133) and the ones ticked "Force colour
  /// match" (#3445) — the scheduler needs them if it maps again at dispatch.
  ///
  /// A ticked slot set to a tray the user chose asks for that tray's filament.
  /// [trays] is what the printer has loaded as the job is saved; without it the
  /// slots are described as the form shows them, as the web judges its rules.
  List<Map<String, dynamic>>? _buildPrinterOverrides({
    List<LoadedFilament>? trays,
  }) {
    final catalog = ref.readColorNames();
    final fileRead = _parsedRequirements(watch: false).isNotEmpty;
    final entries = <Map<String, dynamic>>[];
    for (final o
        in _buildFilamentOverrides() ?? const <Map<String, dynamic>>[]) {
      final slot = o['slot_id'] as int;
      final changed = _overrides.containsKey(slot);
      final forced = o['force_color_match'] == true;
      // A tick alone on a row only guessed from the job's summary stays behind.
      if (!changed && !(forced && fileRead)) continue;
      final tray = forced && trays != null ? _chosenTray(slot) : null;
      if (tray == null) {
        entries.add(o);
        continue;
      }
      final filament = trays!.where((f) => f.globalTrayId == tray).firstOrNull;
      // A chosen tray that cannot be read says nothing about the filament
      // wanted: asking for the sliced one would hold the job against the pick.
      if (filament == null) {
        if (changed) entries.add({...o, 'force_color_match': false});
        continue;
      }
      entries.add({
        'slot_id': slot,
        'type': filament.type,
        'color': filament.color,
        'color_name': colorNameForServer(catalog, filament.color),
        if (filament.trayInfoIdx.isNotEmpty)
          'tray_info_idx': filament.trayInfoIdx,
        'force_color_match': true,
      });
    }
    return entries.isEmpty ? null : entries;
  }

  /// The tray the user chose for [slotId], unless the job came forcing this
  /// slot on that very tray: it then keeps what it asks for, whatever the
  /// tray has been reloaded with since.
  int? _chosenTray(int slotId) {
    final mapping = _amsMapping;
    if (!_pickedSlots.contains(slotId) ||
        mapping == null ||
        slotId < 1 ||
        slotId > mapping.length) {
      return null;
    }
    final tray = mapping[slotId - 1];
    if (tray < 0) return null;
    final item = widget.item;
    final saved = item.amsMapping;
    final keptForced =
        _printerId == item.printerId &&
        (_plateId ?? 1) == (item.plateId ?? 1) &&
        saved != null &&
        slotId <= saved.length &&
        saved[slotId - 1] == tray &&
        (item.filamentOverrides ?? const []).any(
          (o) => o['slot_id'] == slotId && o['force_color_match'] == true,
        );
    return keptForced ? null : tray;
  }

  /// Build the `filament_overrides` payload (model mode). Mirrors the web rule:
  /// include a slot iff the user overrode it OR force-color-match is on; a
  /// force-only slot carries the ORIGINAL type/color. Returns null when empty
  /// (sent as an explicit clear). `color_name` has no catalogue on mobile, so
  /// the hex stands in — the backend uses it only for display messages.
  List<Map<String, dynamic>>? _buildFilamentOverrides() {
    final catalog = ref.readColorNames();
    final entries = <Map<String, dynamic>>[];
    final rows = _requirements(watch: false);
    final slots = [
      ...rows,
      // With the file not read, the rows are guessed from the job's summary: a
      // pick on a slot they miss is still the job's, and the web sends it too.
      if (_parsedRequirements(watch: false).isEmpty)
        for (final MapEntry(key: slot, value: ov) in _overrides.entries)
          if (!rows.any((r) => r.slotId == slot))
            (slotId: slot, type: ov.type, color: ov.color),
    ];
    for (final r in slots) {
      final ov = _overrides[r.slotId];
      final force = _forceColorMatch[r.slotId] ?? false;
      if (ov == null && !force) continue;
      final type = ov?.type ?? r.type;
      final color = ov?.color ?? r.color;
      // Backend scheduler matches slots by canonical_filament_type(o['type']).
      // An empty type can never match any loaded spool and causes the job to
      // stall indefinitely waiting for filament.
      if (type.isEmpty) continue;
      entries.add({
        'slot_id': r.slotId,
        'type': type,
        'color': color,
        // The web's `getColorName`: the server quotes it back in its waiting
        // reasons, where a bare hex tells the reader nothing. An inventory pick
        // goes under the entry's own name, a stored one under what it came with.
        'color_name': ov?.colorName ?? colorNameForServer(catalog, color),
        // A pick says its own variant, or none: it must not get a stored one
        // back (#3590). Only a force-colour flag on its own keeps that.
        if (ov == null)
          ...?_storedVariant(r.slotId, type, color)
        else if (ov.idx.isNotEmpty)
          'tray_info_idx': ov.idx,
        'force_color_match': force,
      });
    }
    return entries.isEmpty ? null : entries;
  }

  /// The web's `storedVariantFor`: a slot with no pick of its own, still asking
  /// for the filament its stored override named, keeps that override's
  /// `tray_info_idx` — the exact variant a forced colour match is held to
  /// (`print_scheduler.py`). Any change of type or colour drops it. Only an edit
  /// has stored overrides.
  Map<String, String>? _storedVariant(int slotId, String type, String color) {
    if (widget._isCreate) return null;
    String hex(Object? c) {
      final clean = (c?.toString() ?? '').replaceFirst('#', '').toLowerCase();
      return clean.length > 6 ? clean.substring(0, 6) : clean;
    }

    for (final o
        in widget.item.filamentOverrides ?? const <Map<String, dynamic>>[]) {
      if (o['slot_id'] != slotId) continue;
      final idx = o['tray_info_idx'];
      final same =
          (o['type']?.toString() ?? '').toUpperCase() == type.toUpperCase() &&
          hex(o['color']) == hex(color);
      // A variant the file itself does not name was a pick, and this slot has
      // none any more: unlike the web, which would go on asking for it. With no
      // parsed file to compare, it is kept.
      final file = _parsedRequirements(
        watch: false,
      ).where((r) => r.slotId == slotId).firstOrNull;
      return idx is String &&
              idx.isNotEmpty &&
              same &&
              (file == null || idx == file.trayInfoIdx)
          ? {'tray_info_idx': idx}
          : null;
    }
    return null;
  }

  Color? _swatch(String hex) => colorFromHex(hex);

  // --- Print options ---
  Widget _printOptionsSection(AppLocalizations l10n, DashTokens t) {
    // Two states until the server is known to have a third. A pre-1.2.5 server
    // rejects `auto` outright, so offering the position before the probe answers
    // would promise something we cannot deliver.
    final triState = ref.watch(triStateCalibrationProvider).orFalse;
    return QueueSectionCard(
      tone: QueueSectionTone.options,
      title: l10n.queueEditPrintOptions,
      collapse: _collapse('queue_edit.print_options_section'),
      child: Column(
        children: [
          QueueCalibrationRow(
            id: 'queue_edit.bed_levelling',
            title: l10n.queueOptBedLevelling,
            subtitle: l10n.queueOptBedLevellingDesc,
            value: _bedLevelling,
            triState: triState,
            onChanged: (v) => setState(() => _bedLevelling = v),
          ),
          QueueCalibrationRow(
            id: 'queue_edit.flow_cali',
            title: l10n.queueOptFlowCali,
            subtitle: l10n.queueOptFlowCaliDesc,
            value: _flowCali,
            triState: triState,
            onChanged: (v) => setState(() => _flowCali = v),
          ),
          QueueOptionSwitch(
            id: 'queue_edit.vibration_cali',
            title: l10n.queueOptVibrationCali,
            subtitle: l10n.queueOptVibrationCaliDesc,
            value: _vibrationCali,
            onChanged: (v) => setState(() => _vibrationCali = v),
          ),
          QueueOptionSwitch(
            id: 'queue_edit.layer_inspect',
            title: l10n.queueOptLayerInspect,
            subtitle: l10n.queueOptLayerInspectDesc,
            value: _layerInspect,
            onChanged: (v) => setState(() => _layerInspect = v),
          ),
          QueueOptionSwitch(
            id: 'queue_edit.timelapse',
            title: l10n.queueOptTimelapse,
            subtitle: l10n.queueOptTimelapseDesc,
            value: _timelapse,
            onChanged: (v) => setState(() => _timelapse = v),
          ),
          if (_offersConfirmOutcome)
            QueueOptionSwitch(
              id: 'queue_edit.confirm_outcome',
              title: l10n.queueOptConfirmOutcome,
              subtitle: _confirmOutcomeSticky
                  ? l10n.queueOptConfirmOutcomeSticky
                  : l10n.queueOptConfirmOutcomeDesc,
              value: _confirmOutcome(watch: true),
              // Held while a new job's default is on its way: a switch that
              // moves by itself after the first look is one tapped wrong.
              onChanged: _confirmOutcomeUnanswered || _confirmOutcomeSticky
                  ? null
                  : (v) => setState(() => _confirmOutcomeChoice = v),
            ),
          if (_showNozzleOffset)
            QueueCalibrationRow(
              id: 'queue_edit.nozzle_offset_cali',
              title: l10n.queueOptNozzleOffset,
              subtitle: l10n.queueOptNozzleOffsetDesc,
              value: _nozzleOffsetCali,
              triState: triState,
              onChanged: (v) => setState(() => _nozzleOffsetCali = v),
            ),
        ],
      ),
    );
  }

  // --- Preheat & heat soak ---
  Widget _preheatSection(AppLocalizations l10n, DashTokens t) {
    return QueueSectionCard(
      tone: QueueSectionTone.preheat,
      title: l10n.queueEditPreheat,
      collapse: _collapse('queue_edit.preheat_section'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.queueEditPreheatDesc, style: t.labelSoft),
          const SizedBox(height: DashSpace.md),
          DashSegToggle<String>(
            id: 'queue_edit.preheat_override',
            selected: _preheatOverride,
            segments: [
              (value: 'inherit', label: l10n.queuePreheatInherit, icon: null),
              (value: 'on', label: l10n.commonOn, icon: null),
              (value: 'off', label: l10n.commonOff, icon: null),
            ],
            onChanged: (v) => setState(() => _preheatOverride = v),
          ),
          if (_preheatOverride != 'off') ...[
            const SizedBox(height: DashSpace.md),
            TextField(
              controller: _chamberTarget,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: t.bodyStrong,
              decoration: dashFieldDecoration(
                t,
                labelText: l10n.queueEditChamberTarget,
                hintText: '—',
                // States the ceiling rather than silently clamping to it: the
                // value differs by server version (60 / 65), so a bare field
                // gives no way to tell what this one will accept.
                helperText: l10n.queueEditChamberTargetRange(_chamberMax),
              ),
            ).tagged('queue_edit.chamber_target'),
          ],
        ],
      ),
    );
  }

  // --- When to print ---
  Widget _scheduleSection(AppLocalizations l10n, DashTokens t) {
    return QueueSectionCard(
      tone: QueueSectionTone.schedule,
      title: l10n.queueEditWhenToPrint,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashSegToggle<QueueScheduleType>(
            id: 'queue_edit.schedule_type',
            selected: _scheduleType,
            segments: [
              (
                value: QueueScheduleType.asap,
                label: l10n.queueScheduleAsap,
                icon: Icons.schedule,
              ),
              (
                value: QueueScheduleType.queue,
                label: l10n.queueScheduleQueue,
                icon: Icons.list,
              ),
              (
                value: QueueScheduleType.scheduled,
                label: l10n.queueScheduleSchedule,
                icon: Icons.calendar_today,
              ),
            ],
            onChanged: (v) => setState(() {
              _scheduleType = v;
              // Manual start only makes sense in Queue mode (matches web).
              if (v != QueueScheduleType.queue) _requireManualStart = false;
            }),
          ),
          if (_scheduleType == QueueScheduleType.scheduled) ...[
            const SizedBox(height: DashSpace.md),
            _scheduleTimeRow(l10n, t),
          ],
          const SizedBox(height: DashSpace.sm),
          // Their jobs always wait, so the switch would only mislead (#1620).
          if (ref.watch(awaitingReviewProvider))
            InlineNote(
              l10n.queueEditAwaitingReviewNote,
              icon: Icons.pan_tool_outlined,
              padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
            )
          else if (_scheduleType == QueueScheduleType.queue)
            _CheckRow(
              id: 'queue_edit.require_manual_start',
              icon: Icons.pan_tool_outlined,
              label: l10n.queueEditRequireManualStart,
              value: _requireManualStart,
              onChanged: (v) => setState(() => _requireManualStart = v),
            ),
          _CheckRow(
            id: 'queue_edit.require_previous',
            icon: Icons.check_circle_outline,
            label: l10n.queueEditRequirePrevious,
            value: _requirePreviousSuccess,
            onChanged: (v) => setState(() => _requirePreviousSuccess = v),
          ),
          _CheckRow(
            id: 'queue_edit.power_off',
            icon: Icons.power_settings_new,
            label: l10n.queueEditPowerOff,
            value: _autoOffAfter,
            onChanged: (v) => setState(() => _autoOffAfter = v),
          ),
          // Injection is offered only while the server actually holds snippets:
          // the flag does nothing without them, and the web gates it the same way.
          if (_showGcodeInjection)
            _CheckRow(
              id: 'queue_edit.gcode_injection',
              icon: Icons.code,
              label: l10n.queueEditGcodeInjection,
              value: _gcodeInjection,
              onChanged: (v) => setState(() => _gcodeInjection = v),
            ),
          // Announced, unlike its twin in the target section: this one appears
          // as the direct answer to the tap just made, and a reader that says
          // nothing leaves the tick looking like it worked. Only one of the two
          // says it, or the same sentence is read out twice.
          ?_missingSnippetNote(
            l10n,
            padding: const EdgeInsets.only(
              left: DashSpace.xs,
              top: DashSpace.xs,
            ),
            announce: true,
          ),
          if (_offersClearsPlate(watch: true)) _clearsPlateRow(l10n),
          if (ref.watch(queueLabelProvider).orFalse) ...[
            const SizedBox(height: DashSpace.md),
            QueueLabelField(id: 'queue_edit.label', controller: _label),
          ],
        ],
      ),
    );
  }

  /// The job clears its own plate (#3576). Hidden where the server would drop
  /// the flag, and for a job with printer alternatives, which one switch cannot
  /// speak for: its files carry their own (the web hides it there too).
  bool _offersClearsPlate({required bool watch}) {
    final served = watch
        ? ref.watch(clearsPlateProvider)
        : ref.read(clearsPlateProvider);
    return served.orFalse && !widget.item.isCrossModel;
  }

  /// The row's value: the user's choice, else what the item, the file or the
  /// archive says.
  bool get _clearsPlate => _clearsPlateChoice ?? widget.item.clearsPlate;

  Widget _clearsPlateRow(AppLocalizations l10n) {
    // Switching it on takes `printers:clear_plate`; a job that already has it
    // can be switched off and back on (the web's `clearsPlateLocked`).
    final locked =
        !ref.watch(permissionProvider(Permissions.printersClearPlate)) &&
        !widget.item.clearsPlate &&
        !_clearsPlate;
    return _CheckRow(
      id: 'queue_edit.clears_plate',
      icon: Icons.layers_clear_outlined,
      label: l10n.queueOptClearsPlate,
      value: _clearsPlate,
      onChanged: locked ? null : (v) => setState(() => _clearsPlateChoice = v),
    );
  }

  /// The flag for a PATCH, sent only when it changed, so a save about something
  /// else cannot rewrite what another client set meanwhile.
  bool? get _clearsPlateUpdate {
    final choice = _clearsPlateChoice;
    if (!_offersClearsPlate(watch: false)) return null;
    return choice == widget.item.clearsPlate ? null : choice;
  }

  Widget _scheduleTimeRow(AppLocalizations l10n, DashTokens t) {
    final label = _scheduledTime == null
        ? l10n.queueEditPickTime
        : DateTimeFormats.of(context).dateTime(_scheduledTime!);
    return BesideOrBelow(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.event_outlined, color: t.textSecondary),
          const SizedBox(width: DashSpace.md),
          Flexible(child: Text(label, style: t.monoValue)),
        ],
      ),
      control: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: t.textPrimary,
          side: BorderSide(color: t.cardBorder),
        ),
        onPressed: _pickScheduledTime,
        child: Text(l10n.queueEditPickTime),
      ).tagged('queue_edit.pick_time'),
    );
  }

  Future<void> _pickScheduledTime() async {
    // Yesterday, not today: this form also edits a job whose time has already
    // passed, and a calendar that refused to show that day would make picking
    // "the same day, an hour later" impossible.
    final picked = await pickDateTime(
      context,
      initial: _scheduledTime,
      firstDate: clock.now().subtract(const Duration(days: 1)),
    );
    if (picked == null || !mounted) return;
    setState(() => _scheduledTime = picked);
  }

  // --- Save ---
  Future<void> _submit() async {
    // The button is disabled only from the next frame on.
    if (_saving) return;
    final l10n = AppLocalizations.of(context);
    final (:providers, :messenger) = detachFrom(context);

    // A job with versions has no target to be missing.
    final pickedTarget = !widget.item.isCrossModel;
    if (pickedTarget &&
        _modelMode &&
        (_targetModel == null || _targetModel!.isEmpty)) {
      messenger.snack(l10n.queueEditNoModel);
      return;
    }
    if (pickedTarget && !_modelMode && _printerId == null) {
      messenger.snack(l10n.queueEditNoPrinter);
      return;
    }

    final sameServer = providers.sameServer();
    _heldForReview = ref.read(awaitingReviewProvider);
    setState(() => _saving = true);
    try {
      _logGcodeInjection();
      await _readFileForOverrides();
      if (!mounted || !sameServer()) return;
      _sentTrays = null;
      _sentMapping = _modelMode || !pickedTarget ? null : await _matchMapping();
      // Left while the file was read or the mapping matched: nothing to read the form from.
      if (!mounted || !sameServer()) return;

      final result = await ref
          .read(queueProvider.notifier)
          .runOnRepository(
            widget._isCreate ? _create : _update,
            widget._isCreate ? 'queue_edit.create' : 'queue_edit.save',
          );

      // Remember the toggles only once a job was really created with them.
      // Editing an existing item is about THAT item — treating it as "what I print
      // with" would let a one-off tweak follow the user into every later job.
      if (widget._isCreate && result.isOk) {
        await providers
            .read(settingsRepositoryProvider)
            .savePrintOptions(_options);
      }

      if (mounted) setState(() => _saving = false);
      final ok = !widget._isCreate
          ? l10n.queueEditSaved
          : (_orderRefused
                ? l10n.queueEditOrderRefused
                : l10n.queueCreateAdded);
      snackQueueOutcome(messenger, result, l10n, ok: ok);
      // Create pops `true` — its caller (a list of archives or files) refreshes
      // what it shows only when something was really added.
      if (mounted && result.isOk) {
        closeOwnRoute(context, widget._isCreate);
      }
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      rethrow;
    }
  }

  /// The overrides name the file's slots. Saved while the file is still being
  /// read, they would be built from the job's summary strings instead.
  Future<void> _readFileForOverrides() async {
    final key = _requirementsKey;
    if (key == null || (_overrides.isEmpty && _forceColorMatch.isEmpty)) return;
    final file = ref.read(printRequirementsProvider(key));
    if (file.hasValue || file.hasError) return;
    try {
      await ref.read(printRequirementsProvider(key).future);
    } on AppApiException {
      // As when it failed before the tap: the summary strings stand in.
    }
  }

  /// The web's rule for the filament overrides when the target model or the
  /// plate changes (`PrintModal/index.tsx`): they go, unless this is the first
  /// model after none — a choice, not a change — or an edit of a job that had
  /// no model before. Leaving "any P2S" for a printer keeps them: they are
  /// the job's filament, not a tray (#3133).
  void _dropOverridesOnRetarget({required bool plateChanged}) {
    final previous = _lastTargetModel;
    final modelChanged = _targetModel != null && _targetModel != previous;
    if (!modelChanged && !plateChanged) return;
    if (modelChanged) _lastTargetModel = _targetModel;
    if (modelChanged && !plateChanged && previous == null) return;
    if (widget._isCreate || previous != null) {
      _overrides.clear();
      // A slot of unknown type has no box to untick once its pick is gone.
      for (final r in _requirements(watch: false)) {
        if (r.type.isEmpty) _forceColorMatch.remove(r.slotId);
      }
      // A tick the user set stays, as on the web: slot ids belong to the file,
      // not the model (#3733). One an inventory pick set goes with that pick.
      _autoForced
        ..forEach(_forceColorMatch.remove)
        ..clear();
    }
  }

  /// What [_update] and [_create] send as `ams_mapping`, worked out just
  /// before; null is "send none".
  List<int>? _sentMapping;

  /// What the printer had loaded when [_sentMapping] was matched; null for a
  /// job that names no printer.
  List<LoadedFilament>? _sentTrays;

  /// The mapping the web sends on save (`getMappingForPrinter`): matched
  /// afresh against the printer as it is now, from the form's own picks. None
  /// when the printer reports no loaded slot, which keeps the stored one.
  Future<List<int>?> _matchMapping() async {
    final printerId = _printerId;
    final key = _requirementsKey;
    if (printerId == null || key == null) return null;
    // Unread until the printer answers.
    _sentTrays = const [];
    try {
      return await queueMappingToSend(
        // The provider the form already watches, so this is no second fetch.
        requirements: await ref.read(printRequirementsProvider(key).future),
        printers: ref.read(printersRepositoryProvider),
        printerId: printerId,
        policies: ref.read(filamentPoliciesProvider),
        startFrom: _pickedMapping,
        preferLowestSetting: ref.read(preferLowestFilamentProvider).value,
        onLoaded: (loaded) => _sentTrays = loaded,
      );
    } on Object {
      // A lost session surfaces on the write itself; the mapping only rides
      // along with it.
      return null;
    }
  }

  /// The print toggles as they stand in the form.
  PrintOptions get _options => PrintOptions(
    bedLevelling: _bedLevelling,
    flowCali: _flowCali,
    vibrationCali: _vibrationCali,
    layerInspect: _layerInspect,
    timelapse: _timelapse,
    nozzleOffsetCali: _nozzleOffsetCali,
    gcodeInjection: _gcodeInjection,
  );

  /// Hidden where the server would drop the flag: a switch that is on and
  /// never asks is worse than no switch.
  bool get _offersConfirmOutcome => ref.watch(queueOutcomeProvider).orFalse;

  /// What the switch shows: the user's choice, else the item's own flag when
  /// editing, else the server's default for a new job.
  bool _confirmOutcome({required bool watch}) {
    if (_confirmOutcomeSticky) return true;
    if (_confirmOutcomeChoice case final choice?) return choice;
    if (!widget._isCreate) return widget.item.confirmOutcome;
    final server = watch
        ? ref.watch(defaultConfirmOutcomeProvider)
        : ref.read(defaultConfirmOutcomeProvider);
    return server.value ?? false;
  }

  bool get _confirmOutcomeUnanswered =>
      widget._isCreate &&
      _confirmOutcomeChoice == null &&
      ref.watch(defaultConfirmOutcomeProvider).isUnanswered;

  /// The flag for a PATCH, sent only when it changed — as the calibrations
  /// are ([_calibrationUpdate]) — so a save about something else cannot
  /// rewrite what another client set meanwhile.
  bool? get _confirmOutcomeUpdate {
    final choice = _confirmOutcomeChoice;
    if (ref.read(queueOutcomeProvider).value == false) return null;
    return choice == widget.item.confirmOutcome ? null : choice;
  }

  /// A reprint of an archive that already asks: the server copies only a
  /// `true` onto the archive and never clears it (`print_scheduler.py`), so
  /// this job asks whatever the switch says — which is why it says so.
  bool get _confirmOutcomeSticky =>
      widget._isCreate &&
      widget.item.archiveId != null &&
      widget.item.confirmOutcome;

  /// The injection flag as it may ship, or null to leave the key out.
  ///
  /// Null while the form is not offering the checkbox: create then falls back to
  /// the server's own default (off), and update leaves the stored value alone
  /// instead of rewriting it from a control the user could not see. A remembered
  /// ON from a server that has snippets therefore cannot follow the user onto one
  /// that has none.
  bool? get _gcodeInjectionPayload =>
      _snippetModels(watch: false).isEmpty ? null : _gcodeInjection;

  /// Records what the injection flag did to this save.
  ///
  /// The request body never reaches the log (only responses are sampled), and
  /// this is the one option that can be ticked and still do nothing: the
  /// scheduler skips a model it has no snippet for, and says so in the server's
  /// own log rather than anywhere the user can see. `sent` separates "the user
  /// wanted it" from "the key shipped", and `match` answers whether the target
  /// model had a snippet at all — the two questions a "my plate did not swap"
  /// report turns on.
  ///
  /// `models` is a count and `match` a boolean on purpose: a printer model is
  /// user data, and the count is all that "were snippets configured" needs.
  /// Silent when there is nothing to say — no snippets and nothing asked for.
  void _logGcodeInjection() {
    final models = _snippetModels(watch: false);
    if (models.isEmpty && !_gcodeInjection) return;
    DiagnosticRecorder.active?.add(
      LogSource.app,
      'queue_gcode_injection',
      fields: {
        'on': _gcodeInjection,
        'sent': _gcodeInjectionPayload != null,
        'models': models.length,
        // A job with versions matches when every one of them does.
        'match':
            _gcodeInjection &&
            (widget.item.isCrossModel
                ? widget.item.variants.every(
                    (v) => models.contains(v.targetModel),
                  )
                : models.contains(_resolvedTargetModel(watch: false))),
      },
    );
  }

  /// `scheduled_time` as ISO (UTC), only when scheduling. Null on the update
  /// path is an explicit clear (back to ASAP/queue); on create it is simply
  /// omitted from the body.
  String? get _scheduledTimeIso =>
      _scheduleType == QueueScheduleType.scheduled && _scheduledTime != null
      ? _scheduledTime!.toUtc().toIso8601String()
      : null;

  /// `watch`, so the helper text stops advertising 60 the moment the version
  /// probe answers with the form already open.
  int get _chamberMax => ref.watch(chamberMaxTargetProvider);

  int? get _chamberTargetValue {
    if (_preheatOverride == 'off') return null;
    // `read`: this one runs from the save button, outside a build.
    final max = ref.read(chamberMaxTargetProvider);
    return parseUserInt(_chamberTarget.text)?.clamp(0, max);
  }

  /// A calibration option for the PATCH body, or `null` to leave the key out.
  ///
  /// Unchanged means unsent. That matters when the server has an `auto` stored
  /// but this build is showing two states (an older server, or a probe that has
  /// not answered): the switch renders `auto` as ON, and sending that back would
  /// rewrite the user's `auto` as a plain `on` for a value they never touched.
  CalibrationOption? _calibrationUpdate(
    CalibrationOption current,
    CalibrationOption stored,
  ) => current == stored ? null : current;

  /// The web's `editManualStart`: a user held for review always waits (#1620),
  /// and an edit keeps a scheduled job's wait rather than clearing it — which
  /// would start it, and is refused to such a user.
  bool get _manualStartSent =>
      _heldForReview ||
      switch (_scheduleType) {
        QueueScheduleType.queue => _requireManualStart,
        QueueScheduleType.scheduled =>
          !widget._isCreate && widget.item.manualStart,
        QueueScheduleType.asap => false,
      };

  Future<void> _update(QueueRepository repo) => repo.updateItem(
    widget.item.id,
    // None of the four is a job with versions' to change: see
    // [_versionsSection].
    printerId: widget.item.isCrossModel
        ? kQueueUpdateUnset
        : _modelMode
        ? null
        : _printerId,
    targetModel: widget.item.isCrossModel
        ? kQueueUpdateUnset
        : _modelMode
        ? _targetModel
        : null,
    extraTargetModels: widget.item.isCrossModel
        ? kQueueUpdateUnset
        : _extraModelsUpdate,
    targetLocation: widget.item.isCrossModel
        ? kQueueUpdateUnset
        : _modelMode
        ? _targetLocation
        : null,
    amsMapping: widget.item.isCrossModel || _modelMode
        ? kQueueUpdateUnset
        : _sentMapping ?? kQueueUpdateUnset,
    // Null, not unset: a job moved to a printer must not keep a model job's
    // overrides it no longer carries (#3133).
    filamentOverrides: widget.item.isCrossModel
        ? kQueueUpdateUnset
        : _modelMode
        ? _buildFilamentOverrides()
        : _buildPrinterOverrides(trays: _sentTrays),
    scheduledTime: _scheduledTimeIso,
    requirePreviousSuccess: _requirePreviousSuccess,
    autoOffAfter: _autoOffAfter,
    manualStart: _manualStartSent,
    bedLevelling: _calibrationUpdate(_bedLevelling, widget.item.bedLevelling),
    flowCali: _calibrationUpdate(_flowCali, widget.item.flowCali),
    vibrationCali: _vibrationCali,
    layerInspect: _layerInspect,
    timelapse: _timelapse,
    nozzleOffsetCali: _showNozzleOffset
        ? _calibrationUpdate(_nozzleOffsetCali, widget.item.nozzleOffsetCali)
        : null,
    gcodeInjection: _gcodeInjectionPayload,
    confirmOutcome: _confirmOutcomeUpdate,
    clearsPlate: _clearsPlateUpdate,
    preheatOverride: _preheatOverride,
    preheatChamberTargetOverride: _chamberTargetValue,
    nozzleRackChoice: _rackChoiceUpdate,
    costCenterId: _costCenterPayload,
    label: _labelUpdate,
  );

  String? get _typedLabel {
    final text = _label.text.trim();
    return text.isEmpty ? null : text;
  }

  /// Only a change is sent, so saving another setting cannot undo a label set
  /// elsewhere meanwhile. A blank field takes the label off.
  Object? get _labelUpdate =>
      ref.read(queueLabelProvider).orFalse && _typedLabel != widget.item.label
      ? _typedLabel
      : kQueueUpdateUnset;

  /// The rack pick for a PATCH: the chosen positions, `null` to clear one the
  /// item still carries, and [kQueueUpdateUnset] when there is nothing to say —
  /// which is every item on every printer without a rack, and the only shape a
  /// server that predates the field ever sees.
  Object? get _rackChoiceUpdate {
    // Each version has its own, and the row's column is rewritten from the one
    // picked at dispatch.
    if (widget.item.isCrossModel) return kQueueUpdateUnset;
    final stored = widget.item.nozzleRackChoice ?? const <int, int>{};
    final picked = _modelMode ? const <int, int>{} : _nozzleRackChoice;
    if (picked.isEmpty && stored.isEmpty) return kQueueUpdateUnset;
    return picked.isEmpty ? null : picked;
  }

  Future<void> _create(QueueRepository repo) async {
    final it = widget.item;
    _orderRefused = false;
    final outcome = await createQueueJobs(
      repo: repo,
      providers: ProviderScope.containerOf(context, listen: false),
      archiveId: it.archiveId,
      libraryFileId: it.libraryFileId,
      sourceName: it.displayName,
      printerId: _modelMode ? null : _printerId,
      copies: _copies,
      insertAtTop: _scheduleType == QueueScheduleType.asap,
      plateId: _plateId,
      confirmOutcomeChoice: _confirmOutcomeChoice,
      confirmOutcomeSticky: _confirmOutcomeSticky,
      buildOptions: () => QueueCreateOptions(
        targetModel: _modelMode ? _targetModel : null,
        extraTargetModels: _pickedExtras(),
        targetLocation: _modelMode ? _targetLocation : null,
        filamentOverrides: _modelMode
            ? _buildFilamentOverrides()
            : _buildPrinterOverrides(trays: _sentTrays),
        amsMapping: _modelMode ? null : _sentMapping,
        scheduledTime: _scheduledTimeIso,
        requirePreviousSuccess: _requirePreviousSuccess,
        autoOffAfter: _autoOffAfter,
        manualStart: _manualStartSent,
        bedLevelling: _bedLevelling,
        flowCali: _flowCali,
        vibrationCali: _vibrationCali,
        layerInspect: _layerInspect,
        timelapse: _timelapse,
        nozzleOffsetCali: _showNozzleOffset ? _nozzleOffsetCali : null,
        gcodeInjection: _gcodeInjectionPayload,
        // Only a choice made: untouched, the server takes the file's own flag.
        clearsPlate: _offersClearsPlate(watch: false)
            ? _clearsPlateChoice
            : null,
        preheatOverride: _preheatOverride,
        preheatChamberTargetOverride: _chamberTargetValue,
        nozzleRackChoice: _modelMode ? null : _nozzleRackChoice,
        costCenterId: _costCenterPayload,
        label: ref.read(queueLabelProvider).orFalse ? _typedLabel : null,
      ),
    );
    _orderRefused = outcome.orderRefused;
  }
}

/// Imperative entry: open the Edit Queue Item screen for [item].
Future<void> openQueueEdit(BuildContext context, QueueItem item) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => QueueEditScreen(item: item)),
    );

/// Imperative entry: configure a NEW queue item and post it. [draft] carries the
/// source and starting values ([QueueItem.draft]); [schedule] picks the segment
/// the form opens on — ASAP for "print this now", Queue for "line this up".
///
/// Returns true when an item was created, so the caller can refresh what it
/// shows. The queue itself is already refreshed by then.
Future<bool> openQueueCreate(
  BuildContext context, {
  required QueueItem draft,
  QueueScheduleType schedule = QueueScheduleType.asap,
}) async {
  final created = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (_) => QueueEditScreen(
        item: draft,
        mode: QueueEditMode.create,
        initialSchedule: schedule,
      ),
    ),
  );
  return created ?? false;
}

// ---------------------------------------------------------------------------
// Local building blocks
// ---------------------------------------------------------------------------

/// Leading-icon checkbox row (schedule flags).
class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.id,
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  /// Log identifier, required from the call site: one shared tag would make
  /// every checkbox on the screen report as the same control, and the log would
  /// then claim the user ticked "manual start" when they ticked injection.
  final String id;

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final enabled = onChanged != null;
    // One node for the row: the box beside its text is otherwise a tappable
    // node of its own with no label.
    return MergeSemantics(
      child: InkWell(
        borderRadius: BorderRadius.circular(DashRadius.md),
        onTap: enabled ? () => onChanged!(!value) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
          child: Row(
            children: [
              Checkbox(
                value: value,
                activeColor: t.accentGreen,
                onChanged: onChanged == null
                    ? null
                    : (v) => onChanged!(v ?? false),
              ),
              Icon(
                icon,
                size: DashIcon.md,
                color: enabled ? t.textSecondary : t.textTertiary,
              ),
              const SizedBox(width: DashSpace.md),
              Expanded(
                child: Text(
                  label,
                  style: enabled
                      ? t.body
                      : t.body.copyWith(color: t.textTertiary),
                ),
              ),
            ],
          ),
        ),
      ),
    ).tagged(id);
  }
}

/// The row that keeps the file's own filament. Not null: the menu also answers
/// null to an Enter with no row highlighted, which must change nothing.
const _originalRow = '';

/// The filament a slot prints with. A heading is a row that cannot be picked; a
/// refused filament is listed with the reason in the place of its stock line.
class _FilamentCombo extends StatefulWidget {
  const _FilamentCombo({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final String? value;
  final List<_FilamentOption> items;
  final ValueChanged<String?> onChanged;

  @override
  State<_FilamentCombo> createState() => _FilamentComboState();
}

class _FilamentComboState extends State<_FilamentCombo> {
  final _text = TextEditingController();

  _FilamentOption? _picked(_FilamentCombo of) =>
      of.items.where((it) => it.value == of.value).firstOrNull;

  /// The menu writes the field only when the picked value changes, and a row can
  /// be renamed under the same value: colour names arrive, headings appear,
  /// another plate has another filament in this slot.
  @override
  void didUpdateWidget(_FilamentCombo old) {
    super.didUpdateWidget(old);
    final label = _picked(widget)?.label ?? '';
    if (label != (_picked(old)?.label ?? '')) _text.text = label;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final items = widget.items;
    final swatch = _picked(widget)?.swatch;
    return dashCombo<String>(
      context,
      id: 'queue_edit.picker',
      label: Text(widget.label),
      controller: _text,
      initialSelection: widget.value ?? _originalRow,
      maxLines: null,
      // "PLA" is part of "Original: PLA", which the search would highlight.
      enableSearch: false,
      leadingIcon: swatch == null
          ? null
          : Center(
              widthFactor: 1,
              heightFactor: 1,
              child: ColorDot(color: swatch, size: DashSize.d20),
            ),
      onSelected: (v) {
        if (v != null) widget.onChanged(v == _originalRow ? null : v);
      },
      entries: [
        for (final (i, it) in items.indexed) ...[
          if (it.group != null && it.group != items[i - 1].group)
            DropdownMenuEntry(
              // No row has this value, so a heading is never read as the pick.
              value: 'heading:${it.group}',
              label: it.group!,
              enabled: false,
              labelWidget: SectionLabel(it.group!),
            ),
          DropdownMenuEntry(
            value: it.value ?? _originalRow,
            label: it.label,
            enabled: it.blocked == null,
            leadingIcon: _mark(t, it),
            labelWidget: _row(t, it).tagged(
              'queue_edit.menu_item',
              selected: it.value == widget.value,
            ),
          ),
        ],
      ],
    );
  }

  /// Which row is picked, by shape and not by a highlight alone.
  Widget _mark(DashTokens t, _FilamentOption it) {
    final selected = it.value == widget.value;
    return it.swatch != null
        ? ColorDot(
            color: it.swatch!,
            size: DashSize.d20,
            ring: selected ? t.accentGreenInk : null,
          )
        : Icon(
            selected
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
            size: DashIcon.md,
            color: selected ? t.accentGreenInk : t.textTertiary,
          );
  }

  Widget _row(DashTokens t, _FilamentOption it) {
    final detail = it.blocked ?? it.meta;
    if (detail == null) return Text(it.label);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DashSpace.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(it.label),
          Text(
            detail,
            style: it.blocked != null
                ? t.labelSoft.copyWith(color: t.dangerInk)
                : it.warns
                ? t.labelSoft.copyWith(color: t.accentOrangeInk)
                : t.labelSoft,
          ),
        ],
      ),
    );
  }
}
