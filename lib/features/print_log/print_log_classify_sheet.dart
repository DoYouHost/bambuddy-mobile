import 'package:material_ui/material_ui.dart';
import 'package:app_util/app_util.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:app_diagnostics/app_diagnostics.dart';
import '../../core/format/datetime_format.dart';
import '../../core/format/duration_format.dart';
import '../../core/models/print_log_entry.dart';
import '../../core/models/print_run.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../common/api_failure_snack.dart';
import '../common/print_run_labels.dart';
import '../stats/stats_common.dart' show fmtGrams, fmtNum;
import 'print_log_providers.dart';
import '../common/dash_async.dart';

/// Editor for one run's classification — the failure cause, and the status it
/// is counted under.
///
/// The two belong together because the server only ever shows a cause for a run
/// it counts as a failure (`FailureAnalysisService` groups within
/// `failed`/`aborted`), so setting one without the other is the way to store a
/// value nothing will ever display. The hint under the status says which of the
/// two the current selection means.
class PrintLogClassifySheet extends ConsumerStatefulWidget {
  const PrintLogClassifySheet({super.key, required this.entry});

  final PrintLogEntry entry;

  @override
  ConsumerState<PrintLogClassifySheet> createState() =>
      _PrintLogClassifySheetState();
}

class _PrintLogClassifySheetState extends ConsumerState<PrintLogClassifySheet> {
  /// `''` is "not classified" — the value the server takes to clear the field.
  late String _reason = widget.entry.failureReason ?? '';
  late String _status = widget.entry.status;
  var _saving = false;

  /// The stored status is outside what `PATCH /print-log/{id}` can write —
  /// `aborted` from the archive side, or a value we failed to parse. Leaving
  /// the field untouched keeps it; picking anything else is one-way.
  bool get _statusIsUnwritable =>
      !printLogStatuses.contains(widget.entry.status);

  bool get _changed =>
      _reason != (widget.entry.failureReason ?? '') ||
      _status != widget.entry.status;

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final original = widget.entry.failureReason ?? '';

    setState(() => _saving = true);
    try {
      final error = await ref
          .read(printLogProvider.notifier)
          .reclassify(
            widget.entry.id,
            // Each field is sent only when the user moved it: an unsent field is
            // a no-op server-side, which is what keeps an unwritable status.
            failureReason: _reason != original && _reason.isNotEmpty
                ? _reason
                : null,
            clearFailureReason: _reason != original && _reason.isEmpty,
            status: _status == widget.entry.status ? null : _status,
          );
      if (!mounted) return;
      setState(() => _saving = false);
      if (error != null) {
        showApiFailure(
          messenger,
          error,
          l10n,
          action: 'print_log.classify.save',
          message: l10n.printLogSaveFailed,
        );
        return;
      }
      navigator.pop();
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      rethrow;
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final confirmed = await confirmDialog(
      context,
      title: l10n.printLogDeleteTitle,
      message: l10n.printLogDeleteBody,
      confirmLabel: l10n.printLogDelete,
      destructive: true,
      icon: Icons.delete_outline,
      id: 'print_log.delete',
    );
    if (!confirmed || !mounted) return;

    final error = await ref
        .read(printLogProvider.notifier)
        .deleteEntry(widget.entry.id);
    if (!mounted) return;
    if (error != null) {
      showApiFailure(
        messenger,
        error,
        l10n,
        action: 'print_log.delete',
        message: l10n.printLogDeleteFailed,
      );
      return;
    }
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final entry = widget.entry;

    // Cost and energy are absent from every row below 1.2.5.3, so their lines
    // would read as "this run drew nothing" rather than "this server does not
    // say" — the same gate the list columns are behind.
    final showMoney = ref.watch(printLogCostEnergyProvider).orFalse;
    final currency = ref.watch(currencySymbolProvider);

    return logTag(
      'sheet.print_log_classify',
      SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          DashSpace.gutter,
          DashSpace.xs,
          DashSpace.gutter,
          DashSpace.xl + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry.printName ?? l10n.printLogClassifyTitle,
              style: t.titleSm,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: DashSpace.xs),
            Text(
              [
                if (entry.printerName != null) entry.printerName!,
                entry.createdByUsername ?? l10n.printLogNoUser,
                if (entry.isOrphan) l10n.printLogOrphan,
              ].join(' · '),
              style: t.label.copyWith(color: t.textSecondary),
            ),
            const SizedBox(height: DashSpace.lg),

            // What the row could only show abbreviated, in full: the card has
            // one line for all of it and cuts whatever does not fit.
            _RunDetailRow(
              label: l10n.printLogDetailStarted,
              value: entry.startedAt == null
                  ? null
                  : DateTimeFormats.of(context).dateTime(entry.startedAt!),
            ),
            _RunDetailRow(
              label: l10n.printLogDetailFinished,
              value: entry.completedAt == null
                  ? null
                  : DateTimeFormats.of(context).dateTime(entry.completedAt!),
            ),
            _RunDetailRow(
              label: l10n.printLogDetailDuration,
              value: entry.durationSeconds == null
                  ? null
                  : formatSeconds(l10n, entry.durationSeconds!),
            ),
            _RunDetailRow(
              label: l10n.printLogDetailFilament,
              value: [
                if (entry.filamentType != null) entry.filamentType!,
                if (entry.filamentUsedGrams != null)
                  fmtGrams(entry.filamentUsedGrams!),
              ].join(' · '),
            ),
            if (showMoney) ...[
              _RunDetailRow(
                label: l10n.printLogDetailCost,
                value: entry.cost == null
                    ? null
                    : formatMoney(currency, fmtNum(entry.cost!)),
              ),
              _RunDetailRow(
                label: l10n.printLogDetailEnergy,
                value: entry.energyKwh == null
                    ? null
                    : [
                        l10n.printLogEnergy(fmtNum(entry.energyKwh!)),
                        if (entry.energyCost != null)
                          formatMoney(currency, fmtNum(entry.energyCost!)),
                      ].join(' · '),
              ),
              _RunDetailRow(
                label: l10n.statsWearCost,
                value: entry.wearCost == null
                    ? null
                    : formatMoney(currency, fmtNum(entry.wearCost!)),
              ),
            ],
            const SizedBox(height: DashSpace.lg),
            Divider(color: t.hairline, height: 1),
            const SizedBox(height: DashSpace.lg),

            dashCombo<String>(
              context,
              id: 'print_log.classify.reason',
              label: Text(l10n.printLogFailureCause),
              initialSelection: _reason,
              textStyle: t.body,
              onSelected: (v) => setState(() => _reason = v ?? ''),
              entries: failureReasonEntries(
                l10n,
                none: l10n.printLogNoClassification,
                carries: entry.failureReason,
                ids: (
                  none: 'print_log.classify.reason.none',
                  option: 'print_log.classify.reason.option',
                  legacy: 'print_log.classify.reason.legacy',
                ),
              ),
            ),
            const SizedBox(height: DashSpace.lg),

            dashCombo<String>(
              context,
              id: 'print_log.classify.status',
              label: Text(l10n.printLogStatusLabel),
              initialSelection: _status,
              textStyle: t.body,
              onSelected: (v) => setState(() => _status = v ?? _status),
              entries: [
                for (final s in printLogStatuses)
                  DropdownMenuEntry(
                    value: s,
                    label: printRunStatusLabel(l10n, s),
                    labelWidget: logTag(
                      'print_log.classify.status.option',
                      Text(printRunStatusLabel(l10n, s)),
                    ),
                  ),
                if (_statusIsUnwritable)
                  DropdownMenuEntry(
                    value: entry.status,
                    label: printRunStatusLabel(l10n, entry.status),
                    labelWidget: logTag(
                      'print_log.classify.status.current',
                      Text(printRunStatusLabel(l10n, entry.status)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: DashSpace.md),

            Text(
              printRunIsFailure(_status)
                  ? l10n.printLogCountsAsFailure
                  : l10n.printLogNotCountedAsFailure,
              style: t.label,
            ),
            if (_statusIsUnwritable && _status == entry.status) ...[
              const SizedBox(height: DashSpace.sm),
              Text(
                l10n.printLogStatusOneWay(
                  printRunStatusLabel(l10n, entry.status),
                ),
                style: t.label.copyWith(color: t.accentOrangeInk),
              ),
            ],
            const SizedBox(height: DashSpace.xl),

            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.end,
              children: [
                logTag(
                  'print_log.classify.delete',
                  TextButton.icon(
                    onPressed: _saving ? null : _delete,
                    icon: Icon(
                      Icons.delete_outline,
                      size: DashIcon.md,
                      color: t.dangerInk,
                    ),
                    label: Text(
                      l10n.printLogDelete,
                      style: TextStyle(color: t.dangerInk),
                    ),
                  ),
                ),
                logTag(
                  'print_log.classify.save',
                  FilledButton(
                    onPressed: _changed && !_saving ? _save : null,
                    child: _saving
                        ? const DashSpinner()
                        : Text(l10n.printLogSave),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One `label — value` line of the run's detail block. Renders nothing when
/// the server has no value for it: an empty right-hand side reads as a zero,
/// which for cost and energy is a different claim entirely.
class _RunDetailRow extends StatelessWidget {
  const _RunDetailRow({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final text = value?.trim() ?? '';
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DashSpace.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(child: Text(label, style: t.label)),
          const SizedBox(width: DashSpace.md),
          // Capped so a long value wraps beside its label.
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.6,
            ),
            child: Text(text, textAlign: TextAlign.end, style: t.monoValue),
          ),
        ],
      ),
    );
  }
}
