import 'package:bambuddy_mobile/core/models/drying_plan.dart';
import 'package:bambuddy_mobile/core/models/external_slot.dart';
import 'package:bambuddy_mobile/data/printer_commands_repository.dart';
import 'package:bambuddy_mobile/features/dashboard/drying_plan_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/external_slot_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// What a gate that has not answered, or answers late, must not leave behind:
/// a cached "empty" that the editor then saves over what the server holds.
class _Commands extends PrinterCommandsRepository {
  _Commands() : super(Dio());

  int slotReads = 0;
  int planReads = 0;

  @override
  Future<ExternalSlotSettings> externalSlots(int printerId) async {
    slotReads++;
    return const ExternalSlotSettings({
      254: ExternalSlotSetting(name: 'Feeder', link: 'http://feeder.local/'),
    });
  }

  @override
  Future<DryingPlan?> dryingPlan(
    int printerId,
    int amsId, {
    bool? printing,
  }) async {
    planReads++;
    return DryingPlan(amsId: amsId, printing: printing ?? false);
  }
}

/// A gate the test moves by hand.
class _Gate extends Notifier<AsyncValue<bool>> {
  @override
  AsyncValue<bool> build() => const AsyncLoading();

  void answer(AsyncValue<bool> value) => state = value;
}

final _slotsGate = NotifierProvider<_Gate, AsyncValue<bool>>(_Gate.new);
final _planGate = NotifierProvider<_Gate, AsyncValue<bool>>(_Gate.new);

void main() {
  late _Commands commands;
  late ProviderContainer container;

  setUp(() {
    commands = _Commands();
    container = ProviderContainer(
      retry: neverRetry,
      overrides: [
        printerCommandsRepositoryProvider.overrideWithValue(commands),
        externalSlotsSupportedProvider.overrideWith(
          (ref) => ref.watch(_slotsGate),
        ),
        dryingPlanSupportedProvider.overrideWith((ref) => ref.watch(_planGate)),
      ],
    );
    addTearDown(container.dispose);
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  group('externalSlotsProvider', () {
    test(
      'stays loading while the gate is unanswered, and reads nothing',
      () async {
        container.listen(externalSlotsProvider(6), (_, _) {});
        await settle();

        expect(container.read(externalSlotsProvider(6)).isLoading, isTrue);
        expect(commands.slotReads, 0);
      },
    );

    test('a gate that says no later yes does not leave the empty answer '
        'behind', () async {
      container.listen(externalSlotsProvider(6), (_, _) {});
      container.read(_slotsGate.notifier).answer(const AsyncData(false));
      await settle();
      expect(container.read(externalSlotsProvider(6)).value?.byTray, isEmpty);

      container.read(_slotsGate.notifier).answer(const AsyncData(true));
      await settle();
      await settle();

      expect(
        container.read(externalSlotsProvider(6)).value?.nameOf(254),
        'Feeder',
        reason: 'the stored name, not the empty answer cached while it was no',
      );
    });

    testWidgets('an action that reads the names with nobody watching still '
        'gets them when the gate settles', (tester) async {
      late WidgetRef widgetRef;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Consumer(
            builder: (_, ref, _) {
              widgetRef = ref;
              return const SizedBox();
            },
          ),
        ),
      );
      final answer = readExternalSlots(widgetRef, 6);
      await tester.pump();
      container.read(_slotsGate.notifier).answer(const AsyncData(true));
      await tester.pump();

      expect((await answer).nameOf(254), 'Feeder');
    });

    test('a gate that errored is an error, not an empty answer', () async {
      container.listen(externalSlotsProvider(6), (_, _) {});
      container
          .read(_slotsGate.notifier)
          .answer(AsyncError(StateError('away'), StackTrace.empty));
      await settle();

      expect(container.read(externalSlotsProvider(6)).hasError, isTrue);
      expect(commands.slotReads, 0);
    });
  });

  group('dryingPlanProvider', () {
    const key = (printerId: 6, amsId: 0, signature: 'a');

    test('stays loading while the gate is unanswered', () async {
      container.listen(dryingPlanProvider(key), (_, _) {});
      await settle();

      expect(container.read(dryingPlanProvider(key)).isLoading, isTrue);
      expect(commands.planReads, 0);
    });

    test(
      'reads the plan when the gate turns yes after the sheet opened',
      () async {
        container.listen(dryingPlanProvider(key), (_, _) {});
        container.read(_planGate.notifier).answer(const AsyncData(false));
        await settle();
        expect(container.read(dryingPlanProvider(key)).value, isNull);

        container.read(_planGate.notifier).answer(const AsyncData(true));
        await settle();
        await settle();

        expect(container.read(dryingPlanProvider(key)).value, isNotNull);
        expect(commands.planReads, 1);
      },
    );

    test('a sheet closed before the gate answered reads nothing', () async {
      final sub = container.listen(dryingPlanProvider(key), (_, _) {});
      await settle();
      sub.close();
      container.read(_planGate.notifier).answer(const AsyncData(true));
      await settle();
      await settle();

      expect(commands.planReads, 0);
    });
  });
}
