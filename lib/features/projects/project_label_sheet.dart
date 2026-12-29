import 'dart:async';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exceptions.dart';
import '../../core/models/server_label_printer.dart';
import '../../core/settings/label_print_prefs.dart';
import '../../data/server_label_printer_repository.dart' show serverSaid;
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../common/api_failure_snack.dart';
import '../common/copies_row.dart';
import '../common/label_job_snacks.dart';
import '../common/own_route.dart';
import '../common/roll_fields.dart';
import '../label_printer/label_printer_providers.dart';

/// The server's limits on a project label (`ProjectLabelItem`).
const maxBagQuantity = 100000;
const maxBagNoteLength = 200;

/// The "quantity in the bag" field: empty prints none, and anything else has to
/// be a whole number the server takes.
({int? value, bool valid}) parseBagQuantity(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return (value: null, valid: true);
  final value = int.tryParse(trimmed);
  return value != null && value >= 1 && value <= maxBagQuantity
      ? (value: value, valid: true)
      : (value: null, valid: false);
}

/// A label for a bag of a project's finished parts (server #3655), printed on
/// the server's own printer (#3612). The server's default lines.
class ProjectLabelSheet extends ConsumerStatefulWidget {
  const ProjectLabelSheet({super.key, required this.projectId});

  final int projectId;

  @override
  ConsumerState<ProjectLabelSheet> createState() => _ProjectLabelState();
}

class _ProjectLabelState extends ConsumerState<ProjectLabelSheet> {
  final _quantity = TextEditingController();
  final _note = TextEditingController();
  final _length = TextEditingController();
  int _copies = 1;
  bool _printing = false;

  /// Picked here; until then the printer's own, since this sheet only prints.
  String? _tape;

  @override
  void initState() {
    super.initState();
    _length.text = rollLengthText(
      ref.read(labelPrintPrefsProvider).rollLength ?? rollDefaultLengthMm,
    );
  }

  @override
  void dispose() {
    _quantity.dispose();
    _note.dispose();
    _length.dispose();
    super.dispose();
  }

  Future<void> _print(RollSpec roll, int? quantity) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final printer = ref.read(serverLabelPrinterRepositoryProvider);
    final note = _note.text.trim();
    final item = {
      'project_id': widget.projectId,
      'quantity': ?quantity,
      if (note.isNotEmpty) 'note': note,
    };
    setState(() => _printing = true);
    try {
      final job = await printer.printProjectLabels({
        'template': 'roll',
        'roll': roll.toJson(),
        'monochrome': true,
        // One item per label, as the web sends copies.
        'items': List.filled(_copies, item),
      });
      if (mounted) closeOwnRoute(context);
      unawaited(
        reportLabelJob(
          printer: printer,
          job: job,
          messenger: messenger,
          l10n: l10n,
        ),
      );
    } on AppApiException catch (e) {
      if (mounted) setState(() => _printing = false);
      final detail = serverSaid(e);
      showApiFailure(
        messenger.mounted ? messenger : null,
        e,
        l10n,
        action: 'project_label.print',
        message: detail == null ? null : l10n.labelJobError(detail),
      );
    } catch (_) {
      if (mounted) setState(() => _printing = false);
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final server = ref.watch(serverLabelPrinterProvider);
    final prefs = ref.watch(labelPrintPrefsProvider);
    void update(LabelPrintPrefs next) =>
        ref.read(labelPrintPrefsProvider.notifier).set(next);

    final tape = _tape ?? rollTapeFor(null, server);
    final roll = RollSpec.from(tape, _length.text);
    final quantity = parseBagQuantity(_quantity.text);
    final held = LabelTape.of(server?.tape);
    final wrongTape = held != null && held.id != tape;
    final tooLong =
        roll != null && printCapProblem(_copies, roll.lengthMm) != null;

    InputDecoration field(String label, {String? hint, String? error}) =>
        dashFieldDecoration(
          t,
          labelText: label,
          hintText: hint,
        ).copyWith(errorText: error, errorMaxLines: 3);

    return DraggableSheetSurface(
      initialSize: 0.85,
      minSize: 0.5,
      builder: (context, controller) => ListView(
        controller: controller,
        padding: EdgeInsets.fromLTRB(
          DashSpace.gutter,
          0,
          DashSpace.gutter,
          DashSpace.xl + MediaQuery.viewInsetsOf(context).bottom,
        ),
        children: [
          Text(l10n.projectLabelTitle, style: t.titleLg),
          const SizedBox(height: DashSpace.lg),
          TextField(
            controller: _quantity,
            keyboardType: TextInputType.number,
            style: t.bodyStrong,
            decoration: field(
              l10n.projectLabelQuantity,
              hint: l10n.projectLabelQuantityHint,
              error: quantity.valid
                  ? null
                  : l10n.projectLabelQuantityInvalid(maxBagQuantity),
            ),
            onChanged: (_) => setState(() {}),
          ).tagged('project_label.quantity'),
          const SizedBox(height: DashSpace.md),
          TextField(
            controller: _note,
            maxLength: maxBagNoteLength,
            style: t.bodyStrong,
            decoration: field(l10n.projectLabelNote),
          ).tagged('project_label.note'),
          const SizedBox(height: DashSpace.md),
          CopiesRow(
            lessId: 'project_label.copies_down',
            moreId: 'project_label.copies_up',
            label: l10n.projectLabelCopies,
            value: _copies,
            max: maxServerPrintLabels,
            onChanged: (v) => setState(() => _copies = v),
          ),
          const SizedBox(height: DashSpace.md),
          RollFields(
            ids: const (
              tape: 'project_label.tape',
              tapeOption: 'project_label.tape.option',
              length: 'project_label.length',
              lengthFixed: 'project_label.length_fixed',
            ),
            tape: tape,
            length: _length,
            onTape: (v) => setState(() => _tape = v),
            onLength: (text) {
              final value = parseRollLength(text);
              setState(() {});
              if (value != null) update(prefs.copyWith(rollLength: value));
            },
          ),
          Padding(
            padding: const EdgeInsets.only(top: DashSpace.sm),
            child: Semantics(
              liveRegion: wrongTape || tooLong,
              child: Text(
                tooLong
                    ? (LabelTape.of(tape)!.isDieCut
                          ? l10n.labelServerPrintTooLongFixed
                          : l10n.labelServerPrintTooLong)(
                        (_copies * roll.lengthMm).ceil(),
                        maxServerPrintTapeMm,
                      )
                    : wrongTape
                    ? l10n.labelServerPrintWrongTape(held.label)
                    : l10n.labelServerPrintNote,
                style: wrongTape || tooLong
                    ? t.bodyPlain.copyWith(color: t.dangerInk)
                    : t.bodyPlain.copyWith(color: t.textSecondary),
              ),
            ),
          ),
          const SizedBox(height: DashSpace.lg),
          FilledButton.icon(
            onPressed:
                _printing ||
                    roll == null ||
                    !quantity.valid ||
                    wrongTape ||
                    tooLong
                ? null
                : () => _print(roll, quantity.value),
            icon: _printing
                ? DashSpinner(color: t.onAccent)
                : const Icon(Icons.label_outline),
            label: Text(l10n.projectLabelPrint),
          ).tagged('project_label.print'),
        ],
      ),
    );
  }
}
