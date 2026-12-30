import 'dart:async';
import 'dart:math' as math;

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/datetime_format.dart';
import '../../core/format/money_format.dart';
import '../../core/models/cost_center.dart';
import '../../core/models/current_user.dart' show Permissions;
import '../../core/models/wallet.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers.dart';
import '../common/dash_async.dart';
import '../common/filter_fade.dart';
import '../stats/stats_providers.dart' show statsUsersProvider;
import 'finance_forms.dart';
import 'finance_providers.dart';

/// The web's Finance page, personal view: the account balance, the cost centers
/// the user may book prints to with what is left of each budget, and their own
/// ledger. Read-only — everything that changes money is an administrator's.
class FinanceScreen extends ConsumerStatefulWidget {
  const FinanceScreen({super.key});

  @override
  ConsumerState<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends ConsumerState<FinanceScreen> {
  /// Both filters narrow the rows already loaded, as on the web: the ledger
  /// endpoint filters on neither.
  WalletTransactionType? _type;
  int? _costCenterId;

  /// The administrator's view, which the web offers beside the personal one to
  /// whoever holds any of the finance permissions.
  bool _admin = false;

  /// Whether a card or a row built now is part of the first screenful, which
  /// rises in. It closes a second after the ledger first has rows (the archive's
  /// rule), so a section that fills in later, or a refresh, appears as it is.
  bool _entranceOpen = true;
  Timer? _entranceClosing;
  static const _entranceWindow = Duration(seconds: 1);

  /// Places past this arrive with the last staggered one.
  static const _entranceStaggered = 5;

  /// Ledger rows that have been on screen. A row not in it came from "load more"
  /// (or a refresh that found a new one) and rises in; one in it is built again
  /// by a filter without replaying. By id, not by count: a count mistakes the
  /// oldest row for a new one when a refresh prepends one, and a view switch
  /// would need it reset.
  final _seenRows = <int>{};

  @override
  void dispose() {
    _entranceClosing?.cancel();
    super.dispose();
  }

  Future<void> _refresh(LedgerNotifier ledger) async {
    ref
      ..invalidate(walletBalanceProvider)
      ..invalidate(myCostCentersProvider)
      ..invalidate(allCostCentersProvider);
    await ledger.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    bool may(String permission) =>
        ref.watch(identifiedPermissionProvider(permission));
    final canReadAll = may(Permissions.costCentersReadAll);
    final canCreate = may(Permissions.costCentersCreate);
    final canModify = may(Permissions.costCentersModify);
    final hasAdmin = canReadAll || canCreate || canModify;
    final admin = _admin && hasAdmin;
    // Every user's ledger needs `read_all` of its own; without it the admin view
    // keeps the user's own, as the web does.
    final allLedger = admin && canReadAll;
    final LedgerNotifier ledger = allLedger
        ? ref.watch(adminTransactionsProvider.notifier)
        : ref.watch(financeTransactionsProvider.notifier);
    final transactions = allLedger
        ? ref.watch(adminTransactionsProvider)
        : ref.watch(financeTransactionsProvider);
    final centers = admin
        ? ref.watch(allCostCentersProvider)
        : ref.watch(myCostCentersProvider);
    final Map<int, String> names = {
      if (admin)
        for (final u in ref.watch(statsUsersProvider).value ?? const [])
          u.id: u.username,
    };
    final canPickUsers = names.isNotEmpty;
    if ((centers.value?.isNotEmpty ?? false) ||
        (transactions.value?.items.isNotEmpty ?? false)) {
      _entranceClosing ??= Timer(_entranceWindow, () => _entranceOpen = false);
    }

    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(
          context,
          title: l10n.financeTitle,
          actions: [
            // A repair, not a daily action: out of the way, as in the web's
            // Settings, and only for whoever may change the ledger.
            if (admin && canModify)
              logTag(
                'finance.more_menu',
                PopupMenuButton<String>(
                  onSelected: (_) => openRebuildLedger(context),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'rebuild',
                      child: logTag(
                        'finance.more_menu.rebuild_ledger',
                        Text(l10n.financeRebuildLedger),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () => _refresh(ledger),
          child: NotificationListener<ScrollNotification>(
            // The next page is fetched before the user reaches the end.
            onNotification: (n) {
              if (n.metrics.pixels > n.metrics.maxScrollExtent - 400) {
                ledger.loadMore();
              }
              return false;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: screenListPadding(context),
              children: [
                if (hasAdmin) ...[
                  logTag(
                    'finance.view_mode',
                    SegmentedButton<bool>(
                      segments: [
                        ButtonSegment(
                          value: false,
                          label: Text(l10n.financePersonalView),
                        ),
                        ButtonSegment(
                          value: true,
                          label: Text(l10n.financeAdminView),
                        ),
                      ],
                      selected: {admin},
                      onSelectionChanged: (v) => setState(() {
                        _admin = v.single;
                        _costCenterId = null;
                      }),
                    ),
                  ),
                  const SizedBox(height: DashSpace.lg),
                ],
                if (admin) ...[
                  // A grid, so the edges line up: two across on a phone, three on
                  // anything wider. With an odd number the first button takes the
                  // whole first row, which leaves no gap beside the last. A label
                  // longer than its cell wraps.
                  LayoutBuilder(
                    builder: (context, box) {
                      final columns = box.maxWidth >= 560 ? 3 : 2;
                      final cell =
                          (box.maxWidth - (columns - 1) * DashSpace.sm) /
                          columns;
                      final count =
                          (canCreate ? 1 : 0) +
                          (canModify && canPickUsers ? 2 : 0);
                      final firstWidth = columns == 2 && count.isOdd
                          ? box.maxWidth
                          : cell;
                      return Wrap(
                        spacing: DashSpace.sm,
                        runSpacing: DashSpace.sm,
                        children: [
                          if (canCreate)
                            _AdminAction(
                              width: firstWidth,
                              id: 'finance.create_center',
                              icon: Icons.add,
                              label: l10n.financeButtonNewCenter,
                              onPressed: () => openCostCenterForm(context),
                            ),
                          if (canModify && canPickUsers) ...[
                            _AdminAction(
                              width: cell,
                              id: 'finance.adjust_wallet',
                              icon: Icons.swap_vert,
                              label: l10n.financeButtonWallet,
                              onPressed: () => openWalletAdjust(context),
                            ),
                            _AdminAction(
                              width: cell,
                              id: 'finance.manual_print',
                              icon: Icons.receipt_long_outlined,
                              label: l10n.financeButtonManualPrint,
                              onPressed: () => openManualPrint(context),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: DashSpace.xl),
                ],
                DashRiseIn(play: _entranceOpen, child: const _BalanceCard()),
                const SizedBox(height: DashSpace.xl),
                _SectionHeader(
                  title: admin
                      ? l10n.financeCostCenters
                      : l10n.financeMyCostCenters,
                ),
                dashAsyncStrip(
                  context,
                  centers,
                  failureMessage: l10n.financeLoadFailed,
                  data: (list) => list.isEmpty
                      ? Text(l10n.financeNoCostCenters, style: t.labelSoft)
                      : Column(
                          children: [
                            for (final (i, c) in list.indexed)
                              DashRiseIn(
                                key: ValueKey('finance_center_${c.id}'),
                                play: _entranceOpen,
                                delay:
                                    DashMotion.stagger *
                                    math.min(i, _entranceStaggered),
                                child: _CostCenterTile(
                                  center: c,
                                  owner: admin
                                      ? (c.isPrivate
                                            ? _privateOwner(
                                                l10n,
                                                names,
                                                c.ownerUserId,
                                              )
                                            : l10n.financeShared)
                                      : null,
                                  canModify: admin && canModify,
                                ),
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: DashSpace.xl),
                _SectionHeader(
                  title: allLedger
                      ? l10n.financeTransactions
                      : l10n.financeRecentTransactions,
                ),
                _filters(l10n, centers.value ?? const []),
                const SizedBox(height: DashSpace.md),
                dashAsyncStrip(
                  context,
                  transactions,
                  failureMessage: l10n.financeLoadFailed,
                  data: (state) => _ledger(
                    l10n,
                    t,
                    state,
                    ledger,
                    {for (final c in centers.value ?? const []) c.id: c},
                    userNames: allLedger ? names : null,
                    canModify: admin && canModify,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _filters(AppLocalizations l10n, List<CostCenter> centers) {
    return Column(
      children: [
        dashAnyOrOne<WalletTransactionType>(
          context,
          id: 'finance.type',
          label: Text(l10n.financeType),
          anyLabel: l10n.financeAllTypes,
          selected: _type,
          options: [
            (WalletTransactionType.printCharge, l10n.financeTypePrintCharge),
            (WalletTransactionType.deposit, l10n.financeTypeDeposit),
            (WalletTransactionType.withdraw, l10n.financeTypeWithdraw),
            (
              WalletTransactionType.manualAdjustment,
              l10n.financeTypeAdjustment,
            ),
          ],
          onPick: (v) => setState(() => _type = v),
        ),
        const SizedBox(height: DashSpace.md),
        dashAnyOrOne<int>(
          context,
          id: 'finance.cost_center',
          label: Text(l10n.financeCostCenter),
          anyLabel: l10n.financeAllCostCenters,
          selected: _costCenterId,
          options: [for (final c in centers) (c.id, c.name)],
          onPick: (v) => setState(() => _costCenterId = v),
        ),
      ],
    );
  }

  /// [row] with the rise it owes: a row never on screen before rises, the
  /// first screenful and a next page alike. [fresh] is its place among the rows
  /// that rise in this build.
  Widget _riseRow(WalletTransaction tx, int fresh, Widget row) => DashRiseIn(
    key: ValueKey('finance_tx_${tx.id}'),
    play: !_seenRows.contains(tx.id),
    delay: DashMotion.stagger * math.min(fresh, _entranceStaggered),
    child: row,
  );

  Widget _ledger(
    AppLocalizations l10n,
    DashTokens t,
    FinanceTransactions state,
    LedgerNotifier ledger,
    Map<int, CostCenter> centers, {
    Map<int, String>? userNames,
    bool canModify = false,
  }) {
    if (state.items.isEmpty) {
      return Text(l10n.financeNoTransactions, style: t.labelSoft);
    }
    final shown = [
      for (final tx in state.items)
        if ((_type == null || tx.type == _type) &&
            (_costCenterId == null || tx.costCenterId == _costCenterId))
          tx,
    ];
    final fresh = <int>[
      for (final tx in shown)
        if (!_seenRows.contains(tx.id)) tx.id,
    ];
    // Read next frame, once the rows in [shown] have been built and have started
    // to rise; a row the filter hides has not been seen.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _seenRows.addAll(shown.map((tx) => tx.id)),
    );
    return Column(
      children: [
        FilterFade.box(
          viewKey: '${_type?.name}|$_costCenterId',
          child: shown.isEmpty
              ? Text(l10n.financeNoTransactionsForFilter, style: t.labelSoft)
              : Column(
                  children: [
                    for (final tx in shown)
                      _riseRow(
                        tx,
                        math.max(0, fresh.indexOf(tx.id)),
                        _TransactionTile(
                          transaction: tx,
                          centerName: centers[tx.costCenterId]?.name,
                          userName: userNames == null
                              ? null
                              : _ledgerUser(l10n, userNames, tx.userId),
                          canModify: canModify,
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: DashSpace.md),
        if (state.loadingMore)
          const DashSpinner(size: DashSize.d24)
        else if (state.hasMore)
          logTag(
            'finance.load_more',
            TextButton(
              onPressed: ledger.loadMore,
              child: Text(
                '${l10n.financeLoadMore} · '
                '${l10n.financeShowing(state.items.length, state.total)}',
              ),
            ),
          )
        else
          Text(
            l10n.financeShowing(state.items.length, state.total),
            style: t.monoLabel,
          ),
      ],
    );
  }
}

/// One of the administrator's shortcuts: a quiet button in the button text size,
/// given the width of a grid cell.
class _AdminAction extends StatelessWidget {
  const _AdminAction({
    required this.width,
    required this.id,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final double width;
  final String id;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: logTag(
      id,
      OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
      ),
    ),
  );
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: DashSpace.md),
    child: Text(title, style: DashTokens.of(context).titleMd),
  );
}

/// `-$1.50`: the sign leads, the symbol follows it, two decimals.
String _money(String currency, double amount, {bool plus = false}) {
  final sign = amount < 0 ? '-' : (plus && amount > 0 ? '+' : '');
  return '$sign${formatMoneyValue(currency, amount.abs())}';
}

class _BalanceCard extends ConsumerWidget {
  const _BalanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final currency = ref.watch(currencySymbolProvider);
    return Container(
      padding: const EdgeInsets.all(DashSpace.lg),
      decoration: t.cardBox,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.financeBalance, style: t.labelSoft),
          const SizedBox(height: DashSpace.xs),
          dashAsyncStrip(
            context,
            ref.watch(walletBalanceProvider),
            padding: EdgeInsets.zero,
            failureMessage: l10n.financeLoadFailed,
            data: (wallet) => Align(
              alignment: Alignment.centerLeft,
              child: DashRollingText(
                _money(currency, wallet.balance),
                style: t.display,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CostCenterTile extends ConsumerWidget {
  const _CostCenterTile({
    required this.center,
    this.owner,
    this.canModify = false,
  });

  final CostCenter center;

  /// Whose it is — a user's name for a private center, "Shared" for the rest.
  /// Only the administrator's list says.
  final String? owner;

  final bool canModify;

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDialog(
      context,
      title: l10n.financeDeleteCostCenter,
      message: l10n.financeConfirmDeleteCostCenter(center.name),
      confirmLabel: l10n.financeDelete,
      destructive: true,
      id: 'finance.delete_center',
    );
    if (!confirmed || !context.mounted) return;
    await runFinanceWrite(
      context,
      action: 'finance.delete_center',
      done: l10n.financeCostCenterDeleted,
      write: (repo) => repo.deleteCostCenter(center.id),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final currency = ref.watch(currencySymbolProvider);
    final limit = center.budgetLimit;
    final available = center.budgetAvailable;
    final budgeted = limit != null && available != null;
    // The share already spent: what the bar fills, and what turns it red.
    // A limit of 0 is how an administrator stops a center printing: nothing is
    // left of it, which a zero division would otherwise draw as an untouched bar.
    final spent = !budgeted
        ? 0.0
        : limit <= 0
        ? 1.0
        : ((limit - available) / limit).clamp(0.0, 1.0);
    return Container(
      margin: const EdgeInsets.only(bottom: DashSpace.sm),
      padding: const EdgeInsets.all(DashSpace.lg),
      decoration: t.subCardBox(DashRadius.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  center.isPrivate
                      ? l10n.queueCostCenterPersonal(center.name)
                      : center.name,
                  style: t.bodyBold,
                ),
              ),
              if (canModify)
                logTag(
                  'finance.center_menu',
                  PopupMenuButton<String>(
                    onSelected: (v) => switch (v) {
                      'edit' => openCostCenterForm(context, existing: center),
                      'members' => openCostCenterMembers(context, center),
                      _ => _delete(context),
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: logTag(
                          'finance.center_menu.edit',
                          Text(l10n.financeEdit),
                        ),
                      ),
                      // A private center answers 400 to a membership change and
                      // to a delete; offering them would only lead to a refusal.
                      if (!center.isPrivate) ...[
                        PopupMenuItem(
                          value: 'members',
                          child: logTag(
                            'finance.center_menu.members',
                            Text(l10n.financeMembers),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: logTag(
                            'finance.center_menu.delete',
                            Text(l10n.financeDelete),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
          if (owner != null) ...[
            const SizedBox(height: DashSpace.xs),
            Text(owner!, style: t.labelSoft),
          ],
          const SizedBox(height: DashSpace.xs),
          DashRollingText(
            l10n.financeAccountBalance(_money(currency, center.totalBalance)),
            style: t.labelSoft,
            maxLines: null,
          ),
          const SizedBox(height: DashSpace.sm),
          DashRollingText(
            budgeted
                ? '${_money(currency, available)} / ${_money(currency, limit)}'
                : l10n.financeUnlimited,
            style: t.body,
            maxLines: null,
          ),
          const SizedBox(height: DashSpace.xs),
          Text(switch (center.budget) {
            CostCenterBudget.monthly => l10n.financeBudgetMonthly,
            CostCenterBudget.total => l10n.financeBudgetTotal,
            CostCenterBudget.none => l10n.financeBudgetNone,
          }, style: t.labelSoft),
          if (budgeted) ...[
            const SizedBox(height: DashSpace.sm),
            // The bar glides on its own; its colour follows over a tint when
            // the center runs out.
            TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: spent >= 1 ? t.dangerInk : t.accent),
              duration: DashMotion.of(context, DashMotion.tint),
              curve: DashMotion.curve,
              builder: (context, shown, _) => DashProgressBar(
                value: spent,
                height: DashSize.d8,
                color: shown,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TransactionTile extends ConsumerWidget {
  const _TransactionTile({
    required this.transaction,
    this.centerName,
    this.userName,
    this.canModify = false,
  });

  final WalletTransaction transaction;
  final String? centerName;

  /// Whose row it is, in the administrator's ledger of every user.
  final String? userName;

  final bool canModify;

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDialog(
      context,
      title: l10n.financeDeleteTransaction,
      message: l10n.financeDeleteTransactionConfirm,
      confirmLabel: l10n.financeDelete,
      destructive: true,
      id: 'finance.delete_transaction',
    );
    if (!confirmed || !context.mounted) return;
    await runFinanceWrite(
      context,
      action: 'finance.delete_transaction',
      done: l10n.financeTransactionDeleted,
      write: (repo) => repo.deleteTransaction(transaction.id),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final currency = ref.watch(currencySymbolProvider);
    final tx = transaction;
    final parsed = tx.type == WalletTransactionType.printCharge
        ? parsePrintCharge(tx.description)
        : (partial: null, text: tx.description);
    final when = tx.createdAt;
    return Container(
      margin: const EdgeInsets.only(bottom: DashSpace.sm),
      padding: const EdgeInsets.all(DashSpace.lg),
      decoration: t.subCardBox(DashRadius.xl),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: DashSpace.sm,
                  runSpacing: DashSpace.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      tx.type == WalletTransactionType.other
                          ? tx.typeWire
                          : _typeLabel(l10n, tx.type),
                      style: t.bodyBold,
                    ),
                    if (parsed.partial case final partial?)
                      Text(
                        _partialLabel(l10n, partial),
                        style: t.micro.copyWith(color: t.accentOrangeInk),
                      ),
                  ],
                ),
                const SizedBox(height: DashSpace.xs),
                Text(
                  [
                    if (when != null)
                      DateTimeFormats.of(context).dateTime(when),
                    ?userName,
                    centerName ?? '-',
                  ].join(' • '),
                  style: t.labelSoft,
                ),
                if (parsed.text != null) ...[
                  const SizedBox(height: DashSpace.xs),
                  Text(parsed.text!, style: t.body),
                ],
              ],
            ),
          ),
          const SizedBox(width: DashSpace.md),
          // Capped so a long "balance after" wraps and the entry keeps room.
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.4,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _money(currency, tx.amount, plus: true),
                  textAlign: TextAlign.end,
                  style: t.bodyBold.copyWith(
                    color: tx.amount == 0
                        ? null
                        : tx.amount > 0
                        ? t.accentGreenInk
                        : t.dangerInk,
                  ),
                ),
                if (tx.balanceAfter != null) ...[
                  const SizedBox(height: DashSpace.xs),
                  Text(
                    l10n.financeBalanceAfter(
                      _money(currency, tx.balanceAfter!),
                    ),
                    textAlign: TextAlign.end,
                    style: t.labelSoft,
                  ),
                ],
              ],
            ),
          ),
          if (canModify)
            logTag(
              'finance.transaction_menu',
              PopupMenuButton<String>(
                onSelected: (v) => v == 'edit'
                    ? openTransactionEdit(context, tx)
                    : _delete(context),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: logTag(
                      'finance.transaction_menu.edit',
                      Text(l10n.financeEdit),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: logTag(
                      'finance.transaction_menu.delete',
                      Text(l10n.financeDelete),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

String _typeLabel(AppLocalizations l10n, WalletTransactionType type) =>
    switch (type) {
      WalletTransactionType.printCharge => l10n.financeTypePrintCharge,
      WalletTransactionType.deposit => l10n.financeTypeDeposit,
      WalletTransactionType.withdraw => l10n.financeTypeWithdraw,
      WalletTransactionType.manualAdjustment => l10n.financeTypeAdjustment,
      WalletTransactionType.other => '',
    };

String _partialLabel(AppLocalizations l10n, PartialPrint partial) =>
    switch (partial) {
      PartialPrint.aborted => l10n.financePartialAborted,
      PartialPrint.failed => l10n.financePartialFailed,
      PartialPrint.cancelled => l10n.financePartialCancelled,
    };

// Labels after FinancePage.tsx (getPrivateOwnerLabel and the ledger's txUser):
// a private centre is always created with an owner, so none means deleted; a
// ledger row without one may also be a print from a server with auth off.
String _privateOwner(AppLocalizations l10n, Map<int, String> names, int? id) =>
    id == null
    ? l10n.financeDeletedUser
    : names[id] ?? l10n.financeUserWithId(id);

String _ledgerUser(AppLocalizations l10n, Map<int, String> names, int? id) =>
    id == null ? l10n.financeNoUser : names[id] ?? l10n.financeUserWithId(id);
