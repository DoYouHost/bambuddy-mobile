part of 'inventory_screen.dart';

/// Spool create/edit sheet. Text fields + validation; save via [inventoryProvider]
/// (create if [existing] == null, else update). Empty numeric fields → null
/// (server uses defaults). Color previewed live.
class _SpoolFormSheet extends ConsumerStatefulWidget {
  const _SpoolFormSheet({this.existing, this.copyOf})
    : assert(existing == null || copyOf == null);

  final Spool? existing;

  /// The spool a create form starts from. Same as the web's copy mode: a fresh
  /// spool of the same filament, so it starts full and without a scale
  /// reading, and a single copy takes the per-model presets with it
  /// (`SpoolFormModal.tsx`, `isCopying`).
  final Spool? copyOf;

  @override
  ConsumerState<_SpoolFormSheet> createState() => _SpoolFormSheetState();
}

/// Fixed filament effects for dropdown (None + popular).
const _effectOptions = [
  'Silk',
  'Matte',
  'Glow',
  'Sparkle',
  'Marble',
  'Metal',
  'Dual',
  'Gradient',
];

class _SpoolFormSheetState extends ConsumerState<_SpoolFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _c;
  int? _coreWeightCatalogId;
  String? _effectType;

  /// Selected slicer filament preset: `slicer_filament` code + human name.
  /// The print profile the spool is added with (bambuddy "Slicer Preset").
  String? _slicerFilament;
  String? _slicerFilamentName;

  /// Per-printer-model preset overrides as they will be written, keyed by
  /// [SpoolPresetOverride.key].
  ///
  /// Null until the server's rows have arrived, and null is also "do not
  /// write": the route replaces the whole list, so saving from a failed read
  /// would delete overrides the user never saw. [_overridesDirty] is the other
  /// half of that — an untouched section writes nothing at all.
  Map<String, SpoolPresetOverride>? _overrides;
  bool _overridesDirty = false;

  /// What a new spool of the typed product starts with (server #1326), as the
  /// web's spool form fills its presets tab: the default only fills what the
  /// user left empty, and gives way to the next product's default when the
  /// product changes. [_defaultOverrides] are the rows it put in [_overrides]
  /// and nobody touched since; [_touchedModels] are the models the user chose or
  /// cleared, which no default fills again. Neither marks [_overridesDirty]:
  /// the server applies the same default on create by itself.
  Map<String, SpoolPresetOverride> _defaultOverrides = {};
  final Set<String> _touchedModels = {};

  /// Whether [_slicerFilament] is the default's rather than the user's.
  bool _slicerFromDefault = false;

  /// The product the form was filled for, while it holds anything of a default.
  String? _prefilledFrom;
  Timer? _resolveTimer;
  int _resolveEpoch = 0;

  /// The product whose default the form shows, and the one being asked for.
  String? _lastResolvedKey;
  String? _inFlightKey;

  /// "Use as default": the form's presets are saved as the default of the
  /// product, for every colour or only the typed one.
  bool _saveAsDefault = false;
  bool _defaultForColor = false;

  /// The drying date as the form shows it (#2863). Written only once the user
  /// changed it, so saving an unrelated edit cannot put back a date an AMS run
  /// stamped while the sheet was open.
  DateTime? _lastDried;
  bool _lastDriedTouched = false;

  /// Where the nozzle range in the two fields came from, and why a save of it
  /// was refused.
  var _nozzleSource = NozzleRangeSource.none;
  NozzleRangeError? _nozzleError;

  /// The sheet's list, to bring a refused field back on screen: Save is at the
  /// bottom.
  ScrollController? _scroll;

  /// Supplier assignments as they will be written. Seeded from the spool the
  /// form opened on — they ride on its row, so there is no read to fail.
  ///
  /// Written only when [_linksDirty]: an untouched new spool sends nothing. On
  /// the built-in inventory the server then copies the assignments of the
  /// newest spool of the same product (`services/supplier_links.py`), which an
  /// empty list would wipe; Spoolman mode inherits nothing either way. A copy is
  /// dirty from the start — the form shows the source's suppliers, so they are
  /// what the copy must get, and the server's pick is the newest spool of the
  /// product, not necessarily the one being copied.
  late final List<_LinkDraft> _links;
  bool _linksDirty = false;

  /// The 3D Filament Profiles filament of the spool (#2981): what it is linked
  /// to as the server says it, until this form picks or unlinks one. A copy
  /// keeps its source's link, which names the product.
  int? _threedfpStored;
  int? _threedfpPicked;
  bool _threedfpTouched = false;

  int? get _threedfpId => _threedfpTouched ? _threedfpPicked : _threedfpStored;

  /// The spool this sheet created, once it has created one.
  ///
  /// Saving is up to three writes — the spool, its per-model presets, its
  /// suppliers — and a later one failing leaves the sheet open so the picks
  /// are not lost. That retry must not mint a second spool: from here on the form is editing the
  /// one it just made, even though [widget.existing] is still null.
  int? _createdSpoolId;

  /// Whether the user typed a remaining weight. With that or a scale reading
  /// in place a new spool no longer follows its label, see [_followLabel].
  bool _remainingTyped = false;

  bool _materialMissing = false;
  bool _saving = false;

  /// How many identical spools to create at once ("restock"). Create mode only;
  /// server caps the bulk endpoint at 100.
  int _quantity = 1;
  static const _maxQuantity = 100;

  bool get _isEdit => widget.existing != null;

  /// Only a fresh create starts from a default: an edit shows the spool's own
  /// profiles and a copy the copied ones.
  bool get _startsFromDefault => !_isEdit && widget.copyOf == null;

  static const _productKeys = ['material', 'brand', 'subtype', 'colorName'];

  ProfileProduct _product() => ProfileProduct(
    material: _c['material']!.text,
    brand: _c['brand']!.text,
    subtype: _c['subtype']!.text,
    colorName: _c['colorName']!.text,
  );

  @override
  void initState() {
    super.initState();
    final copy = widget.copyOf;
    final s = widget.existing ?? copy;
    String n(num? v) => v == null ? '' : v.toString();
    // A copy of a spool with no label weight gets the web's 1000 g: Spoolman
    // refuses to create one below 1 (`spoolman_inventory.py`, `ge=1`).
    final label = copy != null && copy.labelWeight <= 0 ? 1000 : s?.labelWeight;
    // Remaining weight = label − used. For new spool, default full 1000 g.
    final remaining = s == null
        ? '1000'
        : n(copy != null ? label : s.remainingWeight.round());
    _c = {
      'material': TextEditingController(text: s?.material ?? ''),
      'brand': TextEditingController(text: s?.brand ?? ''),
      'subtype': TextEditingController(text: s?.subtype ?? ''),
      'materialNumber': TextEditingController(text: s?.materialNumber ?? ''),
      'colorName': TextEditingController(text: s?.colorName ?? ''),
      'rgba': TextEditingController(text: s?.rgba ?? ''),
      'extraColors': TextEditingController(text: s?.extraColors ?? ''),
      'labelWeight': TextEditingController(text: s == null ? '1000' : n(label)),
      'remaining': TextEditingController(text: remaining),
      'measured': TextEditingController(
        text: copy != null ? '' : n(s?.lastScaleWeight),
      ),
      'coreWeight': TextEditingController(text: n(s?.coreWeight ?? 250)),
      'costPerKg': TextEditingController(text: n(s?.costPerKg)),
      'category': TextEditingController(text: s?.category ?? ''),
      'lowStock': TextEditingController(text: n(s?.lowStockThresholdPct)),
      'location': TextEditingController(text: s?.storageLocation ?? ''),
      'note': TextEditingController(text: s?.note ?? ''),
      'nozzleMin': TextEditingController(text: n(s?.nozzleTempMin)),
      'nozzleMax': TextEditingController(text: n(s?.nozzleTempMax)),
    };
    if (s?.nozzleTempMin != null || s?.nozzleTempMax != null) {
      _nozzleSource = NozzleRangeSource.own;
    }
    _coreWeightCatalogId = s?.coreWeightCatalogId;
    _lastDried = widget.existing?.lastDriedAt;
    _effectType = s?.effectType;
    _slicerFilament = s?.slicerFilament;
    _slicerFilamentName = s?.slicerFilamentName;
    // Where a copy was bought is not known; only a real edit keeps it.
    _links = [
      for (final link in s?.suppliers ?? const <SpoolSupplierLink>[])
        _LinkDraft(link, keepPurchaseSource: copy == null),
    ];
    _linksDirty = copy != null;
    if (_startsFromDefault) {
      for (final key in _productKeys) {
        _c[key]!.addListener(_scheduleResolve);
      }
    }
  }

  /// Fills the form from a catalogue filament and links the spool to it, as the
  /// web's `applyThreedfp`. The preset only fills an empty field: for another
  /// brand than Bambu Lab 3DFP gives the generic one, and a preset the user
  /// chose says more.
  void _applyThreeDfp(ThreeDfpFilament filament) {
    final l10n = AppLocalizations.of(context);
    final preset = filament.bambuFilamentId;
    final fillPreset = preset != null && (_slicerFilament ?? '').isEmpty;
    void put(String key, String? value) {
      if (value != null) _c[key]!.text = value;
    }

    setState(() {
      put('brand', filament.brand);
      put('material', filament.material);
      _c['subtype']!.text = filament.materialType ?? '';
      put('colorName', filament.colorName);
      if (filament.rgb case final rgb?) {
        _c['rgba']!.text = '${rgb.substring(1).toUpperCase()}FF';
        _c['extraColors']!.text = '';
        _effectType = null;
      }
      if (filament.nominalWeight case final weight? when weight > 0) {
        _c['labelWeight']!.text = '${weight.round()}';
        _followLabel(_c['labelWeight']!.text);
      }
      if (filament.spoolWeight case final weight? when weight > 0) {
        _c['coreWeight']!.text = '${weight.round()}';
        _coreWeightCatalogId = null;
      }
      if (fillPreset) {
        _slicerFilament = preset;
        _slicerFilamentName = preset;
        _slicerFromDefault = false;
        unawaited(_fillNozzleRange());
      }
      if (filament.material != null) _materialMissing = false;
      _threedfpPicked = filament.id;
      _threedfpTouched = true;
    });
    ScaffoldMessenger.of(context).snack(l10n.threedfpApplied);
    if (fillPreset) unawaited(_namePreset(preset));
  }

  /// The built-in list's name for a preset id, once it is read.
  Future<void> _namePreset(String preset) async {
    final String? name;
    try {
      name =
          (await ref.read(amsSlotConfigRepositoryProvider).builtinFilaments())
              .firstWhereOrNull((f) => f.id == preset)
              ?.name;
    } on AppApiException {
      // The id stays as the name, as the web shows an id it does not know.
      return;
    }
    if (!mounted || name == null || _slicerFilament != preset) return;
    setState(() => _slicerFilamentName = name);
  }

  @override
  void dispose() {
    _resolveTimer?.cancel();
    for (final c in _c.values) {
      c.dispose();
    }
    for (final link in _links) {
      link.dispose();
    }
    super.dispose();
  }

  String? _trim(String key) => trimmedOrNull(_c[key]!.text);

  /// Whether the form offers the material number at all: the server has to
  /// store it and the backend has to take a write (Spoolman's is read-only).
  bool _showsMaterialNumber(WidgetRef ref) =>
      ref.read(materialNumberSupportedProvider).orFalse &&
      ref.read(inventoryBackendProvider).value == InventoryBackend.native;

  /// Spoolman keeps one temperature on the filament, so it has no range.
  bool _showsNozzleRange(WidgetRef ref) =>
      ref.read(inventoryBackendProvider).value == InventoryBackend.native;

  void _setNozzleRange(NozzleRange? range, NozzleRangeSource source) {
    _c['nozzleMin']!.text = range == null ? '' : '${range.min}';
    _c['nozzleMax']!.text = range == null ? '' : '${range.max}';
    _nozzleSource = source;
    _nozzleError = null;
  }

  /// Prefills the range from a preset chosen in this sheet (#3769), as the web:
  /// the previous preset's range goes at once, a stored or typed one stays.
  /// Opening a spool is not choosing its preset. Call inside a `setState`.
  Future<void> _fillNozzleRange() async {
    final preset = _slicerFilament;
    if (_nozzleSource == NozzleRangeSource.preset) {
      _setNozzleRange(null, NozzleRangeSource.none);
    }
    if (preset == null || preset.isEmpty) return;
    final NozzleRange? range;
    try {
      range = await ref
          .read(inventoryRepositoryProvider)
          .fetchPresetNozzleRange(preset);
    } on AppApiException {
      // An older server has no such route; no range is not a failure.
      return;
    }
    if (!mounted || range == null || preset != _slicerFilament) return;
    if (_nozzleSource == NozzleRangeSource.own ||
        _nozzleSource == NozzleRangeSource.typed) {
      return;
    }
    setState(() => _setNozzleRange(range, NozzleRangeSource.preset));
  }

  /// What a save carries of the range, the web's `nozzleTempsPayload`: a range
  /// merely loaded is left alone, except that a copy takes it; otherwise what
  /// the fields hold. Empty fields clear what this spool has, which after a
  /// failed follow-up write includes a preset's range sent a moment ago.
  ({int? min, int? max, Set<String> clears}) _nozzleWrite() {
    if (_nozzleSource == NozzleRangeSource.own) {
      final copy = widget.copyOf;
      return (
        min: copy?.nozzleTempMin,
        max: copy?.nozzleTempMax,
        clears: const {},
      );
    }
    final range = readNozzleRange(
      _c['nozzleMin']!.text,
      _c['nozzleMax']!.text,
    ).range;
    return (
      min: range?.min,
      max: range?.max,
      clears: {
        if (range == null && _writtenOver?.nozzleTempMin != null)
          'nozzle_temp_min',
        if (range == null && _writtenOver?.nozzleTempMax != null)
          'nozzle_temp_max',
      },
    );
  }

  /// Whether the form offers the drying date: only on a spool that exists (the
  /// web's `showLastDried={isEditing}`), and only where the server stores it —
  /// an older one drops the key and answers 200.
  bool _showsLastDried(WidgetRef ref) =>
      _isEdit && ref.read(lastDriedSupportedProvider).orFalse;

  Future<void> _pickLastDried() async {
    final picked = await pickDateTime(
      context,
      initial: _lastDried ?? clock.now(),
      // A drying is in the past; the picker's default floor is today.
      firstDate: DateTime(2020),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _lastDried = picked;
      _lastDriedTouched = true;
    });
  }

  /// The spool as this sheet last wrote it and the server answered. A retry
  /// after a failed follow-up write edits that state, not the one the sheet
  /// opened with, so it is what a blanked field has to clear.
  Spool? _lastWritten;

  /// The spool a save writes over: what this sheet last wrote, else the one
  /// being edited. Null for a new spool, which has nothing to clear.
  Spool? get _writtenOver => _lastWritten ?? widget.existing;

  int? _parseIntField(String key) => _intField(_c, key);

  /// Measured weight is gross (filament + empty spool/core). After entering scale
  /// reading, calculate remaining filament: remaining = measured − empty spool weight.
  /// This ensures save (weight_used = label − remaining) actually changes spool state —
  /// without it, the reading alone wouldn't update anything.
  void _applyScaleWeight(String raw) {
    final measured = parseUserDecimal(raw);
    if (measured == null) return;
    final core = parseUserDecimal(_c['coreWeight']!.text) ?? 0;
    final remaining = (measured - core).clamp(0, double.infinity);
    // No setState needed: the bound TextFormField already rebuilds itself
    // from its controller's own listener when `.text` changes programmatically.
    _c['remaining']!.text = remaining.round().toString();
  }

  /// Sets color from database (hex + name + optional gradient/effect).
  void _applyColor(ColorEntry e) {
    setState(() {
      _c['rgba']!.text = e.hexColor;
      _c['colorName']!.text = e.colorName;
      _c['extraColors']!.text = e.extraColors ?? '';
      _effectType = e.effectType;
    });
  }

  Future<void> _openColorCatalogue() async {
    final brand = _c['brand']!.text;
    final material = _c['material']!.text;
    final subtype = _c['subtype']!.text;
    final picked = await dashSurfaceSheet<ColorEntry>(
      context,
      builder: (_) => ColorCatalogueSheet(
        id: 'spool_form',
        narrow: (all) => catalogueColoursFor(
          all,
          brand: brand,
          material: material,
          subtype: subtype,
        ),
        rgba: _c['rgba']!.text,
        colorName: _c['colorName']!.text,
      ),
    );
    if (picked == null || !mounted) return;
    _applyColor(picked);
  }

  Future<void> _save() async {
    final material = _c['material']!.text.trim();
    final formOk = _formKey.currentState!.validate();
    if (material.isEmpty) {
      setState(() => _materialMissing = true);
    }
    if (!formOk || material.isEmpty) return;
    final showsNozzle = _showsNozzleRange(ref);
    if (showsNozzle &&
        (_nozzleSource == NozzleRangeSource.typed ||
            _nozzleSource == NozzleRangeSource.preset)) {
      final error = readNozzleRange(
        _c['nozzleMin']!.text,
        _c['nozzleMax']!.text,
      ).error;
      if (error != null) {
        setState(() => _nozzleError = error);
        _scroll?.animateTo(
          0,
          duration: kThemeAnimationDuration,
          curve: Curves.easeOut,
        );
        return;
      }
    }

    final l10n = AppLocalizations.of(context);
    final kept = _writtenOver;
    if (_spoolmanKeeps('brand', kept?.brand, l10n) != null ||
        _spoolmanKeeps('costPerKg', kept?.costPerKg, l10n) != null) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    // Server requires low-stock threshold in range 1..99 (outside = 422).
    final lowStock = _parseIntField('lowStock')?.clamp(1, 99);
    final label = _parseIntField('labelWeight');
    final remaining = parseUserDecimal(_c['remaining']!.text);
    // Remaining weight controls usage: weight_used = label − remaining.
    double? used;
    if (remaining != null && label != null) {
      used = (label - remaining).clamp(0, label).toDouble();
    } else if (_isEdit && remaining == null) {
      used = widget.existing!.weightUsed;
    }
    final writesDried = _showsLastDried(ref) && _lastDriedTouched;
    final nozzle = showsNozzle ? _nozzleWrite() : null;
    final built = SpoolDraft(
      material: material,
      brand: _trim('brand'),
      subtype: _trim('subtype'),
      colorName: _trim('colorName'),
      rgba: normalizeRgba(_c['rgba']!.text),
      extraColors: _trim('extraColors'),
      effectType: _effectType,
      labelWeight: label,
      weightUsed: used,
      coreWeight: _parseIntField('coreWeight'),
      coreWeightCatalogId: _coreWeightCatalogId,
      lastScaleWeight: _parseIntField('measured'),
      costPerKg: parseUserDecimal(_c['costPerKg']!.text),
      category: _trim('category'),
      lowStockThresholdPct: lowStock,
      storageLocation: _trim('location'),
      materialNumber: _showsMaterialNumber(ref)
          ? _trim('materialNumber')
          : null,
      slicerFilament: _slicerFilament,
      slicerFilamentName: _slicerFilamentName,
      note: _trim('note'),
      nozzleTempMin: nozzle?.min,
      nozzleTempMax: nozzle?.max,
      lastDriedAt: writesDried ? _lastDried : null,
      clears: {
        if (writesDried && _lastDried == null) 'last_dried_at',
        ...?nozzle?.clears,
      },
    );
    final before = _writtenOver;
    final draft = before == null
        ? built
        : built.clearing(
            before,
            except: {
              if (!_showsMaterialNumber(ref)) 'material_number',
              if (!_showsGradientAndEffect(
                ref.read(inventoryBackendProvider),
              )) ...{
                'extra_colors',
                'effect_type',
              },
            },
          );
    setState(() => _saving = true);
    final notifier = ref.read(inventoryProvider.notifier);
    // Read before the first await: a WidgetRef is not usable once the sheet it
    // belongs to is gone, and the spool write is what closes it.
    final repo = ref.read(inventoryRepositoryProvider);
    final writeLinks =
        _showsSupplierLinks(ref.read(suppliersSupportedProvider).orFalse) &&
        _linksDirty;
    final linkWriter = writeLinks
        ? ref.read(suppliersRepositoryProvider)
        : null;
    final writeDefault = _defaultWriter();
    // Written when changed, and onto a copy, which carries its source's link.
    // Nothing to remove from a spool just made.
    final threedfpId = _threedfpId;
    final writesThreeDfp =
        (_threedfpTouched || (widget.copyOf != null && threedfpId != null)) &&
        (_isEdit || threedfpId != null);
    final threedfp = writesThreeDfp
        ? ref.read(threedfpRepositoryProvider)
        : null;
    Future<void> linkSpool(int spoolId) async => threedfp!.setSpoolLink(
      spoolman: await repo.backend() == InventoryBackend.spoolman,
      spoolId: spoolId,
      filamentId: threedfpId,
    );
    // Settled before the first await, like the writers above.
    final printLabels = _labelPrinterAfterSave();
    var threedfpFailed = false;
    try {
      final String message;
      var newSpools = const <int>[];
      // Which spool the per-model presets belong to. Null for a restock, which
      // creates several and names none of them.
      final int? spoolId;
      if (_isEdit) {
        _lastWritten =
            await notifier.updateSpool(widget.existing!.id, draft) ??
            _lastWritten;
        // Written: a retry of a failed follow-up must not send the date again,
        // which would drop the figures of a drying that finished meanwhile.
        _lastDriedTouched = false;
        spoolId = widget.existing!.id;
        message = l10n.inventorySpoolUpdated;
      } else if (_createdSpoolId case final id?) {
        // A retry after a follow-up write failed: the spool exists, so this is
        // the PATCH the edit path would send, not another create.
        _lastWritten = await notifier.updateSpool(id, draft) ?? _lastWritten;
        spoolId = id;
        newSpools = [id];
        message = l10n.inventorySpoolCreated;
      } else if (_quantity > 1) {
        final created = await notifier.bulkCreateSpools(draft, _quantity);
        spoolId = null;
        newSpools = created.nonNulls.toList();
        message = l10n.inventorySpoolsCreated(created.length);
        // Every copy is the same product, so every copy gets the link. A
        // failure does not keep the sheet: a retry would restock again.
        if (threedfp != null) {
          AppApiException? refused;
          for (final id in created.nonNulls) {
            try {
              await linkSpool(id);
            } on AppApiException catch (e) {
              refused ??= e;
            }
          }
          if (refused != null) {
            threedfpFailed = true;
            showApiFailure(
              messenger,
              refused,
              l10n,
              action: 'spool_form.save_threedfp',
              message: l10n.threedfpLinkSaveFailed,
            );
          }
        }
      } else {
        final created = await notifier.createSpool(draft);
        _createdSpoolId = created?.id;
        _lastWritten = created;
        spoolId = created?.id;
        newSpools = [?created?.id];
        message = l10n.inventorySpoolCreated;
      }
      final overrides = _overrides;
      if (spoolId case final id? when overrides != null && _overridesDirty) {
        final saved = await _followUpWrite(
          () => repo.savePresetOverrides(id, overrides.values.toList()),
          logId: 'spool_form.save_model_presets',
          l10n: l10n,
          messenger: messenger,
        );
        if (!saved) return;
        _overridesDirty = false;
      }
      if (spoolId case final id? when linkWriter != null) {
        final saved = await _followUpWrite(
          () async => linkWriter.saveSpoolLinks(id, [
            for (final link in _links) link.toLink(),
          ], backend: await repo.backend()),
          logId: 'spool_form.save_suppliers',
          l10n: l10n,
          messenger: messenger,
        );
        if (!saved) return;
        _linksDirty = false;
        // The spool write reloaded the shelf before these landed.
        unawaited(notifier.refresh());
      }
      if (spoolId case final id? when threedfp != null) {
        final saved = await _followUpWrite(
          () => linkSpool(id),
          logId: 'spool_form.save_threedfp',
          message: l10n.threedfpLinkSaveFailed,
          l10n: l10n,
          messenger: messenger,
        );
        if (!saved) return;
      }
      var defaultFailed = false;
      if (writeDefault != null) {
        try {
          await writeDefault();
        } on AppApiException catch (e) {
          // Not a reason to keep the sheet: the spool is saved, and a retry of a
          // restock would create the spools again. The web warns and closes too.
          defaultFailed = true;
          showApiFailure(
            messenger,
            e,
            l10n,
            action: 'spool_form.default',
            message: l10n.inventoryProfileDefaultSaveFailed,
          );
        }
      }
      if (mounted) {
        closeOwnRoute(context);
        if (!defaultFailed && !threedfpFailed) messenger.snack(message);
      }
      // Runs on after the sheet: the spools are saved either way.
      if (printLabels != null && newSpools.isNotEmpty) {
        unawaited(printLabels(newSpools, messenger, l10n));
      }
    } on AppApiException catch (e) {
      if (mounted) setState(() => _saving = false);
      showApiFailure(messenger, e, l10n, action: 'spool_form.save');
    } catch (_) {
      // A bug, not a refusal: lower the flag and let it reach the bug report.
      if (mounted) setState(() => _saving = false);
      rethrow;
    }
  }

  /// Whether "Print label after saving" is offered: a new spool, a label
  /// printer set up on the server, and the right to use up its tape. For
  /// `build`.
  bool _offersLabelPrint() =>
      !_isEdit &&
      ref.watch(permissionProvider(Permissions.inventoryUpdate)) &&
      (ref.watch(serverLabelPrinterProvider)?.configured ?? false);

  /// What prints the new spools' labels once they exist, or null when nothing
  /// should. Holds what it needs: the form is gone by then.
  Future<void> Function(
    List<int> ids,
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
  )?
  _labelPrinterAfterSave() {
    // Asked in this order: nothing about labels is read where none can be
    // printed.
    if (_isEdit || !ref.read(permissionProvider(Permissions.inventoryUpdate))) {
      return null;
    }
    final read = ref.read(serverLabelFlagsProvider);
    final flagsNow = read.value;
    // Flags that failed, or that already name no printer, settle it.
    if (read.hasError ||
        flagsNow != null &&
            !(serverLabelPrinterFrom(flagsNow)?.configured ?? false)) {
      return null;
    }
    final prefs = ref.read(labelPrintPrefsProvider);
    if (!prefs.printAfterSave) return null;
    // Taken before the save: a server changed while it is out must not be
    // handed this one's spool ids.
    final settings = ref.read(serverSettingsRepositoryProvider);
    final repo = ref.read(inventoryRepositoryProvider);
    final printer = ref.read(serverLabelPrinterRepositoryProvider);
    return (ids, messenger, l10n) async {
      // A save can be quicker than the flags (a copy is filled in already), so
      // they are then asked for again rather than taken as "no printer".
      final server = serverLabelPrinterFrom(
        flagsNow ?? await settings.fetchUiFlags(),
      );
      if (server == null || !server.configured) return;
      // The printer's own tape, cut as the labels sheet last did on that tape.
      final tape = rollTapeFor(null, server);
      final length =
          LabelTape.of(tape)?.lengthMm?.toDouble() ??
          (prefs.rollTape == null || prefs.rollTape == tape
              ? prefs.rollLength
              : null) ??
          rollDefaultLengthMm;
      await printLabelsAfterSave(
        spoolIds: ids,
        lengthMm: length,
        queue: (chunk) => repo.printLabels(
          SpoolLabelRequest(
            spoolIds: chunk,
            template: SpoolLabelTemplate.roll,
            roll: RollSpec(tape, length),
            fields: prefs.fieldsFor(SpoolLabelTemplate.roll),
          ),
        ),
        printer: printer,
        messenger: messenger,
        l10n: l10n,
      );
    };
  }

  /// One of the writes that follow the spool's own, and whether the form may
  /// close.
  ///
  /// The caller sends a write only once its section was touched (presets also
  /// need to have been read): each route replaces a whole list, so a blind
  /// write is a delete. A failure leaves the sheet open with the picks still in it — the
  /// spool itself is already saved, and the retry costs one PATCH of a spool
  /// that now exists either way (see [_createdSpoolId]). An unexpected error
  /// goes on to [_save]'s own handler.
  Future<bool> _followUpWrite(
    Future<void> Function() write, {
    required String logId,
    required AppLocalizations l10n,
    required ScaffoldMessengerState messenger,
    String? message,
  }) async {
    try {
      await write();
      return true;
    } on AppApiException catch (e) {
      if (mounted) setState(() => _saving = false);
      showApiFailure(messenger, e, l10n, action: logId, message: message);
      return false;
    }
  }

  /// Whether the supplier section is offered: the server has to have
  /// suppliers, and a bulk "restock" has no spool ids to write them to — the
  /// built-in inventory gives each of those the inherited assignments, and
  /// Spoolman leaves them without any.
  bool _showsSupplierLinks(bool supported) {
    final source = widget.existing ?? widget.copyOf;
    return supported &&
        (_isEdit || _quantity == 1) &&
        (source == null || source.suppliers != null);
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final materials = ref.watch(materialOptionsProvider);
    final brands = ref.watch(brandOptionsProvider);
    final subtypes = ref.watch(subtypeOptionsProvider);
    final locations = ref.watch(locationOptionsProvider);
    final cores = ref.watch(coreWeightsProvider).value ?? const [];
    // Read here, not in the sheet's builder.
    final offersLabelPrint = _offersLabelPrint();
    final printsLabel =
        offersLabelPrint && ref.watch(labelPrintPrefsProvider).printAfterSave;
    // Per-model presets: only asked for on a server that has the routes, and
    // only for a spool that exists — a new one has no rows to read.
    final overridesGate = ref.watch(presetOverridesSupportedProvider);
    final overridesSupported = overridesGate.orFalse;
    final showOverrides = _showsPresetOverrides(overridesSupported);
    final sourceId = widget.existing?.id ?? widget.copyOf?.id;
    final stored = showOverrides && sourceId != null
        ? ref.watch(spoolPresetOverridesProvider(sourceId))
        : const AsyncValue<List<SpoolPresetOverride>>.data([]);
    if (showOverrides) {
      final rows = stored.value;
      if (rows != null) _seedOverrides(rows);
    }
    // A copy saved before its presets arrive would be created without them;
    // that includes the gate, which asks for them only once it has answered.
    ref.watch(materialNumberSupportedProvider);
    ref.watch(lastDriedSupportedProvider);
    ref.watch(inventoryBackendProvider);
    final showMaterialNumber = _showsMaterialNumber(ref);
    final suppliersGate = ref.watch(suppliersSupportedProvider);
    final showSuppliers = _showsSupplierLinks(suppliersGate.orFalse);
    // A failed read leaves the link alone: nothing is written that was not
    // picked or read. The row says it failed, since a copy would go without.
    final threedfpLink = sourceId == null
        ? null
        : ref.watch(threedfpSpoolLinkProvider(sourceId));
    _threedfpStored = threedfpLink?.value;
    final copyPresetsPending =
        widget.copyOf != null &&
        ((threedfpLink?.isLoading ?? false) ||
            _showsPresetOverrides(true) &&
                (overridesGate.offer == ControlOffer.pending ||
                    (showOverrides && stored.isLoading) ||
                    // A copy saved before this answers would leave the source's
                    // suppliers to the server's inheritance, which may pick
                    // another spool's.
                    suppliersGate.offer == ControlOffer.pending));
    final models = showOverrides
        ? ref.watch(printerModelsProvider).value ?? const <String>[]
        : const <String>[];
    ref.listen(profileDefaultsSupportedProvider, (_, next) {
      // Typed before the server had answered: look the product up now.
      if (next.orFalse) {
        _lastResolvedKey = null;
        _scheduleResolve();
      }
    });
    // Saving the presets as the default is a replacement of the default's
    // presets, so it waits until the form knows the rows it would send.
    final showDefault =
        ref.watch(profileDefaultsSupportedProvider).orFalse &&
        (_overrides != null || !showOverrides);

    return DraggableSheetSurface(
      initialSize: 0.9,
      minSize: 0.5,
      builder: (context, controller) => Form(
        key: _formKey,
        child: ListView(
          controller: _scroll = controller,
          padding: EdgeInsets.fromLTRB(
            DashSpace.gutter,
            0,
            DashSpace.gutter,
            DashSpace.xl + bottomInset,
          ),
          children: [
            Row(
              children: [
                ValueListenableBuilder(
                  valueListenable: _c['rgba']!,
                  builder: (context, _, _) => SpoolSwatch(
                    animate: true,
                    rgba: _c['rgba']!.text,
                    size: DashSize.d40,
                    radius: DashRadius.md,
                  ),
                ),
                const SizedBox(width: DashSpace.md),
                Expanded(
                  child: Text(
                    _isEdit ? l10n.inventoryEditSpool : l10n.inventoryNewSpool,
                    style: t.display,
                  ),
                ),
                // Bulk "restock": how many identical spools to create. Header
                // placement (create mode only) so it reads before the fields.
                if (!_isEdit) ...[
                  const SizedBox(width: DashSpace.sm),
                  _quantityStepper(l10n),
                ],
              ],
            ),
            const SizedBox(height: DashSpace.md),

            _ThreeDfpRow(
              filamentId: _threedfpId,
              link: _threedfpTouched ? null : threedfpLink,
              onRetry: () =>
                  ref.invalidate(threedfpSpoolLinkProvider(sourceId!)),
              onApply: _applyThreeDfp,
              onUnlink: () => setState(() {
                _threedfpPicked = null;
                _threedfpTouched = true;
              }),
            ),

            // --- FILAMENT ---
            if (offersLabelPrint)
              _CheckRow(
                id: 'spool_form.print_label',
                value: printsLabel,
                onChanged: (on) => ref
                    .read(labelPrintPrefsProvider.notifier)
                    .set(
                      ref
                          .read(labelPrintPrefsProvider)
                          .copyWith(printAfterSave: on),
                    ),
                label: l10n.spoolPrintLabelAfterSave,
                hint: l10n.spoolPrintLabelAfterSaveHint,
              ),
            _FormSection(label: l10n.inventorySectionFilament),
            _slicerPresetField(l10n),
            if (ref.watch(inventoryBackendProvider).value ==
                InventoryBackend.native)
              _nozzleRangeFields(l10n),
            _combo(
              'material',
              l10n.inventoryFieldMaterial,
              materials,
              required: true,
              errorText: _materialMissing ? l10n.inventoryFieldRequired : null,
            ),
            ValueListenableBuilder(
              valueListenable: _c['brand']!,
              builder: (context, _, _) => _combo(
                'brand',
                l10n.inventoryFieldBrand,
                brands,
                errorText: _spoolmanKeeps('brand', _writtenOver?.brand, l10n),
              ),
            ),
            _combo('subtype', l10n.inventoryFieldSubtype, subtypes),
            if (showMaterialNumber) ...[
              _combo(
                'materialNumber',
                l10n.inventoryFieldMaterialNumber,
                ref.watch(materialNumberOptionsProvider),
                helperText: l10n.inventoryMaterialNumberHint,
              ),
            ],
            _field(
              'labelWeight',
              l10n.inventoryFieldLabelWeight,
              number: true,
              onChanged: _followLabel,
            ),

            const SizedBox(height: DashSpace.sm),

            // --- COLOR ---
            _FormSection(label: l10n.inventorySectionColor),
            // Shown while the catalogue loads, so its arrival does not push
            // the form down under a finger.
            if (ref.watch(colorCatalogProvider).value?.isNotEmpty ?? true)
              dashPickerField(
                context,
                id: 'spool_form.color_catalog',
                label: l10n.inventoryColorCatalog,
                placeholder: l10n.inventoryColorPickTitle,
                prefixIcon: Icons.palette_outlined,
                onTap: _openColorCatalogue,
              ),
            Row(
              children: [
                Expanded(
                  child: _field('colorName', l10n.inventoryFieldColorName),
                ),
                const SizedBox(width: DashSpace.md),
                Expanded(
                  child: ValueListenableBuilder(
                    valueListenable: _c['rgba']!,
                    builder: (context, _, _) => _hexColorPickerField(l10n),
                  ),
                ),
              ],
            ),
            if (_showsGradientAndEffect(
              ref.watch(inventoryBackendProvider),
            )) ...[
              _field(
                'extraColors',
                l10n.inventoryFieldExtraColors,
                hint: l10n.inventoryExtraColorsHint,
              ),
              _effectDropdown(l10n),
            ],

            const SizedBox(height: DashSpace.sm),

            // --- ADDITIONAL ---
            _FormSection(label: l10n.inventorySectionAdditional),
            _emptySpoolField(l10n, cores),
            ValueListenableBuilder(
              valueListenable: _c['labelWeight']!,
              builder: (context, _, _) {
                final labelInt = parseUserRoundedInt(_c['labelWeight']!.text);
                return _field(
                  'remaining',
                  l10n.inventoryFieldRemainingWeight,
                  number: true,
                  onChanged: (_) => _remainingTyped = true,
                  suffixText: labelInt != null
                      ? l10n.inventoryRemainingOfLabel(labelInt)
                      : null,
                );
              },
            ),
            _field(
              'measured',
              l10n.inventoryFieldMeasuredWeight,
              number: true,
              onChanged: _applyScaleWeight,
            ),
            ValueListenableBuilder(
              valueListenable: _c['costPerKg']!,
              builder: (context, _, _) => _field(
                'costPerKg',
                l10n.inventoryFieldCostPerKg,
                number: true,
                errorText: _spoolmanKeeps(
                  'costPerKg',
                  _writtenOver?.costPerKg,
                  l10n,
                ),
              ),
            ),
            _field('category', l10n.inventoryFieldCategory),
            _field(
              'lowStock',
              l10n.inventoryFieldLowStock,
              number: true,
              hint: l10n.inventoryLowStockHint,
            ),
            _combo('location', l10n.inventoryFieldLocation, locations),
            if (_showsLastDried(ref)) _lastDriedField(l10n),
            _field('note', l10n.inventoryFieldNote, maxLines: 3),

            if (showOverrides) ..._presetOverridesSection(l10n, stored, models),

            if (showDefault)
              ListenableBuilder(
                listenable: Listenable.merge([
                  for (final key in _productKeys) _c[key]!,
                ]),
                builder: (context, _) => _ProfileDefaultRow(
                  product: _product(),
                  value: _saveAsDefault,
                  onChanged: (on) => setState(() => _saveAsDefault = on),
                  forColor: _defaultForColor,
                  onScope: (color) => setState(() => _defaultForColor = color),
                ),
              ),

            if (showSuppliers)
              _SupplierLinksSection(
                links: _links,
                onChanged: (change) => setState(() {
                  change();
                  _linksDirty = true;
                }),
              ),

            const SizedBox(height: DashSpace.xl),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving || copyPresetsPending ? null : _save,
                child: _saving || copyPresetsPending
                    ? DashSpinner(size: DashSize.d20, color: t.onAccent)
                    : Text(
                        !_isEdit && _quantity > 1
                            ? l10n.inventoryAddSpools(_quantity)
                            : l10n.inventorySave,
                      ),
              ).tagged('spool_form.save'),
            ),
          ],
        ),
      ),
    );
  }

  /// Editable combo (dropdown with filtering + custom entry) for material/brand/variant.
  /// Value held by controller — entry outside list is kept.
  Widget _combo(
    String key,
    String label,
    List<String> options, {
    bool required = false,
    String? errorText,
    String? helperText,
  }) => _spoolCombo(
    context,
    _c,
    key,
    label,
    options,
    required: required,
    errorText: errorText,
    helperText: helperText,
    onSelected: (v) {
      if (required && v != null && v.isNotEmpty) {
        setState(() => _materialMissing = false);
      }
    },
  );

  /// Empty Spool Weight field: a searchable picker from the core catalog (sets
  /// weight + id) beside an editable weight in grams. If catalog empty — weight
  /// only.
  Widget _emptySpoolField(AppLocalizations l10n, List<CoreWeightEntry> cores) {
    final t = DashTokens.of(context);
    final weightField = SizedBox(
      width: cores.isEmpty ? null : DashSize.d112,
      child: TextFormField(
        controller: _c['coreWeight'],
        style: t.body,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: dashDecoration(t, labelText: 'g'),
        onChanged: (_) => setState(() => _coreWeightCatalogId = null),
      ).tagged('spool_form.core_weight_value'),
    );
    if (cores.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: l10n.inventoryFieldEmptySpoolWeight,
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
          ),
          child: weightField,
        ),
      );
    }
    // Catalog entry referenced by an edited spool may have been removed
    // server-side since — drop the dangling id so the field shows the typed
    // weight as a manual value rather than a stale name.
    if (_coreWeightCatalogId != null &&
        !cores.any((c) => c.id == _coreWeightCatalogId)) {
      _coreWeightCatalogId = null;
    }
    final selected = cores
        .where((c) => c.id == _coreWeightCatalogId)
        .firstOrNull;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: dashPickerField(
              context,
              id: 'spool_form.core_weight',
              label: l10n.inventoryFieldEmptySpoolWeight,
              placeholder: l10n.inventoryCoreWeightSelect,
              value: selected?.name,
              onTap: () => _openCoreWeightPicker(l10n),
              // The row this sits in carries the field spacing already.
              padding: EdgeInsets.zero,
            ),
          ),
          const SizedBox(width: DashSpace.sm),
          weightField,
        ],
      ),
    );
  }

  /// Opens the searchable empty-spool (core weight) picker; on selection stores
  /// the catalog id and fills the weight box from the chosen entry.
  Future<void> _openCoreWeightPicker(AppLocalizations l10n) async {
    final picked = await dashSurfaceSheet<CoreWeightEntry>(
      context,
      builder: (_) => const _CoreWeightPicker(),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _coreWeightCatalogId = picked.id;
      _c['coreWeight']!.text = picked.weight.toString();
    });
  }

  Widget _effectDropdown(AppLocalizations l10n) {
    final t = DashTokens.of(context);
    final options = <String>{..._effectOptions, ?_effectType};
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
      child: dashCombo<String?>(
        context,
        id: _fieldTag('effect'),
        label: Text(l10n.inventoryFieldEffect),
        initialSelection: _effectType,
        textStyle: t.body,
        onSelected: (v) => setState(() => _effectType = v),
        entries: [
          DropdownMenuEntry(
            value: null,
            label: l10n.inventoryEffectNone,
            labelWidget: logTag(
              '${_fieldTag('effect')}.none',
              Text(l10n.inventoryEffectNone),
            ),
          ),
          for (final e in options)
            DropdownMenuEntry(
              value: e,
              label: e,
              labelWidget: logTag('${_fieldTag('effect')}.option', Text(e)),
            ),
        ],
      ),
    );
  }

  /// Compact quantity stepper for bulk "restock", sized to sit in the sheet
  /// header (− [n] +). Clamped to 1..[_maxQuantity]; a tooltip explains it
  /// creates N identical spools.
  Widget _quantityStepper(AppLocalizations l10n) {
    final t = DashTokens.of(context);
    return Tooltip(
      message: l10n.inventoryQuantityHint,
      child: Container(
        decoration: t.subCardBox(DashRadius.xl),
        // One id for both buttons, as it has always been logged.
        child: DashStepper(
          value: _quantity,
          min: 1,
          max: _maxQuantity,
          onChanged: (v) => setState(() => _quantity = v),
          lessTooltip: l10n.inventoryQuantityLess,
          moreTooltip: l10n.inventoryQuantityMore,
          lessId: 'spool_form.quantity_step',
          moreId: 'spool_form.quantity_step',
          compact: true,
        ),
      ),
    );
  }

  /// Slicer preset field: the print profile the spool is added with
  /// (`slicer_filament`). Tapping opens a searchable picker; the current
  /// selection (or "None") shows inline, with a clear button once set.
  Widget _slicerPresetField(AppLocalizations l10n) {
    final selected = _slicerFilamentName ?? _slicerFilament;
    return dashPickerField(
      context,
      id: 'spool_form.preset',
      label: l10n.inventoryFieldSlicerPreset,
      helperText: l10n.inventorySlicerPresetHint,
      placeholder: l10n.inventorySlicerPresetNone,
      value: selected,
      prefixIcon: Icons.tune,
      onTap: () => _openSlicerPresetPicker(l10n),
      clear: (
        id: 'spool_form.preset.clear',
        tooltip: l10n.clear,
        onPressed: () => setState(() {
          _slicerFilament = null;
          _slicerFilamentName = null;
          _slicerFromDefault = false;
          unawaited(_fillNozzleRange());
        }),
      ),
    );
  }

  /// The spool's optional nozzle range, both ends or none. The line below says
  /// the preset filled it, or why it cannot be saved.
  Widget _nozzleRangeFields(AppLocalizations l10n) {
    final t = DashTokens.of(context);
    final error = switch (_nozzleError) {
      NozzleRangeError.incomplete => l10n.inventoryNozzleIncomplete,
      NozzleRangeError.invalid => l10n.inventoryNozzleInvalid,
      null => null,
    };
    final note =
        error ??
        (_nozzleSource == NozzleRangeSource.preset
            ? l10n.inventoryNozzleFromPreset
            : null);
    Widget field(String key, String label) => Expanded(
      child: logTag(
        _fieldTag(key),
        TextField(
          controller: _c[key],
          style: t.body,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {
            _nozzleSource = NozzleRangeSource.typed;
            _nozzleError = null;
          }),
          // An empty error draws the red border; its words are the line below.
          decoration:
              dashDecoration(
                t,
                labelText: label,
                suffixText: '°C',
                errorText: error == null ? null : '',
              ).copyWith(
                errorStyle: const TextStyle(fontSize: 0, height: 0),
                // Inside an empty half-width field the label is cut at 200% text.
                floatingLabelBehavior: FloatingLabelBehavior.always,
              ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              field('nozzleMin', l10n.inventoryFieldNozzleMin),
              const SizedBox(width: DashSpace.sm),
              const Text('–'),
              const SizedBox(width: DashSpace.sm),
              field('nozzleMax', l10n.inventoryFieldNozzleMax),
            ],
          ),
          if (note != null)
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.only(top: DashSpace.xs),
                child: Text(
                  note,
                  style: t.labelSoft.copyWith(
                    color: error != null ? t.dangerInk : t.accentGreenInk,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Opens the preset picker; on selection stores id+name and, when material is
  /// still blank, seeds it from the preset's filament type (cheap auto-fill).
  Future<void> _openSlicerPresetPicker(AppLocalizations l10n) async {
    final picked = await dashSurfaceSheet<SlicerPreset>(
      context,
      builder: (_) => _SlicerPresetPicker(material: _c['material']!.text),
    );
    if (picked == null || !mounted) return;
    setState(() {
      final changed = picked.id != _slicerFilament;
      _slicerFilament = picked.id;
      _slicerFilamentName = picked.name;
      _slicerFromDefault = false;
      if (changed) unawaited(_fillNozzleRange());
      final mat = picked.filamentType?.trim();
      if (_c['material']!.text.trim().isEmpty &&
          mat != null &&
          mat.isNotEmpty) {
        _c['material']!.text = mat;
        _materialMissing = false;
      }
    });
  }

  /// Whether the per-model preset section is offered: the server has to have
  /// the routes, and a bulk "restock" has no one spool to write them to.
  bool _showsPresetOverrides(bool supported) =>
      supported && (_isEdit || _quantity == 1);

  /// Takes the editable copy from what the server holds, once.
  ///
  /// Assigned during build rather than from a listener: [rows] arrived with the
  /// watch that scheduled this build, so the frame already reflects them and a
  /// `setState` here would only ask for the same one again.
  void _seedOverrides(List<SpoolPresetOverride> rows) {
    if (_overrides != null) return;
    _overrides = {for (final row in rows) row.key: row};
    // A copy's rows are the source spool's: the new one has none on the
    // server until they are written.
    _overridesDirty = widget.copyOf != null && rows.isNotEmpty;
  }

  /// Looks the typed product up once the typing stops, as the web does. The
  /// controllers call this on every change of a product field, selection moves
  /// included, so [_lastResolvedKey] drops the ones that ask the same question.
  void _scheduleResolve() {
    if (!_startsFromDefault) return;
    // An answer for what was typed a moment ago must not land on top of what is
    // typed now, even before this lookup's own timer has fired.
    if (_inFlightKey != null && _product().matchKey != _inFlightKey) {
      _resolveEpoch++;
      _inFlightKey = null;
    }
    _resolveTimer?.cancel();
    _resolveTimer = Timer(const Duration(milliseconds: 300), _resolveDefault);
  }

  Future<void> _resolveDefault() async {
    if (!mounted || !ref.read(profileDefaultsSupportedProvider).orFalse) return;
    final product = _product();
    final key = product.matchKey;
    // Shown already, or being asked for: a second request would only drop the
    // first one's answer.
    if (key == _lastResolvedKey || key == _inFlightKey) return;
    final epoch = ++_resolveEpoch;
    _inFlightKey = key;
    final repo = ref.read(profileDefaultsRepositoryProvider);
    ResolvedProfileDefault? resolved;
    var failed = false;
    if (product.material.trim().isNotEmpty) {
      try {
        resolved = await repo.resolve(product);
      } on AppApiException {
        // Not fatal: the server lays the default on the spool at create anyway.
        failed = true;
      } on Object {
        // A bug, not a refusal: it must reach the report, but not leave the
        // product marked as being asked for.
        if (epoch == _resolveEpoch) _inFlightKey = null;
        rethrow;
      }
    }
    if (!mounted || epoch != _resolveEpoch) return;
    _inFlightKey = null;
    // What the previous product's default put in is not this product's either,
    // so a failed lookup takes it out and is asked again on the next change.
    _lastResolvedKey = failed ? null : key;
    setState(() => _applyDefault(resolved, product));
  }

  /// Puts [resolved] into the form without touching what the user chose, and
  /// takes out what the previous product's default put there.
  void _applyDefault(ResolvedProfileDefault? resolved, ProfileProduct product) {
    final rows = _overrides ??= {};
    for (final MapEntry(:key, :value) in _defaultOverrides.entries) {
      if (identical(rows[key], value)) rows.remove(key);
    }
    final filled = <String, SpoolPresetOverride>{};
    for (final row in resolved?.presets ?? const <SpoolPresetOverride>[]) {
      if (rows.containsKey(row.key) || _touchedModels.contains(row.key)) {
        continue;
      }
      rows[row.key] = row;
      filled[row.key] = row;
    }
    _defaultOverrides = filled;
    final presetBefore = _slicerFilament;
    final code = resolved?.slicerFilament ?? '';
    if (code.isNotEmpty &&
        ((_slicerFilament ?? '').isEmpty || _slicerFromDefault)) {
      _slicerFilament = code;
      _slicerFilamentName = resolved!.slicerFilamentName;
      _slicerFromDefault = true;
    } else if (code.isEmpty && _slicerFromDefault) {
      _slicerFilament = null;
      _slicerFilamentName = null;
      _slicerFromDefault = false;
    }
    if (_slicerFilament != presetBefore) unawaited(_fillNozzleRange());
    // Only what actually went into the form: a default whose preset lost to the
    // user's own pick filled nothing.
    _prefilledFrom = filled.isNotEmpty || _slicerFromDefault
        ? product.label
        : null;
  }

  /// Whether anything the default put in is still there: a preset or a row the
  /// user has since replaced or cleared no longer makes the note true.
  bool get _stillFromDefault =>
      _slicerFromDefault ||
      _defaultOverrides.entries.any(
        (e) => identical(_overrides?[e.key], e.value),
      );

  /// The write behind "Use as default", or null when it is off or cannot be
  /// made. Everything it needs is read here, before the spool's own write: a
  /// form that is gone by then has no `ref` left.
  ///
  /// The save replaces the whole default and the form has no K profile editor,
  /// so it sends back the K profiles the server holds for this exact product.
  Future<void> Function()? _defaultWriter() {
    final product = _product();
    if (!_saveAsDefault ||
        product.material.trim().isEmpty ||
        !ref.read(profileDefaultsSupportedProvider).orFalse) {
      return null;
    }
    final target = _defaultForColor && product.colorName.trim().isNotEmpty
        ? product
        : product.allColours;
    final presets =
        _overrides?.values.toList() ?? const <SpoolPresetOverride>[];
    final (preset, name) = (_slicerFilament, _slicerFilamentName);
    final repo = ref.read(profileDefaultsRepositoryProvider);
    return () async {
      final stored = (await repo.list())
          .where((d) => d.product.matchKey == target.matchKey)
          .firstOrNull;
      await repo.save(
        ProfileDefaultDraft(
          product: target,
          slicerFilament: preset,
          slicerFilamentName: name,
          presets: presets,
          kProfiles: stored?.kProfiles ?? const [],
        ),
      );
    };
  }

  /// Keeps a new spool full while the label weight is being typed.
  void _followLabel(String raw) {
    if (_isEdit || _remainingTyped) return;
    if (_c['measured']!.text.trim().isNotEmpty) return;
    _c['remaining']!.text = raw;
  }

  /// The rows the section offers: one per printer model in the fleet, plus any
  /// stored override the fleet does not account for — a model that is no longer
  /// there, and the per-nozzle rows the web spool form writes, which the app
  /// shows and carries through rather than silently replacing with its own
  /// whole-model row.
  List<SpoolPresetOverride> _overrideRows(List<String> models) {
    final fleet = [
      for (final model in models) SpoolPresetOverride(printerModel: model),
    ];
    final known = {for (final row in fleet) row.key};
    final stored = [
      for (final row in _overrides?.values ?? const <SpoolPresetOverride>[])
        if (!known.contains(row.key)) row,
    ]..sort((a, b) => a.key.compareTo(b.key));
    return [...fleet, ...stored];
  }

  /// Which slicer preset this spool uses on one printer model, when that is not
  /// the single preset it carries for the whole fleet.
  ///
  /// A read that failed leaves the rows out entirely and says so: the route
  /// replaces the whole list, so offering an edit on top of rows nobody could
  /// read is offering to delete them.
  List<Widget> _presetOverridesSection(
    AppLocalizations l10n,
    AsyncValue<List<SpoolPresetOverride>> stored,
    List<String> models,
  ) {
    final loadFailed = stored.hasError;
    // Nothing is editable until the stored rows are in hand, and not only
    // because a row would claim the spool's own preset applies when it may
    // not: a pick made first would seed the map by itself, the rows arriving
    // after would find it already seeded, and the save would replace the whole
    // list with that one pick.
    final loading = _overrides == null && !loadFailed;
    final rows = _overrideRows(models);
    if (rows.isEmpty && !loadFailed && !loading) return const [];
    return [
      const SizedBox(height: DashSpace.sm),
      _FormSection(label: l10n.inventorySectionPrinterPresets),
      InlineNote(
        l10n.inventoryPrinterPresetsHint,
        icon: Icons.info_outline,
        padding: const EdgeInsets.only(bottom: DashSpace.xs),
      ),
      if (_prefilledFrom case final product? when _stillFromDefault)
        InlineNote(
          l10n.inventoryProfileDefaultPrefilled(product),
          icon: Icons.auto_awesome,
          padding: const EdgeInsets.only(bottom: DashSpace.xs),
        ),
      if (loadFailed)
        InlineNote(l10n.inventoryPrinterPresetsLoadFailed, urgent: true)
      else if (loading)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: DashSpace.lg),
          child: DashLoading(),
        )
      else
        for (final row in rows) _presetOverrideField(l10n, row),
    ];
  }

  /// One model's row. Same chrome as [_slicerPresetField], which is the field
  /// it overrides — the model is the label, the preset is the value.
  Widget _presetOverrideField(AppLocalizations l10n, SpoolPresetOverride row) {
    final current = _overrides?[row.key];
    final chosen = current?.slicerFilamentName ?? current?.slicerFilament;
    return dashPickerField(
      context,
      id: 'spool_form.model_preset',
      label: row.nozzleDiameter.isEmpty
          ? row.printerModel
          : l10n.inventoryPrinterPresetNozzle(
              row.printerModel,
              row.nozzleDiameter,
            ),
      // No row at all is the placeholder: the spool's own preset applies. A row
      // that carries no preset is a different answer — "use none here", which
      // the server honours instead of falling back — so it is a value.
      placeholder: l10n.inventoryPrinterPresetDefault,
      value: current == null ? null : chosen ?? l10n.inventorySlicerPresetNone,
      prefixIcon: Icons.print_outlined,
      onTap: () => _pickOverridePreset(l10n, row),
      clear: (
        id: 'spool_form.model_preset.clear',
        tooltip: l10n.clear,
        onPressed: () => setState(() {
          _overrides?.remove(row.key);
          _touchedModels.add(row.key);
          _overridesDirty = true;
        }),
      ),
    );
  }

  /// Picks the preset for one model. The app writes the whole-model level
  /// (`nozzle_diameter: ""`), which the route documents for a client that wants
  /// one value to cover a model; a row that already names a nozzle keeps it.
  Future<void> _pickOverridePreset(
    AppLocalizations l10n,
    SpoolPresetOverride row,
  ) async {
    final picked = await dashSurfaceSheet<SlicerPreset>(
      context,
      builder: (_) => _SlicerPresetPicker(
        printerModel: row.printerModel,
        material: _c['material']!.text,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      (_overrides ??= {})[row.key] = row.withPreset(picked.id, picked.name);
      _touchedModels.add(row.key);
      _overridesDirty = true;
    });
  }

  /// Color field: instead of manual hex entry, opens color picker (HSV wheel + hex bar).
  /// On selection, writes hex `RRGGBBAA` to `rgba` controller (alpha preserved
  /// from previous value, default `FF`).
  Widget _hexColorPickerField(AppLocalizations l10n) {
    final t = DashTokens.of(context);
    final hex = _c['rgba']!.text.trim();
    // Unparseable reads as unset, which is what it looks like next to the
    // swatch: the swatch has nothing to show for it either.
    final color = parseSpoolColor(hex);
    return dashPickerField(
      context,
      id: 'spool_form.color',
      label: l10n.inventoryFieldColorHex,
      placeholder: l10n.inventoryColorNone,
      value: color == null ? null : hex.toUpperCase(),
      valueStyle: t.monoValue,
      leading: SpoolSwatch(
        animate: true,
        rgba: hex.isEmpty ? null : hex,
        size: DashSize.d24,
        radius: DashRadius.sm,
      ),
      trailingIcon: Icons.colorize,
      onTap: _openColorPicker,
      // The row this shares with the colour-name field carries the spacing.
      padding: EdgeInsets.zero,
    );
  }

  /// Saves the picked colour as `RRGGBBAA` into `rgba`, keeping the existing
  /// alpha byte (usually `FF`): the wheel edits RGB only, so a spool's alpha is
  /// not lost.
  Future<void> _openColorPicker() async {
    final rawCurrent = _c['rgba']!.text.trim().replaceFirst('#', '');
    final alphaHex = rawCurrent.length == 8
        ? rawCurrent.substring(6, 8).toUpperCase()
        : 'FF';
    final picked = await _pickSpoolColor(
      context,
      id: 'spool_color',
      current: _c['rgba']!.text,
    );
    if (picked != null && mounted) {
      setState(() {
        _c['rgba']!.text = picked.hex + alphaHex;
      });
    }
  }

  Widget _field(
    String key,
    String label, {
    bool number = false,
    String? hint,
    String? suffixText,
    int maxLines = 1,
    ValueChanged<String>? onChanged,
    String? errorText,
  }) => _spoolTextField(
    context,
    _c,
    key,
    label,
    number: number,
    hint: hint,
    suffixText: suffixText,
    maxLines: maxLines,
    onChanged: onChanged,
    errorText: errorText,
  );

  Widget _lastDriedField(AppLocalizations l10n) {
    final t = DashTokens.of(context);
    final at = _lastDried;
    return logTag(
      'spool_form.last_dried',
      Padding(
        padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
        child: TextFormField(
          // The text is not a controller's: a new key is what makes it re-read
          // [at] after a pick, Now or clear.
          key: ValueKey(at),
          initialValue: at == null
              ? ''
              : DateTimeFormats.of(context).dateTime(at),
          readOnly: true,
          style: t.body,
          onTap: _pickLastDried,
          decoration: dashDecoration(
            t,
            labelText: l10n.inventoryLastDried,
            helperText: l10n.inventoryLastDriedHelp,
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (at != null)
                  IconButton(
                    icon: const Icon(Icons.close, size: DashIcon.md),
                    tooltip: l10n.clear,
                    onPressed: () => setState(() {
                      _lastDried = null;
                      _lastDriedTouched = true;
                    }),
                  ).tagged('spool_form.last_dried_clear'),
                TextButton(
                  onPressed: () => setState(() {
                    _lastDried = clock.now();
                    _lastDriedTouched = true;
                  }),
                  child: Text(l10n.inventoryLastDriedNow),
                ).tagged('spool_form.last_dried_now'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The Spoolman routes take neither field (`SpoolmanInventoryCreate` and
  /// `…Update`), and a save would say it stored them. Hidden too until the
  /// server has said which backend it runs.
  static bool _showsGradientAndEffect(AsyncValue<InventoryBackend> backend) =>
      backend.value == InventoryBackend.native;

  /// Spoolman can change a spool's brand and price but not empty them (probed:
  /// the route keeps the old value on null and on an empty string), so a field
  /// that held one there must not be saved blank - the save would claim a
  /// removal that never happens.
  String? _spoolmanKeeps(String key, Object? stored, AppLocalizations l10n) =>
      stored != null &&
          _c[key]!.text.trim().isEmpty &&
          ref.read(inventoryBackendProvider).value == InventoryBackend.spoolman
      ? l10n.inventorySpoolmanCannotClear
      : null;
}

/// `coreWeight` → `core_weight`: log identifiers are lowercase with
/// underscores, while the controller keys are camelCase. The replacement
/// callback lowercases each capital and puts an underscore in front of it.
///
/// [area] is the sheet the control lives on — the per-spool form or the
/// mass-edit sheet, which name their fields identically.
String _fieldTag(String key, {String area = 'spool_form'}) =>
    '$area.${key.replaceAllMapped(RegExp(r'[A-Z]'), (m) => '_${m[0]!.toLowerCase()}')}';

/// A text field of the spool form or the mass-edit sheet, which name theirs
/// identically; [area] is the sheet, for the diagnostic id.
///
/// [min] and [max] bound a numeric field the server validates: typing outside
/// the range has to say so here, because silently clamping it would apply a
/// value the user never chose - across the whole selection, on the mass edit.
Widget _spoolTextField(
  BuildContext context,
  Map<String, TextEditingController> controllers,
  String key,
  String label, {
  String area = 'spool_form',
  bool number = false,
  String? hint,
  String? suffixText,
  int maxLines = 1,
  ValueChanged<String>? onChanged,
  int? min,
  int? max,
  String? errorText,
}) {
  final l10n = AppLocalizations.of(context);
  final t = DashTokens.of(context);
  return logTag(
    _fieldTag(key, area: area),
    Padding(
      padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
      child: TextFormField(
        controller: controllers[key],
        style: t.body,
        keyboardType: number
            ? const TextInputType.numberWithOptions(decimal: true)
            : (maxLines > 1 ? TextInputType.multiline : TextInputType.text),
        maxLines: maxLines,
        textCapitalization: number
            ? TextCapitalization.none
            : TextCapitalization.sentences,
        onChanged: onChanged,
        decoration: dashDecoration(
          t,
          labelText: label,
          hintText: hint,
          suffixText: suffixText,
          errorText: errorText,
        ),
        validator: (v) {
          final text = (v ?? '').trim();
          if (!number || text.isEmpty) return null;
          final value = parseUserDecimal(text);
          if (value == null) return l10n.inventoryFieldInvalidNumber;
          if (min != null && max != null && (value < min || value > max)) {
            return l10n.inventoryFieldRange(min, max);
          }
          // Every numeric field has a floor. `cost_per_kg` is `ge=0`
          // server-side and a negative one 422s a whole selection;
          // `core_weight` has no such guard and stores the negative, which
          // then poisons every remaining-weight sum built on it.
          if (value < 0) return l10n.inventoryFieldNegative;
          return null;
        },
      ),
    ),
  );
}

/// An editable combo: pick from what the shelf already uses, or type a new
/// value. [required] only marks the label; the caller owns the check.
Widget _spoolCombo(
  BuildContext context,
  Map<String, TextEditingController> controllers,
  String key,
  String label,
  List<String> options, {
  String area = 'spool_form',
  bool required = false,
  String? errorText,
  String? helperText,
  ValueChanged<String?>? onSelected,
}) {
  final tag = _fieldTag(key, area: area);
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
    child: dashCombo<String>(
      context,
      id: tag,
      controller: controllers[key],
      label: Text(required ? '$label *' : label),
      errorText: errorText,
      helperText: helperText,
      filterable: true,
      textStyle: DashTokens.of(context).body,
      onSelected: onSelected,
      entries: [
        // `logTagMaterial` keeps the pick out of the identifier: on the
        // material combo it rides in `mat`, and a brand or variant is not a
        // known material, so it falls back to the bare id.
        for (final o in options)
          DropdownMenuEntry(
            value: o,
            label: o,
            labelWidget: logTagMaterial('$tag.option', o, Text(o)),
          ),
      ],
    ),
  );
}

/// An integer-typed field, parsed with the same tolerance as its validator:
/// every numeric field on both sheets is validated as a decimal, so a decimal
/// has to round here rather than come out null — see [parseUserRoundedInt].
int? _intField(Map<String, TextEditingController> c, String key) =>
    parseUserRoundedInt(c[key]!.text);

/// Searchable slicer-filament preset picker (bottom sheet). Reuses the slice
/// modal's [slicerPresetsProvider] (unified local/cloud/standard tiers). Returns
/// the chosen [SlicerPreset] via `Navigator.pop`, or null on dismiss. Degrades
/// with a clear message when slicing is disabled or presets are unavailable.
class _SlicerPresetPicker extends ConsumerStatefulWidget {
  const _SlicerPresetPicker({this.printerModel, this.material});

  /// The printer model the preset is being chosen for, when the picker was
  /// opened from a per-model row. Null from the spool's own preset field —
  /// that one is not about any particular printer.
  final String? printerModel;

  /// What the spool is made of, as the form has it. Empty while the material
  /// field is still blank, which is the normal case on a new spool.
  final String? material;

  @override
  ConsumerState<_SlicerPresetPicker> createState() =>
      _SlicerPresetPickerState();
}

class _SlicerPresetPickerState extends ConsumerState<_SlicerPresetPicker> {
  String _query = '';

  /// Both filters start on: the caller only passes a value it is sure of, and
  /// the list they narrow runs to hundreds of entries. Off is one tap away,
  /// which is what makes hiding anything at all defensible.
  bool _byModel = true;
  bool _byMaterial = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final async = ref.watch(slicerPresetsProvider);
    final model = widget.printerModel?.trim() ?? '';
    final material = widget.material?.trim() ?? '';
    // Without the registry the model filter classifies nothing and hides
    // nothing, so the chip stays honest while it loads.
    final registry = ref.watch(printerModelRegistryProvider).value ?? const {};

    return DraggableSheetSurface(
      builder: (context, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DashSpace.gutter,
              0,
              DashSpace.gutter,
              DashSpace.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.inventoryFieldSlicerPreset, style: t.display),
                const SizedBox(height: DashSpace.sm),
                DashSearchField(
                  id: 'spool_form.preset_search',
                  autofocus: true,
                  hintText: l10n.inventorySlicerPresetSearch,
                  onChanged: (v) => setState(() => _query = v),
                ),
                if (model.isNotEmpty || material.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: DashSpace.sm),
                    child: Wrap(
                      spacing: DashSpace.sm,
                      runSpacing: DashSpace.sm,
                      children: [
                        // No avatar: the app's chips say "on" with the
                        // theme's checkmark, and an icon sits in exactly that
                        // slot — a filter that looked unlike every other
                        // filter in the app.
                        if (model.isNotEmpty)
                          FilterChip(
                            label: Text(model),
                            selected: _byModel,
                            onSelected: (v) => setState(() => _byModel = v),
                          ).tagged('spool_form.preset_filter_model'),
                        if (material.isNotEmpty)
                          FilterChip(
                            label: Text(material),
                            selected: _byMaterial,
                            onSelected: (v) => setState(() => _byMaterial = v),
                          ).tagged('spool_form.preset_filter_material'),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: async.when(
              loading: () => const DashLoading(),
              error: (_, _) => _message(
                context,
                controller,
                l10n.inventorySlicerPresetUnavailable,
              ),
              data: (presets) {
                final items = filterFilamentPresets(
                  presets.filaments,
                  query: _query,
                  printerModel: _byModel ? model : null,
                  printerModels: registry,
                  material: _byMaterial ? material : null,
                );
                if (items.isEmpty) {
                  return _message(
                    context,
                    controller,
                    presets.filaments.isEmpty
                        ? l10n.inventorySlicerPresetUnavailable
                        : l10n.inventoryNoMatches,
                  );
                }
                // The rows are `ListTile`s and the sheet's surface is a
                // painted `DecoratedBox`, which would swallow their ink: a
                // tile paints its splash on the nearest Material ancestor,
                // and without one here the framework says so on every build.
                return Material(
                  type: MaterialType.transparency,
                  child: ListView.builder(
                    controller: controller,
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final p = items[i];
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.tune),
                        title: Text(
                          p.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          p.filamentType == null || p.filamentType!.isEmpty
                              ? p.source
                              : '${p.filamentType} · ${p.source}',
                        ),
                        onTap: () => Navigator.of(context).pop(p),
                      ).tagged('spool_form.preset_option');
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Empty/error placeholder that stays scrollable so the sheet's drag-to-resize
  /// keeps working even with no list to scroll.
  Widget _message(
    BuildContext context,
    ScrollController controller,
    String text,
  ) {
    return ListView(
      controller: controller,
      children: [
        Padding(
          padding: const EdgeInsets.all(DashSpace.xxl),
          child: Center(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Searchable empty-spool (core weight) picker (bottom sheet). Lists the
/// server core-weight catalog from [coreWeightsProvider]; returns the chosen
/// [CoreWeightEntry] via `Navigator.pop`, or null on dismiss.
class _CoreWeightPicker extends ConsumerStatefulWidget {
  const _CoreWeightPicker();

  @override
  ConsumerState<_CoreWeightPicker> createState() => _CoreWeightPickerState();
}

class _CoreWeightPickerState extends ConsumerState<_CoreWeightPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final cores = ref.watch(coreWeightsProvider).value ?? const [];
    final q = _query.trim().toLowerCase();
    final items = [
      for (final c in cores)
        if (q.isEmpty ||
            c.name.toLowerCase().contains(q) ||
            c.weight.toString().contains(q))
          c,
    ];

    return DraggableSheetSurface(
      builder: (context, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              DashSpace.gutter,
              0,
              DashSpace.gutter,
              DashSpace.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.inventoryFieldEmptySpoolWeight, style: t.display),
                const SizedBox(height: DashSpace.sm),
                DashSearchField(
                  id: 'spool_form.core_search',
                  autofocus: true,
                  hintText: l10n.inventoryCoreWeightSearch,
                  onChanged: (v) => setState(() => _query = v),
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? ListView(
                    controller: controller,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(DashSpace.xxl),
                        child: Center(
                          child: Text(
                            l10n.inventoryNoMatches,
                            textAlign: TextAlign.center,
                            style: t.bodyPlain.copyWith(color: t.textTertiary),
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    controller: controller,
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final c = items[i];
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.donut_large),
                        title: Text(
                          c.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text('${c.weight} g'),
                        onTap: () => Navigator.of(context).pop(c),
                      ).tagged('spool_form.core_option');
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _FormSection extends StatelessWidget {
  const _FormSection({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.sm, bottom: DashSpace.xs),
      child: SectionLabel(label),
    );
  }
}

/// The colour wheel both spool forms open, starting from [current] (or white).
/// RGB only; `null` when cancelled. [id] names the two buttons
/// (`<id>.cancel` / `<id>.confirm`) — each form keeps its own, since the ids are
/// wire values in the diagnostic log.
Future<Color?> _pickSpoolColor(
  BuildContext context, {
  required String id,
  required String current,
}) async {
  final l10n = AppLocalizations.of(context);
  var picked = parseSpoolColor(current) ?? const Color(0xFFFFFFFF);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      insetPadding: spoolColourDialogInset,
      title: Text(l10n.inventoryColorPickTitle),
      contentPadding: const EdgeInsets.symmetric(vertical: DashSpace.lg),
      content: SingleChildScrollView(
        child: SpoolColourWheel(color: picked, onChanged: (c) => picked = c),
      ),
      actions: [
        logTag(
          '$id.cancel',
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
        ),
        logTag(
          '$id.confirm',
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.inventoryColorSelect),
          ),
        ),
      ],
    ),
  );
  return confirmed == true ? picked : null;
}
