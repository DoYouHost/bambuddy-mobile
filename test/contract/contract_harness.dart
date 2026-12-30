/// Shared setup for the tests that talk to a REAL bambuddy server.
///
/// Everything else under `test/` answers "does the app do the right thing with
/// the bytes we said the server sends". These answer the other half — "does the
/// server still send those bytes" — which a mocked adapter cannot, because the
/// fixtures it replays are ours. Both of the bugs that motivated this file
/// passed a fully green suite: the queue's filament colours, where the server
/// filters empty entries in one list but not its pair, and the http/https
/// redirect, which no mock ever performs.
///
/// The server is supplied by `.github/workflows/contract-tests.yml`, which
/// starts a throwaway container and seeds an admin. Without the environment
/// these tests SKIP rather than fail, so `just test` on a laptop is unaffected.
library;

import 'package:bambuddy_mobile/core/models/slice_job.dart';
import 'package:bambuddy_mobile/data/slicer_repository.dart';
import 'package:bambuddy_mobile/data/library_repository.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bambuddy_mobile/core/api/api_client.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_identity.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_manifest.dart';
import 'package:bambuddy_mobile/core/api/endpoints.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:bambuddy_mobile/core/api/server_version_service.dart';
import 'package:bambuddy_mobile/core/models/api_key.dart';
import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/group_write.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_create.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/models/user_write.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/data/account_repository.dart';
import 'package:bambuddy_mobile/data/api_keys_repository.dart';
import 'package:bambuddy_mobile/data/groups_repository.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/data/users_repository.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'sent_writes.dart';

/// Reason to skip, or `null` when a server was supplied. Pass straight to the
/// `skip:` argument of `group`.
String? get contractSkipReason {
  if (_baseUrl == null || _baseUrl!.isEmpty) {
    return 'BAMBUDDY_CONTRACT_URL is unset — no live server to check against';
  }
  if (_username == null || _password == null) {
    return 'BAMBUDDY_CONTRACT_USER / _PASS are unset';
  }
  return null;
}

/// Which server family the stack under test is: `bambuddy` (the default, what every
/// file before the Printbuddy work assumes) or `printbuddy`
/// (`tool/contract_stack.sh up printbuddy`).
String get contractFlavor =>
    Platform.environment['BAMBUDDY_CONTRACT_FLAVOR'] ?? 'bambuddy';

/// Skip reason for a file that is only about one server family.
String? flavorSkipReason(String wanted) =>
    contractSkipReason ??
    (contractFlavor == wanted
        ? null
        : 'this file is about $wanted, the stack is $contractFlavor');

String? get _baseUrl => Platform.environment['BAMBUDDY_CONTRACT_URL'];
String? get _username => Platform.environment['BAMBUDDY_CONTRACT_USER'];
String? get _password => Platform.environment['BAMBUDDY_CONTRACT_PASS'];

/// The stand-in printer's broker — its container, for `docker exec`, and its
/// address on the bridge, for a printer a test adds itself. Supplied by the same
/// workflow; a test that needs them skips on [brokerSkipReason].
String? get contractBrokerContainer =>
    Platform.environment['BAMBUDDY_CONTRACT_BROKER'];
String? get contractBrokerIp =>
    Platform.environment['BAMBUDDY_CONTRACT_BROKER_IP'];

String? get brokerSkipReason =>
    contractSkipReason ??
    ((contractBrokerContainer ?? '').isEmpty || (contractBrokerIp ?? '').isEmpty
        ? 'BAMBUDDY_CONTRACT_BROKER / _BROKER_IP are unset'
        : null);

/// A Bambu Studio sidecar (`ghcr.io/maziggy/bambu-studio-api`) the server under
/// test can reach, for the tests that really slice.
String? get contractSlicerUrl =>
    Platform.environment['BAMBUDDY_CONTRACT_SLICER_URL'];

String? get slicerSkipReason =>
    brokerSkipReason ??
    ((contractSlicerUrl ?? '').isEmpty
        ? 'BAMBUDDY_CONTRACT_SLICER_URL is unset'
        : null);

/// A Spoolman the server under test can reach, as the server would address it:
/// `http://<ip>:8000` on Docker's default bridge, which resolves no names. The Spoolman tests point the server at it for
/// their own run and put the setting back after.
String? get contractSpoolmanUrl =>
    Platform.environment['BAMBUDDY_CONTRACT_SPOOLMAN_URL'];

/// `tool/ci/fake_wled.py` as the server and this process both reach it,
/// `http://<container ip>`: a process on the host is not reachable from the
/// server's container wherever the host firewall drops that traffic.
String? get contractWledUrl =>
    Platform.environment['BAMBUDDY_CONTRACT_WLED_URL'];

/// The address of `tool/ci/fake_brother_ql.py` as the server reaches it, for
/// the server's own label printer.
String? get contractBrotherQlIp =>
    Platform.environment['BAMBUDDY_CONTRACT_BROTHER_QL'];

/// Set where the server under test was started with `THREEDFP_BASE_URL` on
/// `tool/ci/fake_threedfp.py`; without it a lookup would leave for the real
/// service.
String? get threedfpSkipReason =>
    contractSkipReason ??
    (Platform.environment['BAMBUDDY_CONTRACT_THREEDFP'] == '1'
        ? null
        : 'BAMBUDDY_CONTRACT_THREEDFP is unset');

/// Set where `tool/ci/fake_printer_ftp.py` takes the stand-in printer's files:
/// without it a queued job is never dispatched.
String? get printerFtpSkipReason =>
    brokerSkipReason ??
    (Platform.environment['BAMBUDDY_CONTRACT_PRINTER_FTP'] == '1'
        ? null
        : 'BAMBUDDY_CONTRACT_PRINTER_FTP is unset');

String? get spoolmanSkipReason =>
    contractSkipReason ??
    ((contractSpoolmanUrl ?? '').isEmpty
        ? 'BAMBUDDY_CONTRACT_SPOOLMAN_URL is unset'
        : null);

/// The server under test, without a trailing slash.
String get contractBaseUrl => _baseUrl!.replaceAll(RegExp(r'/+$'), '');

/// The raw body of `POST /auth/login`, for the tests that are about that
/// answer's shape rather than about being signed in.
Future<Map<String, dynamic>> rawLogin() async {
  final dio = createBareDio()..options.baseUrl = contractBaseUrl;
  final res = await dio.post<Map<String, dynamic>>(
    Endpoints.authLogin,
    data: {'username': _username, 'password': _password},
  );
  return res.data ?? const {};
}

/// Holds back a successful write's answer for a moment before the test sees it.
///
/// Bambuddy up to 1.3.0 commits in `get_db` after the response has been sent
/// (FastAPI's request-scoped `yield` dependency), so a read issued straight
/// after a write can miss it: a new row is a 404, an edited one reads its old
/// value. Measured at about 1 in 300 on 1.2.5 and latest; CI hit it in the
/// wear-cost project test. Fixed in 1.3.1 (maziggy/bambuddy#3320, `d8375fa`:
/// every `Depends(get_db)` is `scope="function"`), and still needed for the older
/// servers the app talks to. `commit_before_response_contract_test.dart` proves
/// the fix; it cannot rely on this lag, which is shorter than the delay it uses.
// ponytail: a fixed lag narrows the window and does not close it; a read that
// must not miss still polls (pollUntil).
class _CommitLag extends Interceptor {
  @override
  Future<void> onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    if (response.requestOptions.method != 'GET') {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    handler.next(response);
  }
}

/// [dio] with [_CommitLag], for every client a contract test writes through.
Dio commitLagged(Dio dio) => dio..interceptors.add(_CommitLag());

/// A Dio carrying a freshly minted JWT.
///
/// Deliberately built on [createBareDio] — the same timeouts and the same
/// `HttpProbe` the app ships with — so a contract failure is a failure of the
/// client the user actually runs, not of a test-only substitute.
Future<Dio> authenticatedDio() async {
  final dio = commitLagged(createBareDio()..options.baseUrl = contractBaseUrl);

  final res = await dio.post<Map<String, dynamic>>(
    Endpoints.authLogin,
    data: {'username': _username, 'password': _password},
  );

  final body = res.data;
  if (body == null) {
    throw StateError('POST ${Endpoints.authLogin} answered with no body');
  }
  // Mirrors AuthService: a 200 is not proof of a completed login — a server
  // asking for a second factor answers 200 too, without a token.
  final token = body['access_token'];
  if (token is! String || token.isEmpty) {
    throw StateError(
      'login answered 200 without access_token; keys: ${body.keys.toList()}',
    );
  }

  dio.options.headers['Authorization'] = 'Bearer $token';
  return dio;
}

/// A signed-in non-admin, alone in a group holding exactly [permissions], for
/// a test about what such a user is offered. [admin] creates both and removes
/// them when the test — or, from `setUpAll`, the group — is over.
Future<({Dio dio, CurrentUser me})> contractUser(
  Dio admin,
  List<String> permissions,
) async {
  final stamp = DateTime.now().microsecondsSinceEpoch;
  final group = await GroupsRepository(
    admin,
  ).create(GroupCreateInput(name: 'contract-$stamp', permissions: permissions));
  addTearDown(() => _quietly(admin.delete(Endpoints.groupById(group.id))));
  const password = 'Contract-user-1';
  final user = await UsersRepository(admin).create(
    UserCreateInput(
      username: 'contract$stamp',
      password: password,
      groupIds: [group.id],
    ),
  );
  // Registered last, so it runs first: the group goes once nobody is in it.
  addTearDown(
    () => _quietly(
      admin.delete(
        Endpoints.userById(user.id),
        queryParameters: {'delete_items': true},
      ),
    ),
  );
  final dio = commitLagged(createBareDio()..options.baseUrl = contractBaseUrl);
  final login = await dio.post<Map<String, dynamic>>(
    Endpoints.authLogin,
    data: {'username': user.username, 'password': password},
  );
  final token = login.data?['access_token'];
  if (token is! String || token.isEmpty) {
    throw StateError('contract user login answered without access_token');
  }
  dio.options.headers['Authorization'] = 'Bearer $token';
  return (dio: dio, me: await AccountRepository(dio).me());
}

Future<void> _quietly(Future<Object?> cleanup) async {
  try {
    await cleanup;
  } on DioException catch (_) {}
}

/// An API key minted through [owner]'s session, usable at once, and deleted when
/// the test is over.
///
/// The create route only flushes; `get_db` commits after the reply has gone
/// out, so a key used straight away can still be unknown and answer 401 (1 in
/// 100 on a throttled container, CI run 36677355174). The listing shows the row
/// once it is committed, so the helper waits for that.
Future<CreatedApiKey> mintContractApiKey(
  Dio owner,
  Set<ApiKeyScope> scopes, {
  String name = 'contract probe',
}) async {
  final keys = ApiKeysRepository(owner);
  final created = await keys.create(
    ApiKeyCreateInput(name: name, scopes: scopes),
  );
  addTearDown(
    () => _quietly(
      owner.delete<dynamic>(
        Endpoints.apiKeyById(created.apiKey.id),
        options: Options(validateStatus: (_) => true),
      ),
    ),
  );
  await pollUntil(
    'key ${created.apiKey.id} to be committed',
    () async =>
        (await keys.list()).any((k) => k.id == created.apiKey.id) ? true : null,
    within: const Duration(seconds: 10),
    every: const Duration(milliseconds: 100),
  );
  return created;
}

/// A client that authenticates the way a key-configured app does: the
/// `X-API-Key` header and no bearer token at all.
Dio apiKeyClient(String key) =>
    commitLagged(Dio(BaseOptions(baseUrl: contractBaseUrl)))
      ..options.headers['X-API-Key'] = key;

/// [apiKeyClient] on a key just minted by [owner] with [scopes].
Future<Dio> contractApiKeyDio(
  Dio owner,
  Set<ApiKeyScope> scopes, {
  String name = 'contract probe',
}) async =>
    apiKeyClient((await mintContractApiKey(owner, scopes, name: name)).key);

/// The app's providers on top of [dio], for a test that has to follow a
/// reading through the same chain a screen does rather than through one
/// repository. Disposed with the test.
ProviderContainer contractContainer(Dio dio) {
  final container = ProviderContainer(
    retry: neverRetry,
    overrides: [
      fakeServerProfileOverride(),
      apiClientProvider.overrideWithValue(
        ApiClient(
          profile: ServerProfile(
            baseUrl: contractBaseUrl,
            authMode: AuthMode.none,
          ),
          credentials: InMemoryCredentialsStore(),
          dio: dio,
        ),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

/// A printer of a test's own on the stand-in broker, for the caller to delete:
/// the seeded X1C then stays as the other files expect it. Returns its id.
Future<int> createBrokerPrinter(
  Dio dio, {
  required String name,
  required String serial,
  String model = 'X1C',
}) async =>
    (await dio.post<Map<String, dynamic>>(
          Endpoints.printers,
          data: {
            'name': name,
            'serial_number': serial,
            'ip_address': contractBrokerIp,
            'access_code': '12345678',
            'model': model,
          },
        )).data!['id']
        as int;

/// The first status [ready] accepts of printer [printerId] while it publishes
/// [report]. Published again on every poll: the server subscribes some time
/// after the printer is created, and a report before that is lost.
Future<PrinterStatus> reportUntil(
  Dio dio, {
  required int printerId,
  required String serial,
  required Map<String, Object?> report,
  required String what,
  required bool Function(PrinterStatus status) ready,
  Duration within = const Duration(seconds: 30),
}) {
  final printers = PrintersRepository(dio);
  return pollUntil(
    what,
    () async {
      await publishReport(serial, report);
      final status = await printers.fetchStatus(printerId);
      return status != null && ready(status) ? status : null;
    },
    within: within,
    every: const Duration(seconds: 2),
  );
}

/// Replays the one write a widget test recorded as [recording] on printer
/// [printerId], expects the server to take it, and returns its answer with the
/// [command] the stand-in printer got for it.
Future<({Response<dynamic> answer, Map<String, dynamic> command})>
replayToPrinter(
  Dio dio, {
  required String serial,
  required String recording,
  required int printerId,
  required String command,
}) async {
  final sent = recordedWrites(recording);
  late List<Response<dynamic>> answers;
  final received = await firstRequest(
    serial,
    () async => answers = await replayWrites(dio, sent, item: printerId),
    where: (print) => print['command'] == command,
  );
  final answer = answers.single;
  expect(answer.statusCode, 200, reason: '${answer.data}');
  return (answer: answer, command: received);
}

/// One report from the stand-in printer, as a Bambu printer publishes it.
Future<void> publishReport(String serial, Map<String, Object?> print) =>
    publishTopic('device/$serial/report', jsonEncode({'print': print}));

/// One message on the stand-in broker. [retain] keeps it for a client that
/// subscribes later; an empty retained message clears the topic.
Future<void> publishTopic(
  String topic,
  String message, {
  bool retain = false,
}) async {
  final result = await Process.run('docker', [
    'exec',
    contractBrokerContainer!,
    'mosquitto_pub',
    '-h',
    'localhost',
    '-p',
    '8883',
    '--insecure',
    '--cafile',
    '/mosquitto/certs/server.crt',
    '-t',
    topic,
    if (retain) '-r',
    if (message.isEmpty) '-n' else ...['-m', message],
  ]);
  if (result.exitCode != 0) {
    throw StateError('mosquitto_pub failed: ${result.stderr}');
  }
}

/// The first request the server publishes to the stand-in printer [serial]
/// while [send] runs that [where] picks, as its `print` object. The server
/// publishes other requests on the same topic (pushall and the like), hence the
/// filter.
Future<Map<String, dynamic>> firstRequest(
  String serial,
  Future<void> Function() send, {
  required bool Function(Map<String, dynamic> print) where,
  Duration within = const Duration(seconds: 15),
}) async {
  final message = await firstMessage(
    'device/$serial/request',
    send,
    where: (m) => m['print'] is Map<String, dynamic> && where(m['print']),
    within: within,
  );
  return message['print'] as Map<String, dynamic>;
}

/// The first JSON object published on [topic] while [send] runs that [where]
/// picks.
///
/// `-d` makes mosquitto_sub log its SUBACK to the same stdout the messages
/// arrive on, so one subscription can wait for it before [send] — a request
/// sent earlier is never delivered. `-W` bounds the process inside the
/// container.
Future<Map<String, dynamic>> firstMessage(
  String topic,
  Future<void> Function() send, {
  required bool Function(Map<String, dynamic> message) where,
  Duration within = const Duration(seconds: 15),
}) async {
  final sub = await Process.start('docker', [
    'exec',
    // A TTY, or libc block-buffers the piped debug log and the SUBACK only
    // shows up when the process exits. The image has no `stdbuf`.
    '-t',
    contractBrokerContainer!,
    'mosquitto_sub',
    '-d',
    '-h',
    'localhost',
    '-p',
    '8883',
    '--insecure',
    '--cafile',
    '/mosquitto/certs/server.crt',
    '-t',
    topic,
    '-W',
    '${within.inSeconds + 5}',
  ]);
  final subscribed = Completer<void>();
  final found = Completer<Map<String, dynamic>>();
  final lines = sub.stdout
      .transform(utf8.decoder)
      .transform(const LineSplitter())
      .listen((line) {
        if (line.contains('received SUBACK')) {
          if (!subscribed.isCompleted) subscribed.complete();
          return;
        }
        if (!line.startsWith('{')) return;
        final message = jsonDecode(line);
        if (message is Map<String, dynamic> &&
            where(message) &&
            !found.isCompleted) {
          found.complete(message);
        }
      });
  try {
    await subscribed.future.timeout(const Duration(seconds: 10));
    await send();
    return await found.future.timeout(within);
  } finally {
    await lines.cancel();
    sub.kill();
  }
}

/// Asks [probe] every [every] until it answers non-null, for server state that
/// lands some time after the request that caused it. Throws a [StateError]
/// naming [what] once [within] has passed without an answer.
Future<T> pollUntil<T extends Object>(
  String what,
  Future<T?> Function() probe, {
  required Duration within,
  Duration every = const Duration(seconds: 1),
}) async {
  final deadline = DateTime.now().add(within);
  while (true) {
    final answer = await probe();
    if (answer != null) return answer;
    if (!DateTime.now().isBefore(deadline)) {
      throw StateError('gave up waiting for $what after $within');
    }
    await Future<void>.delayed(every);
  }
}

/// Whether an answer is Printbuddy giving up on a slow Klipper: a bare 500
/// after its 5 s Moonraker timeout, whether or not the command landed. A 500
/// that comes sooner is another fault.
bool moonrakerTimedOut(int? status, Duration elapsed) =>
    status == 500 && elapsed >= const Duration(seconds: 4);

/// Restarts the simulated Klipper when it is not ready. On a loaded machine it
/// drops into `shutdown` (*Timer too close*), and only a new process gets it
/// back: `FIRMWARE_RESTART` hangs its Moonraker. For the `setUp` of a group that
/// drives it, whose tests need the time: a `setUp` counts against them.
Future<void> recoverKlipper(Dio dio, int printerId) async {
  final url = Platform.environment['BAMBUDDY_CONTRACT_KLIPPER_URL']!;
  final moonraker = Dio(
    BaseOptions(
      baseUrl: url,
      connectTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 3),
    ),
  );
  Future<bool?> ready() async {
    try {
      final res = await moonraker.get<Map<String, dynamic>>('/printer/info');
      return (res.data!['result'] as Map)['state'] == 'ready' ? true : null;
    } on DioException {
      return null;
    }
  }

  final restarted = !(await ready() ?? false);
  Future<bool?> seen() async {
    final status = await PrintersRepository(dio).fetchStatus(printerId);
    // A new process is idle: a job still shown is the dead one's. This holds
    // back that only; a stale idle answer passes, and reads the same as new.
    return status != null &&
            (status.connected ?? false) &&
            !(restarted && status.isPrinting)
        ? true
        : null;
  }

  if (restarted) {
    final container =
        Platform.environment['BAMBUDDY_CONTRACT_KLIPPER_CONTAINER'];
    if (container == null || container.isEmpty) {
      throw StateError(
        'BAMBUDDY_CONTRACT_KLIPPER_CONTAINER is unset: run contract-up again',
      );
    }
    final restart = await Process.run('docker', [
      'restart',
      '-t',
      '2',
      container,
    ]).timeout(const Duration(seconds: 30));
    if (restart.exitCode != 0) {
      throw StateError('docker restart failed: ${restart.stderr}');
    }
    await pollUntil(
      'Klipper to be ready',
      ready,
      within: const Duration(seconds: 60),
    );
    // Printbuddy asks every 5 s, and until then repeats what the dead one said.
    // Two polls long: on a loaded machine one can be late.
    await Future<void>.delayed(const Duration(seconds: 11));
  }
  await pollUntil(
    'Printbuddy to see Klipper',
    seen,
    within: const Duration(seconds: 30),
  );
}

ServerVersionService _versionService() =>
    ServerVersionService(Dio(BaseOptions(baseUrl: contractBaseUrl)));

ServerIdentity? _contractIdentity;
ServerManifest? _manifest;

/// Who the server under test is, read once, and refused when it is not who the
/// stack says (`BAMBUDDY_CONTRACT_FLAVOR`) or when a Bambuddy's number does not
/// parse: a helper below must never answer for a Bambuddy as though it were a
/// fork because a read failed.
Future<ServerIdentity> contractIdentity() async {
  final known = _contractIdentity;
  if (known != null) return known;
  final identity = await _versionService().identity();
  if (identity == null) throw StateError('the server did not say who it is');
  if (identity.flavor.id != contractFlavor) {
    throw StateError(
      'the stack is $contractFlavor, the server says ${identity.flavor.id}',
    );
  }
  if (identity.flavor.trustsVersionNumber && identity.version == null) {
    throw StateError('${identity.rawVersion} is not a Bambuddy version number');
  }
  return _contractIdentity = identity;
}

/// Whether the server under test serves [feature]: a Bambuddy by its version
/// table, any other flavor (a Printbuddy) by what its own OpenAPI document
/// declares — the two ways the app itself asks (`ServerVersionService.declares`).
/// A document that cannot answer is an error here, not "no".
Future<bool> contractServes(ServerFeature feature) async {
  final version = (await contractIdentity()).version;
  if (version != null) return version.supports(feature);
  final manifest = _manifest ??= reduceManifest(
    (await Dio(BaseOptions(baseUrl: contractBaseUrl)).get<String>(
      Endpoints.openApi,
      options: Options(responseType: ResponseType.plain),
    )).data!,
  );
  final answer = manifest?.declares(feature);
  if (answer == null) {
    throw StateError(
      'the document of the server cannot answer for ${feature.name}',
    );
  }
  return answer;
}

/// [ServerVersion.baseBelow] for a Bambuddy; a flavor with no Bambuddy number is
/// as new as the newest, which is the conservative case here.
Future<bool> contractBaseBelow((int, int, int, int) version) async =>
    (await contractIdentity()).version?.baseBelow(version) ?? false;

/// Whether the server's number is a Bambuddy's (so a table can answer for it).
Future<bool> contractHasBambuddyNumber() async =>
    (await contractIdentity()).version != null;

/// Whether the server reports at least `major.minor.patch`; a flavor with no
/// Bambuddy number counts as at least.
Future<bool> contractAtLeast(int major, int minor, int patch) async {
  final v = (await contractIdentity()).version;
  if (v == null) return true;
  return v.major > major ||
      (v.major == major &&
          (v.minor > minor || (v.minor == minor && v.patch >= patch)));
}

/// Whether a printer row is the seeded Bambu: a Bambuddy's rows carry no
/// `provider`, and a Printbuddy's stack lists its Klipper and OctoPrint stand-ins
/// beside it (by name, so the Bambu is not first).
bool isSeededRow(Object? row) =>
    row is Map && (row['provider'] == null || row['provider'] == 'bambu');

/// [isSeededRow] for parsed printers.
Printer seededPrinterOf(List<Printer> printers) =>
    printers.firstWhere((p) => p.provider.isBambu);

const _same = Object();

/// The edit form's save of [printer] as the server holds it: every field its
/// own, and every key the server served sent with its current value.
///
/// [model], [wearCostPerHour], [abrasiveWearCostPerHour], [dispatchPriority], [requirePlateClear] and
/// [plateCapacity] replace the row's value, and a null given is a null sent —
/// which clears the field; leave one out to keep it. [served] narrows which
/// optional keys go out, as an older server's row would.
PrinterUpdate saveOf(
  Printer printer, {
  Object? model = _same,
  Object? wearCostPerHour = _same,
  Object? abrasiveWearCostPerHour = _same,
  Object? dispatchPriority = _same,
  Object? requirePlateClear = _same,
  Object? plateCapacity = _same,
  bool? plateChangerShowCount,
  Set<String>? served,
}) => PrinterUpdate(
  name: printer.name,
  ipAddress: printer.ipAddress!,
  autoArchive: printer.autoArchive ?? true,
  isActive: printer.isActive ?? true,
  location: printer.location,
  model: identical(model, _same) ? printer.model : model as String?,
  wearCostPerHour: identical(wearCostPerHour, _same)
      ? printer.wearCostPerHour
      // A num, not a double: `Object?` takes the literal `0` as an int.
      : (wearCostPerHour as num?)?.toDouble(),
  abrasiveWearCostPerHour: identical(abrasiveWearCostPerHour, _same)
      ? printer.abrasiveWearCostPerHour
      : (abrasiveWearCostPerHour as num?)?.toDouble(),
  dispatchPriority: identical(dispatchPriority, _same)
      ? printer.dispatchPriority
      : dispatchPriority as int?,
  requirePlateClear: identical(requirePlateClear, _same)
      ? printer.requirePlateClear
      : requirePlateClear as bool?,
  plateCapacity: identical(plateCapacity, _same)
      ? printer.plateCapacity
      : plateCapacity as int?,
  plateChangerShowCount: plateChangerShowCount ?? printer.plateChangerShowCount,
  served: served ?? printer.servedKeys,
);

/// Uploads [bytes] to the library as [name] and returns the file's id.
Future<int> uploadModel(
  LibraryRepository library,
  String name,
  List<int> bytes,
) async {
  final dir = await Directory.systemTemp.createTemp('slice-models');
  try {
    final file = File('${dir.path}/$name')..writeAsBytesSync(bytes);
    await library.uploadFile(filePath: file.path, filename: name);
  } finally {
    await dir.delete(recursive: true);
  }
  return (await library.listFiles()).firstWhere((f) => f.filename == name).id;
}

/// Points the server at the stack's slicer sidecar until the group is over.
///
/// The settings are put back by a tear-down registered before they are written,
/// so a write that fails or times out is undone too.
Future<void> useSlicer(Dio dio) async {
  const path = '/api/v1/settings/';
  final settings = (await dio.get<Map<String, dynamic>>(path)).data!;
  final before = {
    for (final k in const [
      'use_slicer_api',
      'preferred_slicer',
      'bambu_studio_api_url',
    ])
      k: settings[k],
  };
  addTearDown(() => dio.patch<dynamic>(path, data: before));
  await dio.patch<dynamic>(
    path,
    data: {
      'use_slicer_api': true,
      'preferred_slicer': 'bambu_studio',
      'bambu_studio_api_url': contractSlicerUrl,
    },
  );
}

/// Deletes the library files named [prefix]… once the group is over.
void deleteUploadsAfter(LibraryRepository library, String prefix) =>
    addTearDown(() async {
      for (final file in await library.listFiles()) {
        if (file.filename.startsWith(prefix)) await library.deleteFile(file.id);
      }
    });

/// The slice job over, polled as the app polls it: [sent] is the answer that
/// enqueued it, or its id.
Future<SliceJob> finishedSliceJob(SlicerRepository slicer, Object sent) {
  final id = sent is Response
      ? (sent.data as Map<String, dynamic>)['job_id'] as int
      : sent as int;
  return pollUntil<SliceJob>(
    'slice job $id',
    () async {
      final job = await slicer.job(id);
      return job.isTerminal ? job : null;
    },
    within: const Duration(minutes: 4),
    every: const Duration(seconds: 2),
  );
}
