import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ams/external_slot_link.dart';
import '../../../core/api/api_exceptions.dart';
import '../../../core/app_context.dart';
import '../../../core/models/external_slot.dart';
import '../../../core/theme/dash_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers.dart';
import '../../common/api_failure_snack.dart';
import '../external_slot_providers.dart';

/// Keeps a field to [max] Unicode code points, which is how the server counts
/// (`max_length` on a Python `str`). `LengthLimitingTextInputFormatter` counts
/// what a reader sees as one character, so a name of 30 letters with a combining
/// mark, or ten family emoji, passes it and is a 422 at the server. Cuts what
/// goes past the limit, as that formatter does, and never inside a code point.
class CodePointLimit extends TextInputFormatter {
  const CodePointLimit(this.max);

  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.runes.length <= max) return newValue;
    final kept = String.fromCharCodes(newValue.text.runes.take(max));
    return TextEditingValue(
      text: kept,
      selection: TextSelection.collapsed(
        offset: newValue.selection.baseOffset.clamp(0, kept.length),
      ),
    );
  }
}

/// One external spool input the editor names: its global tray id, and the label
/// it has without a name — what the empty field shows as its hint.
typedef ExternalSlotInput = ({int trayId, String defaultLabel});

/// Name and link of external spool inputs (#3874): one field pair per input, as
/// the web's `ExternalSlotSettingsModal`. [inputs] has one entry when opened
/// from a slot's own sheet, and every input of the printer from the card's
/// pencil.
Future<void> showExternalSlotEditor(
  BuildContext context, {
  required int printerId,
  required List<ExternalSlotInput> inputs,
}) => dashSheet<void>(
  context,
  builder: (_) => ExternalSlotEditor(printerId: printerId, inputs: inputs),
);

/// Waits for what the printer has stored before drawing the fields: a form
/// opened over an empty answer would save its untouched half as "empty" and
/// clear a link the user never looked at.
class ExternalSlotEditor extends ConsumerWidget {
  const ExternalSlotEditor({
    super.key,
    required this.printerId,
    required this.inputs,
  });

  final int printerId;
  final List<ExternalSlotInput> inputs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final stored = ref.watch(externalSlotsProvider(printerId));
    final settings = stored.value;
    if (settings != null) {
      return _EditorForm(
        printerId: printerId,
        inputs: inputs,
        initial: settings,
      );
    }
    return logTag(
      'sheet.external_slots',
      Padding(
        padding: const EdgeInsets.all(DashSpace.gutter),
        child: stored.hasError
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.externalSlotLoadFailed, style: t.body),
                  const SizedBox(height: DashSpace.md),
                  OutlinedButton(
                    onPressed: () =>
                        ref.invalidate(externalSlotsProvider(printerId)),
                    child: Text(l10n.retry),
                  ).tagged('external_slots.retry'),
                ],
              )
            : const Center(child: CircularProgressIndicator()),
      ),
    );
  }
}

class _EditorForm extends ConsumerStatefulWidget {
  const _EditorForm({
    required this.printerId,
    required this.inputs,
    required this.initial,
  });

  final int printerId;
  final List<ExternalSlotInput> inputs;
  final ExternalSlotSettings initial;

  @override
  ConsumerState<_EditorForm> createState() => _EditorFormState();
}

/// What the last save said, worded the way the web words it: a 422 is the
/// server refusing a link, anything else is not the links' fault.
enum _SaveProblem {
  link,
  other;

  String text(AppLocalizations l10n) => switch (this) {
    link => l10n.externalSlotSaveFailed,
    other => l10n.externalSlotSaveError,
  };
}

class _EditorFormState extends ConsumerState<_EditorForm> {
  late final Map<
    int,
    ({TextEditingController name, TextEditingController link})
  >
  _fields = {
    for (final input in widget.inputs)
      input.trayId: (
        name: TextEditingController(
          text: widget.initial.byTray[input.trayId]?.name ?? '',
        ),
        link: TextEditingController(
          text: widget.initial.byTray[input.trayId]?.link ?? '',
        ),
      ),
  };

  bool _busy = false;
  _SaveProblem? _problem;

  /// What the server holds, as far as this sheet knows: what it was opened over,
  /// and then each answer to a write. Not [_EditorForm.initial], which follows
  /// the provider and is stale after a save that failed part-way while the
  /// reload after it failed too: a field put back to what it was then looked
  /// unchanged and was never sent.
  late final Map<int, ExternalSlotSetting> _baseline = {
    ...widget.initial.byTray,
  };

  @override
  void dispose() {
    for (final f in _fields.values) {
      f.name.dispose();
      f.link.dispose();
    }
    super.dispose();
  }

  /// A link that is not empty and not one the server would store.
  bool _linkInvalid(int trayId) {
    final link = _fields[trayId]!.link.text.trim();
    return link.isNotEmpty && safeExternalLink(link) == null;
  }

  bool get _anyInvalid => widget.inputs.any((i) => _linkInvalid(i.trayId));

  Future<void> _save() async {
    // Two taps in one frame both get here before the button is rebuilt as off.
    if (_busy || _anyInvalid) return;
    final handles = detachFrom(context);
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(printerCommandsRepositoryProvider);
    final route = ModalRoute.of(context);
    // What changed, read before the first await: the fields are gone with the
    // sheet, and a loop that read them afterwards would throw on a disposed
    // controller.
    final writes = <({int trayId, String? name, String? link})>[];
    for (final input in widget.inputs) {
      final f = _fields[input.trayId]!;
      final name = f.name.text.trim();
      final link = f.link.text.trim();
      final before = _baseline[input.trayId];
      if (name == (before?.name ?? '') && link == (before?.link ?? '')) {
        continue;
      }
      writes.add((
        trayId: input.trayId,
        name: name.isEmpty ? null : name,
        link: link.isEmpty ? null : link,
      ));
    }
    setState(() {
      _busy = true;
      _problem = null;
    });
    var saved = 0;
    try {
      for (final w in writes) {
        final stored = await repository.saveExternalSlot(
          widget.printerId,
          w.trayId,
          name: w.name,
          link: w.link,
        );
        if (stored.name == null && stored.link == null) {
          _baseline.remove(w.trayId);
        } else {
          _baseline[w.trayId] = stored;
        }
        saved++;
      }
      // Only while the sheet is the route on top: a pop during its own
      // dismissal would close the screen behind it.
      if (mounted && (route?.isCurrent ?? true)) Navigator.of(context).pop();
    } on AppApiException catch (e) {
      final problem = e is ApiException && e.statusCode == 422
          ? _SaveProblem.link
          : _SaveProblem.other;
      if (mounted) {
        setState(() {
          _busy = false;
          _problem = problem;
        });
      }
      // The sheet says it itself, unless nobody is looking at it.
      if (mounted && (route?.isCurrent ?? true)) {
        recordActionFailure(e, action: 'external_slots.save', shown: true);
      } else {
        showApiFailure(
          handles.messenger,
          e,
          l10n,
          action: 'external_slots.save',
          message: problem.text(l10n),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _busy = false);
      rethrow;
    } finally {
      // Also after a failure part-way through several inputs: the card then
      // shows what was saved.
      if (saved > 0) {
        handles.providers.invalidate(externalSlotsProvider(widget.printerId));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final several = widget.inputs.length > 1;
    final invalid = _anyInvalid;
    // A save in flight keeps the sheet: it reports there, and one that was
    // dismissed meanwhile could not.
    return PopScope(
      canPop: !_busy,
      child: logTag(
        'sheet.external_slots',
        DraggableSheetSurface(
          initialSize: several ? 0.85 : 0.6,
          minSize: 0.4,
          builder: (context, controller) => ListView(
            controller: controller,
            padding: EdgeInsets.fromLTRB(
              DashSpace.gutter,
              0,
              DashSpace.gutter,
              DashSpace.xl + MediaQuery.viewInsetsOf(context).bottom,
            ),
            children: [
              Text(
                several ? l10n.externalSlotsTitle : l10n.externalSlotNameLink,
                style: t.titleLg,
              ),
              const SizedBox(height: DashSpace.xs),
              Text(
                l10n.externalSlotsIntro,
                style: t.bodyPlain.copyWith(color: t.textSecondary),
              ),
              for (final input in widget.inputs) ...[
                const SizedBox(height: DashSpace.lg),
                if (several) ...[
                  Text(input.defaultLabel, style: t.bodyBold),
                  const SizedBox(height: DashSpace.sm),
                ],
                TextField(
                  controller: _fields[input.trayId]!.name,
                  enabled: !_busy,
                  style: t.bodyStrong,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [CodePointLimit(externalSlotNameMax)],
                  decoration: dashFieldDecoration(
                    t,
                    labelText: l10n.externalSlotName,
                    hintText: input.defaultLabel,
                  ),
                ).tagged('external_slots.name'),
                const SizedBox(height: DashSpace.md),
                TextField(
                  controller: _fields[input.trayId]!.link,
                  enabled: !_busy,
                  style: t.bodyStrong,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  inputFormatters: [CodePointLimit(externalSlotLinkMax)],
                  onChanged: (_) => setState(() {}),
                  decoration:
                      dashFieldDecoration(
                        t,
                        labelText: l10n.externalSlotLink,
                        hintText: 'http://feeder.local/',
                      ).copyWith(
                        errorText: _linkInvalid(input.trayId)
                            ? l10n.externalSlotLinkInvalid
                            : null,
                        errorMaxLines: 3,
                      ),
                ).tagged('external_slots.link'),
              ],
              if (_problem != null) ...[
                const SizedBox(height: DashSpace.md),
                Text(
                  _problem!.text(l10n),
                  style: t.bodyPlain.copyWith(color: t.dangerInk),
                ),
              ],
              const SizedBox(height: DashSpace.lg),
              ButtonPair(
                primaryLabel: l10n.cancel,
                secondaryLabel: l10n.externalSlotSave,
                primaryStyle: OutlinedButtonTheme.of(context).style,
                secondaryStyle: dashPrimaryButtonStyle(t),
                primary: OutlinedButton(
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                  child: Text(l10n.cancel),
                ).tagged('external_slots.cancel'),
                secondary: FilledButton(
                  style: dashPrimaryButtonStyle(t),
                  onPressed: _busy || invalid ? null : _save,
                  child: Text(l10n.externalSlotSave),
                ).tagged('external_slots.save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
