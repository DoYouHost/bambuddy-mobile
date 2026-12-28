import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:app_util/app_util.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/current_user.dart';
import '../../core/models/printer.dart';
import '../../core/models/queue_item.dart';
import '../../core/models/queue_todo.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../common/color_dot.dart';
import '../common/dash_async.dart';
import '../common/plate_changer.dart';
import '../common/plate_clear.dart';
import 'queue_actions.dart';
import 'queue_providers.dart';
import 'queue_todo_text.dart';

/// The queue's To do tab (server #3615): what each waiting job needs a person for,
/// by printer or by model — the web's `QueueTodoList`. Three of the six kinds
/// carry a button that does it here (confirm a plate, refill a changer, start a
/// staged job); the rest say what to do and where.
///
/// The list follows the queue ([QueueNotifier.refresh] reloads it), and the
/// buttons are the cards' own flows, so an entry goes when the server says so, not
/// when a button was pressed.
class QueueTodoView extends ConsumerWidget {
  const QueueTodoView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(queueTodoProvider);
    return dashAsync(
      context,
      async,
      onRetry: () => ref.read(queueTodoProvider.notifier).refresh(),
      data: (todo) => RefreshIndicator(
        onRefresh: () => ref.read(queueTodoProvider.notifier).refresh(),
        child: todo.shown.isEmpty
            ? EmptyStateView(message: l10n.queueTodoEmpty, icon: Icons.task_alt)
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                  DashSpace.gutter,
                  DashSpace.sm,
                  DashSpace.gutter,
                  DashSpace.gutter,
                ),
                children: [
                  for (final (i, group) in todo.shown.indexed) ...[
                    _GroupCard(
                      key: _keys(
                        todo.shown,
                        i,
                        (g) => (g.printerId, g.targetModel, g.printerName),
                      ),
                      group: group,
                    ),
                    const SizedBox(height: DashSpace.md),
                  ],
                ],
              ),
      ),
    );
  }
}

/// A key for the [index]th of [items]: what [identity] says of it, and which of
/// the items saying the same it is, so two alike never share one. Row state (a
/// plate confirmation in flight) follows the printer when the list reorders
/// under it, and not the position it happened to be at.
Key _keys<T>(List<T> items, int index, Object Function(T) identity) {
  final id = identity(items[index]);
  final alike = items.take(index).where((e) => identity(e) == id).length;
  return ValueKey((id, alike));
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({super.key, required this.group});

  final TodoGroup group;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    return logTag(
      'queue.todo.group',
      Container(
        padding: const EdgeInsets.symmetric(
          horizontal: DashSpace.lg,
          vertical: DashSpace.md,
        ),
        decoration: t.subCardBox(DashRadius.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                todoGroupTitle(l10n, group),
                style: t.titleSm,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            for (final (i, entry) in group.entries.indexed) ...[
              if (i > 0) Divider(height: DashSpace.xl, color: t.subCardBorder),
              if (i == 0) const SizedBox(height: DashSpace.sm),
              _EntryRow(
                key: _keys(group.entries, i, (e) => e.kind),
                group: group,
                entry: entry,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

IconData _iconOf(QueueTodoKind kind) => switch (kind) {
  QueueTodoKind.plateClear => Icons.layers_clear_outlined,
  QueueTodoKind.plateChangerEmpty => Icons.layers_outlined,
  QueueTodoKind.loadFilament => Icons.palette_outlined,
  QueueTodoKind.startStaged => Icons.play_arrow_outlined,
  QueueTodoKind.sensorInterlock => Icons.shield_outlined,
  QueueTodoKind.powerOnFailed => Icons.power_off_outlined,
  QueueTodoKind.unknown => Icons.info_outline,
};

class _EntryRow extends ConsumerStatefulWidget {
  const _EntryRow({super.key, required this.group, required this.entry});

  final TodoGroup group;
  final TodoEntry entry;

  @override
  ConsumerState<_EntryRow> createState() => _EntryRowState();
}

class _EntryRowState extends ConsumerState<_EntryRow> {
  TodoGroup get group => widget.group;
  TodoEntry get entry => widget.entry;

  /// The plate confirmation is on its way: a second tap would be answered with
  /// the server's "not awaiting a plate", which is no news to the user.
  bool _busy = false;

  Future<void> _confirmPlate(int printerId) async {
    // Read before the await: the entry is gone once the server says so.
    final todo = ref.read(queueTodoProvider.notifier);
    setState(() => _busy = true);
    try {
      await acknowledgePlateCleared(
        context,
        ref,
        printerId,
        action: 'queue.todo.plate_clear',
      );
      // The entry goes when the list says so, not when the button was pressed,
      // so the button stays shut until it has been asked.
      await todo.refresh();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final detail = entry.kind == QueueTodoKind.sensorInterlock
        ? entry.detail
        : null;
    // Several staged jobs each get their own button, with the name beside it, so
    // the list needs no second line naming them.
    final perJob =
        entry.kind == QueueTodoKind.startStaged && entry.jobs.length > 1;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(_iconOf(entry.kind), size: DashIcon.md, color: t.warningInk),
        const SizedBox(width: DashSpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(todoEntryTitle(l10n, group, entry), style: t.body),
              if (detail != null && detail.isNotEmpty)
                Text(detail, style: t.labelSoft),
              if (entry.kind == QueueTodoKind.loadFilament)
                for (final f in entry.filaments)
                  Padding(
                    padding: const EdgeInsets.only(top: DashSpace.xs),
                    child: _FilamentLine(group: group, filament: f),
                  ),
              if (!perJob && entry.jobs.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: DashSpace.xs),
                  child: Text(
                    todoJobsLabel(l10n, entry.jobs),
                    style: t.monoLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ..._actions(context, l10n),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _actions(BuildContext context, AppLocalizations l10n) {
    final printerId = group.printerId;
    // Both take `printers:clear_plate`, as the card's buttons do; the server
    // refuses without it and the web shuts them the same way.
    final may = ref.watch(permissionProvider(Permissions.printersClearPlate));
    Widget button({
      required String id,
      required String label,
      required VoidCallback? onPressed,
    }) => Padding(
      padding: const EdgeInsets.only(top: DashSpace.sm),
      child: FilledButton(onPressed: onPressed, child: Text(label)).tagged(id),
    );
    switch (entry.kind) {
      case QueueTodoKind.plateClear when printerId != null:
        return [
          button(
            id: 'queue.todo.plate_clear',
            label: l10n.plateClearConfirm,
            onPressed: may && !_busy ? () => _confirmPlate(printerId) : null,
          ),
        ];
      case QueueTodoKind.plateChangerEmpty
          when printerId != null && entry.plateCapacity != null:
        return [
          button(
            id: 'queue.todo.refill',
            label: l10n.plateRefillAction,
            onPressed: may
                ? () => refillPlateChanger(
                    context,
                    ref,
                    Printer(
                      id: printerId,
                      name: group.printerName,
                      plateCapacity: entry.plateCapacity,
                    ),
                    action: 'queue.todo.refill',
                  )
                : null,
          ),
        ];
      case QueueTodoKind.startStaged:
        return [for (final job in entry.jobs) _startRow(context, l10n, job)];
      default:
        return const [];
    }
  }

  /// One staged job's Start. The job has to be in the queue the app holds, since
  /// the start flow works from the whole item (its printer, its mapping); one the
  /// list has not caught up with yet waits for the next refresh.
  Widget _startRow(BuildContext context, AppLocalizations l10n, TodoJob job) {
    final t = DashTokens.of(context);
    final item = (ref.watch(queueProvider).value ?? const <QueueItem>[])
        .where((i) => i.id == job.id)
        .firstOrNull;
    final start = FilledButton(
      onPressed: job.canStart && item != null
          ? () => startQueueItem(context, ref, item, l10n)
          : null,
      child: Text(l10n.queueStart),
    ).tagged('queue.todo.start');
    final perJob = entry.jobs.length > 1;
    return Padding(
      padding: const EdgeInsets.only(top: DashSpace.sm),
      child: perJob
          ? Row(
              children: [
                Expanded(
                  child: Text(
                    job.name,
                    style: t.monoLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: DashSpace.sm),
                start,
              ],
            )
          : start,
    );
  }
}

/// A swatch and its line: "PETG White", a short spool's sentence, and what to
/// say about nozzle, rack hotend and stock.
class _FilamentLine extends StatelessWidget {
  const _FilamentLine({required this.group, required this.filament});

  final TodoGroup group;
  final TodoFilament filament;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final f = filament;
    final nozzle = switch (f.nozzle) {
      0 => l10n.extruderRight,
      1 => l10n.extruderLeft,
      _ => null,
    };
    final hotend = todoHotendLabel(l10n, f);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (f.color.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: DashSpace.xs),
            child: Semantics(
              label: f.colorName.isEmpty ? f.color : f.colorName,
              image: true,
              child: ExcludeSemantics(
                child: ColorDot(color: colorFromHex(f.color)),
              ),
            ),
          ),
          const SizedBox(width: DashSpace.sm),
        ],
        Expanded(
          child: Text.rich(
            TextSpan(
              style: t.bodyPlain,
              children: [
                TextSpan(
                  text: todoFilamentText(
                    l10n,
                    f,
                    printerModel: group.printerModel,
                  ),
                ),
                if (nozzle != null) TextSpan(text: ' ($nozzle)'),
                if (hotend.isNotEmpty) TextSpan(text: ' ($hotend)'),
                if (f.noStock)
                  TextSpan(
                    text: ' (${l10n.queueTodoNoStock})',
                    style: TextStyle(color: t.dangerInk),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
