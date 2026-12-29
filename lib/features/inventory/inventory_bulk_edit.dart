part of 'inventory_screen.dart';

/// Mass edit of the selected spools: one partial patch applied to all of them.
///
/// Every field starts blank and a blank field is left alone — there is
/// deliberately no way to *clear* a value across a selection, so a mis-tap
/// cannot blank a note or a location on twenty spools. Clearing stays in the
/// per-spool form, where it is one spool at a time. The web client made the
/// same call on issue #1795, and the two clients agreeing matters more here
/// than either shape on its own.
///
/// Pops with the [BulkOutcome] on success and stays open on a refusal, so the
/// typed values survive a retry.
class _BulkEditSheet extends ConsumerStatefulWidget {
  const _BulkEditSheet({required this.spoolIds});

  final Set<int> spoolIds;

  @override
  ConsumerState<_BulkEditSheet> createState() => _BulkEditSheetState();
}

/// The per-spool low-stock override the server accepts (`ge=1, le=99` on
/// `SpoolUpdate`); anything else fails the whole batch with a 422.
const _lowStockMin = 1;
const _lowStockMax = 99;

class _BulkEditSheetState extends ConsumerState<_BulkEditSheet> {
  final _formKey = GlobalKey<FormState>();

  /// One controller per editable field. Keys match [SpoolBulkPatch]'s fields,
  /// not the wire names — [_patch] does that translation.
  final _c = <String, TextEditingController>{
    for (final key in [
      'material',
      'brand',
      'subtype',
      'materialNumber',
      'colorName',
      'rgba',
      'labelWeight',
      'coreWeight',
      'costPerKg',
      'category',
      'lowStock',
      'location',
      'note',
    ])
      key: TextEditingController(),
  };

  String? _slicerFilament;
  String? _slicerFilamentName;

  /// Suppliers to add to every selected spool — never a replacement of their
  /// lists, see [InventoryNotifier.bulkUpdateSpools].
  final _links = <_LinkDraft>[];

  /// Whether the last build showed the supplier section. Drafts it no longer
  /// shows (a reload lost a spool's list) must not be sent unseen.
  bool _suppliersShown = false;
  bool _saving = false;

  int get _count => widget.spoolIds.length;

  /// Native backend only, and only where the server stores the number; the
  /// patch drops it otherwise so a field that was never shown cannot be sent.
  bool _showsMaterialNumber = false;

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    for (final link in _links) {
      link.dispose();
    }
    super.dispose();
  }

  String? _trim(String key) => trimmedOrNull(_c[key]!.text);

  int? _int(String key) => _intField(_c, key);

  /// Whether anything has been typed or picked at all — including a number
  /// that does not parse.
  ///
  /// This, and not "the patch is non-empty", is what enables Apply: a typo in a
  /// numeric field produces no patch entry, and gating on the patch would leave
  /// the button dead with nothing on screen saying why. Enabled, the tap runs
  /// the validator and the field explains itself.
  bool get _hasInput =>
      _slicerFilament != null ||
      (_suppliersShown && _links.isNotEmpty) ||
      _c.values.any((c) => c.text.trim().isNotEmpty);

  SpoolBulkPatch _patch() => SpoolBulkPatch(
    material: _trim('material'),
    brand: _trim('brand'),
    subtype: _trim('subtype'),
    materialNumber: _showsMaterialNumber ? _trim('materialNumber') : null,
    colorName: _trim('colorName'),
    rgba: normalizeRgba(_c['rgba']!.text),
    labelWeight: _int('labelWeight'),
    coreWeight: _int('coreWeight'),
    costPerKg: parseUserDecimal(_c['costPerKg']!.text),
    category: _trim('category'),
    // The range is enforced by the field's validator, which runs before
    // this is ever built; the clamp is the backstop that keeps a 422 out
    // of a batch of 500 spools if that ever stops being true.
    lowStockThresholdPct: _int('lowStock')?.clamp(_lowStockMin, _lowStockMax),
    storageLocation: _trim('location'),
    slicerFilament: _slicerFilament,
    slicerFilamentName: _slicerFilamentName,
    note: _trim('note'),
  );

  Future<void> _apply() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    // Validation before the confirmation, or a typo in a number would be
    // dropped from the patch and the tally would still report success.
    if (!_formKey.currentState!.validate()) return;
    final patch = _patch();
    final links = [
      if (_suppliersShown)
        for (final link in _links) link.toLink(),
    ];
    if (patch.isEmpty && links.isEmpty) return;

    final confirmed = await confirmDialog(
      context,
      id: 'bulk_edit.apply',
      title: l10n.inventoryBulkEditConfirmTitle(_count),
      message: [
        if (!patch.isEmpty) l10n.inventoryBulkEditConfirmBody(patch.fieldCount),
        if (links.isNotEmpty) l10n.inventoryBulkEditConfirmSuppliers,
      ].join(' '),
      confirmLabel: l10n.inventoryApply,
    );
    if (!confirmed || !mounted) return;

    setState(() => _saving = true);
    try {
      final outcome = await ref
          .read(inventoryProvider.notifier)
          .bulkUpdateSpools(widget.spoolIds, patch, addSuppliers: links);
      if (mounted) closeOwnRoute(context, outcome);
      if (messenger.mounted) {
        messenger.snack(_InventoryScreenState._bulkTally(l10n, outcome));
      }
    } on AppApiException catch (e) {
      if (mounted) setState(() => _saving = false);
      showApiFailure(
        mounted ? messenger : null,
        e,
        l10n,
        action: 'bulk_edit.apply',
        // A 404 here is the server saying it has no bulk-update route at all
        // (it predates 0.2.5b1), which a bare "error 404" would not explain.
        // A server that offers suppliers is far newer than
        // that route, so with suppliers in the edit a 404 is a replace that
        // found no such spool or supplier.
        message: e.statusCode == 404 && links.isEmpty
            ? l10n.inventoryBulkEditUnsupported
            : null,
      );
    } catch (_) {
      // A bug, not a refusal: lower the flag and let it reach the bug report.
      if (mounted) setState(() => _saving = false);
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final native =
        ref.watch(inventoryBackendProvider).value == InventoryBackend.native;
    // Every selected spool has to have brought its list along: the write
    // merges into it, and a spool without one cannot be merged into.
    final spools = ref.watch(inventoryProvider).value?.spools ?? const [];
    final listed = {
      for (final s in spools)
        if (s.suppliers != null) s.id,
    };
    final showSuppliers =
        ref.watch(suppliersSupportedProvider).orFalse &&
        widget.spoolIds.every(listed.contains);
    _suppliersShown = showSuppliers;
    _showsMaterialNumber =
        native && ref.watch(materialNumberSupportedProvider).orFalse;

    return DraggableSheetSurface(
      initialSize: 0.9,
      minSize: 0.5,
      builder: (context, controller) => Form(
        key: _formKey,
        child: ListView(
          controller: controller,
          padding: EdgeInsets.fromLTRB(
            DashSpace.gutter,
            0,
            DashSpace.gutter,
            DashSpace.xl + bottomInset,
          ),
          children: [
            Text(l10n.inventoryBulkEditTitle(_count), style: t.display),
            const SizedBox(height: DashSpace.xs),
            Text(l10n.inventoryBulkEditHint, style: t.bodySoft),
            const SizedBox(height: DashSpace.md),

            _FormSection(label: l10n.inventorySectionFilament),
            _presetField(l10n),
            _combo(
              'material',
              l10n.inventoryFieldMaterial,
              ref.watch(materialOptionsProvider),
            ),
            _combo(
              'brand',
              l10n.inventoryFieldBrand,
              ref.watch(brandOptionsProvider),
            ),
            _combo(
              'subtype',
              l10n.inventoryFieldSubtype,
              ref.watch(subtypeOptionsProvider),
            ),
            if (_showsMaterialNumber)
              _combo(
                'materialNumber',
                l10n.inventoryFieldMaterialNumber,
                ref.watch(materialNumberOptionsProvider),
              ),
            _field('labelWeight', l10n.inventoryFieldLabelWeight, number: true),

            const SizedBox(height: DashSpace.sm),
            _FormSection(label: l10n.inventorySectionColor),
            _field('colorName', l10n.inventoryFieldColorName),
            ValueListenableBuilder(
              valueListenable: _c['rgba']!,
              builder: (context, _, _) => _colorField(l10n),
            ),

            const SizedBox(height: DashSpace.sm),
            _FormSection(label: l10n.inventorySectionAdditional),
            _field(
              'coreWeight',
              l10n.inventoryFieldEmptySpoolWeight,
              number: true,
            ),
            _field('costPerKg', l10n.inventoryFieldCostPerKg, number: true),
            // Category and the low-stock override are native-only columns:
            // on Spoolman the patch drops them, so offering the fields would
            // promise "1 field will be overwritten" and then change nothing.
            if (native) ...[
              _field('category', l10n.inventoryFieldCategory),
              _field(
                'lowStock',
                l10n.inventoryFieldLowStock,
                number: true,
                hint: l10n.inventoryLowStockHint,
                min: _lowStockMin,
                max: _lowStockMax,
              ),
            ],
            _combo(
              'location',
              l10n.inventoryFieldLocation,
              ref.watch(locationOptionsProvider),
            ),
            _field('note', l10n.inventoryFieldNote, maxLines: 3),

            if (showSuppliers)
              _SupplierLinksSection(
                links: _links,
                bulk: true,
                hint: l10n.inventoryBulkSupplierLinksHint,
                onChanged: setState,
              ),

            const SizedBox(height: DashSpace.xl),
            _applyButton(t, l10n),
          ],
        ),
      ),
    );
  }

  /// Apply stays disabled until something is actually filled in — the route
  /// refuses an empty patch, and a button that fires a 400 is worse than a
  /// button that does nothing yet. See [_hasInput] for why the gate is "any
  /// input" rather than "a patch would come out of it".
  Widget _applyButton(DashTokens t, AppLocalizations l10n) => ListenableBuilder(
    // One listenable for all twelve fields, so typing anywhere re-evaluates
    // the button without a setState on every keystroke.
    listenable: Listenable.merge(_c.values.toList()),
    builder: (context, _) => SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: _saving || !_hasInput ? null : _apply,
        child: _saving
            ? DashSpinner(size: DashSize.d20, color: t.onAccent)
            : Text(l10n.inventoryBulkEditApply(_count)),
      ).tagged('bulk_edit.apply'),
    ),
  );

  Widget _combo(String key, String label, List<String> options) =>
      _spoolCombo(context, _c, key, label, options, area: 'bulk_edit');

  Widget _field(
    String key,
    String label, {
    bool number = false,
    String? hint,
    int maxLines = 1,
    int? min,
    int? max,
  }) => _spoolTextField(
    context,
    _c,
    key,
    label,
    area: 'bulk_edit',
    number: number,
    hint: hint,
    maxLines: maxLines,
    min: min,
    max: max,
  );

  /// Slicer preset for the whole selection. Clearing it means "leave every
  /// spool's preset as it is" — it does not unset the preset server-side.
  Widget _presetField(AppLocalizations l10n) {
    final selected = _slicerFilamentName ?? _slicerFilament;
    return dashPickerField(
      context,
      id: 'bulk_edit.preset',
      label: l10n.inventoryFieldSlicerPreset,
      placeholder: l10n.inventoryBulkEditUnchanged,
      value: selected,
      prefixIcon: Icons.tune,
      onTap: () async {
        final picked = await dashSurfaceSheet<SlicerPreset>(
          context,
          // No material to narrow by: the selection can hold several, and a
          // filter taken from one of them would hide the rest.
          builder: (_) => const _SlicerPresetPicker(),
        );
        if (picked == null || !mounted) return;
        setState(() {
          _slicerFilament = picked.id;
          _slicerFilamentName = picked.name;
        });
      },
      clear: (
        id: 'bulk_edit.preset.clear',
        tooltip: l10n.clear,
        onPressed: () => setState(() {
          _slicerFilament = null;
          _slicerFilamentName = null;
        }),
      ),
    );
  }

  /// Colour for the whole selection, picked rather than typed, so the hex that
  /// reaches the patch is always the 8-char form the server accepts — one bad
  /// hex would fail the entire batch with a 422.
  Widget _colorField(AppLocalizations l10n) {
    final t = DashTokens.of(context);
    final hex = _c['rgba']!.text.trim();
    return dashPickerField(
      context,
      id: 'bulk_edit.color',
      label: l10n.inventoryFieldColorHex,
      placeholder: l10n.inventoryBulkEditUnchanged,
      value: hex.isEmpty ? null : hex.toUpperCase(),
      valueStyle: t.monoValue,
      leading: SpoolSwatch(
        rgba: hex.isEmpty ? null : hex,
        size: DashSize.d24,
        radius: DashRadius.sm,
      ),
      trailingIcon: Icons.colorize,
      onTap: _pickColor,
      clear: (
        id: 'bulk_edit.color.clear',
        tooltip: l10n.clear,
        onPressed: () => _c['rgba']!.clear(),
      ),
    );
  }

  Future<void> _pickColor() async {
    final picked = await _pickSpoolColor(
      context,
      id: 'bulk_edit_color',
      current: _c['rgba']!.text,
    );
    // Alpha is not editable here and every selected spool keeps its own, so the
    // patch always carries the opaque form.
    if (picked != null && mounted) {
      _c['rgba']!.text = '${picked.hex}FF';
    }
  }
}
