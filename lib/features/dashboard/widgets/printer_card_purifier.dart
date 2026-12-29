part of 'printer_card.dart';

String _purifierModeLabel(AppLocalizations l10n, AirPurifierMode mode) =>
    switch (mode) {
      AirPurifierMode.auto => l10n.commonAuto,
      AirPurifierMode.max => l10n.airPurifierModeMax,
      AirPurifierMode.standard => l10n.airPurifierModeStandard,
      AirPurifierMode.silent => l10n.airPurifierModeSilent,
      AirPurifierMode.off => l10n.airPurifierModeOff,
    };

/// A no-break space, so the unit never starts a line of its own.
String _pm25Text(int? reading) => reading == null ? '—' : '$reading\u00a0µg/m³';

/// The web's button title (`PrintersPage.tsx`): the mode, then the reading once
/// there is one. [sent] is a mode on its way to the printer.
String _purifierStatusLine(
  AppLocalizations l10n,
  AirPurifierState p,
  AirPurifierMode? sent,
) {
  final mode = sent ?? p.knownMode;
  return [
    mode == null ? p.mode ?? '—' : _purifierModeLabel(l10n, mode),
    if (p.pm25 != null) 'PM2.5\u00a0${_pm25Text(p.pm25)}',
  ].join(' · ');
}

/// Tint and ink.
(Color, Color) _purifierColours(DashTokens t, AirPurifierTone tone) =>
    switch (tone) {
      AirPurifierTone.high => (t.danger, t.dangerInk),
      AirPurifierTone.elevated => (t.warning, t.warningInk),
      AirPurifierTone.off => (t.textTertiary, t.textSecondary),
      AirPurifierTone.normal => (t.accentGreen, t.accentGreenInk),
    };

void _openPurifierSheet(
  BuildContext context,
  int printerId,
  AirPurifierState purifier,
) => dashSurfaceSheet<void>(
  context,
  builder: (_) => _PurifierSheet(printerId: printerId, purifier: purifier),
);

/// The E1 Air Purifier on the standard card (#4064). Opens for a session that
/// may not control too: the readings are in the sheet.
class _PurifierRow extends ConsumerWidget {
  const _PurifierRow({required this.printerId, required this.purifier});

  final int printerId;
  final AirPurifierState purifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final (tint, ink) = _purifierColours(t, purifier.tone);
    final sent = ref.watch(
      controlsProvider.select((s) => s.pendingFor(printerId).airPurifierMode),
    );
    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.md),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(DashRadius.xl),
        clipBehavior: Clip.antiAlias,
        child: logTag(
          'printer.air_purifier',
          InkWell(
            onTap: () => _openPurifierSheet(context, printerId, purifier),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: DashSpace.lg,
                vertical: DashSpace.md,
              ),
              constraints: const BoxConstraints(
                minHeight: kMinInteractiveDimension,
              ),
              decoration: t.tintBox(tint, radius: DashRadius.xl),
              child: Row(
                children: [
                  Icon(Icons.air, size: DashIcon.md, color: ink),
                  const SizedBox(width: DashSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.airPurifier,
                          style: t.titleSm.copyWith(color: ink),
                        ),
                        Text(
                          _purifierStatusLine(l10n, purifier, sent),
                          style: t.label.copyWith(color: t.textSecondary),
                        ),
                      ],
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

/// The purifier among the dense card's tools: coloured as the row is, with the
/// same line in its tooltip.
class _PurifierToolButton extends ConsumerWidget {
  const _PurifierToolButton({required this.printerId, required this.purifier});

  final int printerId;
  final AirPurifierState purifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final sent = ref.watch(
      controlsProvider.select((s) => s.pendingFor(printerId).airPurifierMode),
    );
    return _ToolButton(
      id: 'printer.air_purifier',
      icon: Icons.air,
      tooltip:
          '${l10n.airPurifier}: ${_purifierStatusLine(l10n, purifier, sent)}',
      colours: _purifierColours(DashTokens.of(context), purifier.tone),
      onPressed: () => _openPurifierSheet(context, printerId, purifier),
    );
  }
}

/// The readings, live while the sheet is open, and the mode. A mode that went
/// through closes the sheet, as the web closes its menu; a refused one keeps it
/// open with the mode put back.
class _PurifierSheet extends ConsumerWidget {
  const _PurifierSheet({required this.printerId, required this.purifier});

  final int printerId;

  /// What the sheet was opened with, for a purifier that goes away under it.
  final AirPurifierState purifier;

  Future<void> _send(
    BuildContext context,
    WidgetRef ref,
    AirPurifierMode mode,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final l10n = AppLocalizations.of(context);
    final result = await ref
        .read(controlsProvider.notifier)
        .setAirPurifierMode(printerId, mode);
    if (!context.mounted) return;
    if (result.isOk) navigator.pop();
    snackOutcome(messenger, result, l10n);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final live = ref.watch(
      printerStatusesProvider.select((m) => m[printerId]?.airPurifier),
    );
    final shown = live ?? purifier;
    final pending = ref.watch(
      controlsProvider.select((s) => s.pendingFor(printerId)),
    );
    final enabled =
        live != null &&
        !pending.isBusy(ControlAction.airPurifier) &&
        !ref.watch(controlRefusedProvider(ControlPermission.control));
    final mode = pending.airPurifierMode ?? shown.knownMode;
    final (_, ink) = _purifierColours(t, shown.tone);
    final alarming =
        shown.tone == AirPurifierTone.high ||
        shown.tone == AirPurifierTone.elevated;

    // A wrap: at a large text size the value goes under its label whole.
    Widget reading(String label, String value, {Color? colour}) =>
        MergeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: DashSpace.xs),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: DashSpace.md,
              runSpacing: DashSpace.xs,
              children: [
                Text(label, style: t.body.copyWith(color: t.textSecondary)),
                Text(
                  value,
                  style: t.monoTitle.copyWith(color: colour ?? t.textPrimary),
                ),
              ],
            ),
          ),
        );

    return FittedSheetSurface(
      child: Padding(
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
                Icon(Icons.air, color: ink),
                const SizedBox(width: DashSpace.sm),
                Expanded(child: Text(l10n.airPurifier, style: t.titleLg)),
              ],
            ),
            const SizedBox(height: DashSpace.md),
            reading(
              'PM2.5',
              _pm25Text(shown.pm25),
              colour: alarming ? ink : null,
            ),
            reading(
              l10n.airPurifierFan,
              shown.fanRpm == null
                  ? '—'
                  : l10n
                        .airPurifierFanRpm('${shown.fanRpm}')
                        .replaceAll(' ', '\u00a0'),
            ),
            if (shown.filterUsedPercent case final used?)
              reading(l10n.airPurifierFilterUsed, '$used%'),
            const SizedBox(height: DashSpace.lg),
            SectionLabel(l10n.pandaBreathMode),
            const SizedBox(height: DashSpace.sm),
            Wrap(
              spacing: DashSpace.sm,
              runSpacing: DashSpace.sm,
              children: [
                for (final m in AirPurifierMode.values)
                  _PresetChip(
                    label: _purifierModeLabel(l10n, m),
                    id: 'air_purifier.mode',
                    mono: false,
                    selected: mode == m,
                    onTap: enabled ? () => _send(context, ref, m) : null,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
