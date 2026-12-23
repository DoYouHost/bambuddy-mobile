part of 'inventory_screen.dart';

/// Step 4 of label printing: what goes on the label and where the file goes.
///
/// Every control writes straight to [labelPrintPrefsProvider], so the sheet
/// opens next time as it was left; "Print" closes it with the destination it
/// showed, so what the caller does is what the user saw. The chosen lines are
/// kept per [template] — a small label has room for less than
/// a large one.
class _LabelOptionsSheet extends ConsumerStatefulWidget {
  const _LabelOptionsSheet({
    required this.stock,
    required this.labelCount,
    required this.startingPosition,
  });

  final LabelStock stock;

  /// How many labels will print, and from which slot: what decides whether a
  /// PNG of the sheets is within the server's cap.
  final int labelCount;
  final int startingPosition;

  @override
  ConsumerState<_LabelOptionsSheet> createState() => _LabelOptionsState();
}

/// What "Print" closes the options with: where the labels go, and the tape and
/// length shown, for the roll format.
typedef _LabelChoice = ({LabelDestination destination, RollSpec? roll});

class _LabelOptionsState extends ConsumerState<_LabelOptionsSheet> {
  final _length = TextEditingController();

  /// "More options" is open. Held here: a choice made inside it can add or drop
  /// rows above it, which builds the tile anew.
  bool _more = false;

  @override
  void initState() {
    super.initState();
    _length.text = rollLengthText(
      ref.read(labelPrintPrefsProvider).rollLength ?? rollDefaultLengthMm,
    );
  }

  @override
  void dispose() {
    _length.dispose();
    super.dispose();
  }

  LabelStock get stock => widget.stock;
  SpoolLabelTemplate get template => stock.template;
  int get labelCount => widget.labelCount;
  int get startingPosition => widget.startingPosition;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final prefs = ref.watch(labelPrintPrefsProvider);
    // An older server answers a PDF with the default lines whatever it was
    // asked, so what it cannot do is not offered.
    final canChoose = ref.watch(labelFieldsProvider).orFalse;
    final printerSet = ref.watch(labelPrinterUrlProvider) != null;
    final png = canChoose && prefs.format == SpoolLabelFormat.png;
    // Unknown while `/info` is out, and then not "fits": the default stays the
    // print dialog until the printer has said which stock it holds.
    final printerFits =
        ref.watch(labelPrinterInfoProvider).value?.takes(template) ?? false;
    final overCap = png
        ? pngSheetOverCap(
            stock,
            labels: labelCount,
            startingPosition: startingPosition,
            dpi: prefs.dpi,
          )
        : null;
    final isRoll = template == SpoolLabelTemplate.roll;
    final server = ref.watch(serverLabelPrinterProvider);
    final printsOnServer =
        (server?.configured ?? false) &&
        ref.watch(permissionProvider(Permissions.inventoryUpdate));
    final serverOffered = isRoll && printsOnServer;
    final destination = prefs.resolveDestination(
      printerSet: printerSet,
      printerFits: printerFits,
      png: png,
      serverOffered: serverOffered,
      serverConfigured: printsOnServer,
    );
    final onServer = destination == LabelDestination.serverPrinter;
    // Chosen on a newer server than this one: not carried over.
    final chosenTape =
        prefs.rollTape == labelTapeSince141 &&
            !ref.watch(labelStock141Provider).orFalse
        ? null
        : prefs.rollTape;
    final tape = rollTapeFor(chosenTape, server);
    final roll = isRoll ? RollSpec.from(tape, _length.text) : null;
    final held = LabelTape.of(server?.tape);
    final wrongTape = onServer && held != null && held.id != tape;
    final cap = onServer && roll != null
        ? printCapProblem(labelCount, roll.lengthMm)
        : null;
    void update(LabelPrintPrefs next) =>
        ref.read(labelPrintPrefsProvider.notifier).set(next);

    final fields = prefs.fieldsFor(template);
    void toggle(SpoolLabelField field, bool on) => update(
      prefs.copyWith(
        fields: {
          ...prefs.fields,
          template: on ? {...fields, field} : ({...fields}..remove(field)),
        },
      ),
    );

    // Two columns in the web picker's order, an odd one out sits left; one
    // where a half-width column would split a word.
    const all = SpoolLabelField.values;
    final half = (all.length / 2).ceil();

    return DraggableSheetSurface(
      initialSize: 0.85,
      minSize: 0.5,
      builder: (context, controller) => Column(
        children: [
          Expanded(
            child: ListView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(
                DashSpace.gutter,
                0,
                DashSpace.gutter,
                DashSpace.md,
              ),
              children: [
                Text(l10n.labelOptionsTitle, style: t.titleLg),
                if (isRoll) ...[
                  const SizedBox(height: DashSpace.lg),
                  RollFields(
                    area: 'label_options',
                    tape: tape,
                    length: _length,
                    onTape: (v) => update(prefs.copyWith(rollTape: v)),
                    onLength: (text) {
                      // Kept once it is a length the server takes.
                      final value = parseRollLength(text);
                      setState(() {});
                      if (value != null) {
                        update(prefs.copyWith(rollLength: value));
                      }
                    },
                  ),
                ],
                const SizedBox(height: DashSpace.md),
                _ChipRow(
                  id: 'label_options.destination',
                  label: l10n.labelSendToTitle,
                  options: {
                    // With the server's printer chosen the format picker is
                    // hidden, so a PNG choice must not hide these.
                    if (serverOffered)
                      LabelDestination.serverPrinter:
                          l10n.labelSendServerPrinter,
                    if ((!png || onServer) && printerSet)
                      LabelDestination.labelPrinter: l10n.labelSendPrinter,
                    if (!png || onServer)
                      LabelDestination.system: l10n.labelSendSystem,
                    LabelDestination.share: l10n.labelSendShare,
                    LabelDestination.save: l10n.labelSendSave,
                  },
                  value: destination,
                  onChanged: (v) => update(
                    prefs.copyWith(
                      destination: v,
                      // Neither takes a PNG.
                      format:
                          v == LabelDestination.system ||
                              v == LabelDestination.labelPrinter
                          ? SpoolLabelFormat.pdf
                          : null,
                    ),
                  ),
                ),
                if (onServer)
                  _serverNote(context, switch (cap) {
                    PrintCapProblem.tooMany => l10n.labelServerPrintTooMany(
                      maxServerPrintLabels,
                    ),
                    PrintCapProblem.tooLong =>
                      (LabelTape.of(tape)!.isDieCut
                          ? l10n.labelServerPrintTooLongFixed
                          : l10n.labelServerPrintTooLong)(
                        (labelCount * roll!.lengthMm).ceil(),
                        maxServerPrintTapeMm,
                      ),
                    null when wrongTape => l10n.labelServerPrintWrongTape(
                      held.label,
                    ),
                    null => l10n.labelServerPrintNote,
                  }, blocked: cap != null || wrongTape)
                else if (!isRoll && printsOnServer)
                  _serverNote(context, l10n.labelServerPrintRollOnly),
                if (!png && !printerSet && !onServer) ...[
                  // Who may set up the server's printer is offered that first.
                  if (server != null &&
                      !server.configured &&
                      ref.watch(serverSettingsLockProvider).value ==
                          ServerSettingsLock.none)
                    const _SetUpPrinterRow.server(),
                  const _SetUpPrinterRow(),
                ],
                if (overCap != null)
                  Padding(
                    padding: const EdgeInsets.only(top: DashSpace.xs),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        l10n.labelPngTooLarge(
                          overCap.maxPages,
                          prefs.dpi,
                          overCap.pages,
                        ),
                        style: t.microSoft.legible.copyWith(color: t.dangerInk),
                      ),
                    ),
                  ),
                if (destination == LabelDestination.labelPrinter)
                  ..._copies(context, l10n, prefs, update),
                // Everything a first print does not need.
                if (canChoose || !onServer)
                  ExpansionTile(
                    title: Text(l10n.labelMoreOptions, style: t.bodyBold),
                    tilePadding: EdgeInsets.zero,
                    initiallyExpanded: _more,
                    onExpansionChanged: (open) => _more = open,
                    expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                    shape: const Border(),
                    collapsedShape: const Border(),
                    children: [
                      if (canChoose) ...[
                        const SizedBox(height: DashSpace.lg),
                        OverflowBar(
                          alignment: MainAxisAlignment.spaceBetween,
                          overflowAlignment: OverflowBarAlignment.end,
                          children: [
                            Text(l10n.labelFieldsTitle, style: t.bodyBold),
                            _TextAction(
                              label: l10n.labelFieldsReset,
                              onPressed:
                                  setEquals(fields, SpoolLabelField.defaults)
                                  ? null
                                  : () => update(
                                      prefs.copyWith(
                                        fields: {...prefs.fields}
                                          ..remove(template),
                                      ),
                                    ),
                            ),
                          ],
                        ),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            // What a half-width column leaves beside the checkbox.
                            final two = _wordsFit(
                              context,
                              [for (final f in all) _labelFieldName(l10n, f)],
                              t.body,
                              constraints.maxWidth / 2 -
                                  DashIcon.md -
                                  DashSpace.md,
                            );
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (final column
                                    in two
                                        ? [
                                            all.sublist(0, half),
                                            all.sublist(half),
                                          ]
                                        : [all])
                                  Expanded(
                                    child: Column(
                                      children: [
                                        for (final field in column)
                                          _CheckRow(
                                            id: 'label_options.field',
                                            value: fields.contains(field),
                                            onChanged: (on) =>
                                                toggle(field, on),
                                            label: _labelFieldName(l10n, field),
                                          ),
                                      ],
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ],
                      // The server's printer is black and white, and says so above.
                      if (!onServer)
                        _CheckRow(
                          id: 'label_options.monochrome',
                          value: prefs.monochrome,
                          onChanged: (v) =>
                              update(prefs.copyWith(monochrome: v)),
                          label: l10n.inventoryLabelsMonochrome,
                          hint: l10n.inventoryLabelsMonochromeHint,
                        ),
                      const SizedBox(height: DashSpace.md),
                      // The server renders what it prints: no file to choose.
                      if (canChoose && !onServer) ...[
                        _ChipRow(
                          id: 'label_options.format',
                          label: l10n.labelFormatTitle,
                          options: const {
                            SpoolLabelFormat.pdf: 'PDF',
                            SpoolLabelFormat.png: 'PNG',
                          },
                          value: prefs.format,
                          onChanged: (v) => update(prefs.copyWith(format: v)),
                        ),
                        if (png) ...[
                          const SizedBox(height: DashSpace.sm),
                          _ChipRow(
                            id: 'label_options.dpi',
                            label: l10n.labelDpiTitle,
                            options: {
                              for (final d in spoolLabelDpiChoices) d: '$d dpi',
                            },
                            value: prefs.dpi,
                            onChanged: (v) => update(prefs.copyWith(dpi: v)),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: DashSpace.xs),
                            child: Text(
                              l10n.labelFormatPngHint,
                              style: t.microSoft.legible,
                            ),
                          ),
                        ],
                        const SizedBox(height: DashSpace.md),
                      ],
                      if (destination == LabelDestination.labelPrinter)
                        ..._cutOptions(context, l10n, prefs, update),
                    ],
                  ).tagged('label_options.more'),
              ],
            ),
          ),
          Container(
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
                onPressed:
                    overCap != null ||
                        (isRoll && roll == null) ||
                        cap != null ||
                        wrongTape
                    ? null
                    : () => Navigator.of(
                        context,
                      ).pop((destination: destination, roll: roll)),
                icon: Icon(switch (destination) {
                  LabelDestination.system ||
                  LabelDestination.labelPrinter ||
                  LabelDestination.serverPrinter => Icons.print_outlined,
                  LabelDestination.share => Icons.ios_share,
                  LabelDestination.save => Icons.save_alt,
                }, size: DashIcon.md),
                label: Text(l10n.inventoryLabelsPrint),
              ).tagged('label_options.print'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _serverNote(
    BuildContext context,
    String text, {
    bool blocked = false,
  }) {
    final t = DashTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.xs),
      child: Semantics(
        liveRegion: blocked,
        child: Text(
          text,
          style: blocked
              ? t.microSoft.legible.copyWith(color: t.dangerInk)
              : t.microSoft.legible,
        ),
      ),
    );
  }

  /// The print server's own copy count.
  List<Widget> _copies(
    BuildContext context,
    AppLocalizations l10n,
    LabelPrintPrefs prefs,
    ValueChanged<LabelPrintPrefs> update,
  ) {
    final t = DashTokens.of(context);
    return [
      const SizedBox(height: DashSpace.md),
      Row(
        children: [
          Expanded(child: Text(l10n.labelPrinterCopies, style: t.body)),
          DashStepper(
            value: prefs.copies,
            min: 1,
            max: labelPrinterMaxCopies,
            onChanged: (v) => update(prefs.copyWith(copies: v)),
            lessTooltip: l10n.copiesLess,
            moreTooltip: l10n.copiesMore,
            lessId: 'label_options.copies_down',
            moreId: 'label_options.copies_up',
          ),
        ],
      ),
    ];
  }

  /// Where the print server's cutter fires.
  List<Widget> _cutOptions(
    BuildContext context,
    AppLocalizations l10n,
    LabelPrintPrefs prefs,
    ValueChanged<LabelPrintPrefs> update,
  ) {
    final t = DashTokens.of(context);
    return [
      _CheckRow(
        id: 'label_options.cut_at_end',
        value: prefs.cutAtEnd,
        onChanged: (v) => update(prefs.copyWith(cutAtEnd: v)),
        label: l10n.labelPrinterCutAtEnd,
      ),
      Row(
        children: [
          Expanded(child: Text(l10n.labelPrinterCutEvery, style: t.body)),
          DashStepper(
            value: prefs.cutEvery,
            min: 0,
            max: maxSpoolLabelsPerRequest,
            onChanged: (v) => update(prefs.copyWith(cutEvery: v)),
            lessTooltip: l10n.labelCutEveryLess,
            moreTooltip: l10n.labelCutEveryMore,
            lessId: 'label_options.cut_every_down',
            moreId: 'label_options.cut_every_up',
          ),
        ],
      ),
      Padding(
        padding: const EdgeInsets.only(top: DashSpace.xs),
        child: Text(l10n.labelPrinterCutEveryHint, style: t.microSoft.legible),
      ),
    ];
  }
}

/// Shown while no printer is set up, so the option is discoverable by someone
/// who never opens the settings: the server's printer, or the LAN one.
class _SetUpPrinterRow extends StatelessWidget {
  const _SetUpPrinterRow() : server = false;
  const _SetUpPrinterRow.server() : server = true;

  final bool server;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(DashRadius.md),
      onTap: () => context.push(
        server ? '/settings/server-label-printer' : '/settings/label-printer',
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
        child: Row(
          children: [
            Icon(Icons.label_outline, size: DashIcon.md, color: t.textTertiary),
            const SizedBox(width: DashSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    server
                        ? l10n.labelServerPrinterSetUp
                        : l10n.labelPrinterSetUp,
                    style: t.body,
                  ),
                  Text(
                    server
                        ? l10n.serverLabelPrinterSubtitle
                        : l10n.labelPrinterSetUpHint,
                    style: t.microSoft.legible,
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: DashIcon.md, color: t.textTertiary),
          ],
        ),
      ),
    ).tagged(
      server
          ? 'labels.set_up_server_label_printer'
          : 'labels.set_up_label_printer',
    );
  }
}

String _labelFieldName(AppLocalizations l10n, SpoolLabelField field) =>
    switch (field) {
      SpoolLabelField.brand => l10n.labelFieldBrand,
      SpoolLabelField.material => l10n.labelFieldMaterial,
      SpoolLabelField.hex => l10n.labelFieldHex,
      SpoolLabelField.name => l10n.labelFieldName,
      SpoolLabelField.location => l10n.labelFieldLocation,
      SpoolLabelField.materialNumber => l10n.labelFieldMaterialNumber,
      SpoolLabelField.temps => l10n.labelFieldTemps,
      SpoolLabelField.weight => l10n.labelFieldWeight,
      SpoolLabelField.note => l10n.labelFieldNote,
      SpoolLabelField.added => l10n.labelFieldAdded,
      SpoolLabelField.qr => l10n.labelFieldQr,
      SpoolLabelField.spoolId => l10n.labelFieldSpoolId,
    };

/// Whether every word of [labels] fits [width] on one line: a wrapped label
/// then breaks between words, never inside one.
bool _wordsFit(
  BuildContext context,
  Iterable<String> labels,
  TextStyle style,
  double width,
) {
  final base = DefaultTextStyle.of(context).style.merge(style);
  return labels
      .expand((label) => label.split(RegExp(r'\s+')))
      .every((word) => textWidth(context, word, base) <= width);
}
