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

  test('an account that may not read the inventory is not asked', () async {
    const noInventory = CurrentUser(
      id: 2,
      username: 'anna',
      isAdmin: false,
      permissions: {'queue:create'},
    );

    expect(await offered(flags: on, user: noInventory), isEmpty);
    expect(printers.asked, 0);
  });
}
