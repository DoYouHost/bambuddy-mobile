import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/camera/camera_access.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

class _Server extends PrintersRepository {
  _Server() : super(Dio());

  /// What the next question gets: true, false, or an error thrown.
  Object answer = true;
  final asked = <int>[];

  @override
  Future<bool> cameraAccess(int printerId) async {
    asked.add(printerId);
    final now = answer;
    if (now is bool) return now;
    throw now;
  }
}

class _Statuses extends PrinterStatusesNotifier {
  @override
  Map<int, PrinterStatus> build() => const {};

  void report(String state, {String? file}) => this.state = {
    1: PrinterStatus(id: 1, connected: true, state: state, gcodeFile: file),
  };
}

CurrentUser _user(Set<String> permissions) => CurrentUser(
  id: 2,
  username: 'anna',
  isAdmin: false,
  permissions: permissions,
);

void main() {
  late _Server server;
  late FakeAsync time;
  late ProviderContainer c;

  /// Runs [body] in fake time for [user], with the camera of printer 1 watched.
  void watching(String name, CurrentUser? user, void Function() body) => test(
    name,
    () => fakeAsync((async) {
      time = async;
      server = _Server();
      c = ProviderContainer(
        retry: neverRetry,
        overrides: [
          printersRepositoryProvider.overrideWithValue(server),
          printerStatusesProvider.overrideWith(_Statuses.new),
          currentUserOverride(user),
        ],
      );
      c.listen(cameraAccessProvider(1), (_, _) {});
      async.elapse(Duration.zero);
      body();
      c.dispose();
    }),
  );

  CameraAccess after(String state, {String? file}) {
    (c.read(printerStatusesProvider.notifier) as _Statuses).report(
      state,
      file: file,
    );
    time.elapse(Duration.zero);
    return c.read(cameraAccessProvider(1));
  }

  CameraAccess later() {
    time.elapse(cameraAccessRecheck);
    return c.read(cameraAccessProvider(1));
  }

  const unreachable = NetworkException(AppErrorCode.serverUnreachable);
  final ownOnly = _user({Permissions.cameraViewOwn});

  watching(
    'camera:view watches anything, without asking',
    _user({Permissions.cameraView}),
    () {
      expect(after('IDLE'), CameraAccess.allowed);
      expect(server.asked, isEmpty);
    },
  );

  watching(
    'neither permission watches nothing, without asking',
    _user(const {}),
    () {
      expect(after('RUNNING', file: 'a'), CameraAccess.forbidden);
      expect(server.asked, isEmpty);
    },
  );

  watching('an unknown identity (an API key) is left to the server', null, () {
    expect(after('IDLE'), CameraAccess.allowed);
    expect(server.asked, isEmpty);
  });

  watching('on view_own an idle printer is closed, unasked', ownOnly, () {
    expect(after('IDLE'), CameraAccess.notOwnPrint);
    expect(server.asked, isEmpty);
  });

  watching('on view_own the server decides while a print is on', ownOnly, () {
    expect(after('RUNNING', file: 'a'), CameraAccess.allowed);
    expect(after('PAUSE', file: 'a'), CameraAccess.allowed);
    expect(server.asked, [1]);
    expect(after('FINISH', file: 'a'), CameraAccess.notOwnPrint);
  });

  watching('the next print is asked about, not assumed', ownOnly, () {
    after('RUNNING', file: 'mine');

    server.answer = false;

    expect(after('RUNNING', file: 'theirs'), CameraAccess.notOwnPrint);
    expect(server.asked, [1, 1]);
  });

  watching('asks again every 30 s, as the run lands late', ownOnly, () {
    server.answer = false;
    expect(after('RUNNING', file: 'a'), CameraAccess.notOwnPrint);

    server.answer = true;
    expect(later(), CameraAccess.allowed);

    // A failed re-ask keeps the answer.
    server.answer = unreachable;
    expect(later(), CameraAccess.allowed);
    expect(server.asked, hasLength(3));

    // Over: the timer goes with the question.
    after('IDLE');
    later();
    expect(server.asked, hasLength(3));
  });

  watching('a refused re-ask closes it, unlike a lost line', ownOnly, () {
    expect(after('RUNNING', file: 'a'), CameraAccess.allowed);

    server.answer = const ApiException(AppErrorCode.forbidden, statusCode: 403);

    expect(later(), CameraAccess.notOwnPrint);
  });

  // A reprint of the same file may have started while nothing was heard.
  watching('regained contact is a new question', ownOnly, () {
    expect(after('RUNNING', file: 'a'), CameraAccess.allowed);

    server.answer = false;
    c.read(serverContactEpochProvider.notifier).bump();
    time.elapse(Duration.zero);

    expect(c.read(cameraAccessProvider(1)), CameraAccess.notOwnPrint);
    expect(server.asked, [1, 1]);
  });

  watching('a first question that fails leaves it closed', ownOnly, () {
    server.answer = unreachable;

    expect(after('RUNNING', file: 'a'), CameraAccess.notOwnPrint);
  });
}
