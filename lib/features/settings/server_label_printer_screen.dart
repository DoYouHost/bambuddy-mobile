import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_exceptions.dart';
import '../../core/models/server_label_printer.dart';
import '../../data/server_label_printer_repository.dart' show serverSaid;
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../common/api_failure_snack.dart';
import '../common/dash_async.dart';
import 'server_settings_lock.dart';

/// The network label printer the bambuddy server prints on (server #3612), the
/// web's Settings → Label printer. A server setting, shared by every user — the
/// label print server on this phone's LAN has a screen of its own.
///
/// Saved with a button, like the app's other server settings; the web saves as
/// you type. "Test print" uses what is on screen, saved or not.
class ServerLabelPrinterScreen extends ConsumerWidget {
  const ServerLabelPrinterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(context, title: l10n.labelPrinterTitle),
        // As on the queue settings: the settings are shared and read once, and
        // a fresh repository forgets an old refusal.
        body: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(serverSettingsRepositoryProvider);
            await ref.read(serverSettingsProvider.notifier).refresh();
          },
          child: dashAsync(
            context,
            ref.watch(serverSettingsProvider),
            onRetry: () => ref.invalidate(serverSettingsProvider),
            data: (settings) {
              final saved = ServerLabelPrinterSettings.fromSettings(settings);
              // Writing a key the server does not know is dropped in silence.
              return saved == null
                  ? EmptyStateView(
                      message: l10n.queueSettingsUnavailable,
                      icon: Icons.label_outline,
                    )
                  : _Form(saved: saved);
            },
          ),
        ),
      ),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.saved});

  final ServerLabelPrinterSettings saved;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  late ServerLabelPrinterSettings _draft = widget.saved;
  late final _host = TextEditingController(text: widget.saved.host);
  bool _testing = false;
  bool _saving = false;

  /// What the last test or save said, until a value changes.
  ({String text, bool failed})? _note;

  /// Moves on with every edit, so an answer about older values is dropped.
  int _edit = 0;

  @override
  void didUpdateWidget(_Form old) {
    super.didUpdateWidget(old);
    // Settings read again (pulled, or changed elsewhere): an untouched form
    // follows, an edited one keeps what was typed.
    if (_draft.changesFrom(old.saved).isEmpty ||
        // Saved: the server's spelling (a trimmed address) replaces the typed.
        _draft.changesFrom(widget.saved).isEmpty) {
      _draft = widget.saved;
      _host.text = widget.saved.host;
    }
  }

  @override
  void dispose() {
    _host.dispose();
    super.dispose();
  }

  void _change(ServerLabelPrinterSettings next) => setState(() {
    _draft = next;
    _note = null;
    _edit++;
  });

  Future<void> _test() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final asked = _edit;
    bool current() => mounted && asked == _edit;
    final settings = ref.read(serverSettingsRepositoryProvider);
    setState(() {
      _testing = true;
      _note = null;
    });
    try {
      final result = await ref
          .read(serverLabelPrinterRepositoryProvider)
          .test(_draft);
      if (!current()) return;
      setState(() => _note = _describe(l10n, result));
    } on ApiException catch (e) {
      // The server's sentence says what the printer answered, or did not.
      final detail = serverSaid(e);
      showApiFailure(
        current() ? messenger : null,
        e,
        l10n,
        action: 'server_label_printer.test',
        message: detail,
      );
      if (current() && detail != null) {
        setState(() => _note = (text: detail, failed: true));
      }
    } on AppApiException catch (e) {
      // The route outranks `/auth/me`: a refusal locks the form.
      if (e.code == AppErrorCode.forbidden) {
        settings.writableCapability.observeRefusal();
      }
      showApiFailure(
        current() ? messenger : null,
        e,
        l10n,
        action: 'server_label_printer.test',
      );
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  ({String text, bool failed}) _describe(
    AppLocalizations l10n,
    LabelPrinterTestResult result,
  ) {
    if (result.errors.isNotEmpty) {
      return (
        text: l10n.serverLabelPrinterTestErrors(result.errors.join(', ')),
        failed: true,
      );
    }
    final width = result.mediaWidthMm;
    return (
      text: width == null || width == 0
          ? l10n.serverLabelPrinterTestSent
          : l10n.serverLabelPrinterTestAnswered(width, result.mediaType ?? ''),
      failed: false,
    );
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    // Taken now: the answer belongs in the shared settings even if the screen
    // is gone by then.
    final settings = ref.read(serverSettingsProvider.notifier);
    final repository = ref.read(serverSettingsRepositoryProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    final changes = _draft.changesFrom(widget.saved);
    setState(() {
      _saving = true;
      // What an earlier test said is not about what is being saved.
      _note = null;
    });
    try {
      settings.adopt(await repository.updateSaying(changes));
      // Whether printing is offered anywhere comes from the flags.
      container.invalidate(serverLabelFlagsProvider);
      if (mounted) messenger.snack(l10n.serverLabelPrinterSaved);
    } on AppApiException catch (e) {
      // A 422 names what is wrong with the address.
      final detail = e.statusCode == 400 || e.statusCode == 422
          ? serverSaid(e)
          : null;
      showApiFailure(
        mounted ? messenger : null,
        e,
        l10n,
        action: 'server_label_printer.save',
        message: detail,
      );
      if (mounted && detail != null) {
        setState(() => _note = (text: detail, failed: true));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final l10n = AppLocalizations.of(context);
    // Unresolved is not writable, as on the queue settings.
    final lock = ref.watch(serverSettingsLockProvider).value;
    final writable = lock == ServerSettingsLock.none;
    final on = writable && _draft.isOn;
    final busy = _testing || _saving;
    final changed = _draft.changesFrom(widget.saved).isNotEmpty;

    Widget combo(
      String id,
      String label,
      String value,
      Map<String, String> options, {
      required bool enabled,
      required ValueChanged<String> onPick,
    }) => dashCombo<String>(
      context,
      id: id,
      label: Text(label),
      textStyle: t.body,
      enabled: enabled,
      initialSelection: value,
      onSelected: (v) {
        if (v != null && v != value) onPick(v);
      },
      entries: [
        for (final e in options.entries)
          DropdownMenuEntry(
            value: e.key,
            label: e.value,
            labelWidget: logTag('$id.option', Text(e.value)),
          ),
      ],
    );

    final newStock = ref.watch(labelStock141Provider).orFalse;

    return ListView(
      // Pulls even when the form fits the screen.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: screenListPadding(context),
      children: [
        if (lock.reason(l10n) case final reason?) ...[
          InlineNote(reason, icon: Icons.lock_outline),
          const SizedBox(height: DashSpace.md),
        ],
        combo(
          'server_label_printer.type',
          l10n.serverLabelPrinterType,
          _draft.type,
          {
            '': l10n.serverLabelPrinterOff,
            brotherQlType: l10n.serverLabelPrinterBrotherQl,
          },
          enabled: writable,
          onPick: (v) => _change(_draft.copyWith(type: v)),
        ),
        const SizedBox(height: DashSpace.md),
        TextField(
          controller: _host,
          enabled: on,
          autocorrect: false,
          keyboardType: TextInputType.url,
          style: t.bodyStrong,
          decoration: dashFieldDecoration(
            t,
            labelText: l10n.serverLabelPrinterAddress,
            hintText: '192.168.1.50',
          ),
          onChanged: (v) => _change(_draft.copyWith(host: v)),
        ).tagged('server_label_printer.host'),
        const SizedBox(height: DashSpace.md),
        combo(
          'server_label_printer.model',
          l10n.serverLabelPrinterModel,
          _draft.model,
          {
            for (final m in serverLabelPrinterModels)
              if (m != labelModelSince141 || m == _draft.model || newStock)
                m: m,
          },
          enabled: on,
          onPick: (v) => _change(_draft.copyWith(model: v)),
        ),
        const SizedBox(height: DashSpace.md),
        combo(
          'server_label_printer.tape',
          l10n.serverLabelPrinterTape,
          _draft.tape,
          {
            for (final tape in labelTapes)
              if (tape.id != labelTapeSince141 ||
                  tape.id == _draft.tape ||
                  newStock)
                tape.id: tape.label,
          },
          enabled: on,
          onPick: (v) => _change(_draft.copyWith(tape: v)),
        ),
        const SizedBox(height: DashSpace.lg),
        OutlinedButton.icon(
          onPressed: on && !busy && _draft.host.trim().isNotEmpty
              ? _test
              : null,
          icon: _testing
              ? const DashSpinner(size: DashSize.d16)
              : const Icon(Icons.print_outlined),
          label: Text(l10n.serverLabelPrinterTest),
        ).tagged('server_label_printer.test'),
        if (_note case final note?)
          Semantics(
            liveRegion: true,
            child: note.failed
                ? InlineNote(note.text, urgent: true)
                : InlineNote(note.text, icon: Icons.check_circle_outline),
          ),
        const SizedBox(height: DashSpace.md),
        FilledButton(
          onPressed: writable && changed && !busy ? _save : null,
          child: _saving
              ? const DashSpinner(size: DashSize.d16)
              : Text(l10n.labelPrinterSave),
        ).tagged('server_label_printer.save'),
      ],
    );
  }
}
