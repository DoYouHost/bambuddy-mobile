part of 'printer_card.dart';

/// Print lifecycle controls (M4): pause/resume/stop (stop always behind
/// confirmation) and speed. Chamber light lives in its own [_LightSwitchRow].
/// Optimistic state + rollback held by [controlsProvider]; here: render, send
/// action, show result snackbar. Hides when disconnected or not printing.
class _ControlsActions extends ConsumerWidget {
  const _ControlsActions({
    required this.printerId,
    required this.status,
    this.iconOnly = false,
  });

  final int printerId;
  final PrinterStatus status;

  /// The dense card's print strip: Pause and Stop as square icon buttons in a
  /// row, named by their tooltips, with no room taken above them.
  final bool iconOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final connected = status.connected ?? false;
    if (!connected) return const SizedBox.shrink();

    final forbidden = ref.watch(
      controlRefusedProvider(ControlPermission.control),
    );
    if (forbidden) {
      // API key lacks `can_control_printer`—show clear reason instead of dead
      // buttons. The dense card's strip says it once, under its own row.
      return iconOnly ? const SizedBox.shrink() : const _ForbiddenNote();
    }

    final pending = ref.watch(
      controlsProvider.select((s) => s.pendingFor(printerId)),
    );

    final printing = status.isPrinting;
    final paused = status.isPaused;
    final activePrint = printing && !paused;

    // Primary lifecycle only (pause/resume/stop); speed moved under "Details"
    // (see [_SpeedControlTile]). Idle → nothing to show → hide entirely.
    final labels = [
      if (activePrint) l10n.ctrlPause,
      if (paused) l10n.ctrlResume,
      if (printing) l10n.ctrlStop,
    ];
    final buttons = <Widget>[
      if (activePrint)
        _LifecycleButton(
          id: 'controls.pause',
          icon: Icons.pause,
          label: l10n.ctrlPause,
          busy: pending.isBusy(ControlAction.pause),
          iconOnly: iconOnly,
          onPressed: () => _run(context, ref, ControlAction.pause),
        ),
      if (paused)
        _LifecycleButton(
          id: 'controls.resume',
          icon: Icons.play_arrow,
          label: l10n.ctrlResume,
          busy: pending.isBusy(ControlAction.resume),
          iconOnly: iconOnly,
          onPressed: () => _run(context, ref, ControlAction.resume),
        ),
      if (printing)
        _LifecycleButton(
          id: 'controls.stop',
          icon: Icons.stop,
          label: l10n.ctrlStop,
          danger: true,
          busy: pending.isBusy(ControlAction.stop),
          iconOnly: iconOnly,
          onPressed: () => _confirmStop(context, ref),
        ),
    ];
    if (buttons.isEmpty) return const SizedBox.shrink();

    if (iconOnly) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, b) in buttons.indexed) ...[
            if (i > 0) const SizedBox(width: DashSpace.sm),
            b,
          ],
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.md),
      child: _ControlsGrid(buttons: buttons, labels: labels),
    );
  }

  Future<void> _run(
    BuildContext context,
    WidgetRef ref,
    ControlAction action,
  ) => runPrintAction(context, ref, printerId, action);

  Future<void> _confirmStop(BuildContext context, WidgetRef ref) =>
      stopPrintConfirmed(
        context,
        ref,
        printerId,
        confirmId: 'controls.stop_confirm',
      );
}

/// "This session may not control the printer": a lock and the reason, where the
/// buttons would be.
class _ForbiddenNote extends StatelessWidget {
  const _ForbiddenNote();

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.md),
      child: Row(
        children: [
          Icon(Icons.lock_outline, size: DashIcon.sm, color: t.textSecondary),
          const SizedBox(width: DashSpace.sm),
          Flexible(
            child: Text(
              l10n.ctrlForbidden,
              style: t.labelSoft.copyWith(color: t.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

/// Chamber-light row (design): bulb + label on the left, pill toggle on the
/// right, on an accent-tinted rounded panel. Optimistic state via
/// [controlsProvider]. Shown only when connected and control is permitted.
class _LightSwitchRow extends ConsumerWidget {
  const _LightSwitchRow({required this.printerId, required this.status});

  final int printerId;
  final PrinterStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connected = status.connected ?? false;
    final forbidden = ref.watch(
      controlRefusedProvider(ControlPermission.control),
    );
    if (!connected || forbidden) return const SizedBox.shrink();

    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final pending = ref.watch(
      controlsProvider.select((s) => s.pendingFor(printerId)),
    );
    final on = pending.light ?? status.chamberLight ?? false;
    final busy = pending.isBusy(ControlAction.light);

    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.md),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(DashRadius.xl),
        clipBehavior: Clip.antiAlias,
        child: logTag(
          'controls.light',
          InkWell(
            onTap: busy ? null : () => _toggle(context, ref, on: !on),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: DashSpace.lg,
                vertical: DashSpace.lg,
              ),
              decoration: t.tintBox(t.accentGreen, radius: DashRadius.xl),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Flexible so a long label wraps at a large text size instead
                  // of pushing the switch off the card.
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          on ? Icons.lightbulb : Icons.lightbulb_outline,
                          size: DashIcon.md,
                          color: t.accentGreenInk,
                        ),
                        const SizedBox(width: DashSpace.sm),
                        Flexible(
                          child: Text(
                            l10n.ctrlLight,
                            style: t.titleSm.copyWith(color: t.accentGreenInk),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: DashSpace.md),
                  busy
                      ? const DashSpinner(size: DashSize.d20)
                      : PillSwitch(on: on, tokens: t),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref, {
    required bool on,
  }) => _setChamberLight(context, ref, printerId, on: on);
}

/// Switches the chamber light and says how it went; the standard card's row and
/// the dense card's tool button both end here.
Future<void> _setChamberLight(
  BuildContext context,
  WidgetRef ref,
  int printerId, {
  required bool on,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  final result = await ref
      .read(controlsProvider.notifier)
      .setLight(printerId, on: on);
  snackOutcome(messenger, result, l10n);
}

/// Smart plug control (M7)—compact ghost icon button in the card header. Plug
/// symbol shows state (`power` on / `power_off` off); power draw + state in
/// tooltip. Grayed out during print and for a monitor-only (MQTT) plug, which
/// the server refuses to switch; every change needs confirmation. Optimistic
/// state + rollback via [smartPlugsProvider]. Auto-hides if none assigned.
class _SmartPlugButton extends ConsumerWidget {
  const _SmartPlugButton({
    required this.printerId,
    required this.printing,
    this.pill = false,
    this.padding = EdgeInsetsDirectional.zero,
  });

  final int printerId;
  final bool printing;

  /// The dense card's footer: the plug and its power draw as a button of its
  /// own, rather than an icon among the header's.
  final bool pill;

  /// Around the header's button, and only when there is one.
  final EdgeInsetsDirectional padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plug = ref.watch(
      smartPlugsProvider.select((s) => s.plugForPrinterCard(printerId)),
    );
    if (plug == null) return const SizedBox.shrink();

    final t = DashTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    final state = ref.watch(smartPlugsProvider);
    final status = state.statusFor(plug.id);
    final on = state.effectiveOn(plug) ?? false;
    final busy = state.isBusy(plug.id);
    final forbidden = state.forbidden;
    final reachable = status?.isReachable ?? true;
    final power = status?.powerW;

    final canControl =
        !plug.isMonitorOnly && !busy && !forbidden && reachable && !printing;

    final stateLabel = on && power != null
        ? l10n.powerWatts(power.round())
        : (on ? l10n.smartPlugOn : l10n.smartPlugOff);
    // A plug that does not answer has no reading to put beside a reason, and
    // that is what the error colour says, whatever kind of plug it is.
    final tip = !reachable
        ? l10n.smartPlugUnreachable
        : plug.isMonitorOnly
        // The reading is all such a plug can offer, so it stays next to the
        // reason the button is dead.
        ? '$stateLabel · ${l10n.smartPlugMonitorOnly}'
        : printing
        ? '$stateLabel · ${l10n.smartPlugCantPowerOff}'
        : forbidden
        ? '$stateLabel · ${l10n.ctrlForbidden}'
        : stateLabel;

    final fg = !reachable
        ? scheme.error
        : (on ? t.accentGreenInk : t.textSecondary);

    if (pill) {
      return _PlugPill(
        tooltip: tip,
        icon: on ? Icons.power : Icons.power_off,
        label: on && power != null ? l10n.powerWatts(power.round()) : null,
        color: fg,
        borderColor: !reachable
            ? scheme.error.withValues(alpha: DashAlpha.scrim)
            : on
            ? t.accentGreen.withValues(alpha: DashAlpha.scrim)
            : t.subCardBorder,
        onPressed: canControl ? () => _onToggle(context, ref, plug, !on) : null,
      );
    }

    return Padding(
      padding: padding,
      child: _HeaderIconButton(
        id: 'printer.smart_plug',
        tooltip: tip,
        icon: on ? Icons.power : Icons.power_off,
        color: fg,
        borderColor: on
            ? t.accentGreen.withValues(alpha: DashAlpha.scrim)
            : t.subCardBorder,
        onPressed: canControl ? () => _onToggle(context, ref, plug, !on) : null,
      ),
    );
  }

  Future<void> _onToggle(
    BuildContext context,
    WidgetRef ref,
    SmartPlug plug,
    bool want,
  ) => confirmAndSwitchPlug(
    context,
    ref,
    plug,
    want,
    confirmId: 'smart_plug',
    // The element's widget, not this one: it carries the newest `printing`.
    printingNow: () => (context.widget as _SmartPlugButton).printing,
  );
}

/// Compact square icon button used in the card header (camera, plug).
/// Ghost style: translucent fill + hairline border, tinted icon. Built on
/// [IconButton] so `onPressed: null` reads as disabled (grayed) consistently.
class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.id,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.color,
    this.borderColor,
  });

  /// Name for the diagnostic log; the tooltip is user-facing text and is not
  /// recorded.
  final String id;
  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final fg = color ?? t.textSecondary;
    return logTag(
      id,
      IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, size: DashIcon.md),
        style: _headerIconStyle(t, fg, borderColor: borderColor),
      ),
    );
  }
}

/// The 34 dp box is the look; the target around it is Material's 48.
ButtonStyle _headerIconStyle(DashTokens t, Color fg, {Color? borderColor}) =>
    IconButton.styleFrom(
      tapTargetSize: MaterialTapTargetSize.padded,
      backgroundColor: t.subCard,
      foregroundColor: fg,
      disabledForegroundColor: fg.withValues(alpha: DashAlpha.outline),
      fixedSize: const Size(34, 34),
      minimumSize: const Size(34, 34),
      padding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DashRadius.md),
        side: BorderSide(color: borderColor ?? t.subCardBorder),
      ),
    );

const _btnSpinner = DashSpinner(size: DashIcon.md);

/// Arranges control buttons in a 2-column grid; solo button takes full width.
class _ControlsGrid extends StatelessWidget {
  const _ControlsGrid({required this.buttons, required this.labels});

  final List<Widget> buttons;

  /// What each button paints, for the measurement that decides the columns.
  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final style = DashTokens.of(context).bodyBold;
    // Side by side only while the widest label fits its button on one line;
    // otherwise one per row, as wide as the card. A label that wraps inside half
    // a card breaks mid-word, and an Expanded pair overflowed at 200 % text.
    final widest = labels
        .map((label) => textWidth(context, label, style))
        .fold<double>(0, max);
    return ContentGrid(
      minTileWidth:
          widest + _LifecycleButton.chrome(MediaQuery.textScalerOf(context)),
      maxColumns: buttons.length,
      children: buttons,
    );
  }
}

/// Print lifecycle action button (pause/resume/stop). Dark-card styled: subtle
/// fill + hairline border; `danger` colors stop red. Spinner + lock when busy.
class _LifecycleButton extends StatelessWidget {
  const _LifecycleButton({
    required this.id,
    required this.icon,
    required this.label,
    required this.busy,
    required this.onPressed,
    this.danger = false,
    this.iconOnly = false,
  });

  /// A square icon button, the label as its tooltip and its spoken name.
  final bool iconOnly;

  /// Name for the diagnostic log; the visible label is localized and is not
  /// recorded.
  final String id;
  final IconData icon;
  final String label;
  final bool busy;
  final VoidCallback onPressed;
  final bool danger;

  /// Width the button spends besides its label: the padding, the 1 dp border,
  /// the icon (which follows the text scale) and the gap after it.
  static double chrome(TextScaler scaler) =>
      2 * DashSpace.md +
      2 * _borderWidth +
      scaler.scale(DashIcon.md) +
      DashSpace.sm;

  static const _borderWidth = 1.0;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    final fg = danger ? scheme.error : t.textPrimary;
    final border = danger
        ? scheme.error.withValues(alpha: DashAlpha.scrim)
        : t.subCardBorder;
    if (iconOnly) {
      return logTag(
        id,
        IconButton(
          tooltip: label,
          onPressed: busy ? null : onPressed,
          icon: busy ? _btnSpinner : Icon(icon, size: DashIcon.md),
          style: IconButton.styleFrom(
            backgroundColor: t.subCard,
            foregroundColor: fg,
            fixedSize: const Size.square(kMinInteractiveDimension),
            minimumSize: const Size.square(kMinInteractiveDimension),
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(DashRadius.lg),
              side: BorderSide(color: border),
            ),
          ),
        ),
      );
    }
    return Material(
      color: t.subCard,
      borderRadius: BorderRadius.circular(DashRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: logTag(
        id,
        InkWell(
          onTap: busy ? null : onPressed,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(
              vertical: DashSpace.md,
              horizontal: DashSpace.md,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(DashRadius.lg),
              border: Border.all(color: border, width: _borderWidth),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                busy ? _btnSpinner : Icon(icon, size: DashIcon.md, color: fg),
                const SizedBox(width: DashSpace.sm),
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: t.bodyBold.copyWith(color: fg),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Speed selector row shown inside the collapsible "Details" section while
/// printing: a label + the speed picker. Handles the optimistic set-speed call
/// and forbidden/pending state. Hides when not printing/connected or forbidden.
class _SpeedControlTile extends ConsumerWidget {
  const _SpeedControlTile({required this.printerId, required this.status});

  final int printerId;
  final PrinterStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!(status.connected ?? false) || !status.isPrinting) {
      return const SizedBox.shrink();
    }
    final forbidden = ref.watch(
      controlRefusedProvider(ControlPermission.control),
    );
    if (forbidden) return const SizedBox.shrink();

    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final pending = ref.watch(
      controlsProvider.select((s) => s.pendingFor(printerId)),
    );
    final speedLevel = pending.speedLevel ?? status.speedLevel;

    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.md),
      child: BesideOrBelow(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.speed, size: DashIcon.sm, color: t.textSecondary),
            const SizedBox(width: DashSpace.sm),
            Text(
              l10n.ctrlSpeed,
              style: t.body.copyWith(color: t.textSecondary),
            ),
          ],
        ),
        control: _SpeedControl(
          level: speedLevel,
          busy: pending.isBusy(ControlAction.speed),
          onSelected: (mode) => _setSpeed(context, ref, mode),
        ),
      ),
    );
  }

  Future<void> _setSpeed(BuildContext context, WidgetRef ref, int mode) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final result = await ref
        .read(controlsProvider.notifier)
        .setSpeed(printerId, mode);
    snackOutcome(messenger, result, l10n);
  }
}

/// Print speed picker (1–4). Tap opens a menu; current is checked. Dark-card pill.
class _SpeedControl extends StatelessWidget {
  const _SpeedControl({
    required this.level,
    required this.busy,
    required this.onSelected,
  });

  final int? level;
  final bool busy;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final label = speedName(l10n, level) ?? l10n.ctrlSpeed;

    return PopupMenuButton<int>(
      enabled: !busy,
      tooltip: l10n.ctrlSpeed,
      onSelected: onSelected,
      itemBuilder: (_) => _speedMenuItems(l10n, level),
      child: Container(
        constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(
          horizontal: DashSpace.md,
          vertical: DashSpace.md,
        ),
        decoration: t.subCardBox(DashRadius.lg),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            busy
                ? _btnSpinner
                : Icon(Icons.speed, size: DashIcon.md, color: t.textSecondary),
            const SizedBox(width: DashSpace.sm),
            Text(label, style: t.bodyBoldPrimary),
            Icon(
              Icons.arrow_drop_down,
              size: DashIcon.md,
              color: t.textSecondary,
            ),
          ],
        ),
      ),
    ).tagged('controls.speed');
  }
}

/// The four speeds as menu items, the current one checked. Named by level: which
/// speed was chosen is the record, and the level is the printer's own scale, not
/// the user's data.
List<PopupMenuEntry<int>> _speedMenuItems(AppLocalizations l10n, int? level) =>
    [
      for (var m = 1; m <= 4; m++)
        CheckedPopupMenuItem<int>(
          value: m,
          checked: level == m,
          child: logTag('controls.speed.$m', Text(speedName(l10n, m)!)),
        ),
    ];
