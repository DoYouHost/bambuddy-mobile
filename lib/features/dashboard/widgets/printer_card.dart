import 'dart:async';
import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:app_util/app_util.dart';
import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/ams/compact_tile_layout.dart';
import '../../../core/ams/drying_plan_notes.dart';
import '../../../core/ams/drying_presets.dart';
import '../../../core/ams/slot_addressing.dart';
import '../../../core/api/action_outcome.dart';
import '../../../core/api/api_exceptions.dart';
import '../../../core/format/datetime_format.dart';
import '../../../core/format/duration_format.dart';
import '../../../core/models/air_purifier.dart';
import '../../../core/models/ams_filament_preset.dart';
import '../../../core/models/drying_plan.dart';
import '../../../core/models/external_slot.dart';
import '../../../core/models/inventory.dart';
import '../../../core/models/panda_breath.dart';
import '../../../core/models/current_user.dart';
import '../../../core/models/printer.dart';
import '../../../core/models/printer_capabilities.dart';
import '../../../core/models/ai_detection.dart';
import '../../../core/models/printer_status.dart';
import '../../../core/models/scheduled_drying.dart';
import '../../../core/printers/bed_jog.dart';
import '../../../core/printers/hms_readback.dart';
import '../../../core/printers/nozzle_rack.dart';
import '../../../core/printers/printer_traits.dart';
import '../../../core/printers/offline_debounce.dart';
import '../../../core/models/smart_plug.dart';
import '../../../core/notifications/hms_actions.dart';
import '../../../core/notifications/hms_catalog.dart';
import '../../../core/slicer/loaded_spool_match.dart';
import '../../../core/settings/ams_view.dart';
import '../../../core/settings/printer_card_layout.dart';
import '../../common/nozzle_labels.dart';
import '../../common/queue_preheat_view.dart';
import '../external_slot_providers.dart';
import 'external_slot_sheet.dart';
import '../../../core/settings/server_profile.dart';
import '../../../data/inventory_source.dart';
import '../../../data/printer_commands_repository.dart';
import '../../../data/printers_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/error_messages.dart';
import '../../../providers.dart';
import '../../camera/camera_pane.dart';
import '../../camera/camera_access.dart';
import '../../camera/plate_check_screen.dart';
import '../../camera/camera_view.dart';
import '../../camera/detection_pause.dart';
import '../../../core/ams/color_names.dart';
import '../../common/api_failure_snack.dart';
import '../../common/color_catalog.dart';
import '../../common/outcome_snack.dart';
import '../../common/z_jog_note.dart';
import '../../common/media_image.dart';
import '../../common/fact_row.dart';
import '../../common/filament_dot.dart';
import '../../common/section_label.dart';
import '../../common/dash_async.dart';
import '../../../core/app_context.dart';
import '../../common/plate_changer.dart';
import '../../common/plate_clear.dart';
import '../../common/speed_name.dart';
import '../../common/web_link.dart';
import '../../files/printer_file_manager_screen.dart';
import 'ai_detection_item.dart';
import 'pause_marker.dart';
import 'print_meta_row.dart';
import '../../inventory/inventory_providers.dart';
import '../../inventory/inventory_screen.dart'
    show
        SpoolSwatch,
        assignmentSlotLabel,
        openSpoolInInventory,
        parseSpoolColor,
        spoolAssignedMessage;
import '../../inventory/spool_scanner_screen.dart';
import '../../maintenance/maintenance_providers.dart';
import '../add_printer_screen.dart';
import '../ams_slot_config_providers.dart';
import '../controls_providers.dart';
import '../print_lifecycle.dart';
import '../smart_plug_actions.dart';
import 'pill_switch.dart';
import '../temp_glyph.dart';
import '../temp_readings.dart';
import '../drying_plan_providers.dart';
import '../drying_schedule.dart';
import '../scheduled_drying_providers.dart';
import '../ai_detection_providers.dart';
import '../firmware_providers.dart';
import '../ws_providers.dart';
import '../skip_objects_screen.dart';
import '../smart_plugs_providers.dart';
import '../../../core/printers/pause_position.dart';
import '../../../core/theme/dash_theme.dart';
import '../card_collapse_providers.dart';
import 'ams_slot_config_sheet.dart';
import 'ams_history_sheet.dart';
import 'heater_history_sheet.dart';
import '../../../core/diagnostics/filament_material.dart';
import '../../tour/tour_beacon.dart';

part 'printer_card_details.dart';
part 'printer_card_plates.dart';
part 'printer_card_scheduled_drying.dart';
part 'printer_card_drying.dart';
part 'printer_card_panels.dart';
part 'printer_card_controls.dart';
part 'printer_card_temps.dart';
part 'printer_card_panda.dart';
part 'printer_card_purifier.dart';
part 'printer_card_target.dart';
part 'printer_card_movement.dart';
part 'printer_card_collapsed.dart';
part 'printer_card_dense.dart';
part 'printer_card_menu.dart';
part 'printer_card_compact.dart';
part 'printer_card_filament.dart';
part 'printer_card_nozzle.dart';

class PrinterCard extends ConsumerStatefulWidget {
  const PrinterCard({
    super.key,
    required this.item,
    this.inTouchSince,
    this.collapsed = false,
    this.onCollapsedChanged,
  });

  final PrinterWithStatus item;

  /// Whether the card shows only its name, status and print progress.
  final bool collapsed;

  /// Asked to collapse (`true`) or expand the card. Without it the card offers
  /// no toggle and stays as [collapsed] says.
  final ValueChanged<bool>? onCollapsedChanged;

  /// When the app last (re)gained contact with the server
  /// (`PrinterStatusesNotifier.inTouchSince`), or `null` while it has none.
  /// The card only asks one thing of it: whether a `connected:false` frame
  /// arrived on a line that has been up long enough for a second frame to
  /// contradict it. `null` — the value a caller that does not track contact
  /// passes — reads as steady contact, which is the debounce's old, unguarded
  /// behaviour.
  final DateTime? inTouchSince;

  @override
  ConsumerState<PrinterCard> createState() => _PrinterCardState();
}

class _PrinterCardState extends ConsumerState<PrinterCard> {
  /// Details section expansion state (AMS, spool, connectivity) — kept locally
  /// to survive polling/WS refreshes (card is keyed by printer id).
  bool _expanded = false;

  /// Whether the card displays as OFFLINE, and the wait that keeps a flicker
  /// from collapsing it. The rule itself lives in [OfflineDebounce] — the
  /// offline alert follows the same one.
  final _debounce = OfflineDebounce();

  bool get _offline => _debounce.offline;

  @override
  void initState() {
    super.initState();
    // The state the card opens on is not something that just happened, so it
    // is adopted rather than debounced.
    _debounce.seed(_reachability(widget.item.status));
  }

  @override
  void didUpdateWidget(PrinterCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A rebuild follows this call, so the synchronous paths need no setState of
    // their own; the countdown, which fires long after, does.
    _debounce.observe(
      _reachability(widget.item.status),
      debounce: _lineWasUp(),
      onSustained: () {
        if (mounted) setState(() {});
      },
    );
  }

  /// What a frame says about reaching this printer, in the three states the
  /// debounce takes.
  ///
  /// No status at all is not a partial frame: the roster carries the printer
  /// and nothing else, so the card knows nothing and shows it as unreachable,
  /// which is what it has always done. A status whose `connected` is missing is
  /// the other case — an older server, or a payload carrying a subset of the
  /// fields — and it says nothing either way, so it leaves the card as it is
  /// rather than collapsing a printer that may well be printing.
  bool? _reachability(PrinterStatus? status) =>
      status == null ? false : status.connected;

  /// Whether the line to the server had been up long enough, when this frame
  /// arrived, for a contradicting one to be possible. Measured against the
  /// window it guards, so the two can never drift apart, and read through
  /// `package:clock` so the age is worked out at the moment of the decision —
  /// no expiry callback to lose a race with the first frame after the process
  /// is unfrozen, and widget tests move this clock with `tester.pump`.
  bool _lineWasUp() {
    final since = widget.inTouchSince;
    if (since == null) return true; // caller tracks no contact — old behaviour
    return clock.now().difference(since) >= _debounce.window;
  }

  @override
  void dispose() {
    _debounce.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final status = widget.item.status;
    final connected = status?.connected ?? false;
    final printerId = widget.item.printer.id;
    // The printer row always names the model; a status only does once a
    // WebSocket frame arrived — REST `/status` has no `model` field.
    final traits = traitsOf(widget.item.printer, status);
    // Only a Bambu's model means anything to the model-keyed rules below.
    final model = traits.bambuModel;
    final name = widget.item.printer.name;
    final onCollapsedChanged = widget.onCollapsedChanged;

    // Printer unavailable (no status or disconnected): one row, whether the card
    // was collapsed or not, with the glyph saying it is offline. Don't show stale
    // temperatures/controls — they'd mislead on an inactive machine. What the
    // card was returns when it wakes. Uses debounced [_offline] (see
    // didUpdateWidget).
    if (_offline) {
      return _CardShell(
        tokens: t,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _HeaderLine(
              leading: _PlateChangerGlyph(
                printer: widget.item.printer,
                child: Tooltip(
                  message: l10n.notifOfflineTitle,
                  excludeFromSemantics: true,
                  child: Semantics(
                    label: l10n.notifOfflineTitle,
                    child: _IconSquare(
                      tokens: t,
                      icon: Icons.wifi_off,
                      tint: t.dangerInk,
                    ),
                  ),
                ),
              ),
              leadingWidth: _PlateChangerGlyph.leadingWidth(
                widget.item.printer,
              ),
              leadingGap: _PlateChangerGlyph.leadingGap(widget.item.printer),
              name: name,
              editable: widget.item.printer,
              // Smart plug stays controllable even when OFFLINE — the only way to
              // remotely power the printer back on. Auto-hides if none assigned.
              // Wraps in the narrowest split-screen pane, where the two do not fit
              // beside the name.
              status: Wrap(
                alignment: WrapAlignment.end,
                children: [
                  _SmartPlugButton(printerId: printerId, printing: false),
                  _CardMenu(
                    printer: widget.item.printer,
                    traits: traits,
                    offline: true,
                    // Before the menu, so the two end on one line when wrapped.
                    leadingGap:
                        ref.watch(
                          smartPlugsProvider.select(
                            (s) => s.plugForPrinterCard(printerId) != null,
                          ),
                        )
                        ? DashSpace.sm
                        : 0,
                  ),
                ],
              ),
              belowName: _TotalPrintTimeLine(printerId: printerId),
            ),
            // The one thing that survives the collapse besides the plug, and for
            // the same reason: releasing the plate-clear gate is the only way to
            // let the queue wake this printer for its next job, and it is
            // bambuddy's own flag rather than anything on the machine.
            if (status != null)
              _PlateClearBanner(
                printerId: printerId,
                status: status,
                plateOverride: widget.item.printer.requirePlateClear,
              ),
            _PlateChangerBanner(printer: widget.item.printer),
            if (status?.pandaBreath case final panda?)
              _PandaBreathRow(printerId: printerId, panda: panda),
          ],
        ),
      );
    }

    if (widget.collapsed) {
      return _CollapsedCard(
        name: name,
        status: status,
        printer: widget.item.printer,
        onExpand: onCollapsedChanged == null
            ? null
            : () => onCollapsedChanged(false),
      );
    }

    final collapseButton = onCollapsedChanged == null
        ? null
        : _CollapseToggleButton(
            collapsed: false,
            onPressed: () => onCollapsedChanged(true),
          );

    final printing = status?.isPrinting ?? false;
    final readings = buildTempReadings(
      status?.temperatures,
      status?.airductIsHeating,
      rackPosition: status?.mountedRackPosition,
    );
    final hasDetails =
        status?.hasDetailsOf(doorSensor: traits.hasDoorSensor) ?? false;
    final hasFans =
        status != null &&
        (status.coolingFanSpeed != null ||
            status.leftAuxFanSpeed != null ||
            status.bigFan1Speed != null ||
            status.chamberFanAvailable);
    // Manual movement (jog/home) is offered while idle — it must not run during
    // a print (raw G-code would corrupt it).
    final canMove =
        status != null && connected && !printing && traits.canSendGcode;
    // The "Details" toggle now governs fans, the speed selector, movement and
    // the AMS/spool/connectivity section — so it appears whenever any of those
    // has something to show (speed is only actionable while printing).
    final showDetailsToggle =
        status != null &&
        (hasDetails || hasFans || (printing && traits.canSetSpeed) || canMove);
    final hmsErrors = displayableHmsErrors(
      status,
      describe: HmsCatalog.instance.describe,
    );

    if (ref.watch(printerCardLayoutProvider) == PrinterCardLayout.dense) {
      return _CardShell(
        tokens: t,
        child: _DenseCard(
          item: widget.item,
          status: status,
          printing: printing,
          canMove: canMove,
          hasFans: hasFans,
          readings: readings,
          hmsErrors: hmsErrors,
          toggle: collapseButton,
        ),
      );
    }

    return _CardShell(
      tokens: t,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: icon + name and status pill (first line), firmware/hours
          // and action icons under it.
          _HeaderLine(
            leading: _PlateChangerGlyph(
              printer: widget.item.printer,
              child: _IconSquare(tokens: t, offline: !connected),
            ),
            leadingWidth: _PlateChangerGlyph.leadingWidth(widget.item.printer),
            leadingGap: _PlateChangerGlyph.leadingGap(widget.item.printer),
            name: name,
            editable: widget.item.printer,
            status: _StateChip(
              label: _stateChipLabel(l10n, status),
              offline: !connected,
              heating: status?.shownPreheat != null,
            ),
            toggle: collapseButton,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _FirmwareLine(printerId: printerId),
                    _TotalPrintTimeLine(printerId: printerId),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(
                  left: DashSpace.md,
                  top: DashSpace.md,
                ),
                // Gone quiet, but not yet shown as offline: the menu stays, or
                // it would blink out and come back with the offline card.
                child: connected
                    ? _HeaderActions(
                        printer: widget.item.printer,
                        printing: printing,
                        traits: traits,
                      )
                    : _CardMenu(
                        printer: widget.item.printer,
                        traits: traits,
                        offline: true,
                      ),
              ),
            ],
          ),
          if (status != null)
            _PlateClearBanner(
              printerId: printerId,
              status: status,
              plateOverride: widget.item.printer.requirePlateClear,
            ),
          _PlateChangerBanner(printer: widget.item.printer),
          if (hmsErrors.isNotEmpty) ...[
            const SizedBox(height: DashSpace.md),
            _HmsErrorsPanel(
              printerId: printerId,
              printerName: name,
              errors: hmsErrors,
            ),
          ],
          if (printing) ...[
            const SizedBox(height: DashSpace.md),
            _PrintPanel(printerId: printerId, status: status!),
          ] else if (status?.shownPreheat case final preheat?) ...[
            const SizedBox(height: DashSpace.md),
            PreheatPanel(preheat: preheat, temperatures: status!.temperatures),
          ],
          if (readings.isNotEmpty || status?.pandaBreath != null) ...[
            const SizedBox(height: DashSpace.lg),
            _TempGrid(
              readings: readings,
              panda: status?.pandaBreath,
              printerId: printerId,
              model: model,
              traits: traits,
              activeExtruder: status?.activeExtruder,
              printing: printing,
              nozzles: status?.nozzleRack,
            ),
          ],
          if (status != null) ...[
            // Primary lifecycle controls (pause/resume/stop) stay visible while
            // printing; speed lives under "Details".
            _ControlsActions(printerId: printerId, status: status),
            // Chamber-light switch row (design accent panel).
            if (traits.hasChamberLight)
              _LightSwitchRow(printerId: printerId, status: status),
            if (status.airPurifier case final purifier?)
              _PurifierRow(printerId: printerId, purifier: purifier),
          ],
          if (showDetailsToggle) ...[
            _DetailsToggle(
              id: 'printer.details_toggle',
              expanded: _expanded,
              onTap: () => setState(() => _expanded = !_expanded),
            ),
            // Collapsible: speed selector, fans and AMS/spool/connectivity — all
            // governed by the toggle.
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeInOut,
              alignment: Alignment.topCenter,
              child: _expanded
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (printing && traits.canSetSpeed)
                          _SpeedControlTile(
                            printerId: printerId,
                            status: status,
                          ),
                        if (canMove)
                          _MovementTile(
                            printerId: printerId,
                            printerName: name,
                            traits: traits,
                          ),
                        if (hasFans)
                          _FansGrid(
                            status: status,
                            printerId: printerId,
                            traits: traits,
                          ),
                        if (hasDetails)
                          _DetailsPanel(
                            status: status,
                            serial: widget.item.printer.serialNumber,
                            nozzleCount: widget.item.printer.nozzleCount,
                            printerName: widget.item.printer.name,
                            doorSensor: traits.hasDoorSensor,
                          ),
                      ],
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ],
      ),
    );
  }
}

/// Outer card container in the modernized visual language: translucent gradient
/// fill, hairline border, generous radius. Holds the whole printer card.
///
/// One padding for the collapsed and the full card: with two, the chip and the
/// toggle button jumped a few pixels on every tap, which read as a glitch.
class _CardShell extends StatelessWidget {
  const _CardShell({required this.tokens, required this.child});

  final DashTokens tokens;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Names the card as a whole. Anything inside it without a tag of its own is
    // still reported as "somewhere on a printer card", which beats a bare role.
    return logTag(
      'dashboard.printer_card',
      Container(
        margin: const EdgeInsets.fromLTRB(
          DashSpace.gutter,
          DashSpace.sm,
          DashSpace.gutter,
          DashSpace.sm,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: DashSpace.lg,
          vertical: DashSpace.lg,
        ),
        decoration: BoxDecoration(
          gradient: tokens.cardGradient,
          borderRadius: BorderRadius.circular(DashRadius.xl),
          border: Border.all(color: tokens.cardBorder),
        ),
        child: child,
      ),
    );
  }
}

/// Rounded green-tinted square holding the printer glyph (design header icon).
///
/// [tint] swaps both the glyph and its colour for something the collapsed card
/// has to flag in that spot — a fault, a plate waiting to be cleared.
class _IconSquare extends StatelessWidget {
  const _IconSquare({
    required this.tokens,
    this.offline = false,
    this.icon = Icons.print_outlined,
    this.tint,
  });

  final DashTokens tokens;
  final bool offline;
  final IconData icon;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final tint = this.tint;
    final Color color;
    final Color fill;
    if (tint != null) {
      color = tint;
      fill = tint.withValues(alpha: DashAlpha.wash);
    } else if (offline) {
      color = tokens.textTertiary;
      fill = tokens.textTertiary.withValues(alpha: DashAlpha.faint);
    } else {
      color = tokens.accentGreenInk;
      fill = tokens.accentGreen.withValues(alpha: DashAlpha.wash);
    }
    return DashIconTile(
      icon: icon,
      size: _HeaderLine.glyphSquare,
      radius: DashRadius.md,
      iconSize: DashIcon.md,
      ink: color,
      fill: fill,
    );
  }
}

/// The card's first line, built the same way in the collapsed, full and offline
/// looks so that nothing on it moves when the card is toggled: the glyph, the
/// name centred on the glyph's line, and the status and buttons on the right.
///
/// [belowName] sits under the name without touching that line, which is what
/// lets the collapsed progress bar exist without pushing the name up.
///
/// The right-hand group never takes the name below [_minNameWidth] either: past
/// that point the status label ellipsizes, while the buttons keep their size.
/// Only the largest text sizes reach it — "DESCONECTADA" beside a plug button
/// on a 360 dp phone.
///
/// [afterName] is dropped rather than squeezed once it would leave the name
/// less than [_minNameWidth]: at the largest system text size on a 360 dp phone
/// the two do not fit side by side, and the bar under the name still shows the
/// progress the percentage spells out.
class _HeaderLine extends StatelessWidget {
  const _HeaderLine({
    required this.leading,
    required this.name,
    required this.status,
    this.toggle,
    this.afterName,
    this.belowName,
    this.editable,
    this.leadingWidth,
    this.leadingGap = _leadingGap,
  });

  final Widget leading;
  final String name;

  /// The width the leading slot takes when it is wider than the glyph square: a
  /// glyph that is a button has a 48 dp slot, and the name's room is worked out
  /// from the slot, not from the glyph. Null is the glyph square, centred.
  final double? leadingWidth;

  /// The gap between the leading slot and the name; a wider slot spends part of
  /// the default one, so that a card with a changer moves its name by 3 dp, not 12.
  final double leadingGap;

  /// The printer a long press on the name opens for editing, when the session
  /// may change printers. Null for a header that offers no edit.
  final Printer? editable;
  final Widget status;
  final Widget? toggle;
  final String? afterName;
  final Widget? belowName;

  /// The glyph square. Also the width [build] reserves for the leading square
  /// when it hands the rest to the name and the buttons — so a square built to
  /// any other number spends the name's guaranteed [_minNameWidth] without
  /// saying so.
  static const glyphSquare = 36.0;

  /// The height the line starts at: the touch target of the buttons on it and
  /// of the name's long press, so both looks of the card keep the name where
  /// it was when one is swapped for the other.
  static const _lineHeight = kMinInteractiveDimension;

  static const _minNameWidth = 48.0;
  static const _afterNameGap = 8.0;
  static const _leadingGap = 9.0;
  static const _trailingGap = 10.0;
  static const _buttonGap = 8.0;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    // A minimum rather than a fixed height: at a large system text size the
    // name is taller than the glyph, and a fixed line would overflow.
    Widget line(Widget child) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _lineHeight),
      child: child,
    );
    final belowName = this.belowName;
    final toggle = this.toggle;
    return LayoutBuilder(
      builder: (context, constraints) {
        final trailingMaxWidth =
            (constraints.maxWidth -
                    (leadingWidth ?? glyphSquare) -
                    leadingGap -
                    _trailingGap -
                    _minNameWidth)
                .clamp(0.0, double.infinity);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: _lineHeight,
              width: leadingWidth,
              child: leadingWidth == null
                  ? Center(child: leading)
                  : Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: leading,
                    ),
            ),
            SizedBox(width: leadingGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  line(
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final afterName = this.afterName;
                        final showAfterName =
                            afterName != null &&
                            constraints.maxWidth -
                                    textWidth(context, afterName, t.monoValue) -
                                    _afterNameGap >=
                                _minNameWidth;
                        return Row(
                          children: [
                            Flexible(
                              child: _EditableName(
                                printer: editable,
                                child: _NameText(name: name, tokens: t),
                              ),
                            ),
                            if (showAfterName) ...[
                              const SizedBox(width: _afterNameGap),
                              DashRollingText(afterName, style: t.monoValue),
                            ],
                          ],
                        );
                      },
                    ),
                  ),
                  ?belowName,
                ],
              ),
            ),
            const SizedBox(width: _trailingGap),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: trailingMaxWidth,
                minHeight: _lineHeight,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: status),
                  if (toggle != null) ...[
                    const SizedBox(width: _buttonGap),
                    toggle,
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Opens the printer's edit form on a long press, as [_CardMenu] does. Absent
/// for an API-key session, which the server refuses `printers:update`.
class _EditableName extends ConsumerWidget {
  const _EditableName({required this.printer, required this.child});

  final Printer? printer;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final printer = this.printer;
    if (printer == null || !ref.watch(canUpdatePrintersProvider)) return child;
    return Semantics(
      onLongPressHint: AppLocalizations.of(context).editPrinterTitle,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onLongPress: () {
          ref.read(tourBeaconProvider)?.signal('printer.edit');
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AddPrinterScreen(printer: printer),
            ),
          );
        },
        // As tall as a touch target, not as the line of text it holds.
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: child,
          ),
        ),
      ).tagged('printer.edit').tourTarget('printer.edit.${printer.id}'),
    );
  }
}

/// Printer name in the header — bold, tight tracking, never wraps (a wrapping
/// name would collide with the firmware line below, per the design note).
class _NameText extends StatelessWidget {
  const _NameText({required this.name, required this.tokens});

  final String name;
  final DashTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Text(
      name,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: tokens.display.copyWith(letterSpacing: DashTracking.tight),
    );
  }
}

/// Header action icons (camera, smart plug, the menu) as compact ghost buttons.
/// For a connected printer: the camera and the objects are asked of it directly.
class _HeaderActions extends StatelessWidget {
  const _HeaderActions({
    required this.printer,
    required this.printing,
    required this.traits,
  });

  final Printer printer;
  final bool printing;

  /// What the machine's provider offers: files, a camera, skipping objects (only
  /// a Bambu lists the objects of a print; the route is a bare 500 elsewhere).
  final PrinterTraits traits;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final Printer(id: printerId, name: printerName) = printer;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CameraGate(
          printerId: printerId,
          hasCamera: traits.hasCamera,
          builder: (context, refusal) => _HeaderIconButton(
            id: 'printer.camera',
            tooltip: refusal ?? l10n.cameraTooltip,
            icon: Icons.videocam_outlined,
            onPressed: refusal != null
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CameraView(
                        printerId: printerId,
                        printerName: printerName,
                      ),
                    ),
                  ),
          ),
        ),
        // Skip objects only makes sense during an active print.
        if (printing && traits.canSkipObjects) ...[
          const SizedBox(width: DashSpace.sm),
          _HeaderIconButton(
            id: 'printer.skip_objects',
            tooltip: l10n.skipObjectsTitle,
            icon: Icons.layers_clear_outlined,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SkipObjectsScreen(
                  printerId: printerId,
                  printerName: printerName,
                ),
              ),
            ),
          ),
        ],
        _SmartPlugButton(
          printerId: printerId,
          printing: printing,
          padding: const EdgeInsetsDirectional.only(start: DashSpace.sm),
        ),
        _CardMenu(printer: printer, traits: traits, leadingGap: DashSpace.sm),
      ],
    );
  }
}
