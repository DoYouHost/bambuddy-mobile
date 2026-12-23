part of 'inventory_screen.dart';

/// Spool label printing, mirroring bambuddy's web label modal.
///
/// Two steps, because six template cards plus a spool list don't fit one phone
/// sheet: pick spools here, then pick the label stock in [_TemplateSheet]. The
/// server renders the PDF; [Printing] hands it to the platform print dialog
/// (which also offers "Save as PDF") or to the share sheet.
class _LabelSheet extends ConsumerStatefulWidget {
  const _LabelSheet({required this.spools, required this.initialSelected});

  /// Spools the sheet may choose from — the screen's current filter result, so
  /// the sheet stays consistent with what the user sees behind it.
  final List<Spool> spools;

  /// Ids checked on open. Selection mode passes the picked spools; the app
  /// bar's "print for all" passes every visible id.
  final Set<int> initialSelected;

  @override
  ConsumerState<_LabelSheet> createState() => _LabelSheetState();
}

enum _LabelSort { id, color }

class _LabelSheetState extends ConsumerState<_LabelSheet> {
  late final Set<int> _selected = {...widget.initialSelected};
  String _query = '';
  String? _material;
  var _sort = _LabelSort.id;
  bool _busy = false;

  /// From the tap on Print until its sheets are done: between them, while a
  /// gate settles, the button is live and would start a second round.
  bool _picking = false;

  @override
  void initState() {
    super.initState();
    // Follows a print server that got a new address; the row below reads the
    // result through the provider whenever it lands.
    unawaited(ref.read(labelPrinterUrlProvider.notifier).refresh());
  }

  /// Spools in print order. The backend prints labels in the order it receives
  /// ids, so sorting here is what makes "by colour" reach the sheet.
  List<Spool> get _sorted {
    final list = [...widget.spools];
    if (_sort == _LabelSort.color) {
      list.sort((a, b) {
        final ka = spoolColorSortKey(parseSpoolColor(a.rgba));
        final kb = spoolColorSortKey(parseSpoolColor(b.rgba));
        final byBucket = ka.bucket.compareTo(kb.bucket);
        if (byBucket != 0) return byBucket;
        final byPos = ka.pos.compareTo(kb.pos);
        // Stable tiebreak on id so equal colours print deterministically.
        return byPos != 0 ? byPos : a.id.compareTo(b.id);
      });
    } else {
      list.sort((a, b) => a.id.compareTo(b.id));
    }
    return list;
  }

  List<Spool> get _visible {
    final q = _query.trim().toLowerCase();
    return [
      for (final s in _sorted)
        if (_material == null || s.material.toUpperCase() == _material)
          if (q.isEmpty || _labelSearchText(s).contains(q)) s,
    ];
  }

  /// Material chips come from the full pool, not the visible slice, so they
  /// don't disappear as the search narrows.
  List<String> get _materials {
    final set = <String>{
      for (final s in widget.spools)
        if (s.material.trim().isNotEmpty) s.material.toUpperCase(),
    };
    final list = set.toList()..sort();
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final visible = _visible;
    // Held for the whole flow, so the sheets that follow open knowing it.
    ref.watch(serverLabelPrinterProvider);
    final allVisibleChecked =
        visible.isNotEmpty && visible.every((s) => _selected.contains(s.id));

    return DraggableSheetSurface(
      initialSize: 0.85,
      minSize: 0.5,
      builder: (context, controller) {
        final header = Padding(
          padding: const EdgeInsets.fromLTRB(
            DashSpace.gutter,
            0,
            DashSpace.gutter,
            DashSpace.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BesideOrBelow(
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.print_outlined,
                      size: DashIcon.md,
                      color: t.accentGreenInk,
                    ),
                    const SizedBox(width: DashSpace.sm),
                    Flexible(
                      child: Text(l10n.inventoryLabelsTitle, style: t.display),
                    ),
                  ],
                ),
                control: Text(
                  l10n.inventorySelectedCount(_selected.length),
                  style: t.monoLabel.legible,
                ),
              ),
              const SizedBox(height: DashSpace.md),
              DashSearchField(
                id: 'spool_labels.search',
                hintText: l10n.inventoryLabelsSearchHint,
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: DashSpace.md),
              if (_materials.length > 1) ...[
                _ChipRow(
                  id: 'spool_labels.material',
                  label: l10n.inventoryLabelsMaterial,
                  options: {
                    null: l10n.inventoryLabelsAllMaterials,
                    for (final m in _materials) m: m,
                  },
                  value: _material,
                  onChanged: (v) => setState(() => _material = v),
                ),
                const SizedBox(height: DashSpace.sm),
              ],
              _ChipRow(
                id: 'spool_labels.sort',
                label: l10n.inventoryLabelsSort,
                options: {
                  _LabelSort.id: l10n.inventoryLabelsSortById,
                  _LabelSort.color: l10n.inventoryLabelsSortByColor,
                },
                value: _sort,
                onChanged: (v) => setState(() => _sort = v),
              ),
              const SizedBox(height: DashSpace.md),
              BesideOrBelow(
                label: Text(
                  l10n.inventoryLabelsPickSpools,
                  style: t.labelSoft.legible.copyWith(color: t.textSecondary),
                ),
                control: Row(
                  children: [
                    Expanded(
                      child: _TextAction(
                        label: allVisibleChecked
                            ? l10n.inventoryLabelsDeselectVisible
                            : l10n.inventoryLabelsSelectVisible,
                        onPressed: visible.isEmpty
                            ? null
                            : () => setState(() {
                                final ids = visible.map((s) => s.id);
                                if (allVisibleChecked) {
                                  _selected.removeAll(ids);
                                } else {
                                  _selected.addAll(ids);
                                }
                              }),
                      ),
                    ),
                    const SizedBox(width: DashSpace.md),
                    Expanded(
                      child: _TextAction(
                        label: l10n.inventoryLabelsClearAll,
                        muted: true,
                        onPressed: _selected.isEmpty
                            ? null
                            : () => setState(_selected.clear),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
        final emptyNote = Center(
          child: Padding(
            padding: const EdgeInsets.all(DashSpace.xl),
            child: Text(
              l10n.inventoryLabelsNoMatches,
              textAlign: TextAlign.center,
              style: t.bodyPlain.copyWith(color: t.textTertiary),
            ),
          ),
        );
        Widget row(BuildContext context, int i) {
          final spool = visible[i];
          return _LabelSpoolRow(
            spool: spool,
            checked: _selected.contains(spool.id),
            onTap: () => setState(() {
              if (!_selected.remove(spool.id)) {
                _selected.add(spool.id);
              }
            }),
          );
        }

        // At large text the filters alone fill the sheet, so header and list
        // scroll as one; otherwise the filters stay put above the list.
        final scrollTogether = dashLargeText(context);
        return Column(
          children: [
            Expanded(
              child: scrollTogether
                  ? CustomScrollView(
                      controller: controller,
                      slivers: [
                        SliverToBoxAdapter(child: header),
                        if (visible.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: emptyNote,
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: DashSpace.sm,
                            ),
                            sliver: SliverList.builder(
                              itemCount: visible.length,
                              itemBuilder: row,
                            ),
                          ),
                      ],
                    )
                  : Column(
                      children: [
                        header,
                        Expanded(
                          child: visible.isEmpty
                              ? emptyNote
                              : ListView.builder(
                                  controller: controller,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: DashSpace.sm,
                                  ),
                                  itemCount: visible.length,
                                  itemBuilder: row,
                                ),
                        ),
                      ],
                    ),
            ),
            _LabelFooter(
              busy: _busy,
              count: _selected.length,
              onPrint: _selected.isEmpty || _busy ? null : _print,
            ),
          ],
        );
      },
    );
  }

  Future<void> _print() async {
    if (_picking) return;
    _picking = true;
    try {
      await _pickTemplate();
    } finally {
      _picking = false;
    }
  }

  /// Step 2: pick the label stock, then render and hand off the PDF.
  Future<void> _pickTemplate() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);

    if (_selected.length > maxSpoolLabelsPerRequest) {
      messenger.snack(l10n.inventoryLabelsTooMany(maxSpoolLabelsPerRequest));
      return;
    }

    // Answered before the list opens, so the roll does not drop in under a
    // finger. Best effort, like the read itself.
    setState(() => _busy = true);
    await ref
        .read(serverLabelFlagsProvider.future)
        .catchError((Object _) => const <String, dynamic>{});
    if (!mounted) return;
    setState(() => _busy = false);
    final stock = await dashSurfaceSheet<LabelStock>(
      context,
      builder: (_) => const _TemplateSheet(),
    );
    if (stock == null || !mounted) return;
    final template = stock.template;

    // Step 3, sheet stock only: which slot of a part-used sheet to start at.
    // Asked after the stock is picked rather than before it, so a roll template
    // — where the server refuses anything but 1 — never sees the question.
    final startingPosition = await _pickStartingPosition(stock);
    if (startingPosition == null || !mounted) return;

    // Settled before the options sheet opens, not after it closes: the sheet
    // offers PNG and the lines only to a server that has them, and a gate that
    // answered in between would resolve the destination differently from what
    // the user was shown. The three request extras mean nothing to an older
    // server, which drops them and answers a PDF with the default lines.
    final providers = ProviderScope.containerOf(context, listen: false);
    final canChoose = await settledGate(
      providers,
      labelFieldsProvider,
    ).catchError((Object _) => false);
    if (!mounted) return;

    // Step 4: what goes on the label and where the file goes. Closed without
    // "Print" cancels, like the steps before it.
    final choice = await dashSurfaceSheet<_LabelChoice>(
      context,
      builder: (_) => _LabelOptionsSheet(
        stock: stock,
        labelCount: _selected.length,
        startingPosition: startingPosition,
      ),
    );
    if (choice == null || !mounted) return;
    final destination = choice.destination;

    final prefs = ref.read(labelPrintPrefsProvider);
    final png = canChoose && prefs.format == SpoolLabelFormat.png;
    final chosenFields = prefs.fieldsFor(template);
    // Read while the sheet is certainly still there: the hand-off below runs
    // after it has been popped, and a `ref` is not usable once it is gone.
    final labelPrinter = ref.read(labelPrinterRepositoryProvider);

    // Keep the sorted order — that's what makes "by colour" flow into an
    // Avery sheet instead of being re-sorted by id server-side.
    final ids = [
      for (final s in _sorted)
        if (_selected.contains(s.id)) s.id,
    ];

    setState(() => _busy = true);
    try {
      if (destination == LabelDestination.serverPrinter) {
        final printer = ref.read(serverLabelPrinterRepositoryProvider);
        final job = await ref
            .read(inventoryRepositoryProvider)
            .printLabels(
              SpoolLabelRequest(
                spoolIds: ids,
                template: template,
                roll: choice.roll,
                // Lines the sheet could not show are not sent.
                fields: canChoose ? chosenFields : null,
              ),
            );
        if (mounted) Navigator.of(context).pop();
        await reportLabelJob(
          printer: printer,
          job: job,
          messenger: messenger,
          l10n: l10n,
        );
        return;
      }
      final file = await ref
          .read(inventoryRepositoryProvider)
          .renderLabels(
            SpoolLabelRequest(
              spoolIds: ids,
              template: template,
              roll: choice.roll,
              layout: stock.layout,
              monochrome: prefs.monochrome,
              startingPosition: startingPosition,
              // Only what differs from the server's own default goes out.
              fields:
                  canChoose &&
                      !setEquals(chosenFields, SpoolLabelField.defaults)
                  ? chosenFields
                  : null,
              format: png ? SpoolLabelFormat.png : SpoolLabelFormat.pdf,
              dpi: prefs.dpi,
            ),
          );
      if (!mounted) return;
      Navigator.of(context).pop();
      final kind = SpoolLabelFile.of(file) ?? SpoolLabelFile.pdf;
      final filename = 'bambuddy-labels-${template.wire}.${kind.extension}';
      switch (destination) {
        case LabelDestination.labelPrinter:
          await _printOnLabelPrinter(
            labelPrinter!,
            file,
            filename,
            prefs,
            messenger,
            l10n,
          );
        case LabelDestination.share when kind == SpoolLabelFile.pdf:
          await Printing.sharePdf(bytes: file, filename: filename);
        case LabelDestination.share || LabelDestination.save:
          await _handOff(file, filename, kind, destination, messenger, l10n);
        // Handled above: nothing is rendered for it here.
        case LabelDestination.serverPrinter:
          break;
        case LabelDestination.system:
          await Printing.layoutPdf(
            onLayout: (_) => file,
            name: filename,
            // Label stock is a fixed physical size — reflowing it to the
            // printer's page would defeat the whole point of the template.
            dynamicLayout: false,
          );
      }
    } on AppApiException catch (e) {
      if (mounted) setState(() => _busy = false);
      // A refused server print says why in its own words.
      final detail = destination == LabelDestination.serverPrinter
          ? serverSaid(e)
          : null;
      // A server print was asked for: its refusal is said even if the sheet
      // is gone, as its outcome would be.
      final tells = destination == LabelDestination.serverPrinter
          ? messenger.mounted
          : mounted;
      showApiFailure(
        tells ? messenger : null,
        e,
        l10n,
        action: 'labels.print',
        message: detail == null ? null : l10n.labelJobError(detail),
      );
    } catch (e) {
      if (mounted) setState(() => _busy = false);
      // The device (disk full, no write access, no print or share service), not
      // a bug: say so, on the screen behind, since the sheet may be closed
      // already. Anything else reaches the bug report.
      if (e is! FileSystemException && e is! PlatformException) rethrow;
      messenger.snack(l10n.inventoryLabelsFailed);
    }
  }

  /// Gives a PNG, a ZIP or a PDF to the share sheet or a "Save as…" dialog.
  /// Both take a file, so the bytes go to the cache first.
  Future<void> _handOff(
    Uint8List bytes,
    String filename,
    SpoolLabelFile kind,
    LabelDestination destination,
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
  ) async {
    final dir = await getTemporaryDirectory();
    final file = await File('${dir.path}/$filename').writeAsBytes(bytes);
    if (destination == LabelDestination.share) {
      // Not deleted here: the sheet closes before the receiving app reads it.
      await shareDownloadedFile(file, mimeType: kind.mimeType);
      return;
    }
    final saved = await saveDownloadedFile(
      file,
      fileName: filename,
      mimeType: kind.mimeType,
    );
    await discardCacheCopy(file);
    switch (saved.outcome) {
      case DeviceFileOutcome.done:
        messenger.snack(l10n.labelSaved);
      case DeviceFileOutcome.failed:
        messenger.snack(l10n.inventoryLabelsFailed);
      case DeviceFileOutcome.cancelled:
        break;
    }
  }

  /// Sends the PDF to the label print server. Runs after the sheet is closed,
  /// so every outcome is a snack on the screen behind it.
  Future<void> _printOnLabelPrinter(
    LabelPrinterRepository printer,
    Uint8List pdf,
    String filename,
    LabelPrintPrefs prefs,
    ScaffoldMessengerState messenger,
    AppLocalizations l10n,
  ) async {
    try {
      await printer.printPdf(
        pdf,
        filename: filename,
        copies: prefs.copies,
        cutAtEnd: prefs.cutAtEnd,
        cutEvery: prefs.cutEvery,
      );
      messenger.snack(l10n.labelPrinterSent);
    } on ApiException catch (e) {
      // The server's own sentence says which file was refused and why.
      final detail = e.detail;
      messenger.snack(
        e.statusCode == 400 && detail != null
            ? l10n.labelPrinterRefused(detail)
            : l10n.labelPrinterFailed,
      );
    } on NetworkException {
      messenger.snack(l10n.labelPrinterUnreachable);
    } on AppApiException catch (e) {
      // The sheet is gone, so [_print] would drop this one for want of a
      // mounted screen: say it here, on the messenger captured before the pop.
      showApiFailure(messenger, e, l10n, action: 'labels.print');
    }
  }

  /// Where on the sheet the first label goes, or null when the question was
  /// dismissed — which cancels the print rather than defaulting to 1, since a
  /// swipe-away is how someone backs out of the flow.
  ///
  /// Answers 1 without asking for a roll template, and for a server that would
  /// take the field and print from 1 anyway: an older `LabelRequest` ignores
  /// unknown keys, and a picker that quietly wastes a sheet of Avery stock is
  /// worse than one that never appears.
  Future<int?> _pickStartingPosition(LabelStock stock) async {
    if (stock.capacity == null) return 1;
    if (!mounted) return null;
    final providers = ProviderScope.containerOf(context, listen: false);
    final supported = await settledGate(
      providers,
      labelStartingPositionProvider,
    ).catchError((Object _) => false);
    if (!supported) return 1;
    if (!mounted) return null;
    return dashSurfaceSheet<int>(
      context,
      builder: (_) => _StartingPositionSheet(stock: stock),
    );
  }
}

/// Haystack the label search matches against.
String _labelSearchText(Spool s) => [
  s.colorName,
  s.material,
  s.subtype,
  s.brand,
  '#${s.id}',
].whereType<String>().join(' ').toLowerCase();

/// One checkable spool row in the label sheet.
class _LabelSpoolRow extends StatelessWidget {
  const _LabelSpoolRow({
    required this.spool,
    required this.checked,
    required this.onTap,
  });

  final Spool spool;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final name = [
      spool.colorName ??
          [spool.material, spool.subtype].whereType<String>().join(' '),
      if (spool.brand != null) spool.brand,
    ].whereType<String>().join(' · ');

    return InkWell(
      borderRadius: BorderRadius.circular(DashRadius.md),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(DashSpace.sm),
            child: Row(
              children: [
                Icon(
                  checked ? Icons.check_box : Icons.check_box_outline_blank,
                  size: DashIcon.md,
                  color: checked ? t.accentGreenInk : t.textTertiary,
                ),
                const SizedBox(width: DashSpace.md),
                SpoolSwatch(
                  rgba: spool.rgba,
                  size: DashSize.d20,
                  radius: DashRadius.sm,
                ),
                const SizedBox(width: DashSpace.md),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.body,
                  ),
                ),
                const SizedBox(width: DashSpace.sm),
                Text('#${spool.id}', style: t.monoMicro.legible),
              ],
            ),
          ),
        ),
      ),
    ).tagged('labels.spool');
  }
}

/// Pinned bottom of the label sheet: the primary action.
class _LabelFooter extends StatelessWidget {
  const _LabelFooter({
    required this.busy,
    required this.count,
    required this.onPrint,
  });

  final bool busy;
  final int count;
  final VoidCallback? onPrint;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        DashSpace.gutter,
        DashSpace.sm,
        DashSpace.gutter,
        DashSpace.lg,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: t.subCardBorder)),
      ),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: onPrint,
          icon: busy
              ? DashSpinner(color: t.onAccent)
              : const Icon(Icons.print_outlined, size: DashIcon.md),
          label: Text('${l10n.inventoryLabelsPrint} ($count)'),
        ).tagged('labels.print'),
      ),
    );
  }
}

/// Step 2 of label printing: the label stocks the server can render, grouped by
/// what they are printed on.
class _TemplateSheet extends ConsumerWidget {
  const _TemplateSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    // The listing is what settles whether the server has custom sheets at all,
    // so it is asked for whatever the gate says; a failure only leaves the
    // saved ones out.
    final saved = ref.watch(labelTemplatesProvider).value ?? const [];
    final custom = ref.watch(labelTemplatesSupportedProvider).orFalse;
    // Watched here, not in the list's builder.
    final hasRoll = ref.watch(serverLabelPrinterProvider) != null;
    final canManage = ref.watch(
      permissionProvider(Permissions.inventoryUpdate),
    );

    final newStock = ref.watch(labelStock141Provider).orFalse;

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: DashSpace.lg, bottom: DashSpace.md),
      child: Semantics(header: true, child: Text(text, style: t.bodyBold)),
    );
    Widget card(SpoolLabelTemplate template, String title, String hint) =>
        _StockCard(
          id: 'labels.template',
          title: title,
          hint: hint,
          onTap: () => Navigator.of(context).pop(LabelStock(template)),
        );

    return DraggableSheetSurface(
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(
          DashSpace.gutter,
          0,
          DashSpace.gutter,
          DashSpace.xl,
        ),
        children: [
          Text(l10n.inventoryLabelsPickTemplate, style: t.titleLg),
          heading(l10n.labelGroupPrinter),
          // A server with a label printer of its own knows the roll format,
          // set up or not: it also renders to a file.
          if (hasRoll)
            _StockCard(
              id: 'labels.roll',
              title: l10n.labelRollTemplate,
              hint: l10n.labelRollTemplateHint,
              onTap: () => Navigator.of(
                context,
              ).pop(const LabelStock(SpoolLabelTemplate.roll)),
            ),
          card(
            SpoolLabelTemplate.box62x29,
            l10n.inventoryLabelsBox62,
            l10n.inventoryLabelsBox62Hint,
          ),
          card(
            SpoolLabelTemplate.box40x30,
            l10n.inventoryLabelsBox40,
            l10n.inventoryLabelsBox40Hint,
          ),
          if (newStock) ...[
            card(
              SpoolLabelTemplate.dymo99012,
              l10n.inventoryLabelsDymo99012,
              l10n.inventoryLabelsDymoHint,
            ),
            card(
              SpoolLabelTemplate.dymo11352,
              l10n.inventoryLabelsDymo11352,
              l10n.inventoryLabelsDymoHint,
            ),
          ],
          heading(l10n.labelGroupSheet),
          card(
            SpoolLabelTemplate.averyL7160,
            l10n.inventoryLabelsAveryL7160,
            l10n.inventoryLabelsAveryL7160Hint,
          ),
          card(
            SpoolLabelTemplate.avery5160,
            l10n.inventoryLabelsAvery5160,
            l10n.inventoryLabelsAvery5160Hint,
          ),
          if (custom) ...[
            for (final template in saved)
              _StockCard(
                id: 'labels.saved_template',
                title: template.name,
                hint: _sheetSummary(l10n, template.layout),
                onTap: () => Navigator.of(context).pop(
                  LabelStock(
                    SpoolLabelTemplate.custom,
                    layout: template.layout,
                  ),
                ),
                trailing: canManage
                    ? IconButton(
                        tooltip: l10n.labelSheetEdit,
                        icon: const Icon(
                          Icons.edit_outlined,
                          size: DashIcon.md,
                        ),
                        onPressed: () =>
                            _openCustomForm(context, ref, existing: template),
                      ).tagged('labels.edit_template')
                    : null,
              ),
            _StockCard(
              id: 'labels.custom_sheet',
              title: l10n.labelSheetCustom,
              hint: l10n.labelSheetCustomHint,
              onTap: () => _openCustomForm(context, ref),
            ),
          ],
          heading(l10n.labelGroupAms),
          card(
            SpoolLabelTemplate.amsHolderSmall,
            l10n.inventoryLabelsAmsSmall,
            l10n.inventoryLabelsAmsSmallHint,
          ),
          card(
            SpoolLabelTemplate.amsHolderLarge,
            l10n.inventoryLabelsAmsLarge,
            l10n.inventoryLabelsAmsLargeHint,
          ),
        ],
      ),
    );
  }

  /// The form, opened over this sheet: empty for a one-off sheet, on [existing]
  /// to edit a saved one. A one-off sheet that is used is remembered for the
  /// next time; either way the form hands up the stock to print on.
  Future<void> _openCustomForm(
    BuildContext context,
    WidgetRef ref, {
    SavedLabelTemplate? existing,
  }) async {
    final prefs = ref.read(labelPrintPrefsProvider);
    // The last sheet may come from a newer server, with a page this one refuses.
    var last = prefs.customLayout;
    if (last?.page == LabelPageSize.photo4x6 &&
        !ref.read(labelStock141Provider).orFalse) {
      last = null;
    }
    final stock = await dashSurfaceSheet<LabelStock>(
      context,
      builder: (_) => _CustomSheetForm(
        initial: existing?.layout ?? last ?? SheetLayout.starting,
        existing: existing,
      ),
    );
    if (stock == null || !context.mounted) return;
    if (existing == null) {
      // Read again: the form was open for a while, and a stale copy would
      // write back what it had changed meanwhile.
      await ref
          .read(labelPrintPrefsProvider.notifier)
          .set(
            ref
                .read(labelPrintPrefsProvider)
                .copyWith(customLayout: stock.layout),
          );
    }
    if (context.mounted) Navigator.of(context).pop(stock);
  }
}

/// One tappable stock card: a name and one line under it.
class _StockCard extends StatelessWidget {
  const _StockCard({
    required this.id,
    required this.title,
    required this.hint,
    required this.onTap,
    this.trailing,
  });

  /// The diagnostic id: the three kinds of card must not report as one.
  final String id;
  final String title;
  final String hint;
  final VoidCallback onTap;

  /// Beside the name, for the one action that is not "print on this".
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: DashSpace.md),
      child: Material(
        color: t.subCard,
        borderRadius: BorderRadius.circular(DashRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(DashRadius.lg),
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(DashSpace.lg),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(DashRadius.lg),
              border: Border.all(color: t.subCardBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: t.titleSm),
                      const SizedBox(height: DashSpace.xs),
                      Text(hint, style: t.labelSoft.legible),
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
        ).tagged(id),
      ),
    );
  }
}

/// Step 3 of label printing, for sheet stock only: which slot the first label
/// goes in.
///
/// Drawn as the sheet itself rather than asked as a number, because that is the
/// thing the user is looking at — a page with the first few labels already
/// peeled off — and counting slots on paper is easier than counting them in
/// your head. The slots keep the proportions of the stock they stand for, which
/// is what tells the two Avery sheets apart at a glance. Tapping one prints,
/// the same way tapping a stock card in [_TemplateSheet] does.
class _StartingPositionSheet extends StatelessWidget {
  const _StartingPositionSheet({required this.stock});

  final LabelStock stock;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final layout = stock.sheet!;

    return DraggableSheetSurface(
      builder: (context, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(
          DashSpace.gutter,
          0,
          DashSpace.gutter,
          DashSpace.xl,
        ),
        children: [
          Text(l10n.inventoryLabelsStartTitle, style: t.titleLg),
          const SizedBox(height: DashSpace.sm),
          Text(l10n.inventoryLabelsStartHint, style: t.labelSoft.legible),
          const SizedBox(height: DashSpace.lg),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: layout.columns * layout.rows,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: layout.columns,
              mainAxisSpacing: DashSpace.sm,
              crossAxisSpacing: DashSpace.sm,
              childAspectRatio: layout.widthMm / layout.heightMm,
            ),
            itemBuilder: (context, i) => _StartingPositionSlot(
              position: i + 1,
              onTap: () => Navigator.of(context).pop(i + 1),
            ),
          ),
        ],
      ),
    );
  }
}

/// One slot of the sheet in [_StartingPositionSheet].
class _StartingPositionSlot extends StatelessWidget {
  const _StartingPositionSlot({required this.position, required this.onTap});

  final int position;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: l10n.inventoryLabelsStartSlot(position),
      child: Material(
        color: t.subCard,
        borderRadius: BorderRadius.circular(DashRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(DashRadius.md),
          onTap: onTap,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(DashRadius.md),
              border: Border.all(color: t.subCardBorder),
            ),
            // A custom grid may be twenty columns wide, which leaves a slot
            // narrower than its number.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text('$position', style: t.monoLabel.legible),
            ),
          ),
        ).tagged('labels.start_position'),
      ),
    );
  }
}

/// Single-choice select (material filter, sort mode, output format, ...).
class _ChipRow<T> extends StatelessWidget {
  const _ChipRow({
    required this.id,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String id;
  final String label;
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return dashCombo<T>(
      context,
      id: id,
      label: Text(label),
      textStyle: t.body,
      initialSelection: value,
      onSelected: (v) => onChanged(v as T),
      entries: [
        for (final e in options.entries)
          DropdownMenuEntry(
            value: e.key,
            label: e.value,
            // The menu opens in a route of its own, so the field's tag does
            // not reach its rows.
            labelWidget: logTag('$id.option', Text(e.value)),
          ),
      ],
    );
  }
}

/// Inline text button used for the sheet's select/clear links.
class _TextAction extends StatelessWidget {
  const _TextAction({
    required this.label,
    required this.onPressed,
    this.muted = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    // A TextButton: unavailable, it is a disabled node for a screen reader and
    // draws Material's disabled colour (which has no contrast minimum), and it
    // is a 48 dp target.
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: muted ? t.textSecondary : t.accentGreenInk,
        minimumSize: const Size(0, kMinInteractiveDimension),
        padding: const EdgeInsets.symmetric(horizontal: DashSpace.sm),
        textStyle: t.micro.legible,
      ),
      child: Text(label),
    ).tagged('labels.text_action');
  }
}

/// Checkbox row with an optional secondary hint line.
class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.id,
    required this.value,
    required this.onChanged,
    required this.label,
    this.hint,
  });

  /// The diagnostic id: a shared row must not name itself, or every use of it
  /// reports under one name.
  final String id;
  final bool value;

  /// Null shows the box as it is and takes no tap.
  final ValueChanged<bool>? onChanged;
  final String label;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(DashRadius.md),
      onTap: switch (onChanged) {
        final change? => () => change(!value),
        null => null,
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  value ? Icons.check_box : Icons.check_box_outline_blank,
                  size: DashIcon.md,
                  color: value && onChanged != null
                      ? t.accentGreenInk
                      : t.textTertiary,
                ),
                const SizedBox(width: DashSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: t.body),
                      if (hint != null) Text(hint!, style: t.microSoft.legible),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).tagged(id);
  }
}

extension on TextStyle {
  /// The shared micro/label tokens are 11–12 px, too small to read on a phone
  /// in the print sheets; floor them at 13.
  TextStyle get legible =>
      (fontSize ?? 0) < 13 ? copyWith(fontSize: DashFontSize.body) : this;
}
