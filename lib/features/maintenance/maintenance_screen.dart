import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:app_diagnostics/app_diagnostics.dart';
import '../../core/format/datetime_format.dart';
import '../../core/models/maintenance.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/error_messages.dart';
import '../../providers.dart';
import '../common/dash_async.dart';
import 'maintenance_format.dart';
import 'maintenance_icons.dart';
import 'maintenance_providers.dart';

/// Printer maintenance screen (M7): overview of all printer states grouped by printer,
/// mark task done (reset counter), and history. View + execute only — type management stays on server.
class MaintenanceScreen extends ConsumerStatefulWidget {
  const MaintenanceScreen({super.key});

  @override
  ConsumerState<MaintenanceScreen> createState() => _MaintenanceScreenState();
}

class _MaintenanceScreenState extends ConsumerState<MaintenanceScreen>
    with WidgetsBindingObserver {
  /// Whether a printer section built now is part of the first screenful, which
  /// rises in. It closes a second after the list first has rows (the dashboard's
  /// rule), so a section that arrives on a refresh appears as it is.
  bool _entranceOpen = true;
  Timer? _entranceClosing;
  static const _entranceWindow = Duration(seconds: 1);

  /// Sections past this place arrive with the last staggered one.
  static const _entranceStaggered = 5;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // First build fetches current state anyway — clear any dirty marker from background action
    // to avoid unnecessary refresh on return.
    ref.read(settingsRepositoryProvider).setMaintenanceDirty(false);
  }

  @override
  void dispose() {
    _entranceClosing?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshIfDirty();
  }

  /// On app return: if background notification "mark done" reset counter in
  /// isolate, fetch fresh state. Read through `reloaded` — the write came from
  /// that isolate, so this side's cache does not have it.
  Future<void> _refreshIfDirty() async {
    final settings = await ref.read(settingsRepositoryProvider).reloaded();
    if (!settings.maintenanceDirty()) return;
    await settings.setMaintenanceDirty(false);
    if (!mounted) return;
    await ref.read(maintenanceOverviewProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(maintenanceOverviewProvider);

    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(
          context,
          title: l10n.navMaintenance,
          actions: [
            if (ref.watch(maintenanceLogSupportedProvider).orFalse)
              logTag(
                'maintenance.log',
                IconButton(
                  icon: const Icon(Icons.history),
                  tooltip: l10n.maintenanceLog,
                  onPressed: () => context.push('/maintenance/log'),
                ),
              ),
            logTag(
              'maintenance.settings',
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                tooltip: l10n.maintenanceSettingsTitle,
                onPressed: () => context.push('/settings/maintenance'),
              ),
            ),
          ],
        ),
        body: RefreshWhenShown(
          onRefresh: () =>
              ref.read(maintenanceOverviewProvider.notifier).refresh(),
          child: dashAsync(
            context,
            async,
            onRetry: () =>
                ref.read(maintenanceOverviewProvider.notifier).refresh(),
            data: (printers) {
              // The window opens when the tab is the one on screen: the shell
              // keeps every tab mounted, and a list that fills in the background
              // rises when it is first shown.
              if (printers.isNotEmpty && TickerMode.valuesOf(context).enabled) {
                _entranceClosing ??= Timer(
                  _entranceWindow,
                  () => _entranceOpen = false,
                );
              }
              return RefreshIndicator(
                onRefresh: () =>
                    ref.read(maintenanceOverviewProvider.notifier).refresh(),
                child: printers.isEmpty
                    ? EmptyStateView(
                        message: l10n.maintenanceEmpty,
                        icon: Icons.build_circle_outlined,
                      )
                    : ListView(
                        padding: const EdgeInsets.symmetric(
                          vertical: DashSpace.sm,
                        ),
                        children: [
                          for (final (i, p) in printers.indexed)
                            // Keyed by the printer, so a refresh keeps each
                            // section open (and its rise, if any, with it).
                            DashRiseIn(
                              key: ValueKey(
                                'maintenance_printer_${p.printerId}',
                              ),
                              play: _entranceOpen,
                              delay:
                                  DashMotion.stagger *
                                  math.min(i, _entranceStaggered),
                              child: _PrinterSection(
                                printer: p,
                                // Single printer: no point hiding its tasks. With
                                // several, collapse by default so the list stays scannable.
                                initiallyExpanded: printers.length == 1,
                              ),
                            ),
                        ],
                      ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PrinterSection extends StatefulWidget {
  const _PrinterSection({
    required this.printer,
    required this.initiallyExpanded,
  });

  final PrinterMaintenanceOverview printer;
  final bool initiallyExpanded;

  @override
  State<_PrinterSection> createState() => _PrinterSectionState();
}

class _PrinterSectionState extends State<_PrinterSection> {
  late bool _expanded = widget.initiallyExpanded;

  /// Set while a person has just opened the section: rows that are there when
  /// the screen opens do not rise, only the ones a person opens, and a task that
  /// arrives in a section opened long ago is simply there.
  bool _rowsRise = false;
  Timer? _rowsRising;
  static const _rowsRiseWindow = Duration(seconds: 1);

  @override
  void dispose() {
    _rowsRising?.cancel();
    super.dispose();
  }

  /// Rows past this place arrive with the last staggered one, so a printer with
  /// many tasks does not make the bottom of it wait.
  static const _rowsStaggered = 5;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final printer = widget.printer;
    final items = [...printer.maintenanceItems]
      ..sort(MaintenanceStatus.byUrgency);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DashSpace.gutter,
        vertical: DashSpace.xs,
      ),
      child: Container(
        width: double.infinity,
        decoration: t.cardBox,
        // One card per printer: the tasks live inside it, split off by
        // hairlines, so nesting needs no indent to read. Clipping keeps the
        // header and last-row ink inside the rounded corners.
        clipBehavior: Clip.antiAlias,
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              logTag(
                'maintenance.printer_toggle',
                InkWell(
                  onTap: () => setState(() {
                    _expanded = !_expanded;
                    _rowsRising?.cancel();
                    _rowsRise = _expanded;
                    if (_expanded) {
                      _rowsRising = Timer(
                        _rowsRiseWindow,
                        () => _rowsRise = false,
                      );
                    }
                  }),
                  child: Padding(
                    padding: const EdgeInsets.all(DashSpace.lg),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                printer.printerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: t.titleLg,
                              ),
                              const SizedBox(height: DashSpace.xs),
                              DashRollingText(
                                [
                                  if (printer.printerModel != null)
                                    printer.printerModel!,
                                  l10n.maintenanceTotalHours(
                                    printer.totalPrintHours.round(),
                                  ),
                                ].join(' · '),
                                maxLines: null,
                                style: t.monoLabel,
                              ),
                            ],
                          ),
                        ),
                        _DueBadge(count: printer.dueCount),
                        const SizedBox(width: DashSpace.sm),
                        AnimatedRotation(
                          turns: _expanded ? 0.5 : 0,
                          duration: DashMotion.of(context, DashMotion.value),
                          curve: DashMotion.curve,
                          child: Icon(
                            Icons.expand_more,
                            color: t.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Grows and fades with the card's own timing, and keeps its rows on
              // screen while it closes (a box that empties itself first would
              // shrink with nothing in it).
              DashSectionReveal(
                child: _expanded
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Divider goes before each row, so it also separates
                          // the header from the first task and a printer with
                          // no tasks gets no stray line.
                          for (final (i, item) in items.indexed)
                            // Opening, the rows follow one another; a section
                            // that is open from the start has them in place.
                            DashRiseIn(
                              key: ValueKey('maintenance_item_${item.id}'),
                              play: _rowsRise,
                              delay:
                                  DashMotion.stagger *
                                  math.min(i, _rowsStaggered),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const Divider(height: 1),
                                  _MaintenanceRow(item: item),
                                ],
                              ),
                            ),
                        ],
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MaintenanceRow extends ConsumerWidget {
  const _MaintenanceRow({required this.item});

  final MaintenanceStatus item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    // A muted task has no urgency: grey throughout, as on the web
    // (`getStatusColor`, `getProgressColor`). On the others the accent is
    // binary: due/overdue gets the urgent orange, ok and not-yet-due warning
    // share the neutral green.
    final due = item.enabled && item.isDue;
    final tileAccent = !item.enabled
        ? t.textTertiary
        : (due ? t.accentOrange : t.accentGreen);
    final inkAccent = !item.enabled
        ? t.textSecondary
        : (due ? t.accentOrangeInk : t.accentGreenInk);

    // Where the status line's ink is heading: it moves there with the rest.
    final statusInk = due ? t.accentOrangeInk : t.textTertiary;

    return Opacity(
      opacity: item.enabled ? 1 : 0.5,
      child: logTag(
        'maintenance.task',
        InkWell(
          onTap: () => _showHistory(context, ref, l10n),
          child: Padding(
            // Trimmed on the right because the perform button brings its own
            // padding; without that the row would sit visibly off-centre.
            padding: const EdgeInsets.fromLTRB(
              DashSpace.lg,
              DashSpace.lg,
              DashSpace.sm,
              DashSpace.lg,
            ),
            // One tint for everything that follows the task's urgency (bar,
            // status line, check button), over the time the tile itself takes
            // to change colour (its curve is the tile's own, which is linear).
            // A frame that changes none of them starts nothing.
            child: TweenAnimationBuilder<TaskRowLook>(
              tween: _TaskRowLookTween(
                end: TaskRowLook(
                  bar: tileAccent,
                  ink: inkAccent,
                  status: statusInk,
                ),
              ),
              duration: DashMotion.of(context, DashMotion.tint),
              curve: DashMotion.curve,
              builder: (context, look, _) {
                final dueStyle = t.monoLabel.copyWith(color: look.status);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DashIconTile(
                      icon: maintenanceIcon(item.maintenanceTypeIcon),
                      size: DashSize.d40,
                      radius: DashRadius.md,
                      iconSize: DashIcon.md,
                      ink: inkAccent,
                      fill: tileAccent.withValues(alpha: DashAlpha.wash),
                    ),
                    const SizedBox(width: DashSpace.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.maintenanceTypeName, style: t.titleSm),
                          const SizedBox(height: DashSpace.sm),
                          DashProgressBar(
                            value: item.progress,
                            height: DashSize.d4,
                            radius: DashRadius.xs,
                            color: look.bar,
                          ),
                          const SizedBox(height: DashSpace.sm),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // The unit's glyph, scaled with the line it opens.
                              // The words name the unit, so it is not read out.
                              Icon(
                                maintenanceIntervalIcon(item.interval),
                                size: DashIcon.xs,
                                applyTextScaling: true,
                                color: dueStyle.color,
                              ),
                              const SizedBox(width: DashSpace.xs),
                              Expanded(
                                child: DashRollingText(
                                  maintenanceStatusText(l10n, item),
                                  maxLines: null,
                                  style: dueStyle,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: DashSpace.xs),
                    // A switched-off button takes no tap, so one on it would reach
                    // the row and open the history. This takes it instead.
                    GestureDetector(
                      onTap: item.enabled ? null : () {},
                      excludeFromSemantics: true,
                      child: IconButton(
                        icon: const Icon(
                          Icons.check_circle_outline,
                          size: DashIcon.xl,
                        ),
                        // Matches the row's own urgency accent (orange when overdue)
                        // instead of always green, so it doesn't clash with the rest.
                        color: look.ink,
                        // The row's own fade is the whole disabled look: Material's
                        // fainter ink on top of it would all but hide the button.
                        disabledColor: look.ink,
                        tooltip: l10n.maintenancePerform,
                        // Off on a muted task, as the web's Reset button is.
                        onPressed: item.enabled
                            ? () => _confirmPerform(context, ref, l10n)
                            : null,
                      ).tagged('maintenance.perform'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmPerform(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    // `null` = cancelled; otherwise the (possibly empty) trimmed notes text.
    final notes = await showDialog<String>(
      context: context,
      builder: (_) => _PerformConfirmDialog(title: item.maintenanceTypeName),
    );
    if (notes == null || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final result = await ref
        .read(maintenanceOverviewProvider.notifier)
        .perform(item.id, notes: notes.isEmpty ? null : notes);
    if (!context.mounted) return;
    messenger.snack(result.messageFor(l10n) ?? l10n.maintenanceDone);
  }

  Future<void> _showHistory(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final prov = maintenanceHistoryProvider(item.id);
    // Prefetch before opening so the sheet slides up already populated —
    // otherwise the autoDispose fetch resolves mid-animation and flashes a
    // spinner, which reads like a bug. Hold a manual subscription so the
    // provider isn't disposed+refetched when the sheet subscribes.
    final sub = ref.listenManual(prov, (_, _) {});
    try {
      await ref.read(prov.future);
    } catch (_) {
      // Ignore — the sheet renders the error state itself.
    }
    if (!context.mounted) {
      sub.close();
      return;
    }
    await dashSheet<void>(
      context,
      scrollControlled: false,
      builder: (ctx) => _HistorySheet(item: item),
    );
    sub.close();
  }
}

/// "Perform maintenance" confirm dialog with optional notes — a StatefulWidget
/// so it owns and disposes its own controller in the State lifecycle, same as
/// `_NotesEditDialog` in project_detail_screen.dart (`_MaintenanceRow` is a
/// plain `ConsumerWidget` with no dispose hook of its own to hang this off).
/// Returns the trimmed notes text on confirm (possibly empty), `null` on cancel.
class _PerformConfirmDialog extends StatefulWidget {
  const _PerformConfirmDialog({required this.title});

  final String title;

  @override
  State<_PerformConfirmDialog> createState() => _PerformConfirmDialogState();
}

class _PerformConfirmDialogState extends State<_PerformConfirmDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.maintenancePerformConfirm),
          const SizedBox(height: DashSpace.md),
          TextField(
            controller: _controller,
            decoration: InputDecoration(
              labelText: l10n.maintenanceNotesHint,
              border: const OutlineInputBorder(),
            ),
            maxLines: 2,
          ).tagged('maintenance_perform.notes'),
        ],
      ),
      actions: [
        logTag(
          'maintenance_perform.cancel',
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
        ),
        logTag(
          'maintenance_perform.confirm',
          FilledButton(
            onPressed: () => Navigator.pop(context, _controller.text.trim()),
            child: Text(l10n.maintenancePerform),
          ),
        ),
      ],
    );
  }
}

class _HistorySheet extends ConsumerWidget {
  const _HistorySheet({required this.item});

  final MaintenanceStatus item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final fmt = DateTimeFormats.of(context);
    final async = ref.watch(maintenanceHistoryProvider(item.id));

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          DashSpace.gutter,
          0,
          DashSpace.gutter,
          DashSpace.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Force full width so the sheet doesn't animate down to the
            // intrinsic text width (unlike the archive sheet, whose Row/Expanded
            // already fills the width). Keeps the slide-up matching other sheets.
            const SizedBox(width: double.infinity),
            Text(
              '${item.maintenanceTypeName} · ${l10n.maintenanceHistory}',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: DashSpace.sm),
            dashAsyncStrip(
              context,
              async,
              data: (entries) => entries.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(DashSpace.lg),
                      child: Text(l10n.maintenanceHistoryEmpty),
                    )
                  : Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final e in entries)
                            ListTile(
                              dense: true,
                              leading: const Icon(Icons.check_circle_outline),
                              title: Text(
                                _formatDate(fmt, e.performedAtDate) ?? '—',
                              ),
                              subtitle: e.notes == null || e.notes!.isEmpty
                                  ? null
                                  : Text(e.notes!),
                              trailing: Text(
                                l10n.maintenanceTotalHours(
                                  e.hoursAtMaintenance.round(),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

String? _formatDate(DateTimeFormats fmt, DateTime? dt) =>
    dt == null ? null : fmt.dateTime(dt);

/// The inks of a task row that move together with its urgency: the bar, the
/// status line and the check button.
@visibleForTesting
@immutable
class TaskRowLook {
  const TaskRowLook({
    required this.bar,
    required this.ink,
    required this.status,
  });

  final Color bar;
  final Color ink;
  final Color status;

  // By value, or every refresh would hand the tween a look it takes for a
  // change and restart it under a row whose colours did not move.
  @override
  bool operator ==(Object other) =>
      other is TaskRowLook &&
      other.bar == bar &&
      other.ink == ink &&
      other.status == status;

  @override
  int get hashCode => Object.hash(bar, ink, status);

  static TaskRowLook lerp(TaskRowLook a, TaskRowLook b, double t) =>
      TaskRowLook(
        bar: Color.lerp(a.bar, b.bar, t)!,
        ink: Color.lerp(a.ink, b.ink, t)!,
        status: Color.lerp(a.status, b.status, t)!,
      );
}

class _TaskRowLookTween extends Tween<TaskRowLook> {
  _TaskRowLookTween({super.end});

  @override
  TaskRowLook lerp(double t) => TaskRowLook.lerp(begin!, end!, t);
}

/// "N due" beside a printer's name. It grows out of the row's width when the
/// first task falls due and shrinks back into it when the last one is done,
/// with the count rolling in between; while it leaves it keeps the last count.
/// At zero width it is not in the tree, and a printer builds no pill at all
/// while nothing is due.
class _DueBadge extends StatefulWidget {
  const _DueBadge({required this.count});

  final int count;

  @override
  State<_DueBadge> createState() => _DueBadgeState();
}

class _DueBadgeState extends State<_DueBadge> {
  /// The last count there was, kept on screen while the badge shrinks away.
  int _last = 0;

  /// Whether this printer had nothing due when its badge was first built: one
  /// that first falls due later grows from nothing, and its tween, made with the
  /// first count, needs that beginning named.
  late final bool _startedOff;

  @override
  void initState() {
    super.initState();
    _startedOff = widget.count == 0;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    if (widget.count > 0) _last = widget.count;
    if (_last == 0) return const SizedBox.shrink();
    final pill = Padding(
      padding: const EdgeInsetsDirectional.only(start: DashSpace.md),
      child: DashPill(
        label: l10n.maintenanceDueBadge(_last),
        accent: t.accentOrange,
        accentInk: t.accentOrangeInk,
        rolling: true,
      ),
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: _startedOff ? 0 : 1, end: widget.count > 0 ? 1 : 0),
      duration: DashMotion.of(context, DashMotion.value),
      curve: DashMotion.enterCurve,
      child: pill,
      builder: (context, grown, child) {
        if (grown == 0) return const SizedBox.shrink();
        // Always an `Opacity`: another widget type at the end of the growth
        // would build the rolling count again and cut a roll in flight.
        return ExcludeSemantics(
          // While it leaves, a reader hears nothing of "1 due".
          excluding: widget.count == 0,
          child: ClipRect(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: grown,
              child: Opacity(opacity: grown, child: child),
            ),
          ),
        );
      },
    );
  }
}
