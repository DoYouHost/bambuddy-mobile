part of 'printer_card.dart';

enum _MenuAction { plateCheck, files, edit }

/// What is done to a printer now and then: the last button of the header, or of
/// the dense card's tools. A session that may not change printers is left with
/// the files alone, which then keep a button of their own.
class _CardMenu extends ConsumerWidget {
  const _CardMenu({
    required this.printer,
    required this.traits,
    this.offline = false,
    this.dense = false,
    this.leadingGap = 0,
  });

  final Printer printer;
  final PrinterTraits traits;

  /// The machine does not answer, so only what the server alone does is left.
  final bool offline;

  /// Drawn as one of the dense card's tools.
  final bool dense;

  /// Kept before the button, and only when there is one.
  final double leadingGap;

  /// Whether there is anything to draw, for a caller that counts its buttons.
  static bool offers(
    WidgetRef ref,
    PrinterTraits traits, {
    bool offline = false,
  }) =>
      ref.watch(canUpdatePrintersProvider) ||
      (traits.canBrowseFiles && !offline);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!offers(ref, traits, offline: offline)) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsetsDirectional.only(start: leadingGap),
      child: ref.watch(canUpdatePrintersProvider)
          ? _menu(context, ref)
          : _filesButton(context),
    );
  }

  Widget _filesButton(BuildContext context) {
    final tooltip = AppLocalizations.of(context).pfmTooltip;
    void open() => _open(context, _MenuAction.files);
    return dense
        ? _ToolButton(
            id: 'printer.files',
            icon: Icons.folder_outlined,
            tooltip: tooltip,
            onPressed: open,
          )
        : _HeaderIconButton(
            id: 'printer.files',
            icon: Icons.folder_outlined,
            tooltip: tooltip,
            onPressed: open,
          );
  }

  Widget _menu(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final away = offline ? l10n.notifOfflineTitle : null;
    final checksPlate = printer.servesPlateCheck && traits.hasCamera;
    // `camera:view` alone: the check's routes do not take `camera:view_own`, so
    // the account's own print opens the live view but not this.
    final plateRefusal =
        away ??
        (ref.watch(permissionProvider(Permissions.cameraView))
            ? null
            : l10n.cameraNoPermission);
    final checking = printer.plateDetectionEnabled;
    return PopupMenuButton<_MenuAction>(
      // Whose: a reader meets one of these on every card.
      tooltip: '${l10n.controllerPrintMore}, ${printer.name}',
      position: PopupMenuPosition.under,
      padding: EdgeInsets.zero,
      onSelected: (action) => _open(context, action),
      itemBuilder: (_) => [
        if (checksPlate)
          _item(
            t,
            _MenuAction.plateCheck,
            'printer.plate_check',
            Icons.document_scanner_outlined,
            l10n.plateCheckTitle,
            refusal: plateRefusal,
            state: checking
                ? l10n.editPrinterPlateClearOn
                : l10n.editPrinterPlateClearOff,
            stateInk: checking ? t.accentGreenInk : null,
          ),
        if (traits.canBrowseFiles)
          _item(
            t,
            _MenuAction.files,
            'printer.files',
            Icons.folder_outlined,
            l10n.pfmTooltip,
            refusal: away,
          ),
        _item(
          t,
          _MenuAction.edit,
          'printer.menu_edit',
          Icons.edit_outlined,
          l10n.editPrinterTitle,
        ),
      ],
      icon: const Icon(Icons.more_vert, size: DashIcon.md),
      style: dense
          ? _toolStyle(t, fg: t.textPrimary)
          : _headerIconStyle(t, t.textSecondary),
    ).tagged('printer.menu');
  }

  /// [refusal] greys the row out and is said in place of its [state].
  PopupMenuItem<_MenuAction> _item(
    DashTokens t,
    _MenuAction action,
    String id,
    IconData icon,
    String label, {
    String? refusal,
    String? state,
    Color? stateInk,
  }) {
    final line = refusal ?? state;
    return PopupMenuItem(
      value: action,
      enabled: refusal == null,
      child: logTag(
        id,
        Padding(
          padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
          child: Row(
            children: [
              Icon(icon, size: DashIcon.md),
              const SizedBox(width: DashSpace.md),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label),
                    if (line != null)
                      Text(
                        line,
                        style: refusal == null
                            ? t.microSoft.copyWith(color: stateInk)
                            : t.microSoft,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context, _MenuAction action) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => switch (action) {
            _MenuAction.plateCheck => PlateCheckScreen(printerId: printer.id),
            _MenuAction.files => PrinterFileManagerScreen(
              printerId: printer.id,
              printerName: printer.name,
              traits: traits,
            ),
            _MenuAction.edit => AddPrinterScreen(printer: printer),
          },
        ),
      );
}
