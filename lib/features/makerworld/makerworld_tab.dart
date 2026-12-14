import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../common/dash_async.dart';
import '../common/api_failure_snack.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/models/makerworld.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../files/library_thumbnail.dart';
import 'makerworld_browser.dart';
import 'makerworld_providers.dart';
import 'makerworld_thumbnail.dart';
import '../common/web_link.dart';

/// MakerWorld tab of Model Sources: browse MakerWorld in a browser tab, or paste
/// a model URL → resolve → pick plate → import (download) to library. Download requires Bambu Cloud login; if
/// missing, import action goes to settings login screen (`/settings/cloud`) —
/// login NOT built into this tab.
class MakerWorldTab extends ConsumerStatefulWidget {
  const MakerWorldTab({super.key});

  @override
  ConsumerState<MakerWorldTab> createState() => _MakerWorldTabState();
}

class _MakerWorldTabState extends ConsumerState<MakerWorldTab> {
  final _urlController = TextEditingController();

  /// `profileId` (or -1 for none) of plates currently importing.
  final _importing = <int>{};

  /// Plates imported in this session (for marking "in library").
  final _imported = <int>{};

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  AppLocalizations get _l10n => AppLocalizations.of(context);

  /// A download offer needs longer than the usual four seconds to be read, and
  /// must fade anyway — hence the explicit duration and `persist: false`.
  void _snack(String msg, {SnackBarAction? action}) =>
      ScaffoldMessenger.of(context).snack(
        msg,
        action: action,
        persist: false,
        duration: const Duration(seconds: 5),
      );

  int _key(int? profileId) => profileId ?? -1;

  Future<void> _resolve() async {
    FocusScope.of(context).unfocus();
    final url = _urlController.text.trim();
    if (url.isEmpty) {
      _snack(_l10n.mwEnterUrl);
      return;
    }
    _imported.clear();
    await ref.read(makerworldResolveProvider.notifier).resolve(url);
  }

  /// Set while the browser is being opened, so a second tap opens no second tab.
  bool _opening = false;

  Future<void> _browse() async {
    if (_opening) return;
    _opening = true;
    final t = DashTokens.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final failed = _l10n.linkOpenFailed;
    try {
      final opened = await ref
          .read(makerWorldBrowserProvider)
          .open(
            button: _l10n.mwImportToBambuddy,
            accent: t.accentGreen,
            onAccent: t.onAccent,
            bar: t.brand.surfacesOf(t.brightness).edge,
          );
      if (!opened) messenger.snack(failed);
    } finally {
      _opening = false;
    }
  }

  void _takePicked() {
    if (!mounted) return;
    final address = ref.read(makerWorldPickedProvider.notifier).take();
    if (address == null) return;
    final url = makerWorldModelUrlIn(address);
    if (url == null) {
      _snack(_l10n.mwNotAModel);
      return;
    }
    _urlController.text = url;
    _resolve();
  }

  Future<void> _import(
    MakerWorldResolvedModel model,
    MakerWorldInstance plate,
  ) async {
    // Login gate: without valid cloud token — go to login screen.
    final status = ref.read(makerworldStatusProvider).value;
    if (status == null || !status.canDownload) {
      _snack(_l10n.mwLoginRequired);
      await context.push('/settings/cloud');
      if (!mounted) return;
      // Refresh login/integration status after return.
      ref.invalidate(cloudAuthStatusProvider);
      ref.invalidate(makerworldStatusProvider);
      return;
    }

    final key = _key(plate.profileId);
    setState(() => _importing.add(key));
    try {
      final res = await ref
          .read(makerworldRepositoryProvider)
          .import(modelId: model.modelId, profileId: plate.profileId);
      if (!mounted) return;
      setState(() => _imported.add(key));
      ref.invalidate(makerworldRecentImportsProvider);
      _snack(
        res.wasExisting ? _l10n.mwAlreadyInLibrary : _l10n.mwImported,
        action: SnackBarAction(
          label: _l10n.mwViewInFiles,
          onPressed: () => context.push('/files'),
        ),
      );
    } on AppApiException catch (e) {
      showApiFailure(
        mounted ? ScaffoldMessenger.of(context) : null,
        e,
        _l10n,
        action: 'makerworld.import_plate',
      );
    } finally {
      if (mounted) setState(() => _importing.remove(key));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final t = DashTokens.of(context);
    final resolveAsync = ref.watch(makerworldResolveProvider);
    final status = ref.watch(makerworldStatusProvider).value;
    final canDownload = status?.canDownload ?? false;
    // Watched, so a page picked while this tab was not built is taken as well.
    // After the frame: taking it writes to the provider.
    if (ref.watch(makerWorldPickedProvider) != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _takePicked());
    }

    return ListView(
      padding: screenListPadding(context),
      children: [
        logTag(
          'makerworld.browse',
          FilledButton.icon(
            style: dashPrimaryButtonStyle(t),
            onPressed: _browse,
            icon: const Icon(Icons.travel_explore_rounded),
            label: Text(l10n.mwBrowse),
          ),
        ),
        const SizedBox(height: DashSpace.lg),
        Text(l10n.mwOrPaste, style: t.bodySoft),
        const SizedBox(height: DashSpace.sm),
        _UrlBar(
          controller: _urlController,
          loading: resolveAsync.isLoading,
          onResolve: _resolve,
        ),
        if (!canDownload) ...[
          const SizedBox(height: DashSpace.lg),
          _LoginBanner(
            onSignIn: () async {
              await context.push('/settings/cloud');
              if (!mounted) return;
              ref.invalidate(cloudAuthStatusProvider);
              ref.invalidate(makerworldStatusProvider);
            },
          ),
        ],
        const SizedBox(height: DashSpace.sm),
        dashAsyncStrip(
          context,
          resolveAsync,
          padding: const EdgeInsets.symmetric(vertical: DashSpace.xxl),
          failureMessage: l10n.ctrlFailed,
          failureBuilder: (message) =>
              _InlineError(message: message, onRetry: _resolve),
          data: (model) => model == null
              ? const SizedBox.shrink()
              : _ResolvedModel(
                  model: model,
                  importing: _importing,
                  imported: _imported,
                  onImport: (plate) => _import(model, plate),
                  keyOf: _key,
                ),
        ),
        const SizedBox(height: DashSpace.xl),
        _RecentImports(),
      ],
    );
  }
}

/// URL input bar + "Resolve" button.
class _UrlBar extends StatelessWidget {
  const _UrlBar({
    required this.controller,
    required this.loading,
    required this.onResolve,
  });

  final TextEditingController controller;
  final bool loading;
  final VoidCallback onResolve;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    // The button takes its height from the field instead of a constant. The
    // field is as tall as its prefix icon plus padding — and grows with the
    // system font size — so any number written here is wrong sooner or later;
    // 56 was already eight pixels too tall.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.go,
              onSubmitted: (_) => onResolve(),
              style: t.bodyStrong,
              decoration: dashFieldDecoration(
                t,
                hintText: l10n.mwUrlHint,
              ).copyWith(prefixIcon: Icon(Icons.link, color: t.textTertiary)),
            ).tagged('makerworld.url'),
          ),
          const SizedBox(width: DashSpace.md),
          logTag(
            'makerworld.resolve',
            // Outlined: browsing is the screen's main action.
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: t.textPrimary,
                side: BorderSide(color: t.cardBorder),
              ),
              onPressed: loading ? null : onResolve,
              icon: loading
                  ? DashSpinner(color: t.textPrimary)
                  : const Icon(Icons.arrow_forward),
              label: Text(l10n.mwResolve),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Sign in to download" banner — when no valid cloud token.
class _LoginBanner extends StatelessWidget {
  const _LoginBanner({required this.onSignIn});

  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(DashSpace.lg),
      decoration: t.tintBox(t.accentOrange),
      child: Row(
        children: [
          Icon(Icons.cloud_off, color: t.accentOrangeInk),
          const SizedBox(width: DashSpace.md),
          Expanded(child: Text(l10n.mwLoginRequired, style: t.body)),
          const SizedBox(width: DashSpace.sm),
          logTag(
            'makerworld.sign_in',
            FilledButton(
              style: dashPrimaryButtonStyle(t),
              onPressed: onSignIn,
              child: Text(l10n.cloudSignIn),
            ),
          ),
        ],
      ),
    );
  }
}

/// Resolved model section: header + plate list.
class _ResolvedModel extends StatefulWidget {
  const _ResolvedModel({
    required this.model,
    required this.importing,
    required this.imported,
    required this.onImport,
    required this.keyOf,
  });

  final MakerWorldResolvedModel model;
  final Set<int> importing;
  final Set<int> imported;
  final void Function(MakerWorldInstance plate) onImport;
  final int Function(int? profileId) keyOf;

  @override
  State<_ResolvedModel> createState() => _ResolvedModelState();
}

class _ResolvedModelState extends State<_ResolvedModel> {
  /// How many plates to show before collapse — some models have dozens.
  static const _collapsedCount = 5;

  bool _expanded = false;

  @override
  void didUpdateWidget(_ResolvedModel oldWidget) {
    super.didUpdateWidget(oldWidget);
    // New model or another profile of it — collapse again.
    if (oldWidget.model.modelId != widget.model.modelId ||
        oldWidget.model.profileId != widget.model.profileId) {
      _expanded = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final model = widget.model;
    final total = model.instances.length;
    // The profile the link names (`#profileId-`), which on MakerWorld is the one
    // on screen. Never imported by itself: the page adds it before anyone picks.
    final selected = model.profileId == null
        ? null
        : model.instances
              .where((p) => p.instanceId == model.profileId)
              .firstOrNull;
    final others = [
      for (final plate in model.instances)
        if (!identical(plate, selected)) plate,
    ];
    // With a selected profile the others wait for the toggle, all of them.
    final shown = selected == null ? _collapsedCount : 0;
    final overflowing = others.length > shown;
    final visible = (_expanded || !overflowing)
        ? others
        : others.take(shown).toList();
    return Container(
      padding: const EdgeInsets.all(DashSpace.lg),
      decoration: t.cardBox,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(DashRadius.lg),
                child: MakerWorldThumbnail(
                  coverUrl: model.design.coverUrl,
                  size: DashSize.d72,
                ),
              ),
              const SizedBox(width: DashSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      model.design.title ?? l10n.mwUntitledModel,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleMd,
                    ),
                    const SizedBox(height: DashSpace.xs),
                    Text(
                      l10n.mwPlatesCount(model.instances.length),
                      style: t.monoLabel,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Divider(height: DashSize.d24, color: t.hairline),
          if (model.instances.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
              child: Text(l10n.mwNoPlates, style: t.bodyPlain),
            )
          else ...[
            if (selected != null)
              _SelectedPlate(
                plate: selected,
                importing: widget.importing.contains(
                  widget.keyOf(selected.profileId),
                ),
                imported: widget.imported.contains(
                  widget.keyOf(selected.profileId),
                ),
                onImport: () => widget.onImport(selected),
              ),
            ...visible.map((plate) {
              final key = widget.keyOf(plate.profileId);
              return _PlateRow(
                plate: plate,
                importing: widget.importing.contains(key),
                imported: widget.imported.contains(key),
                onImport: () => widget.onImport(plate),
              );
            }),
            if (overflowing)
              Align(
                alignment: Alignment.centerLeft,
                child: logTag(
                  'makerworld.toggle_plates',
                  TextButton.icon(
                    onPressed: () => setState(() => _expanded = !_expanded),
                    icon: Icon(
                      _expanded ? Icons.expand_less : Icons.expand_more,
                    ),
                    label: Text(
                      _expanded ? l10n.mwShowLess : l10n.mwShowAllPlates(total),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Single plate (instance) row with import button.
class _PlateRow extends StatelessWidget {
  const _PlateRow({
    required this.plate,
    required this.importing,
    required this.imported,
    required this.onImport,
  });

  final MakerWorldInstance plate;
  final bool importing;
  final bool imported;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DashSpace.sm),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(DashRadius.md),
            child: MakerWorldThumbnail(
              coverUrl: plate.coverUrl,
              size: DashSize.d48,
            ),
          ),
          const SizedBox(width: DashSpace.md),
          Expanded(
            child: Text(
              plate.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.body,
            ),
          ),
          const SizedBox(width: DashSpace.sm),
          // Capped so a long translation wraps inside the button.
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.5,
            ),
            child: _PlateAction(
              importing: importing,
              imported: imported,
              onImport: onImport,
            ),
          ),
        ],
      ),
    );
  }
}

/// The profile picked on MakerWorld: its whole name, as profiles of one model
/// often differ only at the end of it.
class _SelectedPlate extends StatelessWidget {
  const _SelectedPlate({
    required this.plate,
    required this.importing,
    required this.imported,
    required this.onImport,
  });

  final MakerWorldInstance plate;
  final bool importing;
  final bool imported;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: DashSpace.sm),
      padding: const EdgeInsets.all(DashSpace.md),
      decoration: t.tintBox(t.accentGreen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.mwSelectedOnMakerworld,
            style: t.bodyBold.copyWith(color: t.accentGreenInk),
          ),
          const SizedBox(height: DashSpace.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(DashRadius.md),
                child: MakerWorldThumbnail(
                  coverUrl: plate.coverUrl,
                  size: DashSize.d48,
                ),
              ),
              const SizedBox(width: DashSpace.md),
              Expanded(child: Text(plate.name, style: t.body)),
            ],
          ),
          const SizedBox(height: DashSpace.md),
          _PlateAction(
            importing: importing,
            imported: imported,
            onImport: onImport,
          ),
        ],
      ),
    );
  }
}

/// A profile's Import button, or the badge it turns into once imported.
class _PlateAction extends StatelessWidget {
  const _PlateAction({
    required this.importing,
    required this.imported,
    required this.onImport,
  });

  final bool importing;
  final bool imported;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    if (imported) {
      // A state, not an action, so the button is permanently disabled —
      // and the ink has to be handed over as the *disabled* colour. A
      // plain `foregroundColor` resolves to null in that state and the
      // label falls through to Material's grey, which is what this row
      // actually showed.
      return TextButton.icon(
        onPressed: null,
        style: TextButton.styleFrom(
          disabledForegroundColor: t.accentGreenInk.withValues(
            alpha: DashAlpha.strong,
          ),
        ),
        icon: const Icon(Icons.check_circle, size: DashIcon.md),
        label: Text(l10n.mwInLibrary),
      ).tagged('makerworld.plate');
    }
    return logTag(
      'makerworld.import_plate',
      FilledButton.icon(
        style: dashPrimaryButtonStyle(t).copyWith(
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(
              horizontal: DashSpace.lg,
              vertical: DashSpace.sm,
            ),
          ),
        ),
        onPressed: importing ? null : onImport,
        icon: importing
            ? DashSpinner(
                size: DashSize.d16,
                color: DashTokens.of(context).onAccent,
              )
            : const Icon(Icons.download, size: DashIcon.md),
        label: Text(l10n.mwImport),
      ),
    );
  }
}

/// "Recent imports" section.
class _RecentImports extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final async = ref.watch(makerworldRecentImportsProvider);
    final emptyStyle = t.bodySoft.copyWith(color: t.textTertiary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.mwRecentImports, style: t.titleSm),
        const SizedBox(height: DashSpace.sm),
        async.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: DashSpace.lg),
            child: DashLoading(),
          ),
          error: (_, _) => Text(l10n.mwNoRecent, style: emptyStyle),
          data: (items) => items.isEmpty
              ? Text(l10n.mwNoRecent, style: emptyStyle)
              : Column(
                  children: [for (final item in items) _RecentRow(item: item)],
                ),
        ),
      ],
    );
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.item});

  final MakerWorldRecentImport item;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final source = item.sourceUrl;
    return Padding(
      padding: const EdgeInsets.only(bottom: DashSpace.sm),
      child: Material(
        color: Colors.transparent,
        child: logTag(
          'makerworld.recent_import',
          InkWell(
            borderRadius: BorderRadius.circular(DashRadius.lg),
            onTap: () => context.push('/files'),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: DashSpace.md,
                vertical: DashSpace.sm,
              ),
              decoration: t.subCardBox(DashRadius.lg),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(DashRadius.md),
                    child: LibraryThumbnail(
                      fileId: item.libraryFileId,
                      hasThumbnail: item.hasThumbnail,
                      size: DashSize.d48,
                    ),
                  ),
                  const SizedBox(width: DashSpace.md),
                  Expanded(
                    child: Text(
                      item.filename,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.body,
                    ),
                  ),
                  if (source != null)
                    logTag(
                      'makerworld.open_source',
                      IconButton(
                        tooltip: l10n.mwOpenOnMakerworld,
                        icon: Icon(
                          Icons.open_in_new,
                          size: DashIcon.md,
                          color: t.textSecondary,
                        ),
                        onPressed: () => openWebLink(context, source),
                      ),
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

/// Inline error with retry button.
class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DashSpace.xl),
      child: Column(
        children: [
          Icon(Icons.error_outline, size: DashIcon.xxl, color: t.dangerInk),
          const SizedBox(height: DashSpace.md),
          Text(message, textAlign: TextAlign.center, style: t.bodyPlain),
          const SizedBox(height: DashSpace.md),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: t.textPrimary,
              side: BorderSide(color: t.cardBorder),
            ),
            onPressed: onRetry,
            child: Text(l10n.retry),
          ).tagged('makerworld.error_action'),
        ],
      ),
    );
  }
}
