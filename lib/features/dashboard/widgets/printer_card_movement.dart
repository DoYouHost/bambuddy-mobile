part of 'printer_card.dart';

/// Entry point for manual axis movement, shown in the collapsible Details when
/// the printer is idle. Opens [_MovementSheet]. Self-hides when control is
/// forbidden (API key lacks `can_control_printer`).
class _MovementTile extends ConsumerWidget {
  const _MovementTile({
    required this.printerId,
    required this.printerName,
    required this.traits,
  });

  final int printerId;
  final String printerName;
  final PrinterTraits traits;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final forbidden = ref.watch(
      controlRefusedProvider(ControlPermission.control),
    );
    if (forbidden) return const SizedBox.shrink();

    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.md),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(DashRadius.lg),
        clipBehavior: Clip.antiAlias,
        child: logTag(
          'printer.move',
          InkWell(
            onTap: () => dashSurfaceSheet<void>(
              context,
              builder: (_) => _MovementSheet(
                printerId: printerId,
                printerName: printerName,
                traits: traits,
              ),
            ),
            child: Container(
              constraints: const BoxConstraints(
                minHeight: kMinInteractiveDimension,
              ),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(
                horizontal: DashSpace.lg,
                vertical: DashSpace.md,
              ),
              decoration: t.subCardBox(DashRadius.lg),
              child: Row(
                children: [
                  Icon(
                    Icons.open_with,
                    size: DashIcon.md,
                    color: t.textSecondary,
                  ),
                  const SizedBox(width: DashSpace.md),
                  Text(l10n.ctrlMove, style: t.titleSm),
                  const Spacer(),
                  Icon(
                    Icons.chevron_right,
                    size: DashIcon.md,
                    color: t.textTertiary,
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

/// Manual movement panel: home, an X/Y jog pad, a Z (bed-gap) up/down pair and
/// extrude/retract — all relative jogs. Unlike the temp/fan sheets it stays open
/// (you jog repeatedly). Commands are momentary (no optimistic overlay); while
/// one is in flight the whole pad locks and the pressed button spins.
class _MovementSheet extends ConsumerStatefulWidget {
  const _MovementSheet({
    required this.printerId,
    required this.printerName,
    required this.traits,
  });

  final int printerId;
  final String printerName;

  /// The model it is looked up by is a Bambu's; any other machine has none.
  final PrinterTraits traits;

  @override
  ConsumerState<_MovementSheet> createState() => _MovementSheetState();
}

class _MovementSheetState extends ConsumerState<_MovementSheet> {
  /// Shared X/Y/Z jog step (mm).
  static const _stepPresets = [1, 10, 50];

  /// Extrude/retract length (mm) — smaller than the XY/Z steps.
  static const _lengthPresets = [5, 10, 25];

  int _step = 10;
  int _length = 10;
  bool _busy = false;

  /// Id of the button currently sending, so only it shows a spinner.
  String? _spin;

  Future<void> _send(
    String btn,
    Future<ActionOutcome> Function() action,
  ) async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _spin = btn;
    });
    try {
      final result = await action();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _spin = null;
      });
      snackOutcome(messenger, result, l10n);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _spin = null;
        });
      }
      rethrow;
    }
  }

  ControlsNotifier get _notifier => ref.read(controlsProvider.notifier);

  /// Fire the full auto-home (`G28`) and confirm with a toast. A manual home has
  /// no reliable "done" signal — bambuddy's own web UI is fire-and-forget too, so
  /// we don't lock the button waiting on completion (see the release-notes note).
  Future<void> _home() async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _spin = 'home';
    });
    try {
      final result = await _notifier.homeAxes(widget.printerId);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _spin = null;
      });
      snackOutcome(messenger, result, l10n, fallback: l10n.ctrlMoveHomeStarted);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _spin = null;
        });
      }
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final locked = _busy;

    return logTag(
      'sheet.movement',
      FittedSheetSurface(
        // The title and the camera stay put while the controls scroll under
        // them: a jog is never pressed without the head in view, and a short
        // screen or a large text size scrolls the buttons, not the picture.
        child: Flexible(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  DashSpace.gutter,
                  DashSpace.lg,
                  DashSpace.gutter,
                  DashSpace.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OverflowBar(
                      alignment: MainAxisAlignment.spaceBetween,
                      overflowAlignment: OverflowBarAlignment.end,
                      children: [
                        Text(l10n.ctrlMove, style: t.titleLg),
                        _JogAction(
                          icon: Icons.home_outlined,
                          label: l10n.ctrlMoveHome,
                          busy: _spin == 'home',
                          enabled: !locked,
                          onTap: _home,
                        ),
                      ],
                    ),
                    const SizedBox(height: DashSpace.md),
                    // Never more than a share of the screen: on a phone held
                    // sideways a 16:9 picture as wide as the sheet is taller than
                    // the screen, and the controls under it get no room at all.
                    Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight:
                              MediaQuery.sizeOf(context).height *
                              _cameraMaxHeight,
                        ),
                        child: AspectRatio(
                          aspectRatio: _cameraAspect,
                          child: CameraPane(
                            printerId: widget.printerId,
                            printerName: widget.printerName,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      DashSpace.gutter,
                      0,
                      DashSpace.gutter,
                      DashSpace.xl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _StepSelector(
                          id: 'movement.step',
                          label: l10n.ctrlMoveStep,
                          presets: _stepPresets,
                          value: _step,
                          onChanged: (v) => setState(() => _step = v),
                        ),
                        const SizedBox(height: DashSpace.lg),
                        _buildPadAndZ(t, l10n, locked),
                        const SizedBox(height: DashSpace.xl),
                        Divider(color: t.subCardBorder, height: 1),
                        const SizedBox(height: DashSpace.xl),
                        _StepSelector(
                          id: 'movement.length',
                          label: l10n.ctrlMoveLength,
                          presets: _lengthPresets,
                          value: _length,
                          onChanged: (v) => setState(() => _length = v),
                        ),
                        const SizedBox(height: DashSpace.lg),
                        _buildExtruderRow(t, l10n, locked),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The camera's shape: what the printers send.
  static const _cameraAspect = 16 / 9;

  /// The most of the screen's height the picture may take.
  static const _cameraMaxHeight = 0.35;

  /// The pad is three buttons and the gaps between them wide.
  static const _padWidth = 3 * DashSize.d56 + 2 * DashSpace.sm;

  /// The least room Z's two stacked buttons get beside the pad; narrower, or at
  /// a large text size, Z goes under the pad as it always did.
  static const _zBesideMin = DashSize.d96;

  /// The X/Y pad with Z beside it, which is what lets camera, step, pad and
  /// extruder share one screen. Where Z does not fit beside the pad it goes under.
  Widget _buildPadAndZ(DashTokens t, AppLocalizations l10n, bool locked) =>
      LayoutBuilder(
        builder: (context, box) {
          final room = box.maxWidth - _padWidth - DashSpace.lg;
          if (dashLargeText(context) || room < _zBesideMin) {
            return Column(
              children: [
                _buildXyPad(t, locked),
                const SizedBox(height: DashSpace.xl),
                _buildZRow(t, l10n, locked),
              ],
            );
          }
          return Row(
            children: [
              _buildXyPad(t, locked),
              const SizedBox(width: DashSpace.lg),
              Expanded(child: _buildZRow(t, l10n, locked, stacked: true)),
            ],
          );
        },
      );

  /// Directional X/Y pad. The center cell shows the active step for feedback.
  Widget _buildXyPad(DashTokens t, bool locked) {
    final l10n = AppLocalizations.of(context);
    Widget spacer() =>
        const SizedBox(width: DashSize.d56, height: DashSize.d56);

    Widget center() => SizedBox(
      width: DashSize.d56,
      height: DashSize.d56,
      child: Center(
        child: Text(
          '$_step',
          style: t.monoTitle.copyWith(color: t.textTertiary),
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            spacer(),
            _JogButton(
              icon: Icons.keyboard_arrow_up,
              label: l10n.ctrlMoveAxisPlus('Y'),
              busy: _spin == 'y+',
              enabled: !locked,
              onTap: () => _send(
                'y+',
                () => _notifier.xyJog(widget.printerId, y: _step.toDouble()),
              ),
            ),
            spacer(),
          ],
        ),
        const SizedBox(height: DashSpace.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _JogButton(
              icon: Icons.keyboard_arrow_left,
              label: l10n.ctrlMoveAxisMinus('X'),
              busy: _spin == 'x-',
              enabled: !locked,
              onTap: () => _send(
                'x-',
                () => _notifier.xyJog(widget.printerId, x: -_step.toDouble()),
              ),
            ),
            const SizedBox(width: DashSpace.sm),
            center(),
            const SizedBox(width: DashSpace.sm),
            _JogButton(
              icon: Icons.keyboard_arrow_right,
              label: l10n.ctrlMoveAxisPlus('X'),
              busy: _spin == 'x+',
              enabled: !locked,
              onTap: () => _send(
                'x+',
                () => _notifier.xyJog(widget.printerId, x: _step.toDouble()),
              ),
            ),
          ],
        ),
        const SizedBox(height: DashSpace.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            spacer(),
            _JogButton(
              icon: Icons.keyboard_arrow_down,
              label: l10n.ctrlMoveAxisMinus('Y'),
              busy: _spin == 'y-',
              enabled: !locked,
              onTap: () => _send(
                'y-',
                () => _notifier.xyJog(widget.printerId, y: -_step.toDouble()),
              ),
            ),
            spacer(),
          ],
        ),
      ],
    );
  }

  /// Z up/down pair. The sign each arrow sends is [bedJogDistance]'s; where it
  /// cannot be known the pair is replaced by a note rather than guessed.
  Widget _buildZRow(
    DashTokens t,
    AppLocalizations l10n,
    bool locked, {
    bool stacked = false,
  }) {
    final model = widget.traits.bambuModel;
    // Only the A1 family's sign depends on the server, so nothing is fetched
    // for any other printer.
    final convention = bedJogDependsOnServer(model)
        ? ref.watch(bedJogConventionProvider)
        : const AsyncData(BedJogConvention.direct);
    // Null while (re)asking: a value kept from before a reconnect may belong to
    // the server as it was before an in-place upgrade.
    final settled = convention.hasError
        ? BedJogConvention.unknown
        : convention.isLoading
        ? null
        : convention.value;
    double? distance(bool up) => settled == null
        ? null
        : bedJogDistance(
            up: up,
            step: _step.toDouble(),
            model: model,
            convention: settled,
            bambu: widget.traits.provider.isBambu,
          );

    final label = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.height, size: DashIcon.sm, color: t.textSecondary),
        const SizedBox(width: DashSpace.sm),
        Text(l10n.ctrlMoveZ, style: t.body.copyWith(color: t.textSecondary)),
      ],
    );

    if (settled != null && distance(true) == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          label,
          const SizedBox(height: DashSpace.sm),
          Text(
            zJogNote(l10n, model: model),
            style: t.bodyPlain.copyWith(color: t.textTertiary),
          ),
        ],
      );
    }

    // A Bambu's arrows say what the plate or the head does; any other machine's
    // say what the G-code axis does.
    final upLabel = widget.traits.provider.isBambu ? l10n.ctrlMoveZUp : 'Z+';
    final downLabel = widget.traits.provider.isBambu
        ? l10n.ctrlMoveZDown
        : 'Z\u2212';
    Widget jog(String btn, IconData icon, String text, bool up) {
      final d = distance(up);
      return _JogAction(
        icon: icon,
        label: text,
        busy: _spin == btn,
        enabled: !locked && d != null,
        onTap: () => _send(btn, () => _notifier.bedJog(widget.printerId, d!)),
      );
    }

    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          label,
          const SizedBox(height: DashSpace.sm),
          jog('z+', Icons.keyboard_arrow_up, upLabel, true),
          const SizedBox(height: DashSpace.sm),
          jog('z-', Icons.keyboard_arrow_down, downLabel, false),
        ],
      );
    }

    // Equal-width buttons: beside the label they hug it, under it they span.
    return BesideOrBelow(
      label: label,
      control: Row(
        children: [
          Expanded(child: jog('z+', Icons.keyboard_arrow_up, upLabel, true)),
          const SizedBox(width: DashSpace.sm),
          Expanded(
            child: jog('z-', Icons.keyboard_arrow_down, downLabel, false),
          ),
        ],
      ),
    );
  }

  Widget _buildExtruderRow(DashTokens t, AppLocalizations l10n, bool locked) {
    return Row(
      children: [
        Expanded(
          child: _JogWideButton(
            icon: Icons.arrow_upward,
            label: l10n.ctrlMoveRetract,
            busy: _spin == 'retract',
            enabled: !locked,
            onTap: () => _send(
              'retract',
              () =>
                  _notifier.extruderJog(widget.printerId, -_length.toDouble()),
            ),
          ),
        ),
        const SizedBox(width: DashSpace.md),
        Expanded(
          child: _JogWideButton(
            icon: Icons.arrow_downward,
            label: l10n.ctrlMoveExtrude,
            busy: _spin == 'extrude',
            enabled: !locked,
            onTap: () => _send(
              'extrude',
              () => _notifier.extruderJog(widget.printerId, _length.toDouble()),
            ),
          ),
        ),
      ],
    );
  }
}

/// Horizontal preset selector ("Step"/"Length": label + mm chips).
class _StepSelector extends StatelessWidget {
  const _StepSelector({
    required this.id,
    required this.label,
    required this.presets,
    required this.value,
    required this.onChanged,
  });

  /// Diagnostic identifier for this row's chips. The movement sheet builds two
  /// of these — the move step and the extrude length — and one shared tag could
  /// not say which of them the user changed.
  final String id;

  final String label;
  final List<int> presets;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    return BesideOrBelow(
      label: Text(label, style: t.body.copyWith(color: t.textSecondary)),
      control: Row(
        children: [
          for (final (i, p) in presets.indexed) ...[
            if (i > 0) const SizedBox(width: DashSpace.sm),
            Expanded(
              child: _PresetChip(
                label: l10n.ctrlMoveMm(p),
                id: '${id}_preset',
                selected: value == p,
                onTap: () => onChanged(p),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Square jog button for the X/Y pad (icon only). Spinner + lock when busy.
class _JogButton extends StatelessWidget {
  const _JogButton({
    required this.icon,
    required this.label,
    required this.busy,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;

  /// What the arrow does, for a screen reader and for a long press.
  final String label;
  final bool busy;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final fg = enabled ? t.textPrimary : t.textTertiary;
    return Tooltip(
      message: label,
      child: Material(
        color: t.subCard,
        borderRadius: BorderRadius.circular(DashRadius.lg),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Container(
            width: DashSize.d56,
            height: DashSize.d56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(DashRadius.lg),
              border: Border.all(color: t.subCardBorder),
            ),
            alignment: Alignment.center,
            child: busy
                ? const DashSpinner()
                : Icon(icon, size: DashIcon.lg, color: fg),
          ),
        ),
      ),
    );
  }
}

/// Compact labeled jog button (home, Z up/down): icon + short label pill.
class _JogAction extends StatelessWidget {
  const _JogAction({
    required this.icon,
    required this.label,
    required this.busy,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool busy;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final fg = enabled ? t.textPrimary : t.textTertiary;
    return Material(
      color: t.subCard,
      borderRadius: BorderRadius.circular(DashRadius.md),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: DashSpace.md,
            vertical: DashSpace.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(DashRadius.md),
            border: Border.all(color: t.subCardBorder),
          ),
          // widthFactor: as wide as its content on its own, centred when a
          // parent gives it the whole width.
          child: Center(
            widthFactor: 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                busy
                    ? const DashSpinner(size: DashSize.d16)
                    : Icon(icon, size: DashIcon.sm, color: fg),
                const SizedBox(width: DashSpace.sm),
                Flexible(
                  child: Text(
                    label,
                    style: t.bodyBold.copyWith(color: fg),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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

/// Full-width jog button used for extrude/retract: centered icon + label.
class _JogWideButton extends StatelessWidget {
  const _JogWideButton({
    required this.icon,
    required this.label,
    required this.busy,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool busy;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final fg = enabled ? t.textPrimary : t.textTertiary;
    return Material(
      color: t.subCard,
      borderRadius: BorderRadius.circular(DashRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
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
              busy
                  ? const DashSpinner(size: DashSize.d16)
                  : Icon(icon, size: DashIcon.md, color: fg),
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
    );
  }
}
