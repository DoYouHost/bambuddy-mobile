part of 'inventory_screen.dart';

/// The spool form's way into 3D Filament Profiles (#2981): one row. Searching
/// and the shops are in sheets (`threedfp_sheets.dart`).
class _ThreeDfpRow extends ConsumerWidget {
  const _ThreeDfpRow({
    required this.filamentId,
    required this.link,
    required this.onRetry,
    required this.onApply,
    required this.onUnlink,
  });

  /// The read of an existing spool's link, null once the form has its own
  /// answer (or there is no spool to read).
  final AsyncValue<int?>? link;
  final VoidCallback onRetry;

  /// The filament the spool is linked to.
  final int? filamentId;
  final ValueChanged<ThreeDfpFilament> onApply;
  final VoidCallback onUnlink;

  Future<void> _search(BuildContext context, {String? query}) async {
    final picked = await showThreeDfpSearch(context, query: query);
    if (picked != null && context.mounted) onApply(picked);
  }

  Future<void> _scan(BuildContext context) async {
    final code = await scanProductBarcode(context);
    if (code != null && context.mounted) await _search(context, query: code);
  }

  Future<void> _shops(BuildContext context, int id) async {
    final action = await showThreeDfpShops(context, id);
    if (!context.mounted) return;
    switch (action) {
      case ThreeDfpLinkAction.searchAnother:
        await _search(context);
      case ThreeDfpLinkAction.unlink:
        onUnlink();
      case null:
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // Null: an older server, or a session that may not use an account. Someone
    // else's link still shows.
    final status = ref.watch(threedfpStatusProvider).value;
    final connected = status?.connected ?? false;
    final id = filamentId;
    // Not "unlinked" before the answer, nor after a read that failed.
    if (link case final link? when link.hasError) {
      return dashPickerField(
        context,
        id: 'spool_form.threedfp_retry',
        label: l10n.threedfpTitle,
        placeholder: l10n.retry,
        helperText: l10n.threedfpLinkReadFailed,
        prefixIcon: Icons.link_off,
        // A retry keeps the old error until it answers.
        trailingIcon: link.isLoading ? Icons.hourglass_empty : Icons.refresh,
        onTap: link.isLoading ? () {} : onRetry,
      );
    }
    if (link?.isLoading ?? false) return const SizedBox.shrink();
    if (id != null) {
      final linked = connected
          ? ref.watch(threedfpFilamentProvider(id)).value
          : null;
      final stores = linked?.stores ?? const <ThreeDfpStore>[];
      return dashPickerField(
        context,
        id: 'spool_form.threedfp_linked',
        label: l10n.threedfpTitle,
        placeholder: '',
        value: linked?.title ?? l10n.threedfpLinkedTo(id),
        helperText: linked == null
            ? null
            : [
                if (linked.discontinued) l10n.threedfpDiscontinued,
                if (stores.isEmpty)
                  l10n.threedfpNoStores
                else ...[
                  ?threeDfpPrice(stores.first, l10n.localeName),
                  l10n.threedfpShops(stores.length),
                ],
              ].join(' · '),
        prefixIcon: Icons.storefront_outlined,
        trailingIcon: Icons.chevron_right,
        onTap: () => _shops(context, id),
      );
    }
    if (status == null) return const SizedBox.shrink();
    if (!connected) {
      return dashPickerField(
        context,
        id: 'spool_form.threedfp_connect',
        label: l10n.threedfpTitle,
        placeholder: l10n.threedfpConnect,
        helperText: l10n.threedfpConnectHint,
        prefixIcon: Icons.link,
        trailingIcon: Icons.chevron_right,
        onTap: () async {
          await context.push('/settings/threedfp');
          ref.invalidate(threedfpStatusProvider);
        },
      );
    }
    return Row(
      children: [
        Expanded(
          child: dashPickerField(
            context,
            id: 'spool_form.threedfp',
            label: l10n.threedfpTitle,
            placeholder: l10n.threedfpFill,
            prefixIcon: Icons.manage_search,
            trailingIcon: Icons.chevron_right,
            onTap: () => _search(context),
          ),
        ),
        const SizedBox(width: DashSpace.sm),
        IconButton(
          tooltip: l10n.threedfpScan,
          icon: const Icon(Icons.qr_code_scanner),
          onPressed: () => _scan(context),
        ).tagged('spool_form.threedfp_scan'),
      ],
    );
  }
}
