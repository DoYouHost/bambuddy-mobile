import 'package:dash_kit/dash_kit.dart';
import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart' show BarcodeFormat;

import '../../core/api/action_failure.dart';
import '../../core/api/api_exceptions.dart';
import '../../core/models/threedfp.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../common/qr_scanner_screen.dart';
import '../common/web_link.dart';

/// The sheets of the spool form's 3D Filament Profiles row (#2981): searching,
/// and the shops of the linked filament.

/// A product barcode as the lookup takes one (a GTIN, 8 to 14 digits), or null.
String? gtinOrNull(String raw) {
  final digits = raw.trim();
  return RegExp(r'^\d{8,14}$').hasMatch(digits) ? digits : null;
}

/// "29,99 €" in [locale]; the bare number where the shop names no currency.
String? threeDfpPrice(ThreeDfpStore store, String locale) {
  final price = store.price;
  if (price == null) return null;
  final currency = store.currency;
  if (currency == null) return price.toStringAsFixed(2);
  return NumberFormat.simpleCurrency(
    locale: locale,
    name: currency.toUpperCase(),
  ).format(price);
}

/// "EU · 29,99 € · in stock", whatever of it the shop says.
String threeDfpStoreLine(AppLocalizations l10n, ThreeDfpStore store) => [
  ?store.region?.toUpperCase(),
  ?threeDfpPrice(store, l10n.localeName),
  ?switch (store.inStock) {
    true => l10n.threedfpInStock,
    false => l10n.threedfpOutOfStock,
    null => null,
  },
].join(' · ');

/// The camera on a box's barcode; null when backed out of.
Future<String?> scanProductBarcode(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<String>(
      builder: (_) => QrScannerScreen<String>(
        title: l10n.threedfpScan,
        hint: l10n.threedfpScanHint,
        formats: const [
          BarcodeFormat.ean13,
          BarcodeFormat.ean8,
          BarcodeFormat.upcA,
          BarcodeFormat.upcE,
          BarcodeFormat.itf14,
        ],
        extract: gtinOrNull,
      ),
    ),
  );
}

/// Search the catalogue; the filament picked, whole, or null. A [query] given,
/// as a scan gives one, is searched at once.
Future<ThreeDfpFilament?> showThreeDfpSearch(
  BuildContext context, {
  String? query,
}) => dashSurfaceSheet<ThreeDfpFilament>(
  context,
  builder: (_) => DraggableSheetSurface(
    builder: (context, controller) =>
        _Search(controller: controller, query: query),
  ),
);

class _Search extends ConsumerStatefulWidget {
  const _Search({required this.controller, this.query});

  final ScrollController controller;
  final String? query;

  @override
  ConsumerState<_Search> createState() => _SearchState();
}

class _SearchState extends ConsumerState<_Search> {
  late final _field = TextEditingController(text: widget.query);
  List<ThreeDfpFilament>? _results;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.query != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _search();
      });
    }
  }

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final code = await scanProductBarcode(context);
    if (code == null || !mounted) return;
    _field.text = code;
    await _search();
  }

  Future<void> _search() async {
    final query = _field.text.trim();
    if (query.isEmpty || _busy) return;
    FocusScope.of(context).unfocus();
    await _asking(() async {
      final found = await ref.read(threedfpRepositoryProvider).lookup(query);
      if (!mounted) return;
      if (found.length == 1) {
        await _take(found.single);
      } else {
        setState(() => _results = found);
      }
    });
  }

  /// A barcode answers summaries; the whole record has the weights and shops.
  Future<void> _take(ThreeDfpFilament filament) async {
    final full = filament.isSummary
        ? await ref.read(threedfpRepositoryProvider).filament(filament.id)
        : filament;
    if (mounted) closeOwnRoute(context, full);
  }

  Future<void> _asking(Future<void> Function() request) async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await request();
    } on AppApiException catch (e) {
      recordActionFailure(e, action: 'threedfp.lookup', shown: mounted);
      if (!mounted) return;
      final status = e is ApiException ? e.statusCode : null;
      if (status == 409) ref.invalidate(threedfpStatusProvider);
      setState(() {
        _results = null;
        _error = switch (status) {
          409 => l10n.threedfpErrorDisconnected,
          402 => l10n.threedfpErrorNoAccess,
          429 => l10n.threedfpErrorRateLimited,
          400 => l10n.threedfpErrorBadQuery,
          _ => l10n.threedfpErrorFailed,
        };
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final results = _results;
    return ListView(
      controller: widget.controller,
      padding: EdgeInsets.fromLTRB(
        DashSpace.gutter,
        0,
        DashSpace.gutter,
        DashSpace.xl + MediaQuery.of(context).viewInsets.bottom,
      ),
      children: [
        Text(l10n.threedfpTitle, style: t.titleLg),
        const SizedBox(height: DashSpace.md),
        TextField(
          controller: _field,
          style: t.body,
          autofocus: widget.query == null,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _search(),
          decoration: dashDecoration(
            t,
            labelText: l10n.threedfpPlaceholder,
            suffixIcon: IconButton(
              tooltip: l10n.threedfpScan,
              icon: const Icon(Icons.qr_code_scanner),
              onPressed: _busy ? null : _scan,
            ).tagged('threedfp.scan'),
          ),
        ).tagged('threedfp.query'),
        const SizedBox(height: DashSpace.md),
        FilledButton.icon(
          onPressed: _busy ? null : _search,
          icon: _busy
              ? DashSpinner(size: DashSize.d16, color: t.onAccent)
              : const Icon(Icons.search),
          label: Text(l10n.threedfpLookup),
        ).tagged('threedfp.lookup'),
        if (_error case final error?) ...[
          const SizedBox(height: DashSpace.md),
          InlineNote(error, urgent: true),
        ],
        if (results != null && results.isEmpty) ...[
          const SizedBox(height: DashSpace.md),
          Text(l10n.threedfpNoResults, style: t.label),
        ],
        if (results != null && results.length > 1) ...[
          const SizedBox(height: DashSpace.md),
          Text(l10n.threedfpPick, style: t.label),
          for (final filament in results)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: _Swatch(rgb: filament.rgb),
              title: Text(filament.title),
              enabled: !_busy,
              onTap: () => _asking(() => _take(filament)),
            ).tagged('threedfp.result'),
        ],
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.rgb});

  /// `#RRGGBB`, or none.
  final String? rgb;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final value = int.tryParse(rgb?.substring(1) ?? '', radix: 16);
    return Container(
      width: DashSize.d24,
      height: DashSize.d24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: value == null ? Colors.transparent : Color(0xFF000000 | value),
        border: Border.all(color: t.cardBorder),
      ),
    );
  }
}

/// What the shops sheet was closed for.
enum ThreeDfpLinkAction { searchAnother, unlink }

/// The linked filament: its shops, each with a reorder link.
Future<ThreeDfpLinkAction?> showThreeDfpShops(
  BuildContext context,
  int filamentId,
) => dashSheet<ThreeDfpLinkAction>(
  context,
  builder: (_) => _Shops(filamentId: filamentId),
);

class _Shops extends ConsumerWidget {
  const _Shops({required this.filamentId});

  final int filamentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    // Without an account of their own the reader still sees which filament it
    // is, and its page; asking for more would be refused.
    final connected =
        ref.watch(threedfpStatusProvider).value?.connected ?? false;
    final async = connected
        ? ref.watch(threedfpFilamentProvider(filamentId))
        : null;
    final filament = async?.value;
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(
          DashSpace.gutter,
          0,
          DashSpace.gutter,
          DashSpace.md,
        ),
        children: [
          Text(
            filament?.title ?? l10n.threedfpLinkedTo(filamentId),
            style: t.titleLg,
          ),
          if (filament?.discontinued ?? false) ...[
            const SizedBox(height: DashSpace.xs),
            Text(
              l10n.threedfpDiscontinued,
              style: t.label.copyWith(color: t.warningInk),
            ),
          ],
          const SizedBox(height: DashSpace.md),
          if (async != null && async.isLoading && filament == null)
            const DashLoading()
          else if (async?.hasError ?? false)
            InlineNote(l10n.threedfpErrorFailed, urgent: true)
          else if (filament != null && filament.stores.isEmpty)
            Text(l10n.threedfpNoStores, style: t.label),
          for (final store in filament?.stores ?? const <ThreeDfpStore>[])
            Padding(
              padding: const EdgeInsets.only(bottom: DashSpace.sm),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: DashSpace.md,
                runSpacing: DashSpace.xs,
                children: [
                  Text(threeDfpStoreLine(l10n, store), style: t.body),
                  OutlinedButton.icon(
                    onPressed: () => openWebLink(context, store.url),
                    icon: const Icon(Icons.shopping_cart_outlined),
                    label: Text(l10n.threedfpReorder),
                  ).tagged('threedfp.reorder'),
                ],
              ),
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.open_in_new),
            title: Text(l10n.threedfpViewOn),
            onTap: () => openWebLink(
              context,
              filament?.url ?? threeDfpFilamentPage(filamentId),
            ),
          ).tagged('threedfp.view'),
          if (connected)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.search),
              title: Text(l10n.threedfpSearchAnother),
              onTap: () =>
                  Navigator.pop(context, ThreeDfpLinkAction.searchAnother),
            ).tagged('threedfp.search_another'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.link_off),
            title: Text(l10n.threedfpUnlink),
            onTap: () => Navigator.pop(context, ThreeDfpLinkAction.unlink),
          ).tagged('threedfp.unlink'),
        ],
      ),
    );
  }
}
