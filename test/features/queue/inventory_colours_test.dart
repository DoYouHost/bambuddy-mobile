import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/inventory_filament.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/queue/queue_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

class _Printers extends PrintersRepository {
  _Printers() : super(Dio());

  int asked = 0;

  @override
  Future<List<InventoryFilament>> fetchInventoryFilaments() async {
    asked++;
    return const [InventoryFilament(type: 'PLA', color: 'ff0000')];
  }
}

void main() {
  late _Printers printers;

  Future<List<InventoryFilament>> offered({
    required Map<String, dynamic> flags,
    CurrentUser? user,
  }) async {
    printers = _Printers();
    final c = ProviderContainer(
      retry: neverRetry,
      overrides: [
        serverUiFlagsProvider.overrideWith((ref) async => flags),
        printersRepositoryProvider.overrideWithValue(printers),
        currentUserOverride(user),
      ],
    );
    addTearDown(c.dispose);
    c.listen(inventoryFilamentsProvider, (_, _) {});
    await c.read(serverUiFlagsProvider.future);
    await c.read(currentUserProvider.future);
    await pumpEventQueue();
    return c.read(inventoryFilamentsProvider.future);
  }

  const on = {'filament_override_inventory': true};

  test('offers them where the server switched them on', () async {
    expect(await offered(flags: on), hasLength(1));
  });

  test('a server without the setting, or with it off, is not asked', () async {
    expect(await offered(flags: const {}), isEmpty);
    expect(printers.asked, 0);

    expect(
      await offered(flags: const {'filament_override_inventory': false}),
      isEmpty,
    );
    expect(printers.asked, 0);
  });

  test('a Spoolman install is not asked, whatever the switch says', () async {
    expect(
      await offered(flags: const {...on, 'spoolman_enabled': 'true'}),
      isEmpty,
    );
    expect(printers.asked, 0);
  });

  CurrentUser holding(Set<String> permissions) => CurrentUser(
    id: 2,
    username: 'anna',
    isAdmin: false,
    permissions: permissions,
  );

  // The route takes both, and refuses with either one missing.
  for (final one in ['queue:create', 'inventory:read']) {
    test('an account with only $one is not asked', () async {
      expect(await offered(flags: on, user: holding({one})), isEmpty);
      expect(printers.asked, 0);
    });
  }

  test('both are enough', () async {
    final user = holding({'queue:create', 'inventory:read'});

    expect(await offered(flags: on, user: user), hasLength(1));
  });
}
