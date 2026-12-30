import 'package:bambuddy_mobile/core/models/cost_center.dart';
import 'package:bambuddy_mobile/core/models/wallet.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/data/finance_repository.dart';
import 'package:bambuddy_mobile/features/common/filter_fade.dart';
import 'package:bambuddy_mobile/features/finance/finance_providers.dart';
import 'package:bambuddy_mobile/features/finance/finance_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

/// What the finance screen does when something about it changes: the first
/// screenful rises in, figures roll, the budget bar glides and turns red over a
/// tint, a filter dims the ledger, a next page rises in, and none of it where
/// the system turned animations off.
class _Ledger extends FinanceRepository {
  _Ledger({required this.rows, required this.centers}) : super(Dio());

  double balanceValue = 12.5;
  List<CostCenter> centers;
  final List<WalletTransaction> rows;

  @override
  Future<WalletBalance> balance() async => WalletBalance(balance: balanceValue);

  @override
  Future<List<CostCenter>> myCostCenters() async => centers;

  @override
  Future<WalletTransactionPage> myTransactions({
    required int limit,
    required int offset,
  }) async => WalletTransactionPage(
    items: rows.skip(offset).take(limit).toList(),
    total: rows.length,
  );
}

WalletTransaction _tx(int id, {WalletTransactionType? type}) =>
    WalletTransaction(
      id: id,
      userId: 1,
      type: type ?? WalletTransactionType.printCharge,
      typeWire: (type ?? WalletTransactionType.printCharge).wire,
      amount: -1,
      costCenterId: 1,
      description: 'Part $id',
      createdAt: DateTime.utc(2026, 10, 1, 12),
    );

CostCenter _center({required double available}) => CostCenter(
  id: 1,
  name: 'Workshop',
  budget: CostCenterBudget.monthly,
  budgetLimit: 100,
  budgetAvailable: available,
  totalBalance: 0,
);

void main() {
  late _Ledger ledger;

  Future<void> pump(WidgetTester tester, {bool reduceMotion = false}) async {
    usePhoneWindow(tester, dp: 12000);
    await pumpPhone(
      tester,
      const FinanceScreen(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: child!,
      ),
      overrides: [
        noServerProfileOverride,
        financeRepositoryProvider.overrideWithValue(ledger),
        serverSettingsOverride(const {'currency': 'USD'}),
      ],
    );
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(FinanceScreen)));

  int fading(WidgetTester tester) => find
      .descendant(of: find.byType(DashRiseIn), matching: find.byType(Opacity))
      .evaluate()
      .length;

  LinearProgressIndicator bar(WidgetTester tester) => tester
      .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));

  setUp(() {
    ledger = _Ledger(
      centers: [_center(available: 40)],
      rows: [for (var i = 1; i <= 60; i++) _tx(i)],
    );
  });

  group('the first screenful', () {
    testWidgets('rises in and then leaves nothing around the cards', (
      tester,
    ) async {
      await pump(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(fading(tester), greaterThan(0));

      await tester.pumpAndSettle();
      expect(fading(tester), 0);
      expect(find.text(r'$12.50'), findsOneWidget);
    });

    testWidgets('is not played where animations are off', (tester) async {
      await pump(tester, reduceMotion: true);
      await tester.pump();
      await tester.pump();

      expect(find.text(r'$12.50'), findsOneWidget);
      expect(fading(tester), 0);
    });
  });

  group('the budget bar', () {
    testWidgets('glides to the new share and turns red over a tint', (
      tester,
    ) async {
      await pump(tester);
      await tester.pumpAndSettle();
      expect(bar(tester).value, closeTo(0.6, 1e-9));
      final calm = bar(tester).color;

      ledger.centers = [_center(available: 0)];
      container(tester).invalidate(myCostCentersProvider);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      final mid = bar(tester);
      expect(mid.value, allOf(greaterThan(0.6), lessThan(1)));
      expect(mid.color, isNot(calm));
      expect(
        mid.color,
        isNot(
          DashTokens.of(tester.element(find.byType(FinanceScreen))).dangerInk,
        ),
      );

      await tester.pumpAndSettle();
      expect(bar(tester).value, 1);
      expect(
        bar(tester).color,
        DashTokens.of(tester.element(find.byType(FinanceScreen))).dangerInk,
      );
    });

    testWidgets('jumps where animations are off', (tester) async {
      await pump(tester, reduceMotion: true);
      await tester.pumpAndSettle();

      ledger.centers = [_center(available: 0)];
      container(tester).invalidate(myCostCentersProvider);
      await tester.pump();
      await tester.pump();

      expect(bar(tester).value, 1);
      expect(
        bar(tester).color,
        DashTokens.of(tester.element(find.byType(FinanceScreen))).dangerInk,
      );
    });
  });

  group('the balance', () {
    testWidgets('is the new figure once the roll is over', (tester) async {
      await pump(tester);
      await tester.pumpAndSettle();

      ledger.balanceValue = 13.75;
      container(tester).invalidate(walletBalanceProvider);
      await tester.pumpAndSettle();

      expect(find.text(r'$13.75'), findsOneWidget);
      expect(find.text(r'$12.50'), findsNothing);
    });
  });

  group('the ledger', () {
    Future<void> pickType(WidgetTester tester, String entry) async {
      await tester.tap(byLogId('finance.type'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(entry).last);
    }

    double ledgerOpacity(WidgetTester tester) => tester
        .widget<FadeTransition>(
          find
              .descendant(
                of: find.byType(FilterFade),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;

    testWidgets('dims when a filter changes and comes back', (tester) async {
      await pump(tester);
      await tester.pumpAndSettle();
      expect(ledgerOpacity(tester), 1);

      await pickType(tester, pl.financeTypeDeposit);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(ledgerOpacity(tester), lessThan(1));

      await tester.pumpAndSettle();
      expect(ledgerOpacity(tester), 1);
    });

    testWidgets('is not dimmed where animations are off', (tester) async {
      await pump(tester, reduceMotion: true);
      await tester.pumpAndSettle();

      await pickType(tester, pl.financeTypeDeposit);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(ledgerOpacity(tester), 1);
    });

    testWidgets('the next page rises in, and a filter does not replay it', (
      tester,
    ) async {
      await pump(tester);
      await tester.pumpAndSettle();
      // Past the entrance window: the first page is simply there.
      await tester.pump(const Duration(seconds: 2));
      expect(fading(tester), 0);

      await tester.ensureVisible(byLogId('finance.load_more'));
      await tester.tap(byLogId('finance.load_more'));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Part 55'), findsOneWidget);
      expect(fading(tester), greaterThan(0));

      await tester.pumpAndSettle();
      expect(fading(tester), 0);

      // A filter that builds the second page's rows again leaves them as they are.
      await pickType(tester, pl.financeTypeDeposit);
      await tester.pumpAndSettle();
      await pickType(tester, pl.financeAllTypes);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(fading(tester), 0);
      await tester.pumpAndSettle();
    });

    testWidgets('a refresh that finds a new row rises only that row', (
      tester,
    ) async {
      await pump(tester);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      expect(fading(tester), 0);

      // Newest first: the new row takes place 0 and pushes the rest down, so
      // a count of rows already shown would pick the oldest one instead.
      ledger.rows.insert(0, _tx(0));
      await container(
        tester,
      ).read(financeTransactionsProvider.notifier).refresh();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Part 0'), findsOneWidget);
      expect(fading(tester), 1);
      await tester.pumpAndSettle();
      expect(fading(tester), 0);
    });

    testWidgets('a page loaded behind a filter rises when the filter lifts', (
      tester,
    ) async {
      await pump(tester);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));

      // Every row is a print charge, so the deposit filter hides them all.
      await pickType(tester, pl.financeTypeDeposit);
      await tester.pumpAndSettle();
      await tester.ensureVisible(byLogId('finance.load_more'));
      await tester.tap(byLogId('finance.load_more'));
      await tester.pumpAndSettle();
      expect(fading(tester), 0);

      await pickType(tester, pl.financeAllTypes);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Only the ten rows nobody has seen; the fifty before them stay put.
      expect(fading(tester), 10);
      await tester.pumpAndSettle();
    });

    testWidgets('the next page is simply there where animations are off', (
      tester,
    ) async {
      await pump(tester, reduceMotion: true);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));

      await tester.ensureVisible(byLogId('finance.load_more'));
      await tester.tap(byLogId('finance.load_more'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Part 55'), findsOneWidget);
      expect(fading(tester), 0);
    });
  });
}
