part of 'printer_card.dart';

/// Plate-clear banner: the phone's door to the acknowledgement. When it is
/// offered, and why an unreachable printer is offered it too, is
/// [plateClearOffered]; the button posts the `clear-plate` acknowledgement,
/// freeing the scheduler.
class _PlateClearBanner extends ConsumerStatefulWidget {
  const _PlateClearBanner({
    required this.printerId,
    required this.status,
    required this.plateOverride,
  });

  final int printerId;
  final PrinterStatus status;

  /// The printer's own `require_plate_clear`; null follows the app setting.
  final bool? plateOverride;

  @override
  ConsumerState<_PlateClearBanner> createState() => _PlateClearBannerState();
}

class _PlateClearBannerState extends ConsumerState<_PlateClearBanner> {
  bool _busy = false;

  Future<void> _clear() async {
    setState(() => _busy = true);
    try {
      await acknowledgePlateCleared(
        context,
        ref,
        widget.printerId,
        action: 'printer.plate_clear',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final offer = plateClearOffer(
      ref,
      widget.status,
      printerOverride: widget.plateOverride,
    );
    if (offer == ControlOffer.hidden) return const SizedBox.shrink();

    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    // The server refuses the acknowledgement without it, and the web shuts its
    // button the same way.
    final may = ref.watch(permissionProvider(Permissions.printersClearPlate));
    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.md),
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          DashSpace.lg,
          DashSpace.md,
          DashSpace.md,
          DashSpace.md,
        ),
        decoration: t.tintBox(t.accentBlue),
        child: Row(
          children: [
            Icon(
              Icons.layers_clear_outlined,
              size: DashIcon.md,
              color: t.accentBlue,
            ),
            const SizedBox(width: DashSpace.sm),
            Expanded(
              child: Text(
                l10n.plateClearBadge,
                style: t.bodyPlain.copyWith(color: t.textPrimary),
              ),
            ),
            // A checkmark rather than the full "mark plate as cleared": the
            // sentence spelled the badge next to it out twice and left the badge
            // itself two words wide on a 360 dp screen. The wording survives as
            // the tooltip, which is also what a screen reader announces. Being
            // disabled is how the card's other network buttons say "in flight"
            // (see `_SmartPlugButton`), so no spinner of its own.
            _HeaderIconButton(
              id: 'printer.plate_clear',
              icon: Icons.check_rounded,
              tooltip: l10n.plateClearAction,
              color: t.accentBlue,
              borderColor: t.accentBlue.withValues(alpha: DashAlpha.scrim),
              onPressed: _busy || !may || offer == ControlOffer.pending
                  ? null
                  : _clear,
            ),
          ],
        ),
      ),
    );
  }
}

/// "Dismiss all" on the phone, for the card's panel and the controller's fault
/// view alike: clear, read the status back, and say what the printer reports.
///
/// The messenger is taken before the await and nothing after it touches
/// [context] or [ref]: both screens can be gone by the time the read-back ends
/// (the last fault leaving closes the controller's view), and the answer is
/// owed to the user all the same.
Future<void> dismissAllHmsErrors(
  BuildContext context,
  WidgetRef ref,
  int printerId,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final result = await ref
      .read(controlsProvider.notifier)
      .clearHmsErrors(printerId);
  snackOutcome(
    messenger,
    result.outcome,
    l10n,
    fallback: hmsDismissedMessage(l10n, result.remaining),
  );
}

/// Active HMS errors panel: red-bordered, collapsed to a count until tapped.
///
/// Collapsed is the default even mid-fault — an error card that expands itself
/// pushes the print progress and the controls below the fold on a phone, and
/// the count in the header already says how bad it is.
class _HmsErrorsPanel extends ConsumerStatefulWidget {
  const _HmsErrorsPanel({
    required this.printerId,
    required this.printerName,
    required this.errors,
  });

  final int printerId;
  final String printerName;
  final List<HmsError> errors;

  @override
  ConsumerState<_HmsErrorsPanel> createState() => _HmsErrorsPanelState();
}

class _HmsErrorsPanelState extends ConsumerState<_HmsErrorsPanel> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final busy = ref
        .watch(controlsProvider)
        .pendingFor(widget.printerId)
        .inFlight
        .contains(ControlAction.hms);
    // The header's padding sits inside the InkWell, so the collapsed panel is
    // exactly its 48 dp target with no dead band around it.
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: scheme.error.withValues(alpha: DashAlpha.faint),
        borderRadius: BorderRadius.circular(DashRadius.lg),
        border: Border.all(
          color: scheme.error.withValues(alpha: DashAlpha.scrim),
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: kMinInteractiveDimension,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: DashSpace.md,
                  vertical: DashSpace.xs,
                ),
                alignment: Alignment.center,
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: DashIcon.md,
                      color: scheme.error,
                    ),
                    const SizedBox(width: DashSpace.sm),
                    Expanded(
                      child: Text(
                        l10n.hmsErrorsCount(widget.errors.length),
                        style: DashTokens.of(
                          context,
                        ).bodyBold.copyWith(color: scheme.error),
                      ),
                    ),
                    Icon(
                      _expanded ? Icons.expand_less : Icons.expand_more,
                      size: DashIcon.md,
                      color: scheme.error,
                    ),
                  ],
                ),
              ),
            ).tagged('printer.hms_expand'),
            if (_expanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  DashSpace.md,
                  0,
                  DashSpace.md,
                  DashSpace.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final e in widget.errors)
                      // Keyed by the fault, not by position: a frame arriving
                      // while a command is in the air (the server holds the
                      // request 2.5s waiting for the printer) can drop an
                      // error from the middle of the list, and an unkeyed card
                      // would keep its neighbour's in-flight spinner.
                      HmsErrorCard(
                        key: ValueKey(e.fullCode ?? e.displayCode),
                        printerId: widget.printerId,
                        printerName: widget.printerName,
                        error: e,
                        busy: busy,
                      ),
                    const SizedBox(height: DashSpace.xs),
                    Align(
                      alignment: Alignment.centerRight,
                      child: logTag(
                        'printer.hms_dismiss_all',
                        TextButton.icon(
                          onPressed: busy
                              ? null
                              : () => dismissAllHmsErrors(
                                  context,
                                  ref,
                                  widget.printerId,
                                ),
                          icon: const Icon(Icons.done_all, size: DashIcon.md),
                          label: Text(l10n.hmsDismissAll),
                          style: TextButton.styleFrom(
                            foregroundColor: scheme.error,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One fault: what it is, its code, a wiki link, and the buttons its firmware
/// offers for it. The printer card lists it, and so does the single-printer
/// controller's fault view, with [area] naming the screen in the diagnostic log
/// and [large] giving its buttons the controller's height.
class HmsErrorCard extends ConsumerStatefulWidget {
  const HmsErrorCard({
    super.key,
    required this.printerId,
    required this.printerName,
    required this.error,
    required this.busy,
    this.area = 'printer',
    this.large = false,
  });

  /// The first part of every identifier the card logs.
  final String area;

  /// Full-size buttons and text, for a screen that is read from arm's length.
  final bool large;

  final int printerId;
  final String printerName;
  final HmsError error;

  /// Another HMS command is in the air for this printer — every button waits,
  /// not just the one that was tapped.
  final bool busy;

  @override
  ConsumerState<HmsErrorCard> createState() => _HmsErrorCardState();
}

class _HmsErrorCardState extends ConsumerState<HmsErrorCard> {
  /// The controller's `controllerButtonHeight`, written out: the dashboard does
  /// not import the controller.
  static const _largeHeight = 56.0;

  /// The action this card is waiting on, so the spinner sits on the button the
  /// user actually pressed rather than on all of them.
  String? _pending;

  /// Bambu writes for the printer's own screen, where a fault gets a dialog to
  /// itself — half its descriptions run past 100 characters and one reaches
  /// 330. Two lines is what the card can spend on each fault when several are
  /// reported at once; the rest is a tap away.
  bool _fullText = false;

  /// Whether [text] takes more than the two lines the card gives a fault.
  static bool _exceedsTwoLines(
    BuildContext context,
    String text,
    TextStyle style,
    double width,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 2,
    )..layout(maxWidth: width);
    final exceeds = painter.didExceedMaxLines;
    painter.dispose();
    return exceeds;
  }

  Future<void> _run(String action) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (action == hmsStopAction) {
      final confirmed = await confirmDialog(
        context,
        title: l10n.hmsStopConfirmTitle,
        message: l10n.hmsStopConfirmBody(widget.printerName),
        confirmLabel: l10n.hmsStopConfirmAction,
        destructive: true,
        id: '${widget.area}.hms_stop_confirm',
      );
      if (!confirmed || !mounted) return;
    }
    setState(() => _pending = action);
    final result = await ref
        .read(controlsProvider.notifier)
        .executeHmsAction(
          widget.printerId,
          printError: widget.error.fullCode!,
          action: action,
          jobId: widget.error.jobId,
        );
    if (mounted) setState(() => _pending = null);
    // Told through the messenger captured before the await, not through this
    // widget: the card is gone precisely when the command worked and the fault
    // cleared, and that is the outcome most worth reporting.
    messenger.snack(_resultText(result, l10n), clearQueue: true);
  }

  /// A 502 here is not a broken server: the command went out and the printer
  /// never answered, which the user can only resolve at the machine.
  String _resultText(ActionOutcome result, AppLocalizations l10n) =>
      switch (result) {
        ActionFailed(:final error) when error.statusCode == 502 =>
          l10n.hmsActionNotAcknowledged,
        _ => result.messageFor(l10n) ?? l10n.hmsActionSent,
      };

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final error = widget.error;
    final label = hmsLabel(
      error,
      description: HmsCatalog.instance.describe(error),
    );
    final url = hmsWikiUrl(error);
    // No `full_code`, no action: the server (pre-0.2.4.8) cannot tell the
    // firmware which fault a command is about, and a guessed code is dropped.
    final actions = error.fullCode == null
        ? const <String>[]
        : hmsRenderableActions(error.actions);
    final tokens = DashTokens.of(context);
    final buttonText = widget.large ? tokens.bodyStrong : tokens.label;
    final wiki = url == null
        ? null
        : IconButton(
            tooltip: l10n.hmsViewInWiki,
            onPressed: () => unawaited(openWebLink(context, url)),
            icon: Icon(
              Icons.open_in_new,
              size: DashIcon.md,
              color: scheme.primary,
            ),
          ).tagged('${widget.area}.open_url');
    return Container(
      margin: const EdgeInsets.only(top: DashSpace.sm),
      // The link's 48 dp icon sits in the corner, so the right edge gives its
      // padding to the icon instead of adding to it.
      padding: EdgeInsets.fromLTRB(
        DashSpace.md,
        DashSpace.sm,
        wiki != null ? DashSpace.xs : DashSpace.md,
        DashSpace.sm,
      ),
      decoration: BoxDecoration(
        // Its own tile inside the red panel: with several faults reported at
        // once, one unbroken column of text and buttons reads as a single long
        // error rather than as three separate things to decide about.
        color: t.subCard,
        borderRadius: BorderRadius.circular(DashRadius.md),
        border: Border.all(color: t.subCardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The code goes under the text, inside the same touch target: a
              // cut text plus the code is already taller than 48 dp, so the
              // target costs no extra height.
              Expanded(
                child: _text(
                  t,
                  label,
                  below: Text(
                    error.displayCode,
                    style: widget.large ? t.monoValue : t.monoMicro,
                  ),
                ),
              ),
              ?wiki,
            ],
          ),
          if (actions.isNotEmpty)
            // The buttons share the tile's width evenly, side by side while the
            // widest label fits its half and one under the other when it does
            // not; a Wrap left them at their own width, against the left edge.
            Padding(
              padding: EdgeInsets.only(
                top: DashSpace.sm,
                right: wiki != null ? DashSpace.sm : 0,
              ),
              child: ContentGrid(
                maxColumns: actions.length,
                minTileWidth:
                    actions
                        .map(
                          (a) => textWidth(
                            context,
                            hmsActionLabel(l10n, a),
                            buttonText,
                          ),
                        )
                        .fold<double>(0, max) +
                    2 * DashSpace.lg,
                children: [
                  for (final action in actions)
                    // One id per action, not one for the whole row: the log has
                    // to tell "resumed" from "stopped the print". Safe to
                    // interpolate — the key comes from `hmsEffectiveActions`, a
                    // fixed vocabulary, never from anything the user typed.
                    logTag(
                      '${widget.area}.hms_${action.toLowerCase()}',
                      FilledButton.tonal(
                        onPressed: widget.busy ? null : () => _run(action),
                        style: FilledButton.styleFrom(
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: const EdgeInsets.symmetric(
                            horizontal: DashSpace.lg,
                          ),
                          minimumSize: Size(
                            0,
                            widget.large
                                ? _largeHeight
                                : kMinInteractiveDimension,
                          ),
                          textStyle: widget.large ? t.bodyStrong : t.label,
                          backgroundColor: action == hmsStopAction
                              ? scheme.errorContainer
                              : null,
                          foregroundColor: action == hmsStopAction
                              ? scheme.onErrorContainer
                              : null,
                        ),
                        child: _pending == action
                            ? const DashSpinner(size: DashSize.d16)
                            : Text(hmsActionLabel(l10n, action)),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// The fault's text, two lines until tapped; a cut text is a 48 dp button
  /// (with [below] inside it, so a short text plus the code needs no padding).
  Widget _text(DashTokens t, String? label, {Widget? below}) {
    if (label == null) return below ?? const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final style = (widget.large ? t.bodyStrong : t.bodyPlain).copyWith(
          color: t.textPrimary,
          height: DashLeading.snug,
        );
        final text = Text(
          label,
          maxLines: _fullText ? null : 2,
          overflow: _fullText ? null : TextOverflow.ellipsis,
          style: style,
        );
        final column = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            text,
            if (below != null) ...[const SizedBox(height: DashSpace.xs), below],
          ],
        );
        final cut =
            _fullText ||
            _exceedsTwoLines(context, label, style, constraints.maxWidth);
        if (!cut) return column;
        return InkWell(
          onTap: () => setState(() => _fullText = !_fullText),
          child: Container(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            alignment: AlignmentDirectional.centerStart,
            child: column,
          ),
        ).tagged('${widget.area}.hms_description');
      },
    );
  }
}

/// Full-width "Details ▾ / ▴" toggle button expanding the AMS/connectivity section.
class _DetailsToggle extends StatelessWidget {
  const _DetailsToggle({
    required this.expanded,
    required this.onTap,
    required this.id,
  });

  final bool expanded;
  final VoidCallback onTap;

  /// Name for the diagnostic log; the visible label is localized and is not
  /// recorded.
  final String id;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.md),
      child: Material(
        color: t.subCard,
        borderRadius: BorderRadius.circular(DashRadius.lg),
        clipBehavior: Clip.antiAlias,
        child: logTag(
          id,
          InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(
                minHeight: kMinInteractiveDimension,
              ),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: DashSpace.md),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(DashRadius.lg),
                border: Border.all(color: t.subCardBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      expanded ? l10n.detailsHide : l10n.detailsShow,
                      textAlign: TextAlign.center,
                      style: t.label.copyWith(color: t.textSecondary),
                    ),
                  ),
                  const SizedBox(width: DashSpace.sm),
                  AnimatedRotation(
                    turns: expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.expand_more,
                      size: DashIcon.md,
                      color: t.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Expanded details section: AMS unit(s) and external spool as list rows inside
/// a grouping card, followed by the connectivity (Wi-Fi/door) row.
class _DetailsPanel extends ConsumerStatefulWidget {
  const _DetailsPanel({
    required this.status,
    this.serial,
    this.nozzleCount,
    this.printerName,
    this.dense = false,
    this.quickLook = false,
    this.doorSensor = true,
  });

  /// Whether `door_open` means anything on this printer (`PrinterTraits`): a
  /// machine with no door sensor sends a constant `false`, which is not a closed
  /// door.
  final bool doorSensor;

  /// The printer's name, for the quick look's title.
  final String? printerName;

  /// The filament quick look's content: the AMS units and the external spools
  /// as the detailed list, whatever the app's view is, and nothing else (no
  /// frame, no heading, no nozzle rack, no connectivity row). Opened from the
  /// tiles' button, so it never has the button itself.
  final bool quickLook;

  /// The dense card's filament block: always open, in the app's AMS view like
  /// any card (a list stays a list, however tall that makes the card), no
  /// heading, a tighter frame, and no connectivity row (the card's footer has
  /// it).
  final bool dense;

  final PrinterStatus status;
  final String? serial;
  final int? nozzleCount;

  @override
  ConsumerState<_DetailsPanel> createState() => _DetailsPanelState();
}

class _DetailsPanelState extends ConsumerState<_DetailsPanel> {
  /// The last names the server gave. A new set of filament ids (a spool loaded or
  /// pulled) is a new provider with no value yet, and without this every row would
  /// fall back to its older name until the answer arrived.
  Map<String, String> _names = const {};

  @override
  Widget build(BuildContext context) {
    final status = widget.status;
    final serial = widget.serial;
    final nozzleCount = widget.nozzleCount;
    final t = DashTokens.of(context);
    final ams = status.ams ?? const [];
    final rack = status.trayLayout.rack;
    final reported = status.externalSpools;
    final assigned = ref.watch(assignedSpoolsProvider(status.id));
    final spools = shownExternals(status, assigned);
    final active = status.activeTray;
    final dual = status.isDualNozzle(nozzleCount);
    final activeExtruder = status.activeExtruder;
    final printerId = status.id;
    final presets =
        ref.watch(slotPresetsProvider(printerId)).value ??
        const <(int, int), SlotPreset>{};
    // The 0/1 side the external holder is addressed by everywhere ids are
    // local — the slot routes, the inventory assignment and the load command.
    int trayIdOf(int i) =>
        externalSlotIndex(spools[i].id ?? externalTrayIdBase);

    // A printer with no AMS has no tiles to draw. A rack printer has them like
    // any other: its inputs wear the number of their hotend in the pill, as the
    // rows' badge does.
    final anyTrays = ams.any((u) => (u.trays ?? const []).isNotEmpty);
    final switchable = ams.isNotEmpty && (anyTrays || spools.isNotEmpty);
    final view = ref.watch(amsViewProvider);
    final compact = !widget.quickLook && switchable && view != AmsView.list;
    final short = view == AmsView.short;
    TrayFill externalFill(int i) => assigned.fillOf(
      spools[i],
      amsId: externalHolderUnit,
      trayId: trayIdOf(i),
      serial: serial,
    );
    Spool? externalSpool(int i) => assigned.spoolOf(
      spools[i],
      amsId: externalHolderUnit,
      trayId: trayIdOf(i),
      serial: serial,
    );
    _SlotRef externalRef(int i) => _externalSlotRef(
      l10n: AppLocalizations.of(context),
      status: status,
      dual: dual,
      spool: spools[i],
      assigned: assigned,
    );
    // A unit with no trays draws a dash and no tiles, so the spools cannot ride
    // on it; they get a block of their own instead.
    final lastUnitHasTrays =
        ams.isNotEmpty && (ams.last.trays ?? const []).isNotEmpty;
    final external = compact
        ? [
            for (var i = 0; i < spools.length; i++)
              _TileSpec(
                tray: spools[i],
                active: identical(spools[i], active),
                fill: externalFill(i),
                spool: externalSpool(i),
                preset: presets[(externalHolderUnit, trayIdOf(i))],
                badge: rack
                    ? '${externalHotend(spools[i].id ?? 255) + 1}'
                    : switch (dual
                          ? status.extruderForExternal(spools[i].id)
                          : null) {
                        1 => AppLocalizations.of(context).extruderLeftShort,
                        0 => AppLocalizations.of(context).extruderRightShort,
                        _ => AppLocalizations.of(context).externalSpoolShort,
                      },
                slot: externalRef(i),
              ),
          ]
        : const <_TileSpec>[];

    // A compact tile never uses the server's name, so only the rows ask.
    final idsKey = compact
        ? ''
        : filamentIdsKey([
            for (final unit in ams)
              for (final tray in unit.trays ?? const <AmsTray>[])
                tray.trayInfoIdx,
            for (final spool in spools) spool.trayInfoIdx,
          ]);
    final fresh = idsKey.isEmpty
        ? null
        : ref.watch(filamentNamesProvider(idsKey)).value;
    if (fresh != null) _names = fresh;
    final filamentNames = idsKey.isEmpty ? const <String, String>{} : _names;

    final rackCard = rackCardPositions(
      status.nozzleRack,
      rackPrinter: rack,
      rackSize: status.trayLayout.rackSlots,
    );
    final blocks = <Widget>[
      if (rackCard != null && !widget.quickLook)
        _NozzleRackSection(positions: rackCard),
      for (var i = 0; i < ams.length; i++)
        _AmsSection(
          unit: ams[i],
          unitIndex: i,
          active: active,
          // The badge names a fixed side, so only a real `ams_extruder_map`
          // entry may fill it. A unit bound to a Filament Track Switch reaches
          // both nozzles and has none — [PrinterStatus.extruderForSlot] still
          // resolves it through the inlet, but that is where the slot rests
          // between prints, not a side to label the unit with.
          extruder: dual ? (status.amsExtruderMap?[ams[i].id]) : null,
          activeExtruder: activeExtruder,
          assigned: assigned,
          presets: presets,
          serial: serial,
          printerId: printerId,
          supportsDrying: status.supportsDrying ?? false,
          printing: status.isPrinting && !status.isPaused,
          connected: status.connected != false,
          compact: compact,
          short: short,
          rack: rack,
          // One button per printer, in the first unit's header.
          onQuickLook: compact && i == 0
              ? () => showFilamentQuickLook(
                  context,
                  status: status,
                  printerName: widget.printerName,
                  serial: serial,
                  nozzleCount: nozzleCount,
                )
              : null,
          filamentNames: filamentNames,
          external: i == ams.length - 1 && lastUnitHasTrays
              ? external
              : const [],
          slotRef: (trayIndex) => _amsSlotRef(
            status: status,
            dual: dual,
            unit: ams[i],
            unitIndex: i,
            trayIndex: trayIndex,
            assigned: assigned,
            amsHtLoad: ref.watch(amsHtLoadProvider).orFalse,
          ),
        ),
      if (compact && external.isNotEmpty && !lastUnitHasTrays)
        _CompactTiles(
          ams: const [],
          external: external,
          short: short,
          rack: rack,
        ),
      if (rack && spools.isEmpty && reported.isNotEmpty)
        _ExternalInputsEmpty(count: reported.length),
      if (spools.isNotEmpty && !compact)
        _SpoolSection(
          trays: spools,
          active: active,
          rack: rack,
          extruderOf: dual && !rack
              ? (i) => status.extruderForExternal(spools[i].id)
              : (_) => null,
          filamentNameOf: (i) => filamentNames[spools[i].trayInfoIdx],
          fillOf: externalFill,
          presetOf: (i) => presets[(externalHolderUnit, trayIdOf(i))],
          spoolOf: externalSpool,
          slotRef: externalRef,
        ),
    ];

    // The "Filament" heading goes over the first unit, not over the block: on a
    // rack printer the nozzle rack comes first and has a heading of its own. Not
    // on the dense card, whose unit header ("AMS-A", humidity, temperature) says
    // what the block is, and only where there is something to draw: spools alone
    // have no heading, nor does an AMS with no tray and no spool (as before the
    // heading lost its switch).
    final firstUnit = blocks.indexWhere((b) => b is _AmsSection);
    if (switchable && !widget.dense && !widget.quickLook && firstUnit >= 0) {
      blocks[firstUnit] = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionLabel(AppLocalizations.of(context).amsSlotFilament),
          const SizedBox(height: DashSpace.xs),
          blocks[firstUnit],
        ],
      );
    }

    // The quick look is the units and the spools and nothing around them: the
    // popup is its frame and its title.
    if (widget.quickLook) {
      if (blocks.isEmpty) {
        return Text(
          AppLocalizations.of(context).sliceLoadedNothing,
          style: t.bodyPlain.copyWith(color: t.textSecondary),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < blocks.length; i++) ...[
            if (i > 0) const SizedBox(height: DashSpace.lg),
            blocks[i],
          ],
        ],
      );
    }

    // The dense card gives an empty block no room, not even its gap.
    if (widget.dense && blocks.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(top: widget.dense ? DashSpace.md : DashSpace.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (blocks.isNotEmpty)
            Container(
              margin: EdgeInsets.only(top: widget.dense ? 0 : DashSpace.md),
              padding: EdgeInsets.all(
                widget.dense ? DashSpace.md : DashSpace.lg,
              ),
              decoration: BoxDecoration(
                color: t.groupCard,
                borderRadius: BorderRadius.circular(DashRadius.xl),
                border: Border.all(color: t.groupCardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < blocks.length; i++) ...[
                    if (i > 0) const SizedBox(height: DashSpace.lg),
                    blocks[i],
                  ],
                ],
              ),
            ),
          // Connectivity row (has its own top hairline + spacing).
          if (!widget.dense)
            _InfoRow(status: status, doorSensor: widget.doorSensor),
        ],
      ),
    );
  }
}

/// What the slot sheet needs for the tray at [trayIndex] of AMS [unit]'s
/// report, addressed by its slot ([AmsUnit.slotAt]): one place,
/// shared by the card's rows and the single-printer controller's cards, so both
/// open the same sheet from the same inputs.
_SlotRef _amsSlotRef({
  required PrinterStatus status,
  required bool dual,
  required AmsUnit unit,
  required int unitIndex,
  required int trayIndex,
  required AssignedSpools assigned,
  required bool amsHtLoad,
}) {
  final amsId = unit.id ?? unitIndex;
  final tray = (unit.trays ?? const <AmsTray>[])[trayIndex];
  final slot = unit.slotAt(trayIndex);
  return _SlotRef(
    printerId: status.id,
    printerName: status.name,
    amsId: amsId,
    trayId: slot,
    label: amsSlotName(amsId, slot),
    printing: status.isPrinting && !status.isPaused,
    connected: status.connected != false,
    loadTrayId: unit.takesSlotCommands
        ? amsLoadTrayId(amsId: amsId, trayId: slot, amsHt: amsHtLoad)
        : null,
    canRereadRfid: true,
    tagUid: tray.tagUid,
    trayUuid: tray.trayUuid,
    tagBound: assigned.tagBinds(tray),
    tagSpool: assigned.boundByTag(tray),
    trayInfoIdx: tray.trayInfoIdx,
    trayColour: tray.trayColor,
    caliIdx: tray.caliIdx,
    k: tray.k,
    nozzleDiameter: status.nozzleDiameterFor(amsId, slot),
    nozzleFlow: status.nozzleFlowFor(amsId, slot),
    rackHotend: status.rackHotendForSlot(amsId, slot),
    printerModel: status.model,
    // The nozzle this unit's slots rest on, which on a Filament Track Switch
    // machine is known even when the unit has no side of its own.
    extruderId: dual ? status.extruderForSlot(amsId, 0) : null,
    filaSwitch: status.filaSwitch,
    fedFrom: status.extruderSlots,
  );
}

/// The external spools the card lists, as [PrinterStatus.shownExternalSpools]
/// with this printer's assignments: one list for the card, the controller and
/// the sheets and commands that index into it.
List<AmsTray> shownExternals(PrinterStatus status, AssignedSpools assigned) =>
    status.shownExternalSpools(
      (trayId) => assigned.assignedAt(externalHolderUnit, trayId),
    );

/// The same for an external spool: addressed by the 0/1 side of its holder
/// everywhere ids are local, and never asked the Filament Track Switch question.
_SlotRef _externalSlotRef({
  required AppLocalizations l10n,
  required PrinterStatus status,
  required bool dual,
  required AmsTray spool,
  required AssignedSpools assigned,
}) {
  final rack = status.trayLayout.rack;
  final global = spool.id ?? externalTrayIdBase;
  final side = externalSlotIndex(global);
  final extruder = dual && !rack ? status.extruderForExternal(spool.id) : null;
  return _SlotRef(
    printerId: status.id,
    printerName: status.name,
    amsId: externalHolderUnit,
    trayId: side,
    label: rack
        ? rackExternalLabel(global)
        : switch (extruder) {
            1 => l10n.extruderLeft,
            0 => l10n.extruderRight,
            _ => l10n.externalSpool,
          },
    printing: status.isPrinting && !status.isPaused,
    connected: status.connected != false,
    // The web offers no load or unload on a rack printer's inputs; assigning
    // and configuring stay.
    loadTrayId: rack
        ? null
        : amsLoadTrayId(amsId: externalHolderUnit, trayId: side),
    trayInfoIdx: spool.trayInfoIdx,
    trayColour: spool.trayColor,
    caliIdx: spool.caliIdx,
    k: spool.k,
    nozzleDiameter: status.nozzleDiameterFor(externalHolderUnit, side),
    nozzleFlow: status.nozzleFlowFor(externalHolderUnit, side),
    rackHotend: status.rackHotendForSlot(externalHolderUnit, side),
    printerModel: status.model,
    extruderId: extruder,
    tagBound: assigned.tagBinds(spool),
    tagSpool: assigned.boundByTag(spool),
  );
}

/// Opens the sheet of slot [trayIndex] of AMS [unitIndex]: assign a spool, load
/// or unload, re-read the tag, configure. The card's row and the single-printer
/// controller's card both come here, so both offer the same actions under the
/// same locks.
Future<void> showAmsSlotSheet(
  BuildContext context,
  WidgetRef ref, {
  required PrinterStatus status,
  required int? nozzleCount,
  required int unitIndex,
  required int trayIndex,
}) => dashSheet<void>(
  context,
  builder: (_) => _AssignSlotSheet(
    slot: _amsSlotRef(
      status: status,
      dual: status.isDualNozzle(nozzleCount),
      unit: status.ams![unitIndex],
      unitIndex: unitIndex,
      trayIndex: trayIndex,
      assigned: ref.read(assignedSpoolsProvider(status.id)),
      amsHtLoad: ref.read(amsHtLoadProvider).orFalse,
    ),
  ),
);

/// The same for external spool [spoolIndex].
Future<void> showExternalSlotSheet(
  BuildContext context,
  WidgetRef ref, {
  required PrinterStatus status,
  required int? nozzleCount,
  required int spoolIndex,
}) => dashSheet<void>(
  context,
  builder: (_) => _AssignSlotSheet(
    slot: _externalSlotRef(
      l10n: AppLocalizations.of(context),
      status: status,
      dual: status.isDualNozzle(nozzleCount),
      spool: shownExternals(
        status,
        ref.read(assignedSpoolsProvider(status.id)),
      )[spoolIndex],
      assigned: ref.read(assignedSpoolsProvider(status.id)),
    ),
  ),
);

/// Opens the drying sheet of one AMS unit. The sheet decides whether to offer
/// the "later" modes from what the listing last answered, so this is the moment
/// to ask again: a server that gained the route (or a session that gained the
/// permission) otherwise stays without them until the dashboard is pulled down.
Future<void> showAmsDryingSheet(
  BuildContext context,
  WidgetRef ref, {
  required int printerId,
  required int amsId,
  required String amsLabel,
  required AmsUnit unit,
}) {
  ref.invalidate(scheduledDryingsProvider);
  return dashSurfaceSheet<void>(
    context,
    builder: (_) => _DryingSheet(
      printerId: printerId,
      amsId: amsId,
      amsLabel: amsLabel,
      unit: unit,
    ),
  );
}

/// One AMS unit as a titled list: header (unit + extruder + humidity/temp),
/// then a filament row per slot.
///
/// The humidity/temperature readings open their history chart, but only where
/// the server keeps one and this session may read it — otherwise they stay as
/// plain readings.
class _AmsSection extends ConsumerWidget {
  const _AmsSection({
    required this.unit,
    required this.unitIndex,
    required this.active,
    required this.extruder,
    required this.activeExtruder,
    required this.assigned,
    required this.presets,
    required this.serial,
    required this.printerId,
    required this.supportsDrying,
    required this.printing,
    required this.connected,
    required this.slotRef,
    this.compact = false,
    this.short = false,
    this.rack = false,
    this.onQuickLook,
    this.external = const [],
    this.filamentNames = const {},
  });

  /// [AmsView.short]: tiles without the colour name, see [_CompactTiles].
  final bool short;

  /// A rack printer: its inputs are named by hotend, see [_CompactTiles].
  final bool rack;

  /// Opens the printer's filament quick look: set on the first unit's header,
  /// at the end of its readings, while the slots are tiles, null elsewhere. On a
  /// unit with a drying control the name, the readings, that control and this
  /// 48 dp button are wider than a phone's row, which drops the readings to a
  /// line of their own: 27 dp more on that card.
  final VoidCallback? onQuickLook;

  final AmsUnit unit;
  final int unitIndex;
  final AmsTray? active;

  /// Draw the slots as compact tiles. [external] are the printer's external
  /// spools, given to its last unit only, so they can share its tile rows.
  final bool compact;
  final List<_TileSpec> external;

  /// [filamentNamesProvider]'s answer by filament id; empty in compact mode,
  /// whose tiles keep the older chain.
  final Map<String, String> filamentNames;

  /// The side to badge the unit with — a real `ams_extruder_map` entry only.
  final int? extruder;
  final int? activeExtruder;
  final AssignedSpools assigned;

  /// [slotPresetsProvider]'s answer, by unit and local tray id.
  final Map<(int, int), SlotPreset> presets;
  final String? serial;
  final int printerId;
  final bool supportsDrying;

  /// A print is running: the filament path is the printer's, as for the slot
  /// sheet's own Load and Unload.
  final bool printing;

  /// The card shows the last known filament for a few seconds after the printer
  /// drops off (the offline debounce); a command sent then is a 400.
  final bool connected;

  /// What the slot sheet needs for slot [trayIndex] of this unit, built by
  /// [_amsSlotRef] so the card and the single-printer controller open the same
  /// sheet from the same inputs.
  final _SlotRef Function(int trayIndex) slotRef;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final trays = unit.trays ?? const <AmsTray>[];
    final history = ref.watch(amsHistorySupportedProvider).orFalse;

    VoidCallback? openHistory(AmsHistoryMetric metric) => history
        ? () => showAmsHistorySheet(
            context,
            printerId: printerId,
            amsId: unit.id ?? unitIndex,
            amsLabel: unit.nameAt(unitIndex),
            initialMetric: metric,
          )
        : null;

    final metaParts = <Widget>[];
    if (unit.humidity != null) {
      metaParts.add(
        _AmsMeta(
          icon: Icons.water_drop_outlined,
          text: '${unit.humidity}%',
          onTap: openHistory(AmsHistoryMetric.humidity),
        ),
      );
    }
    if (unit.temp != null) {
      metaParts.add(
        _AmsMeta(
          icon: Icons.thermostat,
          text: '${unit.temp!.toStringAsFixed(0)}°C',
          onTap: openHistory(AmsHistoryMetric.temperature),
        ),
      );
    }
    final dryerInk = unit.isDryerActive ? t.accentOrangeInk : t.textTertiary;
    final dryControl =
        supportsDrying &&
        unit.canDry &&
        !ref.watch(controlRefusedProvider(ControlPermission.control));
    // Where the drying control is shown it carries the dryer's readings; the
    // chip is for a viewer without it. Without a reading the chip would be a
    // bare flame, and the slots carry that.
    if (!dryControl && _dryerReadings(unit) != null) {
      metaParts.add(_AmsDryerChip(unit: unit, ink: dryerInk));
    }

    // Report positions in slot order: an AMS can report only some trays, or
    // report them out of order.
    final order = [for (var i = 0; i < trays.length; i++) i]
      ..sort((a, b) => unit.slotAt(a).compareTo(unit.slotAt(b)));

    _TileSpec spec(int i) => _TileSpec(
      tray: trays[i],
      active: identical(trays[i], active),
      fill: assigned.fillOf(
        trays[i],
        amsId: unit.id ?? unitIndex,
        trayId: unit.slotAt(i),
        serial: serial,
      ),
      spool: assigned.spoolOf(
        trays[i],
        amsId: unit.id ?? unitIndex,
        trayId: unit.slotAt(i),
        serial: serial,
      ),
      preset: presets[(unit.id ?? unitIndex, unit.slotAt(i))],
      badge: '${unit.slotAt(i) + 1}',
      dryerInk: unit.dryerSlots.contains(unit.slotAt(i)) ? dryerInk : null,
      slot: slotRef(i),
      filamentName: filamentNames[trays[i].trayInfoIdx],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Two groups in a Wrap rather than one Row with a Spacer: at 200 % text the
        // readings no longer fit beside the name, and drop to a line of their own
        // instead of overflowing. With room they sit at the two ends, as before.
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: DashSpace.sm,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Flexible: a server names its own units (`Snapmaker U1 Feeders`),
                  // and at 200 % text that is wider than the card.
                  Flexible(
                    child: SectionLabel(
                      unit.nameAt(unitIndex),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (extruder != null) ...[
                    const SizedBox(width: DashSpace.sm),
                    _ExtruderBadge(
                      extruder: extruder!,
                      active: extruder == activeExtruder,
                    ),
                  ],
                ],
              ),
              if (metaParts.isNotEmpty ||
                  (supportsDrying && unit.canDry) ||
                  onQuickLook != null)
                Wrap(
                  spacing: DashSpace.md,
                  runSpacing: DashSpace.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ...metaParts,
                    // Only AMS 2 Pro / AMS-HT modules can dry — hide the control on
                    // regular AMS even when the printer supports drying.
                    if (supportsDrying && unit.canDry)
                      _AmsDryControl(
                        printerId: printerId,
                        amsId: unit.id ?? unitIndex,
                        amsLabel: unit.nameAt(unitIndex),
                        unit: unit,
                      ),
                    if (onQuickLook != null)
                      _QuickLookButton(onPressed: onQuickLook!),
                  ],
                ),
            ],
          ),
        ),
        // Under the header rather than beside the flame chip: a pending run has
        // a sentence to say (when, and what it is waiting for) and the chip is
        // one word wide.
        if (supportsDrying && unit.canDry)
          _ScheduledDryingBanner(
            printerId: printerId,
            amsId: unit.id ?? unitIndex,
            drying: unit.isDrying,
          ),
        const SizedBox(height: DashSpace.sm),
        if (trays.isEmpty)
          Text(
            '—',
            style: TextStyle(
              fontFamily: DashTokens.fontMono,
              color: t.textTertiary,
            ),
          )
        else
        // The web addresses a slot by its tray id (`trayForSlot`), not its
        // place in the report — its fill, label and every action alike.
        if (compact)
          _CompactTiles(
            ams: [for (final i in order) spec(i)],
            external: external,
            short: short,
            rack: rack,
          )
        else
          for (final i in order) spec(i).row(last: i == order.last),
        // Under the rows, where a thumb is after reading what is loaded; the
        // web puts it in the header, which a phone's header has no room for at
        // large text.
        if (unit.hasRackSlotInHotend &&
            (ref.watch(ams3hUnloadAllProvider).orFalse) &&
            !ref.watch(controlRefusedProvider(ControlPermission.control)))
          _AmsUnloadAllButton(
            printerId: printerId,
            unitName: unit.nameAt(unitIndex),
            locked: printing || !connected,
          ),
      ],
    );
  }
}

/// Unloads every rack AMS slot (AMS 3H, AMS 3P) whose filament is in its
/// hotend, as the printer's own Unload All. Asks first: it moves every loaded slot, and the
/// printer then waits for the filament to be pulled out by hand.
class _AmsUnloadAllButton extends ConsumerWidget {
  const _AmsUnloadAllButton({
    required this.printerId,
    required this.unitName,
    required this.locked,
  });

  final int printerId;

  /// The rack AMS's product name, which the messages use.
  final String unitName;

  /// A print is running or the printer is out of reach.
  final bool locked;

  Future<void> _unloadAll(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final controls = ref.read(controlsProvider.notifier);
    final confirmed = await confirmDialog(
      context,
      title: l10n.amsUnloadAllTitle,
      message: l10n.amsUnloadAllMessage(unitName),
      confirmLabel: l10n.amsUnloadAll,
      id: 'printer.ams3h_unload_all_confirm',
    );
    if (!confirmed || !context.mounted) return;
    await _runSlotAction(
      context,
      l10n,
      () => controls.amsUnloadAll(printerId),
      l10n.amsUnloadAllStarted(unitName),
      // The printer's next step is a hand pull, so the toast stays long enough
      // to be read at the machine.
      startedFor: const Duration(seconds: 8),
      // The slots were unloaded between the frame and the tap.
      wordFailure: (e) =>
          e.statusCode == 409 ? l10n.amsUnloadAllNoneLoaded : null,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final busy = ref.watch(
      controlsProvider.select(
        (s) => s.pendingFor(printerId).isBusy(ControlAction.ams),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.sm),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton.tonalIcon(
          onPressed: busy || locked
              ? null
              : () => _unloadAll(context, ref, l10n),
          icon: const Icon(Icons.logout, size: DashIcon.md),
          label: Text(l10n.amsUnloadAll),
        ).tagged('printer.ams3h_unload_all'),
      ),
    );
  }
}

/// External spool section (design "EXTERNAL SPOOL"): title + one row per spool,
/// each prefixed with its extruder side on dual machines.
class _SpoolSection extends StatelessWidget {
  const _SpoolSection({
    required this.trays,
    required this.active,
    required this.extruderOf,
    required this.fillOf,
    required this.spoolOf,
    required this.presetOf,
    required this.slotRef,
    required this.filamentNameOf,
    this.rack = false,
  });

  final List<AmsTray> trays;

  /// [_FilamentRow.filamentName] of spool [index].
  final String? Function(int index) filamentNameOf;
  final AmsTray? active;

  /// The inputs of a rack printer, named by the hotend each feeds.
  final bool rack;
  final int? Function(int index) extruderOf;
  final TrayFill Function(int index) fillOf;
  final Spool? Function(int index) spoolOf;
  final SlotPreset? Function(int index) presetOf;

  /// The slot sheet's input for spool [index], built by [_externalSlotRef];
  /// null where the slot takes no action.
  final _SlotRef? Function(int index) slotRef;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ExternalTitle(rack: rack),
        const SizedBox(height: DashSpace.md),
        for (var i = 0; i < trays.length; i++)
          _FilamentRow(
            tray: trays[i],
            active: identical(trays[i], active),
            fill: fillOf(i),
            spool: spoolOf(i),
            preset: presetOf(i),
            last: i == trays.length - 1,
            badge: rack
                ? '${externalHotend(trays[i].id ?? 255) + 1}'
                : switch (extruderOf(i)) {
                    1 => l10n.extruderLeftShort,
                    0 => l10n.extruderRightShort,
                    _ => null,
                  },
            slot: slotRef(i),
            filamentName: filamentNameOf(i),
          ),
      ],
    );
  }
}

/// The nozzle rack as the web's rack card draws it: one chip per position in
/// the colour of the filament on that nozzle, the diameter on it and the
/// position under it; the nozzle on the toolhead ringed.
class _NozzleRackSection extends StatelessWidget {
  const _NozzleRackSection({required this.positions});

  final List<RackCardPosition> positions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(l10n.nozzleRack),
        const SizedBox(height: DashSpace.md),
        // Two rows, the longer on top and both centred, so nine sit 5 over 4
        // between each other and six 3 over 3; a flowing wrap left 7 + 2.
        for (final (i, row) in [
          positions.sublist(0, (positions.length + 1) ~/ 2),
          positions.sublist((positions.length + 1) ~/ 2),
        ].indexed)
          if (row.isNotEmpty) ...[
            if (i > 0) const SizedBox(height: DashSpace.sm),
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // No gap between chips: each carries half of it as padding, so
                  // a touch target is 48 dp wide and the row no wider than before.
                  for (final p in row) _RackChip(position: p),
                ],
              ),
            ),
          ],
      ],
    );
  }
}

class _RackChip extends StatelessWidget {
  const _RackChip({required this.position});

  final RackCardPosition position;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final slot = position.slot;
    final empty = slot == null || slot.isEmpty;
    final diameter = empty ? null : nozzleDiameterLabel(slot.nozzleDiameter);
    // "00000000" is the printer's way of saying no filament.
    final filament = empty ? null : parseTrayColor(slot.filamentColor);
    final fill = filament == null || filament.a == 0
        ? null
        : Color.alphaBlend(filament, t.overlaySurface);
    final number = position.position;
    final label = [
      diameter == null
          ? l10n.nozzleRackPositionEmpty(number)
          : l10n.nozzleRackPosition(number, diameter),
      if (position.mounted) l10n.nozzleRackMounted,
    ].join(', ');
    final chip = Padding(
      padding: const EdgeInsets.symmetric(horizontal: DashSpace.xs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: DashSize.d40,
            height: DashSize.d40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: fill ?? t.subCard,
              borderRadius: BorderRadius.circular(DashRadius.sm),
              border: Border.all(
                color: position.mounted ? t.accentGreen : t.subCardBorder,
                width: position.mounted
                    ? DashStroke.regular
                    : DashStroke.hairline,
              ),
            ),
            // Clamped so the diameter stays inside the fixed chip; the label
            // above reads it out at full size.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: Text(
                diameter ?? '—',
                style: TextStyle(
                  fontFamily: DashTokens.fontMono,
                  fontSize: DashFontSize.micro,
                  fontWeight: DashWeight.bold,
                  color: fill == null ? t.textTertiary : _inkOn(fill),
                ),
              ),
            ),
          ),
          const SizedBox(height: DashSpace.xs),
          Text(
            '$number',
            style: t.monoLabel.copyWith(
              color: position.mounted ? t.accentGreenInk : t.textTertiary,
              fontWeight: position.mounted ? DashWeight.bold : null,
            ),
          ),
        ],
      ),
    );
    // An empty dock has nothing to show, as on the web, where it is a line.
    if (empty) {
      return Semantics(label: label, excludeSemantics: true, child: chip);
    }
    void open() => showNozzleSheet(
      context,
      position: number,
      slot: slot,
      mounted: position.mounted,
    );
    return Semantics(
      label: label,
      button: true,
      // The descendants' own semantics are excluded, so the tap a reader
      // activates has to be on this node.
      onTap: open,
      excludeSemantics: true,
      child: logTag(
        'printer.rack_nozzle',
        InkWell(
          borderRadius: BorderRadius.circular(DashRadius.sm),
          onTap: open,
          child: chip,
        ),
      ),
    );
  }
}

class _ExternalTitle extends StatelessWidget {
  const _ExternalTitle({required this.rack});

  final bool rack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SectionLabel(rack ? l10n.externalInputs : l10n.externalSpool);
  }
}

/// A rack printer with none of its inputs loaded: one line, not nine rows.
class _ExternalInputsEmpty extends StatelessWidget {
  const _ExternalInputsEmpty({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _ExternalTitle(rack: true),
        const SizedBox(height: DashSpace.sm),
        Text(
          AppLocalizations.of(context).externalInputsEmpty(count),
          style: t.bodyPlain.copyWith(color: t.textTertiary),
        ),
      ],
    );
  }
}

/// What a slot row says (#64). The name is the preset bambuddy saved for the
/// slot while it still describes the tray, as the web's slot card leads with
/// it; else the spool assigned to it, else the server's name for the tray's
/// filament id (`POST /cloud/filament-info`, the web's `cloudInfo`), else the
/// printer's preset name (`tray_sub_brands`), else the material. Under it the colour — written on
/// the spool, else the catalogue's for the hex; three white PLAs differ only
/// there. A spool the preset pushed out of the name gets a third line.
///
/// [subBrandFirst] is the compact tile's chain: the printer's own sub-brand
/// before the preset's and the spool's, read from the material on ([fromMaterial]),
/// because the tile has no room for a brand. The server writes a slot it
/// configures as "brand material subtype" (`inventory.py`), so "Bambu PLA
/// Matte" reads "PLA Matte" and any other brand goes the same way.
({String name, String colour, String? spool}) slotNaming(
  AppLocalizations l10n,
  ColorCatalog catalog,
  AmsTray tray,
  Spool? spool,
  SlotPreset? preset, {
  String? filamentName,
  bool subBrandFirst = false,
}) {
  String? nonEmpty(String? s) =>
      (s == null || s.trim().isEmpty) ? null : s.trim();
  final sub = nonEmpty(tray.traySubBrands);
  final spoolName = nonEmpty(spool?.displayName);
  final presetName =
      preset != null &&
          slotPresetDescribesTray(
            preset.presetId,
            tray.trayInfoIdx,
            preset.trayInfoIdx,
          )
      ? nonEmpty(presetDisplayName(preset.presetName))
      : null;
  final winner = subBrandFirst
      ? sub ??
            presetName ??
            spoolName ??
            nonEmpty(filamentName) ??
            nonEmpty(tray.trayType) ??
            ''
      : presetName ??
            spoolName ??
            nonEmpty(filamentName) ??
            sub ??
            nonEmpty(tray.trayType) ??
            '';
  final name = subBrandFirst ? fromMaterial(winner, tray.trayType) : winner;
  return (
    name: name,
    colour:
        nonEmpty(spool?.colorName) ??
        colorDisplayName(l10n, catalog, tray.trayColor, material: sub),
    // Compared with the winner as it was named, so cutting the brand off a
    // spool's own name does not make the spool look pushed out.
    spool:
        spoolName != null &&
            spoolName.toLowerCase() != winner.toLowerCase() &&
            spoolName.toLowerCase() != name.toLowerCase()
        ? spoolName
        : null,
  );
}

/// [name] from the first word that is the slot's [type], dropping the brand in
/// front of it ("Bambu PLA Matte" and "eSun PLA Matte" both read "PLA Matte").
/// A hyphen in the type may be a space in the name ("PETG-CF", "eSun PETG CF").
/// A name that does not hold the type, or reads "Support for PLA", is kept whole.
String fromMaterial(String name, String? type) {
  final material = type?.trim() ?? '';
  if (material.isEmpty) return name;
  final pattern = material.split('-').map(RegExp.escape).join(r'[-\s]+');
  // The word must end where the type does: "Plastics" is not "PLA".
  final at = RegExp(
    '(?:^|\\s)($pattern)(?![A-Za-z])',
    caseSensitive: false,
  ).firstMatch(name);
  if (at == null) return name;
  final from = at.end - at.group(1)!.length;
  final brand = name.substring(0, from).trim();
  if (RegExp(r'(?:^|\s)for$', caseSensitive: false).hasMatch(brand)) {
    return name;
  }
  return name.substring(from).trim();
}

/// One filament slot: the colour swatch with the slot's number inside its fill
/// ring, the name over the colour (and the spool, when a preset names the
/// slot), and the percent over the grams at the end; tappable to assign a
/// spool. The loaded slot is washed in the accent.
class _FilamentRow extends ConsumerWidget {
  const _FilamentRow({
    required this.tray,
    required this.active,
    required this.fill,
    required this.spool,
    required this.preset,
    required this.last,
    this.badge,
    this.dryerInk,
    this.slot,
    this.filamentName,
  });

  final AmsTray tray;
  final bool active;

  /// The server's name for the tray's filament id ([filamentNamesProvider]).
  final String? filamentName;

  /// [AssignedSpools.fillOf]: the percent, and the grams of the spool it was
  /// read from — none when the AMS's own number won, so the two never
  /// disagree.
  final TrayFill fill;

  /// [AssignedSpools.spoolOf]: names the slot even where [fill] came from the
  /// AMS.
  final Spool? spool;

  /// The preset bambuddy saved for the slot ([slotPresetsProvider]).
  final SlotPreset? preset;
  final bool last;

  /// The slot's number, or the external holder's side on a dual machine.
  final String? badge;

  /// Set on a slot inside the AMS 3H's dryer, in the dryer chip's colour.
  final Color? dryerInk;
  final _SlotRef? slot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final empty = tray.isEmpty;
    final unconfigured = tray.emptyKind == EmptySlotKind.unconfigured;
    // `pendingSlotSpool`: a spool the printer sees but cannot name, with one
    // assigned to the slot, is shown as that spool, in its colour (#3434).
    final pending = empty && unconfigured ? spool : null;
    final naming = empty
        ? null
        : slotNaming(
            l10n,
            ref.watchColorNames(),
            tray,
            spool,
            preset,
            filamentName: filamentName,
          );
    final percent = empty ? null : fill.percent;
    final grams = empty ? null : fill.grams;
    final ink = active ? t.accentGreenInk : t.textPrimary;
    // The external holder sends no presence signal, so the web never calls it
    // unconfigured; only an assigned spool changes what it shows.
    final question =
        empty &&
        unconfigured &&
        pending == null &&
        this.slot?.amsId != externalHolderUnit;
    final title =
        naming?.name ??
        pending?.material ??
        (question ? l10n.traySlotUnconfigured : l10n.traySlotEmpty);
    final lines = naming != null
        ? [naming.colour, ?naming.spool]
        : [?_pendingLabel(pending)];

    final row = Container(
      constraints: const BoxConstraints(
        minHeight: kMinInteractiveDimension + DashSpace.sm,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: DashSpace.sm,
        vertical: DashSpace.xs,
      ),
      decoration: BoxDecoration(
        color: active ? t.accentGreen.withValues(alpha: DashAlpha.faint) : null,
        borderRadius: BorderRadius.circular(DashRadius.md),
        border: Border.all(
          color: active
              ? t.accentGreen.withValues(alpha: DashAlpha.soft)
              : Colors.transparent,
          width: DashStroke.hairline,
        ),
      ),
      child: Row(
        children: [
          _SlotSwatch(
            color: empty
                ? parseSpoolColor(pending?.rgba)
                : parseTrayColor(tray.trayColor),
            badge: question ? '?' : badge,
            percent: percent,
            active: active,
            dryerInk: dryerInk,
          ),
          const SizedBox(width: DashSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodyStrong.copyWith(
                    color: empty && pending == null && !question
                        ? t.textTertiary
                        : ink,
                  ),
                ),
                for (final line in lines)
                  Text(
                    line,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.bodyPlain,
                  ),
              ],
            ),
          ),
          if (percent != null || grams != null) ...[
            const SizedBox(width: DashSpace.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (percent != null)
                  Text(
                    '$percent%',
                    style: t.monoValue.copyWith(
                      fontWeight: DashWeight.bold,
                      color: ink,
                    ),
                  ),
                if (grams != null)
                  Text(
                    l10n.inventoryUsageWeight(grams.toStringAsFixed(0)),
                    style: t.monoLabel,
                  ),
              ],
            ),
          ],
        ],
      ),
    );

    final slot = this.slot;
    final tappable = slot == null
        ? row
        : logTagMaterial(
            'printer.ams_slot',
            tray.trayType,
            InkWell(
              borderRadius: BorderRadius.circular(DashRadius.md),
              onTap: () => dashSheet<void>(
                context,
                builder: (_) => _AssignSlotSheet(slot: slot),
              ),
              child: row,
            ),
          );
    return last
        ? tappable
        : Padding(
            padding: const EdgeInsets.only(bottom: DashSpace.xs),
            child: tappable,
          );
  }
}

/// `pendingSlotSpool`'s label: "Bambu PETG HF (Blue)".
String? _pendingLabel(Spool? spool) {
  if (spool == null) return null;
  final name = [
    spool.brand,
    spool.material,
    spool.subtype,
  ].where((p) => p != null && p.isNotEmpty).join(' ');
  final colour = spool.colorName;
  return colour == null || colour.isEmpty ? name : '$name ($colour)';
}

/// A slot's colour with its [badge] inside, inked black or white for contrast,
/// and the fill as a ring around it. Icon-sized: it does not grow with the
/// text.
class _SlotSwatch extends StatelessWidget {
  const _SlotSwatch({
    required this.color,
    required this.badge,
    required this.percent,
    required this.active,
    this.dryerInk,
  });

  /// Null for an empty slot, drawn as an outline.
  final Color? color;
  final String? badge;
  final int? percent;
  final bool active;
  final Color? dryerInk;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final dryerInk = this.dryerInk;
    final color = this.color;
    final percent = this.percent;
    // A translucent filament reads as it shows over the card, not as its hex.
    final shown = color == null
        ? null
        : Color.alphaBlend(color, t.overlaySurface);
    final ink = shown == null ? t.textTertiary : _inkOn(shown);
    final badge = this.badge;
    return SizedBox.square(
      dimension: DashSize.d40,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (percent != null)
            Positioned.fill(
              child: CircularProgressIndicator(
                value: percent.clamp(0, 100) / 100,
                strokeWidth: DashBar.thin,
                color: active ? t.accentGreen : t.textTertiary,
                backgroundColor: t.gaugeTrack,
              ),
            ),
          Container(
            width: percent == null ? DashSize.d32 : DashSize.d24,
            height: percent == null ? DashSize.d32 : DashSize.d24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              // [shown], not [color]: the ink is chosen against what is painted.
              color: shown,
              shape: BoxShape.circle,
              // The edge keeps a white spool visible on a light card and a
              // black one on a dark card.
              border: Border.all(
                color: t.textTertiary,
                width: DashStroke.hairline,
              ),
            ),
            child: badge == null
                ? null
                // Clamped so the number stays inside the fixed circle; the row
                // still reads it out at full size.
                : MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.3,
                    child: Text(
                      badge,
                      style: TextStyle(
                        fontFamily: DashTokens.fontMono,
                        fontSize: DashFontSize.micro,
                        fontWeight: DashWeight.bold,
                        color: ink,
                      ),
                    ),
                  ),
          ),
          if (dryerInk != null)
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                width: DashIcon.sm,
                height: DashIcon.sm,
                decoration: BoxDecoration(
                  color: t.overlaySurface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.local_fire_department,
                  size: DashIcon.xs,
                  color: dryerInk,
                  semanticLabel: AppLocalizations.of(context).amsDryer,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Black or white, whichever has the higher WCAG contrast on [colour]. Not
/// `ThemeData.estimateBrightnessForColor`: it turns to black only above
/// luminance 0.34, where contrast flips at about 0.18, and left green and
/// orange spools with a white number at 2.9:1.
Color _inkOn(Color colour) {
  final l = colour.computeLuminance();
  return (l + 0.05) / 0.05 >= 1.05 / (l + 0.05) ? Colors.black : Colors.white;
}

/// Tappable humidity/temperature metadata in the AMS header (opens history).
class _AmsMeta extends StatelessWidget {
  const _AmsMeta({required this.icon, required this.text, required this.onTap});

  final IconData icon;
  final String text;

  /// Null where there is no history to open — the chip stays as a reading.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return _AmsChip(
      icon: icon,
      color: t.textTertiary,
      text: text,
      onTap: onTap,
    ).tagged('printer.ams_meta');
  }
}

/// "25% · 56°", the AMS 3H dryer's readings; null without a dryer or a reading.
String? _dryerReadings(AmsUnit unit) {
  if (!unit.hasDryer) return null;
  final humidity = unit.dryerHumidity;
  final temp = unit.dryerTemp;
  final parts = [
    if (humidity != null) '$humidity%',
    if (temp != null) '${temp.toStringAsFixed(0)}°',
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// The AMS 3H dryer's own humidity and temperature, apart from the unit's.
/// No history to open: the server records only the unit's readings.
class _AmsDryerChip extends StatelessWidget {
  const _AmsDryerChip({required this.unit, required this.ink});

  final AmsUnit unit;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Semantics(
      label: AppLocalizations.of(context).amsDryer,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: unit.isDryerActive
              ? t.accentOrange.withValues(alpha: DashAlpha.wash)
              : null,
          borderRadius: BorderRadius.circular(DashRadius.sm),
        ),
        child: _AmsChip(
          icon: Icons.local_fire_department,
          color: ink,
          text: _dryerReadings(unit)!,
          onTap: null,
        ),
      ),
    ).tagged('printer.ams_dryer');
  }
}

/// An icon and a mono label in the AMS header, shared by the readings and the
/// drying control. It paints as small as it always did but its touch target is
/// 48 dp both ways: the readings open their history and the control opens the
/// drying sheet, and 45 × 24 dp is under what a thumb hits.
class _AmsChip extends StatelessWidget {
  const _AmsChip({
    required this.icon,
    required this.color,
    required this.text,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(DashRadius.sm),
      child: Container(
        constraints: const BoxConstraints(
          minWidth: kMinInteractiveDimension,
          minHeight: kMinInteractiveDimension,
        ),
        // No `alignment:` — it wraps the child in an Align that grows to every
        // pixel of width the Wrap offers, one chip per line.
        padding: const EdgeInsets.symmetric(horizontal: DashSpace.xs),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: DashIcon.xs, color: color),
            const SizedBox(width: DashSpace.xs),
            // Wraps rather than overflows: the drying control with the AMS 3H
            // dryer's readings is wider than a phone at 200 % text.
            Flexible(
              child: Text(text, style: t.monoLabel.copyWith(color: color)),
            ),
          ],
        ),
      ),
    );
  }
}

/// How an AMS's drying state is drawn, on the chip and in the sheet alike: a
/// parked timer (neutral), a running cycle (heat colour, time left) or none.
/// [noTimer] is the label when there is no countdown to show: "Dry" on the
/// chip (idle, or a cycle cooling down), "Drying" in the sheet, which draws
/// running units only.
({IconData icon, Color color, String label}) _dryLook(
  AmsUnit unit,
  DashTokens t,
  AppLocalizations l10n, {
  required String noTimer,
}) {
  if (unit.isDryingParked) {
    return (
      icon: Icons.hourglass_empty,
      color: t.textTertiary,
      label: l10n.ctrlDryNotRunning,
    );
  }
  if (!unit.isDrying) {
    return (
      icon: Icons.wb_sunny_outlined,
      color: t.textTertiary,
      label: noTimer,
    );
  }
  final remain = unit.dryTime ?? 0;
  return (
    icon: Icons.local_fire_department,
    color: t.accentOrangeInk,
    label: remain > 0 ? formatMinutes(l10n, remain) : noTimer,
  );
}

/// AMS header dry control: a compact chip. While drying it shows the remaining
/// time in the accent-orange heat colour; idle it reads "Dry". Tapping opens
/// [_DryingSheet]. Hidden when control is forbidden.
class _AmsDryControl extends ConsumerWidget {
  const _AmsDryControl({
    required this.printerId,
    required this.amsId,
    required this.amsLabel,
    required this.unit,
  });

  final int printerId;
  final int amsId;
  final String amsLabel;
  final AmsUnit unit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final forbidden = ref.watch(
      controlRefusedProvider(ControlPermission.control),
    );
    if (forbidden) return const SizedBox.shrink();

    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final look = _dryLook(unit, t, l10n, noTimer: l10n.ctrlDry);
    final readings = _dryerReadings(unit);

    return _AmsChip(
      icon: look.icon,
      color: look.color,
      text: readings == null ? look.label : '${look.label} · $readings',
      onTap: () => showAmsDryingSheet(
        context,
        ref,
        printerId: printerId,
        amsId: amsId,
        amsLabel: amsLabel,
        unit: unit,
      ),
    ).tagged('printer.drying');
  }
}

/// Bottom sheet to start/stop AMS drying for one unit. While a cycle runs it
/// shows the remaining time and a Stop button; idle it offers temperature
/// (45–85 °C) and duration (1–24 h) pickers and a Start button. Filament is
/// backfilled server-side from the loaded tray.
class _DryingSheet extends ConsumerStatefulWidget {
  const _DryingSheet({
    required this.printerId,
    required this.amsId,
    required this.amsLabel,
    required this.unit,
  });

  final int printerId;
  final int amsId;
  final String amsLabel;
  final AmsUnit unit;

  @override
  ConsumerState<_DryingSheet> createState() => _DryingSheetState();
}

class _DryingSheetState extends ConsumerState<_DryingSheet> {
  static const _durationPresets = [4, 6, 8, 12];

  String _filament = 'PLA';
  int _temp = 55;
  int _hours = 4;
  bool _busy = false;

  /// The table the pickers seed from — the server's own, or the bundled
  /// fallback until its settings have arrived.
  Map<String, DryPreset> _presets = defaultDryingPresets;

  /// Whether anything here has been chosen by hand. The server's table can land
  /// after this sheet opened — on a cold start it usually does — and it is
  /// adopted then, but only while this is false: a table arriving under the
  /// user's finger must not move a temperature they have just set.
  bool _touched = false;

  DryStartMode _startMode = DryStartMode.now;
  int _delayMinutes = 60;

  /// Chosen in [DryStartMode.atTime]; null until the picker has run once.
  DateTime? _startAt;

  /// AMS-HT tops out at 85 °C; AMS 2 Pro at 65 °C.
  bool get _isHt => widget.unit.isHtDryModule;
  int get _maxTemp => _isHt ? 85 : 65;
  List<int> get _tempPresets =>
      _isHt ? const [45, 65, 75, 85] : const [45, 55, 65];

  @override
  void initState() {
    super.initState();
    // Directly, not through `setState`: this runs before the first build.
    _adopt(ref.read(dryingPresetsProvider));
  }

  /// The material the sheet opens on, as the web's drying popover picks it:
  /// the first loaded tray, and on an AMS 3H the first in its dryer's slots,
  /// the only ones it dries (`openDryingPopover`).
  String? get _seedType {
    final unit = widget.unit;
    final trays = unit.trays ?? const <AmsTray>[];
    final dryer = unit.isAms3h ? unit.dryerSlots : const <int>[];
    for (final (i, tray) in trays.indexed) {
      if (dryer.isNotEmpty && !dryer.contains(unit.slotAt(i))) continue;
      final type = tray.trayType;
      if (type != null && type.isNotEmpty) return type;
    }
    return null;
  }

  /// Takes [presets] as the table to seed from, and re-seeds the pickers.
  void _adopt(Map<String, DryPreset> presets) {
    _presets = presets;
    _filament = dryingPresetKey(_seedType, presets);
    // A table the server configured need not contain PLA — open on the first
    // filament it does have, so the dropdown always has its own value in it.
    if (!_presets.containsKey(_filament)) {
      _filament = _presets.keys.firstOrNull ?? _filament;
    }
    _applyFilament(_filament);
  }

  /// Selecting a filament sets the recommended temp + duration for this AMS
  /// module type (AMS 2 Pro vs AMS-HT). The user can still fine-tune the
  /// sliders. Callers own the `setState`, because two of them also have to
  /// record that the choice was the user's.
  ///
  /// A preset above what the module can reach is clamped rather than offered:
  /// the server validates 45-85 °C whatever the module is, while an AMS 2 Pro
  /// stops at 65, so a table configured for AMS-HT must not send a temperature
  /// this hardware cannot hold.
  void _applyFilament(String filament) {
    final p = _presets[filament];
    _filament = filament;
    if (p != null) {
      _temp = (_isHt ? p.htTemp : p.temp).clamp(45, _maxTemp);
      _hours = (_isHt ? p.htHours : p.hours).clamp(1, 24);
    }
  }

  Future<void> _run(Future<ActionOutcome> Function() action) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    final result = await action();
    if (!mounted) return;
    navigator.pop();
    snackOutcome(messenger, result, l10n);
  }

  /// Hands the run to the server's scheduler instead of the printer.
  ///
  /// The sheet stays open until the server answers, and closes on the way out.
  /// The handles are still taken first, because the user can dismiss it under
  /// the request — see [detachFrom].
  Future<void> _schedule(DateTime startAfter) async {
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final (:providers, :messenger) = detachFrom(context);
    final repository = providers.read(scheduledDryingRepositoryProvider);
    setState(() => _busy = true);
    try {
      await repository.create(
        printerId: widget.printerId,
        amsId: widget.amsId,
        temp: _temp,
        durationHours: _hours,
        filament: _filament,
        startAfter: startAfter,
      );
      providers.invalidate(scheduledDryingsProvider);
      if (mounted) navigator.pop();
      messenger.snack(l10n.ctrlDryScheduled, clearQueue: true);
    } on AppApiException catch (e) {
      showApiFailure(
        mounted ? messenger : null,
        e,
        l10n,
        action: 'drying.schedule',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// No `firstDate`: a run can only be scheduled forward, so today is the
  /// earliest day worth showing.
  Future<void> _pickStartAt() async {
    final picked = await pickDateTime(context, initial: _startAt);
    if (picked == null || !mounted) return;
    setState(() => _startAt = picked);
  }

  @override
  Widget build(BuildContext context) {
    // The server's settings are fetched once per session and can land after
    // this sheet opened — see [_touched].
    ref.listen(dryingPresetsProvider, (_, next) {
      if (mounted && !_touched) setState(() => _adopt(next));
    });

    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final drying = widget.unit.isDrying;

    return logTag(
      'sheet.drying',
      FittedSheetSurface(
        child: // Scrollable, and `Flexible` so a short sheet still ends where
            // its content does: filament, two sliders, the start-time picker
            // and the button are more than a 360×640 screen has room for at a
            // large system text size, and a sheet that overflows hides its
            // own Start button.
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  DashSpace.gutter,
                  DashSpace.lg,
                  DashSpace.gutter,
                  DashSpace.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(l10n.ctrlDry, style: t.titleLg),
                        const Spacer(),
                        Text(
                          widget.amsLabel,
                          style: t.body.copyWith(color: t.textSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: DashSpace.lg),
                    // Above both bodies: it explains a running cycle nobody
                    // started just as much as it explains one about to be.
                    const _AutoDryingNote(),
                    if (drying)
                      ..._runningBody(t, l10n)
                    else
                      ..._setupBody(t, l10n),
                  ],
                ),
              ),
            ),
      ),
    );
  }

  List<Widget> _runningBody(DashTokens t, AppLocalizations l10n) {
    final look = _dryLook(widget.unit, t, l10n, noTimer: l10n.ctrlDrying);
    return [
      Center(
        child: Column(
          children: [
            Icon(look.icon, size: DashIcon.xl, color: look.color),
            const SizedBox(height: DashSpace.sm),
            Text(
              look.label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: DashTokens.fontMono,
                fontSize: DashFontSize.hero,
                fontWeight: DashWeight.bold,
                color: look.color,
              ),
            ),
            if (widget.unit.isDryingParked) ...[
              const SizedBox(height: DashSpace.sm),
              Text(
                l10n.ctrlDryNotRunningHint,
                textAlign: TextAlign.center,
                style: t.bodySoft,
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: DashSpace.xl),
      _SheetButton(
        label: l10n.ctrlStop,
        id: 'drying.stop',
        busy: _busy,
        onTap: _busy
            ? null
            : () => _run(
                () => ref
                    .read(controlsProvider.notifier)
                    .stopDrying(widget.printerId, amsId: widget.amsId),
              ),
      ),
    ];
  }

  List<Widget> _setupBody(DashTokens t, AppLocalizations l10n) => [
    if (widget.unit.isAms3h && widget.unit.dryerSlots.length == 2) ...[
      Text(
        l10n.dryAms3hSlots(
          widget.unit.dryerSlots[0] + 1,
          widget.unit.dryerSlots[1] + 1,
        ),
        style: t.bodySoft,
      ),
      const SizedBox(height: DashSpace.md),
    ],
    dashCombo<String>(
      context,
      id: 'drying.filament',
      initialSelection: _filament,
      menuHeight: 280,
      label: Text(l10n.ctrlDryFilament),
      textStyle: t.bodyStrong,
      // Tighter than the form chrome: this one sits inside a card, where
      // the 14 px radius and the taller field read as a second card.
      decorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.subCard,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: DashSpace.lg,
          vertical: DashSpace.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DashRadius.md),
          borderSide: BorderSide(color: t.subCardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DashRadius.md),
          borderSide: BorderSide(color: t.subCardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(DashRadius.md),
          borderSide: BorderSide(color: t.accentGreen),
        ),
      ),
      onSelected: (v) {
        if (v == null) return;
        setState(() {
          _touched = true;
          _applyFilament(v);
        });
      },
      entries: [
        // Preset keys are Bambu material names, so the pick rides in the
        // `mat` field instead of turning the identifier into content.
        for (final f in _presets.keys)
          DropdownMenuEntry(
            value: f,
            label: f,
            labelWidget: logTagMaterial('drying.filament_option', f, Text(f)),
          ),
      ],
    ),
    const SizedBox(height: DashSpace.lg),
    _DrySlider(
      id: 'drying.temp',
      label: l10n.ctrlDryTemp,
      valueText: '$_temp°',
      value: _temp,
      min: 45,
      max: _maxTemp,
      presets: _tempPresets,
      presetLabel: (p) => '$p°',
      onChanged: (v) => setState(() {
        _touched = true;
        _temp = v;
      }),
    ),
    const SizedBox(height: DashSpace.lg),
    _DrySlider(
      id: 'drying.hours',
      label: l10n.ctrlDryDuration,
      valueText: l10n.ctrlDryHours(_hours),
      value: _hours,
      min: 1,
      max: 24,
      presets: _durationPresets,
      presetLabel: (p) => l10n.ctrlDryHours(p),
      onChanged: (v) => setState(() {
        _touched = true;
        _hours = v;
      }),
    ),
    ..._startWhen(l10n),
    const SizedBox(height: DashSpace.xl),
    // Two buttons rather than one with a chosen id: an identifier picked by
    // an expression is invisible to the scan that keeps the log's action
    // tags pointing at real controls (`action_tag_vocabulary_test`).
    if (_startMode == DryStartMode.now)
      _SheetButton(
        label: l10n.ctrlDryStart,
        id: 'drying.start',
        filled: true,
        busy: _busy,
        onTap: _busy ? null : _submit,
      )
    else
      _SheetButton(
        label: l10n.ctrlDrySchedule,
        id: 'drying.schedule',
        filled: true,
        busy: _busy,
        onTap: _busy ? null : _submit,
      ),
  ];

  /// The start-time picker, on a server that has somewhere to put a schedule.
  ///
  /// Before any answer the sheet shows nothing rather than a picker that could
  /// vanish under the user's finger; the listing behind it runs whenever a
  /// drying-capable card is built, so by the time this sheet opens it has
  /// almost always answered.
  List<Widget> _startWhen(AppLocalizations l10n) {
    // A 403 on scheduling takes the picker away while the sheet is open; the
    // mode it set has to go with it, or the button below keeps scheduling.
    ref.listen(scheduledDryingSupportedProvider, (_, next) {
      if (!next.orFalse) setState(() => _startMode = DryStartMode.now);
    });
    final offered = ref.watch(scheduledDryingSupportedProvider).orFalse;
    if (!offered) return const [];
    return [
      const SizedBox(height: DashSpace.lg),
      _DryStartPicker(
        mode: _startMode,
        delayMinutes: _delayMinutes,
        at: _startAt,
        onMode: (v) => setState(() => _startMode = v),
        onDelay: (v) => setState(() => _delayMinutes = v),
        onPickTime: _pickStartAt,
      ),
    ];
  }

  /// Start now, or schedule — one button, because the mode above it already
  /// says which of the two it is.
  void _submit() {
    final l10n = AppLocalizations.of(context);
    final start = dryingStart(
      mode: _startMode,
      delayMinutes: _delayMinutes,
      at: _startAt,
    );
    final problem = start.problem;
    if (problem != null) {
      ScaffoldMessenger.of(context).snack(switch (problem) {
        DryingStartProblem.noTimePicked => l10n.ctrlDryPickTime,
        DryingStartProblem.timeInPast => l10n.ctrlDryScheduleTimePast,
      }, clearQueue: true);
      return;
    }
    final startAfter = start.startAfter;
    if (startAfter == null) {
      _run(
        () => ref
            .read(controlsProvider.notifier)
            .startDrying(
              widget.printerId,
              amsId: widget.amsId,
              temp: _temp,
              duration: _hours,
              filament: _filament,
            ),
      );
      return;
    }
    _schedule(startAfter);
  }
}

/// Labelled value + slider (with −/+ steppers and presets) used twice in the
/// drying sheet (temperature and duration).
class _DrySlider extends StatelessWidget {
  const _DrySlider({
    required this.id,
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.presets,
    required this.presetLabel,
    required this.onChanged,
  });

  /// Diagnostic prefix for this row's controls (`drying.temp` →
  /// `drying.temp_slider`, `drying.temp_preset`, …). The drying sheet builds two
  /// of these rows, so a tag baked into the widget could not say whether the
  /// user changed the temperature or the hours.
  final String id;

  final String label;
  final String valueText;
  final int value;
  final int min;
  final int max;
  final List<int> presets;
  final String Function(int) presetLabel;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Text(label, style: t.body.copyWith(color: t.textSecondary)),
            const Spacer(),
            Text(valueText, style: t.monoTitle),
          ],
        ),
        _StepSlider(
          value: value,
          min: min,
          max: max,
          activeColor: t.accentOrange,
          // Without it a reader announces the position as a percentage
          // ("25%"), which says nothing about a dryer: the same wording
          // the presets carry is what the value means.
          semanticFormatter: (v) => presetLabel(v.round()),
          onChanged: onChanged,
          presets: presets,
          presetLabel: presetLabel,
          presetGap: DashSpace.sm,
          idFor: (part) => '${id}_$part',
          lessLabel: '$label −1',
          moreLabel: '$label +1',
        ),
      ],
    );
  }
}

/// Physical slot identification for spool assignment from a row.
class _SlotRef {
  const _SlotRef({
    required this.printerId,
    required this.printerName,
    required this.amsId,
    required this.trayId,
    required this.label,
    required this.printing,
    required this.connected,
    this.loadTrayId,
    this.canRereadRfid = false,
    this.tagUid,
    this.trayUuid,
    this.tagBound = false,
    this.tagSpool,
    this.trayInfoIdx,
    this.trayColour,
    this.caliIdx,
    this.k,
    this.nozzleDiameter,
    this.nozzleFlow,
    this.rackHotend,
    this.printerModel,
    this.extruderId,
    this.filaSwitch,
    this.fedFrom,
  });

  final int printerId;
  final String? printerName;
  final int amsId;
  final int trayId;

  /// Readable slot label (e.g., "AMS-A · 2" or "Left extruder").
  final String label;

  /// Whether a job is actively running on this printer. A paused one does not
  /// count: swapping a run-out spool is the reason people pause. Read from the
  /// status the card already renders rather than from the shared statuses map,
  /// so the slot the user tapped and the state that disables it come from one
  /// frame.
  final bool printing;

  /// The printer answers: false for the few seconds the card keeps the last
  /// known filament after it drops off, when a command is a 400.
  final bool connected;

  /// Global tray number for the load command, or null where this server cannot
  /// address the slot by it (an AMS-HT before 1.3.0, a rack input) — see
  /// [amsLoadTrayId].
  final int? loadTrayId;

  /// Whether the slot has a tag to re-read. False for external spools: they
  /// have no RFID reader, and the web hides the action there too.
  final bool canRereadRfid;

  /// RFID identity of the spool sitting in the slot, for matching it against
  /// the inventory and for [canRegisterSpool].
  ///
  /// Left null for external spools even when the firmware reports a tag: the
  /// route that registers a slot looks it up in the printer's `ams` array, and
  /// an external spool is reported outside it, so it could only ever answer
  /// "slot is empty"
  /// (`backend/app/api/routes/inventory.py::create_spool_from_slot`).
  final String? tagUid;
  final String? trayUuid;

  /// Whether the server binds this slot's spool by its RFID tag — Spoolman
  /// mode with a tag read ([AssignedSpools.tagBinds]).
  final bool tagBound;

  /// The spool that tag is bound to, when the shelf has it.
  final Spool? tagSpool;

  /// Whether the sheet locks assigning: only once the tag names a spool. The
  /// web disables Assign for an unknown tag too and offers Link instead, which
  /// the app has not got — and there the server charges usage to the slot
  /// assignment (`spoolman_tracking.py`), so assigning still works.
  bool get lockedByTag => tagBound && tagSpool != null;

  /// Whether a spool can be created out of what this slot holds. Needs a
  /// readable tag — a tagless slot has no identity to re-link to, so the
  /// server refuses one rather than mint a fresh row per confirm.
  bool get canRegisterSpool =>
      normalizeTrayUuid(trayUuid).isNotEmpty ||
      normalizeTagUid(tagUid).isNotEmpty;

  /// What the printer currently holds in this slot, for the configuration
  /// sheet: the filament id identifies the preset in force, the colour is what
  /// the picker opens on.
  final String? trayInfoIdx;
  final String? trayColour;

  /// Calibration profile the slot is printing with, so the sheet reopens on it
  /// rather than offering to drop the printer back to its default K.
  final int? caliIdx;
  final double? k;

  /// Diameter of the nozzle this slot feeds, or null when the printer has not
  /// reported its nozzles.
  final String? nozzleDiameter;
  final NozzleFlow? nozzleFlow;
  final RackHotend? rackHotend;

  /// Short model code, so the picker can hide presets meant for another
  /// printer.
  final String? printerModel;

  /// Nozzle this slot feeds on a dual-extruder printer, null on a single one.
  final int? extruderId;

  /// The printer's Filament Track Switch, null on one without the accessory.
  /// Read from the frame the card is rendering rather than from the shared
  /// statuses map, for the same reason [printing] is: the slot the user tapped
  /// and the question the sheet asks about it come from one frame.
  ///
  /// Left null for the external holder, which never asks the question: its two
  /// tray numbers name the side outright, and a switch cannot be fitted
  /// alongside one anyway.
  final FilaSwitch? filaSwitch;

  /// Which AMS slot each hotend is fed from, keyed by extruder id. Only read to
  /// grey out a hotend that already holds this very slot.
  final Map<int, ExtruderSlot>? fedFrom;

  AmsSlotTarget get configTarget => AmsSlotTarget(
    printerId: printerId,
    amsId: amsId,
    trayId: trayId,
    label: label,
    printerName: printerName,
    printerModel: printerModel,
    nozzleDiameter: nozzleDiameter,
    nozzleFlow: nozzleFlow,
    rackHotend: rackHotend,
    currentFilamentId: trayInfoIdx,
    currentColour: trayColour,
    currentCaliIdx: caliIdx,
    currentK: k,
    extruderId: extruderId,
  );
}

/// Printer-side filament actions for one slot: load it, unload whatever is in
/// the extruder, re-read the slot's RFID tag.
///
/// A refused control hides the buttons that needed it — the same rule the drying
/// control follows — and the tag re-read sits behind its own permission, so the
/// two disappear independently. While the printer prints, whatever is left stays
/// visible but disabled: these actions interrupt the filament path, and a job is
/// exactly what they would ruin.
class _SlotActions extends ConsumerWidget {
  const _SlotActions({required this.slot});

  final _SlotRef slot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final canDrive = !ref.watch(
      controlRefusedProvider(ControlPermission.control),
    );
    final canReread =
        slot.canRereadRfid &&
        !ref.watch(controlRefusedProvider(ControlPermission.amsRfid));
    // Load and unload share one gate and one row: both address the slot by its
    // global tray number, so a slot that has none can offer neither.
    final loadTrayId = slot.loadTrayId;
    final canLoad = canDrive && loadTrayId != null;
    // Configuring needs nothing but `printers:control`, so it survives where
    // loading does not: an AMS-HT slot on a server before 1.3.0 has no global
    // tray number to load by, and the configure route addresses it by unit and
    // slot like any other.
    if (!canDrive && !canReread) return const SizedBox.shrink();

    final busy = ref.watch(
      controlsProvider.select(
        (s) => s.pendingFor(slot.printerId).isBusy(ControlAction.ams),
      ),
    );
    final enabled = !busy && !slot.printing && slot.connected;
    final controls = ref.read(controlsProvider.notifier);

    // Two equal halves and a full-width third, rather than a Wrap: the buttons
    // are three different lengths, and letting them flow left them ragged with
    // a stray one on its own line.
    final load = OutlinedButton.icon(
      onPressed: enabled && canLoad
          ? () => _startSlotLoad(
              context,
              l10n,
              controls,
              slot,
              loadTrayId,
              beforeSend: () => Navigator.of(context).pop(),
            )
          : null,
      icon: const Icon(Icons.login, size: DashIcon.md),
      label: Text(l10n.amsLoad),
    ).tagged('assign_spool.ams_load');

    final unload = OutlinedButton.icon(
      onPressed: enabled
          ? () => _unloadSlot(
              context,
              l10n,
              controls,
              slot,
              loadTrayId,
              beforeSend: () => Navigator.of(context).pop(),
            )
          : null,
      icon: const Icon(Icons.logout, size: DashIcon.md),
      label: Text(l10n.amsUnload),
    ).tagged('assign_spool.ams_unload');

    final reread = OutlinedButton.icon(
      onPressed: enabled
          ? () => _runSlotAction(
              context,
              l10n,
              beforeSend: () => Navigator.of(context).pop(),
              () => controls.refreshAmsSlot(
                slot.printerId,
                amsId: slot.amsId,
                slotId: slot.trayId,
              ),
              l10n.amsRfidRereadStarted,
            )
          : null,
      icon: const Icon(Icons.nfc, size: DashIcon.md),
      label: Text(l10n.amsRfidReread),
    ).tagged('assign_spool.rfid_reread');

    // Opening the configuration is not itself a command, so it stays available
    // mid-print: reading what a slot is set to is harmless, and the sheet's own
    // buttons are what the job blocks.
    final configure = OutlinedButton.icon(
      onPressed: busy ? null : () => _openConfig(context),
      icon: const Icon(Icons.tune, size: DashIcon.md),
      label: Text(l10n.amsSlotConfigure),
    ).tagged('assign_spool.configure');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.amsSlotFilament, style: theme.textTheme.labelLarge),
        const SizedBox(height: DashSpace.sm),
        if (canLoad)
          Row(
            children: [
              Expanded(child: load),
              const SizedBox(width: DashSpace.sm),
              Expanded(child: unload),
            ],
          ),
        if (canLoad && canReread) const SizedBox(height: DashSpace.sm),
        if (canReread) reread,
        if (canDrive) ...[
          if (canLoad || canReread) const SizedBox(height: DashSpace.sm),
          configure,
        ],
        if (slot.printing) ...[
          const SizedBox(height: DashSpace.sm),
          Text(
            l10n.amsActionsWhilePrinting,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: DashSpace.lg),
      ],
    );
  }

  /// Swaps this sheet for the slot configuration one. The assignment sheet
  /// closes first so the back gesture returns to the card, not to a list the
  /// user is done with.
  void _openConfig(BuildContext context) {
    Navigator.of(context).pop();
    dashSheet<void>(
      context,
      builder: (_) => AmsSlotConfigSheet(target: slot.configTarget),
    );
  }
}

/// Runs one of the slot's commands and says how it went. [beforeSend] runs
/// just before the command goes out; the sheet closes itself there, because
/// these actions take tens of seconds at the printer and there is nothing to
/// watch meanwhile.
///
/// [wordFailure] is for a status this route means something specific by, which
/// the generic wording would bury; anything it answers null for falls through
/// to `messageFor`.
Future<void> _runSlotAction(
  BuildContext context,
  AppLocalizations l10n,
  Future<ActionOutcome> Function() action,
  String startedMessage, {
  VoidCallback? beforeSend,
  String? Function(ApiException error)? wordFailure,
  Duration startedFor = const Duration(seconds: 4),
}) async {
  final messenger = ScaffoldMessenger.of(context);
  beforeSend?.call();
  final outcome = await action();
  final failure = switch (outcome) {
    ActionFailed(error: final ApiException e) => wordFailure?.call(e),
    _ => null,
  };
  final message = failure ?? outcome.messageFor(l10n);
  messenger.snack(
    message ?? startedMessage,
    duration: message == null ? startedFor : const Duration(seconds: 4),
    clearQueue: true,
  );
}

/// Unloads [slot]. Naming the slot is what tells two hotends apart: `tray_now`
/// is one value for the whole printer, so an unaddressed unload on a
/// dual-nozzle machine empties whichever hotend that field happens to name, not
/// the slot asked about. A server that does not know the parameter ignores it
/// and keeps the old printer-wide behaviour.
Future<void> _unloadSlot(
  BuildContext context,
  AppLocalizations l10n,
  ControlsNotifier controls,
  _SlotRef slot,
  int? loadTrayId, {
  VoidCallback? beforeSend,
}) => _runSlotAction(
  context,
  l10n,
  () => controls.amsUnload(slot.printerId, trayId: loadTrayId),
  // The AMS 3H cannot rewind: the printer then waits for a hand pull, which
  // the web says in a warning toast (`printers.toast.unloadAms3h`).
  slot.amsId == ams3hUnit
      ? l10n.amsUnloadAms3h(slot.trayId + 1)
      : l10n.amsUnloadStarted,
  startedFor: slot.amsId == ams3hUnit
      ? const Duration(seconds: 8)
      : const Duration(seconds: 4),
  beforeSend: beforeSend,
  // The one status this route answers for a reason the user can act on, and
  // which "server returned error 409" would hide.
  wordFailure: (e) => e.statusCode == 409 ? l10n.amsUnloadSlotNotLoaded : null,
);

/// Loads [slot], asking which hotend to feed first where that question has an
/// answer the printer cannot work out for itself.
///
/// Without a Filament Track Switch every AMS is wired to one hotend and the
/// firmware derives the target, so the command names none. With one fitted the
/// AMS is bound to a switch inlet instead and both hotends are reachable — the
/// firmware then has nothing to derive from and drops a command that does not
/// say where the filament is going. Bambu Studio asks the same question in the
/// same place.
Future<void> _startSlotLoad(
  BuildContext context,
  AppLocalizations l10n,
  ControlsNotifier controls,
  _SlotRef slot,
  int loadTrayId, {
  VoidCallback? beforeSend,
}) async {
  final filaSwitch = slot.filaSwitch;
  // The external holder answers the question by itself — its two tray numbers
  // name the side (254 = Ext-L, 255 = Ext-R) — and a switch cannot be fitted
  // alongside one anyway: it would occupy an extruder channel permanently,
  // which is why Bambu's own guidance is to take the switch off first.
  final asks = (filaSwitch?.installed ?? false) && slot.amsId != 255;
  if (!asks) {
    await _runSlotAction(
      context,
      l10n,
      () => controls.amsLoad(slot.printerId, loadTrayId),
      l10n.amsLoadStarted,
      beforeSend: beforeSend,
      // The server refuses a rack AMS slot with no filament to feed: an AMS 3H
      // slot it has not pulled any into, an AMS 3P slot with no filament set
      // (`printers.py` `ams_load`).
      wordFailure: (e) => switch ((e.statusCode, slot.amsId)) {
        (409, ams3hUnit) => l10n.amsLoadAms3hEmpty(slot.trayId + 1),
        (409, ams3pUnit) => l10n.amsLoadAms3pEmpty(slot.trayId + 1),
        _ => null,
      },
    );
    return;
  }
  if (!filaSwitch!.ready) {
    // Nothing can be routed until every AMS is bound to an inlet, so say so
    // rather than send a command the firmware would drop whatever hotend it
    // named. The sheet stays open — the fix is on the printer's own screen,
    // and the user comes back to the same slot.
    ScaffoldMessenger.of(context).snack(l10n.amsSwitchNotReady);
    return;
  }
  final extruderId = await _askFeedDirection(context, l10n, slot);
  if (extruderId == null || !context.mounted) return;
  await _runSlotAction(
    context,
    l10n,
    () => controls.amsLoad(slot.printerId, loadTrayId, extruderId: extruderId),
    l10n.amsLoadStarted,
    beforeSend: beforeSend,
  );
}

/// Asks which hotend to feed, or answers null when the user backs out.
///
/// A hotend already fed from this very slot is offered as disabled: loading it
/// again is a no-op the printer would accept and then do nothing about. The
/// pairing is the one the question was asked on — a slot that becomes loaded
/// while the dialog is up costs one refused command, which is a far smaller
/// trap than a button that moves under the finger.
Future<int?> _askFeedDirection(
  BuildContext context,
  AppLocalizations l10n,
  _SlotRef slot,
) {
  final fed = slot.fedFrom;
  bool alreadyFed(int extruderId) =>
      fed?[extruderId]?.holds(amsId: slot.amsId, slotId: slot.trayId) ?? false;

  Widget option(BuildContext ctx, int extruderId, String label, String id) {
    final taken = alreadyFed(extruderId);
    return logTag(
      id,
      OutlinedButton(
        onPressed: taken ? null : () => Navigator.pop(ctx, extruderId),
        child: Text(taken ? '$label — ${l10n.amsFeedAlreadyLoaded}' : label),
      ),
    );
  }

  return showDialog<int>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.amsFeedTitle(slot.label)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.amsFeedPrompt),
          const SizedBox(height: DashSpace.lg),
          option(ctx, 1, l10n.extruderLeft, 'feed_direction.left'),
          const SizedBox(height: DashSpace.sm),
          option(ctx, 0, l10n.extruderRight, 'feed_direction.right'),
        ],
      ),
      actions: [
        logTag(
          'feed_direction.cancel',
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
        ),
      ],
    ),
  );
}

/// Loads or unloads one slot from outside its sheet — the single-printer
/// controller's Filament tab — with the sheet's wording, its Filament Track
/// Switch question and its addressing. [unitIndex] null means external spool
/// [index]; otherwise [index] is the slot of that AMS unit. A slot this server
/// cannot address by a global tray number does nothing.
Future<void> runSlotCommand(
  BuildContext context,
  WidgetRef ref, {
  required bool load,
  required PrinterStatus status,
  required int? nozzleCount,
  required int? unitIndex,
  required int index,
}) async {
  final l10n = AppLocalizations.of(context);
  final dual = status.isDualNozzle(nozzleCount);
  final assigned = ref.read(assignedSpoolsProvider(status.id));
  final slot = unitIndex == null
      ? _externalSlotRef(
          l10n: l10n,
          status: status,
          dual: dual,
          spool: shownExternals(status, assigned)[index],
          assigned: assigned,
        )
      : _amsSlotRef(
          status: status,
          dual: dual,
          unit: status.ams![unitIndex],
          unitIndex: unitIndex,
          trayIndex: index,
          assigned: assigned,
          amsHtLoad: ref.read(amsHtLoadProvider).orFalse,
        );
  final loadTrayId = slot.loadTrayId;
  if (loadTrayId == null) return;
  final controls = ref.read(controlsProvider.notifier);
  await (load
      ? _startSlotLoad(context, l10n, controls, slot, loadTrayId)
      : _unloadSlot(context, l10n, controls, slot, loadTrayId));
}

/// "Assign spool to this slot" sheet opened from a filament row. Slot is known
/// from context, so the user picks ONLY the spool. Shows the current assignment
/// (with unassign) and the list of active spools from inventory.
class _AssignSlotSheet extends ConsumerStatefulWidget {
  const _AssignSlotSheet({required this.slot});

  final _SlotRef slot;

  @override
  ConsumerState<_AssignSlotSheet> createState() => _AssignSlotSheetState();
}

class _AssignSlotSheetState extends ConsumerState<_AssignSlotSheet> {
  String _query = '';

  _SlotRef get slot => widget.slot;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final inv = ref.watch(inventoryProvider).value;
    final spools = inv?.spools ?? const <Spool>[];

    Spool? current;
    for (final s in spools) {
      final a = inv?.assignmentFor(s.id);
      if (a != null &&
          a.printerId == slot.printerId &&
          a.amsId == slot.amsId &&
          a.trayId == slot.trayId) {
        current = s;
        break;
      }
    }
    current ??= slot.tagSpool;

    bool assignedElsewhere(Spool s) => inv?.assignmentFor(s.id) != null;
    final offered = [
      for (final s in spools)
        if (!s.isArchived && s.id != current?.id) s,
    ];
    final options =
        [
          for (final s in offered)
            if (s.matchesSearch(_query)) s,
        ]..sort((a, b) {
          final ga = assignedElsewhere(a) ? 1 : 0;
          final gb = assignedElsewhere(b) ? 1 : 0;
          if (ga != gb) return ga - gb;
          return a.remainingWeight.compareTo(b.remainingWeight);
        });

    return logTag(
      'sheet.assign_spool',
      DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.95,
        minChildSize: 0.4,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(
            DashSpace.gutter,
            0,
            DashSpace.gutter,
            DashSpace.xl,
          ),
          children: [
            Text(l10n.inventoryAssignTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: DashSpace.xs),
            Text(
              [?slot.printerName, slot.label].join(' · '),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: DashSpace.lg),
            _SlotActions(slot: slot),
            if (_offersRegister(inv, current)) ...[
              FilledButton.tonalIcon(
                onPressed: () => _registerFromSlot(context, ref, l10n),
                icon: const Icon(Icons.add_circle_outline, size: DashIcon.md),
                label: Text(l10n.inventoryFromSlot),
              ).tagged('assign_spool.add_to_inventory'),
              const SizedBox(height: DashSpace.sm),
              Text(
                l10n.inventoryFromSlotHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const Divider(height: DashSize.d24),
            ],
            if (current != null) ...[
              Text(
                l10n.inventoryAssignCurrent,
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: DashSpace.xs),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: SpoolSwatch(rgba: current.rgba),
                title: Text(current.displayName),
                subtitle: current.remainingFraction != null
                    ? Text(
                        l10n.inventoryRemaining(
                          current.remainingWeight.toStringAsFixed(0),
                        ),
                      )
                    : null,
                onTap: () => _openInInventory(context, current!.id),
                trailing: slot.lockedByTag
                    ? null
                    : TextButton.icon(
                        onPressed: () => _unassign(context, ref, l10n),
                        icon: const Icon(Icons.link_off, size: DashIcon.md),
                        label: Text(l10n.inventoryUnassign),
                      ).taggedMaterial(
                        'assign_spool.unassign',
                        current.material,
                      ),
              ).taggedMaterial('assign_spool.current', current.material),
              const Divider(height: DashSize.d24),
            ],
            if (slot.lockedByTag) ...[
              // Only true of the spool the tag names; one pinned by hand in
              // the meantime (the next AMS sync replaces it) gets no reason.
              if (current?.id == slot.tagSpool?.id)
                Text(
                  l10n.inventoryTagBound,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ] else ...[
              Text(l10n.inventoryAssignPick, style: theme.textTheme.labelLarge),
              const SizedBox(height: DashSpace.sm),
              _spoolSearchRow(l10n),
              const SizedBox(height: DashSpace.sm),
              if (options.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: DashSpace.md),
                  child: Text(
                    // Told apart on purpose: an empty inventory and a search that
                    // matched nothing look identical otherwise, and only one of
                    // them is fixed by clearing the field.
                    offered.isEmpty
                        ? l10n.inventoryEmpty
                        : l10n.noSearchResults(_query),
                    style: theme.textTheme.bodyMedium,
                  ),
                )
              else
                for (final s in options)
                  Builder(
                    builder: (context) {
                      final from = inv?.assignmentFor(s.id);
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: SpoolSwatch(rgba: s.rgba),
                        title: Text(s.displayName),
                        subtitle: Text(
                          [
                            if (s.remainingFraction != null)
                              l10n.inventoryRemaining(
                                s.remainingWeight.toStringAsFixed(0),
                              ),
                            '#${s.id}',
                            if (from != null)
                              [
                                ?from.printerName,
                                assignmentSlotLabel(l10n, from),
                              ].join(' '),
                          ].join(' · '),
                        ),
                        trailing: from != null
                            ? const Icon(Icons.swap_horiz, size: DashIcon.md)
                            : null,
                        onTap: () => _assign(context, ref, l10n, s, from: from),
                      ).taggedMaterial('assign_spool.option', s.material);
                    },
                  ),
            ],
          ],
        ),
      ),
    );
  }

  /// Leaves the printer for the spool's own card on Filaments.
  ///
  /// The row names a spool and until now did nothing when pressed, while the
  /// identical row in the list below assigns — so the one that cannot assign
  /// (it is already here) leads to where the rest of its story is: usage
  /// history, cost, editing.
  void _openInInventory(BuildContext context, int spoolId) {
    Navigator.of(context).pop();
    unawaited(openSpoolInInventory(context, ref, spoolId));
  }

  /// Whether to offer registering what the slot holds as a new spool.
  ///
  /// Four things have to line up, and each one is a request the server would
  /// otherwise refuse or a row it would duplicate:
  ///
  /// * the slot reports a readable RFID tag — see [_SlotRef.canRegisterSpool];
  /// * no spool is pinned here yet;
  /// * the inventory is loaded and does not already know that tag. The route
  ///   creates unconditionally, so offering it for a tag that is already on a
  ///   spool would mint a second one; that spool is in the list below, which
  ///   is where the user should pick it up from;
  /// * the session is not an API key against a Spoolman inventory. Spoolman's
  ///   own from-slot route is gated on `filaments:update`, which sits outside
  ///   the API-key scope allowlist entirely, so it answers 403 to every key
  ///   whatever its scopes (`backend/app/core/auth.py`). Under a JWT it works,
  ///   so only the pair is refused.
  bool _offersRegister(InventoryState? inv, Spool? current) {
    if (current != null || !slot.canRegisterSpool || inv == null) return false;
    if (inv.spoolForTag(tagUid: slot.tagUid, trayUuid: slot.trayUuid) != null) {
      return false;
    }
    final onSpoolman =
        ref.watch(inventoryBackendProvider).value == InventoryBackend.spoolman;
    final keyed = ref.watch(serverProfileProvider)?.authMode == AuthMode.apiKey;
    return !(onSpoolman && keyed);
  }

  /// Registers the slot's spool and pins it there, in the server's one call.
  ///
  /// The sheet closes first, like every other action here. The refusals worth
  /// their own words are the ones the user can act on: a 404 that is the route
  /// missing rather than the printer being away tells them their server is too
  /// old, and both 400s mean the slot stopped reporting a tag since the sheet
  /// was drawn. Everything else — 403 above all, where the server names the
  /// permission — goes through the shared wording.
  Future<void> _registerFromSlot(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    try {
      await ref
          .read(inventoryProvider.notifier)
          .createSpoolFromSlot(slot.printerId, slot.amsId, slot.trayId);
      messenger.snack(l10n.inventoryFromSlotDone);
    } on AppApiException catch (e) {
      showApiFailure(
        messenger,
        e,
        l10n,
        action: 'assign_spool.add_to_inventory',
        message: _registerFailure(e, l10n),
      );
    }
  }

  /// The wording for a refusal this screen says better than the shared one,
  /// or null to fall through to it.
  String? _registerFailure(AppApiException e, AppLocalizations l10n) {
    final detail = e.detail?.toLowerCase() ?? '';
    return switch (e.statusCode) {
      // FastAPI's own "Not Found" for a route that does not exist on this
      // server; the route's own 404 says the printer is not connected.
      404 when detail.contains('not found') =>
        l10n.inventoryFromSlotUnsupported,
      404 => l10n.inventoryFromSlotOffline,
      400 => l10n.inventoryFromSlotNoTag,
      _ => null,
    };
  }

  /// Narrow the list, or skip it entirely by scanning the spool's label.
  ///
  /// Same pair as the Filaments tab, and the same 48pt square beside the field
  /// — this is the other place a spool has to be found, and finding it by
  /// scrolling a hundred rows at the printer is the case both exist to avoid.
  Widget _spoolSearchRow(AppLocalizations l10n) {
    final t = DashTokens.of(context);
    return DashSearchField(
      id: 'assign_spool.search',
      hintText: l10n.inventorySearchHint,
      onChanged: (v) => setState(() => _query = v),
      trailing: [
        Tooltip(
          message: l10n.inventoryScanSpool,
          child: SizedBox(
            width: DashSize.d48,
            height: DashSize.d48,
            child: Material(
              color: t.subCard,
              borderRadius: BorderRadius.circular(DashRadius.lg),
              child: InkWell(
                borderRadius: BorderRadius.circular(DashRadius.lg),
                onTap: () => _scanAndAssign(l10n),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(DashRadius.lg),
                    border: Border.all(color: t.subCardBorder),
                  ),
                  child: Icon(Icons.qr_code_scanner, color: t.textSecondary),
                ),
              ),
            ),
          ),
        ).tagged('assign_spool.scan'),
      ],
    );
  }

  /// Scan a spool's QR label and put it in this slot.
  ///
  /// Straight to the assignment rather than into the search field: the slot is
  /// already known, so a scan says everything the sheet was asking for. It goes
  /// through [_assign], so taking a spool off another slot still asks first.
  Future<void> _scanAndAssign(AppLocalizations l10n) async {
    final messenger = ScaffoldMessenger.of(context);
    final id = await Navigator.of(
      context,
      rootNavigator: true,
    ).push<int>(MaterialPageRoute(builder: (_) => const SpoolScannerScreen()));
    if (id == null || !mounted) return;

    Spool? scanned() {
      for (final s
          in ref.read(inventoryProvider).value?.spools ?? const <Spool>[]) {
        if (s.id == id) return s;
      }
      return null;
    }

    var spool = scanned();
    if (spool == null) {
      // Added on the server since this list was loaded — worth one refresh
      // before telling the user their label is unknown.
      await ref.read(inventoryProvider.notifier).refresh();
      if (!mounted) return;
      spool = scanned();
    }
    if (spool == null) {
      messenger.snack(l10n.inventoryScanNotFound(id));
      return;
    }

    // An archived spool is not offered in the list but is accepted here: the
    // user is holding it against the printer, which outranks a bookkeeping flag.
    final from = ref.read(inventoryProvider).value?.assignmentFor(spool.id);
    if (from != null &&
        from.printerId == slot.printerId &&
        from.amsId == slot.amsId &&
        from.trayId == slot.trayId) {
      // Already where it is being put. Nothing to send, and asking to move it
      // off itself would be nonsense.
      Navigator.of(context).pop();
      messenger.snack(l10n.inventorySpoolAssigned);
      return;
    }
    await _assign(context, ref, l10n, spool, from: from);
  }

  Future<void> _assign(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    Spool spool, {
    SpoolAssignment? from,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    if (from != null) {
      final fromLabel = [
        ?from.printerName,
        assignmentSlotLabel(l10n, from),
      ].join(' · ');
      final ok = await confirmDialog(
        context,
        title: l10n.inventoryReassignTitle,
        message: l10n.inventoryReassignMessage(fromLabel),
        confirmLabel: l10n.inventoryReassignAction,
        id: 'spool_reassign',
      );
      if (!ok || !context.mounted) return;
    }

    Navigator.of(context).pop();
    try {
      final outcome = await ref
          .read(inventoryProvider.notifier)
          .assignSpool(
            SpoolAssignmentDraft(
              spoolId: spool.id,
              printerId: slot.printerId,
              amsId: slot.amsId,
              trayId: slot.trayId,
            ),
            from: from,
          );
      messenger.snack(spoolAssignedMessage(l10n, outcome));
    } on AppApiException catch (e) {
      showApiFailure(messenger, e, l10n, action: 'sheet.assign_spool');
    }
  }

  Future<void> _unassign(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    try {
      await ref
          .read(inventoryProvider.notifier)
          .unassignSpool(slot.printerId, slot.amsId, slot.trayId);
      messenger.snack(l10n.inventorySpoolUnassigned);
    } on AppApiException catch (e) {
      showApiFailure(messenger, e, l10n, action: 'printer.ams_slot');
    }
  }
}

/// Small extruder badge for dual-extruder machines: icon + side (L/R). Active
/// extruder in accent color, others dimmed.
class _ExtruderBadge extends StatelessWidget {
  const _ExtruderBadge({required this.extruder, required this.active});

  final int extruder;
  final bool active;

  bool get _isLeft => extruder == 1;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final color = active ? t.accentGreenInk : t.textTertiary;
    final short = _isLeft ? l10n.extruderLeftShort : l10n.extruderRightShort;
    return Tooltip(
      message: _isLeft ? l10n.extruderLeft : l10n.extruderRight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.print_outlined, size: DashIcon.xs, color: color),
          const SizedBox(width: DashSpace.xs),
          Text(short, style: t.monoLabel.copyWith(color: color)),
        ],
      ),
    );
  }
}
