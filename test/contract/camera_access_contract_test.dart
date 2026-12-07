import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/models/api_key.dart';
import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/data/groups_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// Camera access limited to one's own prints (#3854). The "yes" for a print of
/// one's own needs a job dispatched to a printer's FTP, which the stand-in does
/// not have; the same route and parser answer the "yes" of `camera:view`.
void main() {
  late Dio admin;
  late bool served;
  late int printerId;

  setUpAll(() async {
    admin = await authenticatedDio();
    final catalog = await GroupsRepository(admin).permissions();
    served = catalog.all.contains(Permissions.cameraViewOwn);
    printerId = await createBrokerPrinter(
      admin,
      name: 'camera-access',
      serial: '00M00A3854000001',
    );
  });

  tearDownAll(() => admin.delete<dynamic>(Endpoints.printer(printerId)));

  Future<Dio> userWith(String permission) async =>
      (await contractUser(admin, ['printers:read', permission])).dio;

  test('an own-prints user is closed out of an idle printer', () async {
    if (!served) return markTestSkipped('no camera:view_own here');
    final user = await contractUser(admin, [
      'printers:read',
      Permissions.cameraViewOwn,
    ]);

    // What the app reads its rule from.
    expect(user.me.can(Permissions.cameraViewOwn), isTrue);
    expect(user.me.can(Permissions.cameraView), isFalse);
    expect(await PrintersRepository(user.dio).cameraAccess(printerId), isFalse);
  });

  test('camera:view is answered yes', () async {
    if (!served) return markTestSkipped('no camera:view_own here');
    final dio = await userWith(Permissions.cameraView);

    expect(await PrintersRepository(dio).cameraAccess(printerId), isTrue);
  });

  test('so is a key that may read status', () async {
    if (!served) return markTestSkipped('no camera:view_own here');
    final dio = await contractApiKeyDio(admin, {ApiKeyScope.readStatus});

    expect(await PrintersRepository(dio).cameraAccess(printerId), isTrue);
  });

  test('a stream on an own-prints token is a 403, not a 401', () async {
    if (!served) return markTestSkipped('no camera:view_own here');
    final dio = await userWith(Permissions.cameraViewOwn);
    final minted = await dio.post<Map<String, dynamic>>(
      Endpoints.cameraStreamToken,
    );

    // The token comes with no bearer, as the player sends it.
    final res = await Dio(BaseOptions(baseUrl: contractBaseUrl)).get<dynamic>(
      Endpoints.cameraStream(printerId),
      queryParameters: {'token': minted.data!['token']},
      options: Options(validateStatus: (_) => true),
    );

    expect(res.statusCode, 403);
    expect((res.data as Map)['detail'], contains('camera:view_own'));
  });
}
