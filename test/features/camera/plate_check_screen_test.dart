import 'dart:async';
import 'dart:convert';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/models/liveview_camera.dart';
import 'package:bambuddy_mobile/core/models/plate_check.dart';
import 'package:bambuddy_mobile/core/models/printer.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/data/printers_repository.dart';
import 'package:bambuddy_mobile/features/camera/camera_picture.dart';
import 'package:bambuddy_mobile/features/camera/plate_area_screen.dart';
import 'package:bambuddy_mobile/features/camera/plate_check_screen.dart';
import 'package:bambuddy_mobile/features/dashboard/controls_providers.dart';
import 'package:bambuddy_mobile/features/dashboard/providers.dart';
import 'package:bambuddy_mobile/features/dashboard/ws_providers.dart';
import 'package:bambuddy_mobile/features/wall/wall_camera.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../contract/sent_writes.dart';
import '../../helpers.dart';

/// A 1x1 GIF, so the check has a picture that decodes.
const _pixel = 'R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7';

/// The plate-check routes of the server, with its memory.
class _Server {
  bool enabled = false;
  Object? roi;
  Object? birdseyeRoi;
  bool empty = true;
  bool photoFails = false;

  /// The list of photos comes back empty of any JSON.
  bool nonsense = false;
  Object? failure;

  /// The picture of a check that ran.
  String picture = _pixel;
  final photos = <Map<String, Object?>>[];

  /// The camera a check reads, null on a printer with one.
  String? camera;

  /// What each route answers instead, by the end of its path.
  final refusals = <String, int>{};

  /// Holds the answers of a route until the test lets them go.
  final gates = <String, Completer<void>>{};

  void photo(int index, String label, {String? camera}) => photos.add({
    'index': index,
    'label': label,
    'timestamp': '2026-12-12T10:00:0$index',
    'has_image': true,
    'camera': camera,
  });

  Map<String, Object?> get row => {
    'id': 1,
    'name': 'H2D',
    'model': 'H2D',
    'plate_detection_enabled': enabled,
    'plate_detection_roi': roi,
    'plate_detection_roi_birdseye': birdseyeRoi,
  };

  ResponseBody answer(RequestOptions r) {
    final route = r.path.split('/').last;
    final gate = gates[route];
    if (refusals[route] case final status?) {
      const no = {'detail': 'no'};
      return gate == null
          ? jsonReply(no, status)
          : (heldReply(gate, no)..statusCode = status);
    }
    final body = _body(r, route);
    return gate == null ? jsonReply(body) : heldReply(gate, body);
  }

  Object? _body(RequestOptions r, String route) {
    if (r.method == 'PATCH') {
      final body = r.data as Map;
      enabled = body['plate_detection_enabled'] as bool? ?? enabled;
      roi = body['plate_detection_roi'] ?? roi;
      birdseyeRoi = body['plate_detection_roi_birdseye'] ?? birdseyeRoi;
      return row;
    }
    if (route == 'check-plate') {
      final mine = photos.where(
        (p) => camera == null || (p['camera'] ?? 'chamber') == camera,
      );
      final ran = failure == null && mine.isNotEmpty;
      return {
        'is_empty': !ran || empty,
        'confidence': ran ? 0.63 : 0,
        'difference_percent': ran ? (empty ? 0.4 : 17.8) : 0,
        'needs_calibration': failure == null && mine.isEmpty,
        'failure_reason': failure,
        'camera': camera,
        'roi': camera == 'birdseye' ? birdseyeRoi : roi,
        if (ran) 'debug_image_url': 'data:image/gif;base64,$picture',
      };
    }
    if (route == 'calibrate') {
      if (photoFails) return {'success': false, 'message': 'no'};
      photo(photos.length, '', camera: camera);
      return {'success': true};
    }
    if (route == 'references') {
      if (nonsense) return null;
      return {'references': photos, 'max_references': 5};
    }
    final index = int.parse(route);
    if (r.method == 'DELETE') {
      photos.removeWhere((p) => p['index'] == index);
      for (final p in photos) {
        final at = p['index']! as int;
        if (at > index) p['index'] = at - 1;
      }
    }
    if (r.method == 'PUT') {
      photos.firstWhere((p) => p['index'] == index)['label'] =
          r.queryParameters['label'];
    }
    return {'success': true};
  }
}

/// The roster as the server has it now.
class _Dashboard extends FixedDashboard {
  _Dashboard(this.server) : super(_of(server));

  final _Server server;

  static DashboardState _of(_Server server, {int poll = 0}) => DashboardState(
    printers: [PrinterWithStatus(printer: Printer.fromJson(server.row))],
    poll: poll,
  );

  int _polls = 0;

  @override
  int get asked => _polls;

  /// The roster does not come: what is on screen stays, as in the real one.
  bool lost = false;

  /// The roster is not read at all, as with the app in the background.
  bool skipped = false;

  /// What another client does between a save and the roster read after it.
  VoidCallback? beforeReread;

  /// Asks for a roster now; its answer comes when the result is called.
  VoidCallback asks() {
    final answer = _of(server, poll: ++_polls);
    return () => state = answer;
  }

  @override
  Future<void> reread() async {
    if (skipped) return;
    final poll = ++_polls;
    beforeReread?.call();
    state = lost
        ? DashboardState(
            printers: state.printers,
            error: const NetworkException(AppErrorCode.serverUnreachable),
            poll: state.poll,
          )
        : _of(server, poll: poll);
  }
}

PrinterStatus _status({
  bool? light = true,
  LiveviewCamera? active,
  bool two = false,
}) => PrinterStatus(
  id: 1,
  connected: true,
  state: 'IDLE',
  chamberLight: light,
  cameras: two ? LiveviewCamera.values : null,
  activeCamera: active,
);

final _switch = byLogId('plate_check.enabled');
final _checkNow = byLogId('plate_check.check_now');
final _editArea = byLogId('plate_check.edit_area');
final _firstPhoto = byLogId('plate_check.first_photo');
final _addPhoto = byLogId('plate_check.add_photo');
final _photoMenu = byLogId('plate_check.photo_menu');
final _saveArea = byLogId('plate_check.area_save');

void main() {
  late _Server server;
  late RequestLog log;
  late RecordingCommands commands;
  late FixedStatuses statuses;

  setUp(() {
    server = _Server();
    commands = RecordingCommands();
  });

  int asked(String route) =>
      log.requests.where((r) => r.path.endsWith(route)).length;

  /// Opened from a page of its own, so leaving it is a real pop.
  Future<void> pump(
    WidgetTester tester, {
    double scale = 1,
    PrinterStatus? status,
    bool mayControl = true,
    bool settled = true,
    Size size = const Size(411, 1800),
  }) async {
    useLogicalWindow(tester, size);
    statuses = FixedStatuses({1: status ?? _status()});
    final dio = testDio()..httpClientAdapter = ScriptedAdapter(server.answer);
    log = captureRequests(dio);
    await pumpPhone(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PlateCheckScreen(printerId: 1),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
      builder: textScaled(scale),
      overrides: [
        serverProfileProvider.overrideWith(
          () => SwitchableProfile.at('http://a.lan'),
        ),
        printerStatusesProvider.overrideWith(() => statuses),
        dashboardProvider.overrideWith(() => _Dashboard(server)),
        printerCommandsRepositoryProvider.overrideWithValue(commands),
        printersRepositoryProvider.overrideWithValue(PrintersRepository(dio)),
        canUpdatePrintersProvider.overrideWithValue(true),
        // No stream and no thumbnails: neither has a server here.
        cameraTokenProvider.overrideWith((_) => Completer<String>().future),
        if (!mayControl)
          controlRefusedProvider(
            ControlPermission.control,
          ).overrideWithValue(true),
      ],
    );
    await tester.tap(find.text('open'));
    if (settled) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }
  }

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what);
    await tester.pump();
    await tester.tap(what);
    await tester.pumpAndSettle();
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(PlateCheckScreen), findsNothing);
  }

  group('what it says', () {
    testWidgets('an empty plate, with the numbers behind it', (tester) async {
      server.photo(0, 'PEI');
      await pump(tester);

      expect(find.text(pl.plateCheckEmpty), findsOneWidget);
      expect(find.text(pl.plateCheckDifference('0,4%')), findsOneWidget);
      expect(find.text(pl.plateCheckConfidence('63%')), findsOneWidget);
      expect(
        find.text(pl.plateCheckPhotos(1, 5).toUpperCase()),
        findsOneWidget,
      );
      final picture = tester
          .widgetList<Image>(find.byType(Image))
          .singleWhere((i) => i.image is MemoryImage);
      expect(
        picture.fit,
        BoxFit.contain,
        reason: 'the server writes along the edge of a 4:3 picture',
      );
    });

    testWidgets('something on it, then nothing once it is taken off', (
      tester,
    ) async {
      server
        ..photo(0, 'PEI')
        ..empty = false;
      await pump(tester);
      expect(find.text(pl.plateCheckNotEmpty), findsOneWidget);

      server.empty = true;
      await tap(tester, _checkNow);
      expect(find.text(pl.plateCheckNotEmpty), findsNothing);
      expect(find.text(pl.plateCheckEmpty), findsOneWidget);
      expect(asked('check-plate'), 2);
    });

    testWidgets('why the check could not run', (tester) async {
      server
        ..photo(0, 'PEI')
        ..failure = 'no_camera_frame';
      await pump(tester);

      expect(find.text(pl.plateCheckNotRun), findsOneWidget);
      expect(find.text(pl.plateCheckEmpty), findsNothing);
      expect(
        find.textContaining(pl.plateCheckNoFrame.substring(1)),
        findsOneWidget,
      );
    });

    testWidgets('a server with no image analysis, and one that fails', (
      tester,
    ) async {
      for (final (status, words) in [
        (503, pl.plateCheckNoAnalysis.substring(1)),
        (500, '500'),
      ]) {
        server.refusals['check-plate'] = status;
        await pump(tester);
        expect(find.text(pl.plateCheckNotRun), findsOneWidget);
        expect(find.textContaining(words), findsOneWidget);
        // Whose area it would be is not known.
        expect(
          tester
              .widget<ButtonStyleButton>(
                find.descendant(
                  of: _editArea,
                  matching: find.byWidgetPredicate(
                    (w) => w is ButtonStyleButton,
                  ),
                ),
              )
              .enabled,
          isFalse,
        );
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    testWidgets('an answer that makes no sense does not hold the screen', (
      tester,
    ) async {
      server
        ..photo(0, 'PEI')
        ..nonsense = true;
      final errors = <Object>[];
      await runZonedGuarded(() => pump(tester), (e, _) => errors.add(e));
      server.nonsense = false;
      await tester.pumpAndSettle();
      final thrown = tester.takeException();
      expect(thrown ?? errors.firstOrNull, isNotNull, reason: 'reported');
      await tap(tester, _checkNow);
      expect(find.text('PEI'), findsOneWidget);
    });

    testWidgets('a picture that is none gives way to the live view', (
      tester,
    ) async {
      server
        ..photo(0, 'PEI')
        ..picture = 'AQID';
      await pump(tester);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(WallCamera), findsOneWidget);
      expect(find.text(pl.plateCheckEmpty), findsOneWidget);
    });

    testWidgets('a lost list of photos leaves the check on screen', (
      tester,
    ) async {
      server
        ..photo(0, 'PEI')
        ..refusals['references'] = 500;
      await pump(tester);
      expect(find.text(pl.plateCheckEmpty), findsOneWidget);
      expect(find.text('PEI'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('the switch', () {
    testWidgets('sends one setting and stays where it was put', (tester) async {
      server.photo(0, 'PEI');
      await pump(tester);
      await tap(tester, _switch);

      expectSentAsRecorded('plate_check_enable', writesOf(log.requests));
      expect(server.enabled, isTrue);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      // It changes nothing on the plate.
      expect(asked('check-plate'), 1);
    });

    testWidgets('saved, stays there when the roster after it is lost, and '
        'follows the next one', (tester) async {
      server.photo(0, 'PEI');
      await pump(tester);
      bool shown() => tester.widget<Switch>(find.byType(Switch)).value;
      final dashboard =
          ProviderScope.containerOf(
                tester.element(find.byType(PlateCheckScreen)),
              ).read(dashboardProvider.notifier)
              as _Dashboard;
      dashboard.lost = true;
      await tap(tester, _switch);
      expect(server.enabled, isTrue);
      expect(shown(), isTrue);

      // Turned off on the web meanwhile.
      server.enabled = false;
      dashboard.lost = false;
      await dashboard.reread();
      await tester.pumpAndSettle();
      expect(shown(), isFalse);
    });

    testWidgets('is not moved by a roster asked for before the save', (
      tester,
    ) async {
      server.photo(0, 'PEI');
      await pump(tester);
      final dashboard =
          ProviderScope.containerOf(
                tester.element(find.byType(PlateCheckScreen)),
              ).read(dashboardProvider.notifier)
              as _Dashboard;
      bool shown() => tester.widget<Switch>(find.byType(Switch)).value;
      final (during, after, inRefusal) = (
        dashboard.asks(),
        dashboard.asks(),
        dashboard.asks(),
      );
      dashboard
        ..lost = true
        ..beforeReread = during;
      await tap(tester, _switch);
      expect(server.enabled, isTrue);
      expect(shown(), isTrue);

      after();
      await tester.pumpAndSettle();
      expect(shown(), isTrue);

      server.refusals['1'] = 403;
      final gate = server.gates['1'] = Completer<void>();
      await tester.tap(_switch);
      await tester.pump();
      inRefusal();
      await tester.pump();
      expect(shown(), isFalse);
      gate.complete();
      await tester.pumpAndSettle();
      expect(shown(), isTrue);
    });

    testWidgets('refused after a save whose roster was lost, goes back to what '
        'was saved', (tester) async {
      server.photo(0, 'PEI');
      await pump(tester);
      (ProviderScope.containerOf(
                    tester.element(find.byType(PlateCheckScreen)),
                  ).read(dashboardProvider.notifier)
                  as _Dashboard)
              .lost =
          true;
      await tap(tester, _switch);
      server.refusals['1'] = 403;
      await tap(tester, _switch);
      expect(server.enabled, isTrue);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    });

    testWidgets('stays when no roster is read after the save', (tester) async {
      server.photo(0, 'PEI');
      await pump(tester);
      (ProviderScope.containerOf(
                    tester.element(find.byType(PlateCheckScreen)),
                  ).read(dashboardProvider.notifier)
                  as _Dashboard)
              .skipped =
          true;
      await tap(tester, _switch);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    });

    testWidgets('goes back when refused with no roster to be had', (
      tester,
    ) async {
      server.photo(0, 'PEI');
      await pump(tester);
      final dashboard =
          ProviderScope.containerOf(
                tester.element(find.byType(PlateCheckScreen)),
              ).read(dashboardProvider.notifier)
              as _Dashboard;
      dashboard.lost = true;
      await dashboard.reread();
      server.refusals['1'] = 403;
      await tap(tester, _switch);
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    });

    testWidgets('follows a roster read after the save that says otherwise', (
      tester,
    ) async {
      server.photo(0, 'PEI');
      await pump(tester);
      final dashboard =
          ProviderScope.containerOf(
                tester.element(find.byType(PlateCheckScreen)),
              ).read(dashboardProvider.notifier)
              as _Dashboard;
      dashboard.beforeReread = () => server.enabled = false;
      await tap(tester, _switch);
      expect(writesOf(log.requests), hasLength(1));
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    });

    testWidgets('goes back when the server refuses', (tester) async {
      server.photo(0, 'PEI');
      await pump(tester);
      server.refusals['1'] = 403;
      await tap(tester, _switch);

      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('tapped twice sends once', (tester) async {
      server.photo(0, 'PEI');
      await pump(tester);
      final gate = server.gates['1'] = Completer<void>();
      await tester.tap(_switch);
      await tester.pump();
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      await tester.tap(_switch);
      gate.complete();
      await tester.pumpAndSettle();
      expect(writesOf(log.requests), hasLength(1));
    });
  });

  group('the photos', () {
    testWidgets('the first one: taken, listed and compared with at once', (
      tester,
    ) async {
      await pump(tester);
      expect(find.text(pl.plateCheckFirstTitle), findsOneWidget);
      expect(_checkNow, findsNothing);
      // Announced, as the check it takes the place of was.
      expect(
        find.ancestor(
          of: find.text(pl.plateCheckFirstTitle),
          matching: find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.liveRegion == true,
          ),
        ),
        findsOneWidget,
      );

      await tap(tester, _firstPhoto);

      expectSentAsRecorded('plate_check_photo', writesOf(log.requests));
      expect(find.text(pl.plateCheckPhotoSaved), findsOneWidget);
      expect(find.text(pl.plateCheckFirstTitle), findsNothing);
      expect(find.text(pl.plateCheckEmpty), findsOneWidget);
      expect(find.text(pl.plateCheckUnnamed), findsOneWidget);
    });

    testWidgets('one the camera did not give is not said to be saved', (
      tester,
    ) async {
      server.photoFails = true;
      await pump(tester);
      await tap(tester, _firstPhoto);

      expect(find.text(pl.plateCheckPhotoFailed), findsOneWidget);
      expect(find.text(pl.plateCheckPhotoSaved), findsNothing);
      expect(find.text(pl.plateCheckFirstTitle), findsOneWidget);
    });

    testWidgets('each menu says whose it is', (tester) async {
      server
        ..photo(0, 'PEI')
        ..photo(1, '')
        ..photo(2, '')
        ..photo(3, 'PEI');
      server.photos[2]['timestamp'] = '2026-12-13T10:00:00';
      server.photos[3]['timestamp'] = '2026-12-14T10:00:00';
      await pump(tester);
      final names = [
        for (final menu in tester.widgetList<PopupMenuButton<dynamic>>(
          find.byWidgetPredicate((w) => w is PopupMenuButton),
        ))
          menu.tooltip!,
      ];
      expect(names, hasLength(4));
      expect(names.toSet(), hasLength(4));
      expect(names.first, contains('PEI'));
      expect(names[2], contains(pl.plateCheckUnnamed));
    });

    testWidgets('one with no time is read anew once it moved to a freed slot', (
      tester,
    ) async {
      server
        ..photo(0, 'PEI')
        ..photo(1, '');
      for (final photo in server.photos) {
        photo['timestamp'] = '';
      }
      await pump(tester);
      List<String> versions() => [
        for (final p in tester.widgetList<CameraPicture>(
          find.byType(CameraPicture),
        ))
          p.version,
      ];
      final before = versions();
      expect(before, hasLength(2));

      await tap(tester, _photoMenu.first);
      await tap(tester, byLogId('plate_check.delete_photo'));
      await tap(tester, find.text(pl.fmDelete).last);

      expect(versions(), hasLength(1));
      expect(before, isNot(contains(versions().single)));
    });

    testWidgets('named, and the name taken away', (tester) async {
      server.photo(2, 'PEI');
      await pump(tester);

      Future<void> rename(String to) async {
        await tap(tester, _photoMenu);
        await tap(tester, byLogId('plate_check.rename_photo'));
        await tester.enterText(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.byType(EditableText),
          ),
          to,
        );
        await tap(tester, byLogId('plate_check.name.save'));
      }

      const odd = 'Gładka & "nowa"';
      await rename(odd);
      expect(find.text(odd), findsOneWidget);
      await rename('');
      expect(find.text(pl.plateCheckUnnamed), findsOneWidget);
      expectSentAsRecorded('plate_check_rename', writesOf(log.requests));
      // A name changes no result.
      expect(asked('check-plate'), 1);
    });

    testWidgets('renamed under a number that went to another shows no guess', (
      tester,
    ) async {
      server
        ..camera = 'chamber'
        ..photo(0, 'A', camera: 'chamber')
        ..photo(1, 'B', camera: 'chamber');
      await pump(
        tester,
        status: _status(two: true, active: LiveviewCamera.chamber),
      );
      final gate = server.gates['1'] = Completer<void>();
      await tap(tester, _photoMenu.last);
      await tap(tester, byLogId('plate_check.rename_photo'));
      await tester.enterText(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(EditableText),
        ),
        'C',
      );
      await tester.tap(byLogId('plate_check.name.save'));
      await tester.pump(const Duration(seconds: 1));

      // Not renamed yet: the numbers move before the server gets to it.
      server.photos.removeAt(0);
      server.photos.single
        ..['index'] = 0
        ..['label'] = 'B';
      server.photo(1, 'D', camera: 'chamber');
      server.photos.last['timestamp'] = '2026-12-20T10:00:00';
      server.camera = 'birdseye';
      statuses.report({1: _status(two: true, active: LiveviewCamera.birdseye)});
      await tester.pump(const Duration(seconds: 1));
      server.refusals['references'] = 500;
      gate.complete();
      await tester.pumpAndSettle();

      expect(find.text('B'), findsOneWidget);
      expect(find.text('C'), findsNothing);
    });

    testWidgets('renamed, is done before the list after it comes', (
      tester,
    ) async {
      server.photo(0, 'PEI');
      await pump(tester);
      final gate = server.gates['references'] = Completer<void>();
      await tap(tester, _photoMenu);
      await tap(tester, byLogId('plate_check.rename_photo'));
      await tester.enterText(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(EditableText),
        ),
        'Textured',
      );
      await tap(tester, byLogId('plate_check.name.save'));

      expect(find.text('Textured'), findsOneWidget);
      await tap(tester, _photoMenu);
      expect(byLogId('plate_check.delete_photo'), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('only the switch reads the printers again', (tester) async {
      await pump(tester);
      final roster = ProviderScope.containerOf(
        tester.element(find.byType(PlateCheckScreen)),
      ).read(dashboardProvider.notifier);
      await tap(tester, _firstPhoto);
      expect(roster.asked, 0);
      await tap(tester, _switch);
      expect(roster.asked, 1);
    });

    testWidgets('renamed, shows so when the list after it is lost', (
      tester,
    ) async {
      server
        ..photo(0, 'PEI')
        ..photo(1, 'Smooth');
      await pump(tester);
      server.refusals['references'] = 500;
      await tap(tester, _photoMenu.last);
      await tap(tester, byLogId('plate_check.rename_photo'));
      await tester.enterText(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(EditableText),
        ),
        'Textured',
      );
      await tap(tester, byLogId('plate_check.name.save'));

      expect(server.photos.map((p) => p['label']), ['PEI', 'Textured']);
      expect(find.text('Textured'), findsOneWidget);
      expect(find.text('Smooth'), findsNothing);
      expect(find.text('PEI'), findsOneWidget);
    });

    testWidgets(
      'renamed while the numbers move and the list after it is lost',
      (tester) async {
        server
          ..camera = 'chamber'
          ..photo(0, 'A', camera: 'chamber')
          ..photo(1, 'B', camera: 'chamber');
        await pump(
          tester,
          status: _status(two: true, active: LiveviewCamera.chamber),
        );
        final gate = server.gates['1'] = Completer<void>();
        await tap(tester, _photoMenu.last);
        await tap(tester, byLogId('plate_check.rename_photo'));
        await tester.enterText(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.byType(EditableText),
          ),
          'C',
        );
        await tester.tap(byLogId('plate_check.name.save'));
        await tester.pump(const Duration(seconds: 1));

        // Renamed on the server; its number goes to a new photo.
        server.photos.removeAt(0);
        server.photos.single['index'] = 0;
        server
          ..photo(1, 'D', camera: 'chamber')
          ..photos.last['timestamp'] = '2026-12-20T10:00:00';
        statuses.report({
          1: _status(two: true, active: LiveviewCamera.birdseye),
        });
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('D'), findsOneWidget);
        server.refusals['references'] = 500;
        gate.complete();
        await tester.pumpAndSettle();

        expect(find.text('C'), findsOneWidget);
        expect(find.text('D'), findsOneWidget);
      },
    );

    testWidgets('deleted only once it is confirmed, down to none', (
      tester,
    ) async {
      server.photo(3, 'PEI');
      await pump(tester);

      Future<void> delete(String answer) async {
        await tap(tester, _photoMenu);
        await tap(tester, byLogId('plate_check.delete_photo'));
        await tap(tester, byLogId('plate_check.delete_photo_confirm.$answer'));
      }

      await delete('cancel');
      expect(writesOf(log.requests), isEmpty);
      await delete('confirm');
      expectSentAsRecorded('plate_check_delete', writesOf(log.requests));
      expect(find.text('PEI'), findsNothing);
      expect(find.text(pl.plateCheckFirstTitle), findsOneWidget);
    });

    testWidgets('a name is not undone by a list read before it', (
      tester,
    ) async {
      server
        ..camera = 'chamber'
        ..photo(0, 'PEI', camera: 'chamber');
      PrinterStatus live(LiveviewCamera camera) =>
          _status(two: true, active: camera);
      await pump(tester, status: live(LiveviewCamera.chamber));
      await tap(tester, _photoMenu);
      await tap(tester, byLogId('plate_check.rename_photo'));
      await tester.enterText(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(EditableText),
        ),
        'New',
      );
      // The write is out; a check starts, reads the old name and is slow.
      final write = server.gates['0'] = Completer<void>();
      final slow = server.gates['check-plate'] = Completer<void>();
      final names = server.photos.toList();
      await tester.tap(byLogId('plate_check.name.save'));
      await tester.pump(const Duration(seconds: 1));
      server.photos
        ..clear()
        ..add({...names.single, 'label': 'PEI'});
      statuses.report({1: live(LiveviewCamera.birdseye)});
      await tester.pump(const Duration(seconds: 1));
      server.photos.single['label'] = 'New';
      write.complete();
      await tester.pump(const Duration(seconds: 1));
      slow.complete();
      await tester.pumpAndSettle();
      expect(find.text('New'), findsOneWidget);
      expect(find.text('PEI'), findsNothing);
    });

    testWidgets('no row answers until the numbers are read again', (
      tester,
    ) async {
      server
        ..photo(0, 'A')
        ..photo(1, 'B')
        ..photo(2, 'C');
      await pump(tester);

      Future<void> delete(int row) async {
        await tap(tester, _photoMenu.at(row));
        await tap(tester, byLogId('plate_check.delete_photo'));
        await tester.tap(byLogId('plate_check.delete_photo_confirm.confirm'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      final gate = server.gates['check-plate'] = Completer<void>();
      await delete(0);
      // B is number 0 by now, and its row still says 1: that is C.
      await tester.tap(_photoMenu.at(1), warnIfMissed: false);
      await tester.pump(const Duration(seconds: 1));
      expect(byLogId('plate_check.delete_photo'), findsNothing);

      server.gates.clear();
      gate.complete();
      await tester.pumpAndSettle();
      await delete(0);
      await tester.pumpAndSettle();
      expect(server.photos.map((p) => p['label']), ['C']);
    });

    testWidgets('renumbered by somebody else while the question is open', (
      tester,
    ) async {
      server
        ..camera = 'chamber'
        ..photo(0, 'A', camera: 'chamber')
        ..photo(1, 'B', camera: 'chamber')
        ..photo(2, 'C', camera: 'chamber');
      await pump(
        tester,
        status: _status(two: true, active: LiveviewCamera.chamber),
      );
      Future<void> askToDeleteFirst() async {
        await tap(tester, _photoMenu.first);
        await tap(tester, byLogId('plate_check.delete_photo'));
      }

      Future<void> reread(LiveviewCamera live) async {
        server.camera = live.name;
        statuses.report({1: _status(two: true, active: live)});
        await tester.pumpAndSettle();
      }

      // B becomes number 0, and the row the question is about said 0 for A.
      await askToDeleteFirst();
      server.photos.removeAt(0);
      for (final p in server.photos) {
        p['index'] = (p['index']! as int) - 1;
      }
      await reread(LiveviewCamera.birdseye);
      await tap(tester, byLogId('plate_check.delete_photo_confirm.confirm'));
      expect(server.photos.map((p) => p['label']), ['B', 'C']);
      expect(find.text(pl.plateCheckListChanged), findsOneWidget);

      // B is deleted by its new number.
      await askToDeleteFirst();
      server.photos.insert(0, {
        ...server.photos.first,
        'label': 'new',
        'timestamp': '2026-12-20T10:00:00',
      });
      for (final (i, p) in server.photos.indexed) {
        p['index'] = i;
      }
      await reread(LiveviewCamera.chamber);
      await tap(tester, byLogId('plate_check.delete_photo_confirm.confirm'));
      expect(server.photos.map((p) => p['label']), ['new', 'C']);
    });

    testWidgets('two without a date are told apart by their number', (
      tester,
    ) async {
      server
        ..photo(0, 'A')
        ..photo(1, 'B');
      for (final p in server.photos) {
        p['timestamp'] = '';
      }
      await pump(tester);
      await tap(tester, _photoMenu.at(1));
      await tap(tester, byLogId('plate_check.delete_photo'));
      await tap(tester, byLogId('plate_check.delete_photo_confirm.confirm'));
      expect(server.photos.map((p) => p['label']), ['A']);
    });

    testWidgets('confirmed after a move to another server deletes nothing', (
      tester,
    ) async {
      server.photo(0, 'A');
      await pump(tester);
      await tap(tester, _photoMenu);
      await tap(tester, byLogId('plate_check.delete_photo'));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(PlateCheckScreen)),
      );
      (container.read(serverProfileProvider.notifier) as SwitchableProfile)
          .moveTo('http://b.lan');
      await tap(tester, byLogId('plate_check.delete_photo_confirm.confirm'));
      expect(writesOf(log.requests), isEmpty);
      expect(find.text(pl.plateCheckListChanged), findsNothing);
    });

    testWidgets('a list that makes no sense after a delete goes too', (
      tester,
    ) async {
      server
        ..photo(0, 'A')
        ..photo(1, 'B');
      await pump(tester);
      server.nonsense = true;
      final errors = <Object>[];
      await runZonedGuarded(() async {
        await tap(tester, _photoMenu.first);
        await tap(tester, byLogId('plate_check.delete_photo'));
        await tap(tester, byLogId('plate_check.delete_photo_confirm.confirm'));
      }, (e, _) => errors.add(e));
      expect(errors, hasLength(1), reason: 'reported, and once');
      expect(find.text('B'), findsNothing);
    });

    testWidgets('a list lost after a delete is taken off the screen', (
      tester,
    ) async {
      server
        ..photo(0, 'A')
        ..photo(1, 'B');
      await pump(tester);
      server.refusals['references'] = 500;
      await tap(tester, _photoMenu.first);
      await tap(tester, byLogId('plate_check.delete_photo'));
      await tap(tester, byLogId('plate_check.delete_photo_confirm.confirm'));
      expect(find.text('B'), findsNothing);
      expect(_addPhoto, findsOneWidget);

      server.refusals.clear();
      await tap(tester, _checkNow);
      expect(find.text('B'), findsOneWidget);
    });

    testWidgets('one somebody else deleted meanwhile says it failed', (
      tester,
    ) async {
      server.photo(3, 'PEI');
      await pump(tester);
      server.refusals['3'] = 404;
      await tap(tester, _photoMenu);
      await tap(tester, byLogId('plate_check.delete_photo'));
      await tap(tester, byLogId('plate_check.delete_photo_confirm.confirm'));
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('left while it is taken: said on the page under it', (
      tester,
    ) async {
      server.photo(0, 'PEI');
      await pump(tester);
      final gate = server.gates['calibrate'] = Completer<void>();
      await tester.ensureVisible(_addPhoto);
      await tester.pump();
      await tester.tap(_addPhoto);
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(PlateCheckScreen), findsNothing);

      gate.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(pl.plateCheckPhotoSaved), findsOneWidget);
      expect(asked('check-plate'), 1);
    });

    testWidgets('answered after a move to another server says nothing', (
      tester,
    ) async {
      await pump(tester);
      final gate = server.gates['calibrate'] = Completer<void>();
      await tester.tap(_firstPhoto);
      await tester.pump();
      final container = ProviderScope.containerOf(
        tester.element(find.byType(PlateCheckScreen)),
      );
      (container.read(serverProfileProvider.notifier) as SwitchableProfile)
          .moveTo('http://b.lan');
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(asked('check-plate'), 1, reason: 'that is another printer');
    });
  });

  group('a printer with two cameras', () {
    PrinterStatus live(LiveviewCamera camera) =>
        _status(two: true, active: camera);

    testWidgets('says the live one has no photo, and lists the other\'s', (
      tester,
    ) async {
      server
        ..camera = 'birdseye'
        ..photo(0, 'PEI');
      await pump(tester, status: live(LiveviewCamera.birdseye));

      expect(find.text(pl.plateCheckNoPhotoFrom('BirdsEye')), findsOneWidget);
      // Taken before the server told them apart: the chamber's.
      expect(find.textContaining('${pl.liveviewChamber} · '), findsOneWidget);
      expect(_addPhoto, findsNothing);
      expect(_firstPhoto, findsOneWidget);
    });

    testWidgets('checks again when another one goes live', (tester) async {
      server
        ..camera = 'chamber'
        ..photo(0, 'Chamber one', camera: 'chamber')
        ..photo(1, 'Top one', camera: 'birdseye');
      await pump(tester, status: live(LiveviewCamera.chamber));
      double y(String name) => tester.getTopLeft(find.text(name)).dy;
      expect(y('Chamber one'), lessThan(y('Top one')));

      server.camera = 'birdseye';
      statuses.report({1: live(LiveviewCamera.birdseye)});
      await tester.pumpAndSettle();
      expect(asked('check-plate'), 2);
      expect(y('Top one'), lessThan(y('Chamber one')));
    });

    testWidgets('an answer about the camera before is dropped', (tester) async {
      server
        ..camera = 'chamber'
        ..photo(0, 'PEI', camera: 'chamber');
      await pump(tester, status: live(LiveviewCamera.chamber));
      // The chamber's answer is late, the BirdsEye's comes first.
      final late = server.gates['check-plate'] = Completer<void>();
      await tester.tap(_checkNow);
      await tester.pump(const Duration(milliseconds: 50));
      expect(asked('check-plate'), 2);
      server.gates.remove('check-plate');
      server.camera = 'birdseye';
      statuses.report({1: live(LiveviewCamera.birdseye)});
      await tester.pumpAndSettle();
      expect(find.text(pl.plateCheckFirstTitle), findsOneWidget);

      server.camera = 'chamber';
      late.complete();
      await tester.pumpAndSettle();
      expect(find.text(pl.plateCheckFirstTitle), findsOneWidget);
    });

    for (final (known, checks) in [
      (LiveviewCamera.birdseye, 2),
      (LiveviewCamera.chamber, 1),
    ]) {
      testWidgets('asks $checks× when ${known.name} becomes known during the '
          'check of the chamber', (tester) async {
        server
          ..camera = 'chamber'
          ..photo(0, 'PEI', camera: 'chamber');
        final gate = server.gates['check-plate'] = Completer<void>();
        await pump(tester, status: _status(two: true), settled: false);
        expect(asked('check-plate'), 1);
        statuses.report({1: live(known)});
        await tester.pump();
        server.gates.clear();
        gate.complete();
        await tester.pumpAndSettle();
        expect(asked('check-plate'), checks);
      });
    }

    testWidgets('a check of an external camera does not follow the live one', (
      tester,
    ) async {
      server.photo(0, 'PEI');
      await pump(tester, status: live(LiveviewCamera.chamber));
      statuses.report({1: live(LiveviewCamera.birdseye)});
      await tester.pumpAndSettle();
      expect(asked('check-plate'), 1);
    });

    testWidgets('checks again when the live one becomes known as another', (
      tester,
    ) async {
      server
        ..camera = 'chamber'
        ..photo(0, 'PEI', camera: 'chamber');
      await pump(tester, status: _status(two: true));
      statuses.report({1: live(LiveviewCamera.chamber)});
      await tester.pumpAndSettle();
      expect(asked('check-plate'), 1);

      statuses.report({1: _status(two: true)});
      await tester.pumpAndSettle();
      server.camera = 'birdseye';
      statuses.report({1: live(LiveviewCamera.birdseye)});
      await tester.pumpAndSettle();
      expect(asked('check-plate'), 2);
    });

    testWidgets('its area is not opened over another camera\'s picture', (
      tester,
    ) async {
      server
        ..camera = 'chamber'
        ..photo(0, 'PEI', camera: 'chamber')
        ..photo(1, 'Top', camera: 'birdseye');
      await pump(tester, status: live(LiveviewCamera.birdseye));
      server.camera = 'birdseye';
      await tap(tester, _editArea);
      expect(find.byType(PlateAreaScreen), findsNothing);
      expect(asked('check-plate'), 2);

      await tap(tester, _editArea);
      expect(find.byType(PlateAreaScreen), findsOneWidget);
    });

    testWidgets('its area is left once another camera goes live', (
      tester,
    ) async {
      server
        ..camera = 'chamber'
        ..photo(0, 'PEI', camera: 'chamber');
      await pump(tester, status: live(LiveviewCamera.chamber));
      await tap(tester, _editArea);
      expect(find.byType(PlateAreaScreen), findsOneWidget);

      server.camera = 'birdseye';
      statuses.report({1: live(LiveviewCamera.birdseye)});
      await tester.pumpAndSettle();
      expect(find.byType(PlateAreaScreen), findsNothing);
      expect(find.byType(PlateCheckScreen), findsOneWidget);
      expect(writesOf(log.requests), isEmpty);
    });

    testWidgets('its area is left after a refused save too', (tester) async {
      server
        ..camera = 'chamber'
        ..photo(0, 'PEI', camera: 'chamber');
      await pump(tester, status: live(LiveviewCamera.chamber));
      await tap(tester, _editArea);
      server.refusals['1'] = 500;
      final gate = Completer<void>();
      server.gates['1'] = gate;
      await tester.tap(_saveArea);
      await tester.pump(const Duration(milliseconds: 50));
      statuses.report({1: live(LiveviewCamera.birdseye)});
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(PlateAreaScreen), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(PlateAreaScreen), findsNothing);
      expect(find.byType(PlateCheckScreen), findsOneWidget);
    });

    testWidgets('going live while the light settles asks for one check', (
      tester,
    ) async {
      server.camera = 'chamber';
      PrinterStatus dark(LiveviewCamera camera) =>
          _status(light: false, two: true, active: camera);
      await pump(tester, status: dark(LiveviewCamera.chamber), settled: false);
      statuses.report({1: dark(LiveviewCamera.birdseye)});
      await tester.pump(const Duration(milliseconds: 100));
      expect(asked('check-plate'), 0);
      await tester.pump(PlateCheckScreen.lightSettles);
      await tester.pumpAndSettle();
      expect(asked('check-plate'), 1);
      await leave(tester);
    });

    for (final (camera, live_, name) in [
      ('chamber', LiveviewCamera.chamber, 'plate_check_area'),
      ('birdseye', LiveviewCamera.birdseye, 'plate_check_area_birdseye'),
    ]) {
      testWidgets('saves the area of the $camera camera', (tester) async {
        server
          ..camera = camera
          ..photo(0, 'PEI', camera: camera);
        await pump(tester, status: live(live_));
        await tap(tester, _editArea);
        await tester.tap(_saveArea);
        await tester.pumpAndSettle();
        expectSentAsRecorded(name, writesOf(log.requests));
        expect(find.byType(PlateAreaScreen), findsNothing);
        expect(find.byType(PlateCheckScreen), findsOneWidget);
        // The result is about the new area.
        expect(asked('check-plate'), 2);
      });
    }
  });

  group('the area', () {
    PlateArea shown(WidgetTester tester) =>
        tester.widget<PlateAreaFrame>(find.byType(PlateAreaFrame)).area;

    Future<void> openArea(WidgetTester tester, {Size? size}) async {
      server.photo(0, 'PEI');
      await pump(tester, size: size ?? const Size(411, 1800));
      await tap(tester, _editArea);
    }

    /// A point of the picture, given as shares of it.
    Offset at(WidgetTester tester, double x, double y) {
      final box = tester.getRect(find.byType(PlateAreaFrame));
      return box.topLeft + Offset(x * box.width, y * box.height);
    }

    Future<void> drag(WidgetTester tester, Offset from, Offset to) async {
      final finger = await tester.startGesture(from);
      for (var i = 1; i <= 10; i++) {
        await finger.moveTo(Offset.lerp(from, to, i / 10)!);
        await tester.pump();
      }
      await finger.up();
      await tester.pumpAndSettle();
    }

    testWidgets('starts from the server\'s own when none is saved', (
      tester,
    ) async {
      await openArea(tester);
      expect(shown(tester), PlateArea.fallback);
      expect(find.text(pl.plateCheckAreaLeft(15)), findsOneWidget);
      expect(find.text(pl.plateCheckAreaHeight(55)), findsOneWidget);
    });

    testWidgets('a second finger does not take the frame over', (tester) async {
      await openArea(tester);
      final first = await tester.startGesture(at(tester, .5, .6), pointer: 7);
      await first.moveTo(at(tester, .4, .5));
      await tester.pump();
      final moved = shown(tester);
      expect(moved, const PlateArea(x: .05, y: .25, w: .70, h: .55));

      final second = await tester.startGesture(at(tester, .3, .4), pointer: 8);
      await second.moveTo(at(tester, .32, .4));
      await tester.pump();
      expect(shown(tester), moved);
      await second.up();
      await first.up();
      await tester.pumpAndSettle();

      // And the next drag is its own again.
      await drag(tester, at(tester, .4, .5), at(tester, .5, .6));
      expect(shown(tester), const PlateArea(x: .15, y: .35, w: .70, h: .55));
    });

    testWidgets('a second finger does not scroll the page under the frame', (
      tester,
    ) async {
      await openArea(tester, size: const Size(411, 500));
      double top() => tester.getTopLeft(find.byType(PlateAreaFrame)).dy;
      final before = top();
      final first = await tester.startGesture(at(tester, .5, .6), pointer: 7);
      await first.moveTo(at(tester, .4, .5));
      await tester.pump();
      final second = await tester.startGesture(at(tester, .3, .4), pointer: 8);
      await second.moveBy(const Offset(0, -40));
      await second.moveBy(const Offset(0, -40));
      await tester.pump();
      expect(top(), before);
      await second.up();
      await first.up();
      await tester.pumpAndSettle();

      // Let go, the page scrolls again.
      await tester.drag(find.text(pl.plateCheckAreaHint), const Offset(0, -80));
      await tester.pumpAndSettle();
      expect(top(), lessThan(before));
    });

    testWidgets('dragged whole and by each corner', (tester) async {
      await openArea(tester);
      await drag(tester, at(tester, .5, .6), at(tester, .4, .5));
      expect(shown(tester), const PlateArea(x: .05, y: .25, w: .70, h: .55));
      await drag(tester, at(tester, .05, .25), at(tester, .15, .35));
      expect(shown(tester), const PlateArea(x: .15, y: .35, w: .60, h: .45));
      await drag(tester, at(tester, .75, .80), at(tester, .85, .90));
      expect(shown(tester), const PlateArea(x: .15, y: .35, w: .70, h: .55));
      await drag(tester, at(tester, .85, .35), at(tester, .75, .25));
      expect(shown(tester), const PlateArea(x: .15, y: .25, w: .60, h: .65));
      await drag(tester, at(tester, .15, .90), at(tester, .25, .80));
      expect(shown(tester), const PlateArea(x: .25, y: .25, w: .50, h: .55));
    });

    testWidgets('a corner pulled across the frame stops at its smallest', (
      tester,
    ) async {
      await openArea(tester);
      await drag(tester, at(tester, .15, .35), at(tester, .99, .99));
      final area = shown(tester);
      expect((area.w, area.h), (PlateArea.minSize, PlateArea.minSize));
      expect(area.right, closeTo(.85, .001));
      expect(area.bottom, closeTo(.90, .001));
    });

    testWidgets('a drag on the frame moves it, not the page; one beside it '
        'scrolls the page', (tester) async {
      await openArea(tester, size: const Size(411, 500));
      final page = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(PlateAreaScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await drag(tester, at(tester, .5, .6), at(tester, .5, .3));
      expect(page.position.pixels, 0);
      expect(shown(tester).y, lessThan(.35));

      final before = shown(tester);
      final below = tester.getCenter(find.text(pl.plateCheckAreaHint));
      await drag(tester, below, below - const Offset(0, 150));
      expect(page.position.pixels, greaterThan(0));
      expect(shown(tester), before);
    });

    testWidgets('the smallest frame can still be moved and resized', (
      tester,
    ) async {
      server.roi = {'x': .4, 'y': .4, 'w': .1, 'h': .1};
      await openArea(tester);
      await drag(tester, at(tester, .45, .45), at(tester, .55, .55));
      expect(shown(tester), const PlateArea(x: .5, y: .5, w: .1, h: .1));
      await drag(tester, at(tester, .6, .6), at(tester, .8, .8));
      expect(shown(tester), const PlateArea(x: .5, y: .5, w: .3, h: .3));
    });

    testWidgets('a slider tells a screen reader where a swipe takes it', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await openArea(tester);
      final left = find.semantics
          .byValue(pl.plateCheckAreaLeft(15))
          .evaluate()
          .single;
      expect(left.increasedValue, pl.plateCheckAreaLeft(16));
      expect(left.decreasedValue, pl.plateCheckAreaLeft(14));
      handle.dispose();
    });

    testWidgets('a slider moves its own side', (tester) async {
      await openArea(tester);
      void slide(String side, double to) =>
          tester.widget<Slider>(byLogIdStartingSlider(side)).onChanged!(to);
      (int, int) range(String side) {
        final slider = tester.widget<Slider>(byLogIdStartingSlider(side));
        return (slider.min.round(), slider.max.round());
      }

      // As far as the seventy percent of width let it go.
      expect(range('left'), (0, 30));
      expect(range('width'), (10, 85));
      slide('left', 30);
      await tester.pump();
      expect(shown(tester), const PlateArea(x: .30, y: .35, w: .70, h: .55));
      expect(range('width'), (10, 70));
      slide('height', 10);
      await tester.pump();
      expect(shown(tester).h, .10);
      slide('top', 90);
      await tester.pump();
      expect(shown(tester).y, .90);
      expect(shown(tester).h, .10);
      slide('left', 0);
      await tester.pump();
      slide('width', 100);
      await tester.pump();
      expect(shown(tester).right, 1);
      // No way left to move it.
      expect(
        tester.widget<Slider>(byLogIdStartingSlider('left')).onChanged,
        isNull,
      );
    });

    testWidgets('refused: stays, and says so', (tester) async {
      await openArea(tester);
      server.refusals['1'] = 422;
      await tester.tap(_saveArea);
      await tester.pumpAndSettle();
      expect(find.byType(PlateAreaScreen), findsOneWidget);
      expect(find.byType(SnackBar), findsOneWidget);
    });

    testWidgets('left while it saves: said, and the page under it stays', (
      tester,
    ) async {
      await openArea(tester);
      final gate = server.gates['1'] = Completer<void>();
      await tester.tap(_saveArea);
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      gate.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(PlateCheckScreen), findsOneWidget);
      expect(find.text(pl.editPrinterSaved), findsOneWidget);
      expect(asked('check-plate'), 2, reason: 'the area it shows is the old');
    });
  });

  group('the chamber light', () {
    testWidgets('is lit before the check and put back out on the way out', (
      tester,
    ) async {
      server.photo(0, 'PEI');
      await pump(tester, status: _status(light: false), settled: false);
      expect(commands.calls, ['light:1:true']);
      expect(asked('check-plate'), 0, reason: 'the camera still adjusts');
      await tester.pump(PlateCheckScreen.lightSettles);
      await tester.pumpAndSettle();
      expect(asked('check-plate'), 1);

      await leave(tester);
      expect(commands.calls, ['light:1:true', 'light:1:false']);
    });

    testWidgets('left while it is being lit, still goes out', (tester) async {
      final gate = commands.gate = Completer<void>();
      await pump(tester, status: _status(light: false), settled: false);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      commands.gate = null;
      gate.complete();
      await tester.pump(PlateCheckScreen.lightSettles);
      await tester.pumpAndSettle();
      expect(commands.calls, ['light:1:true', 'light:1:false']);
      expect(asked('check-plate'), 0);
    });

    testWidgets('is taken over by a visit that follows before it is lit', (
      tester,
    ) async {
      server.photo(0, 'PEI');
      final gate = commands.gate = Completer<void>();
      await pump(tester, status: _status(light: false), settled: false);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      commands.gate = null;
      gate.complete();
      await tester.pump(PlateCheckScreen.lightSettles);
      await tester.pumpAndSettle();
      expect(commands.calls, ['light:1:true']);
      expect(asked('check-plate'), 1);

      await leave(tester);
      expect(commands.calls, ['light:1:true', 'light:1:false']);
    });

    testWidgets('goes out after a second visit that never touched it', (
      tester,
    ) async {
      server.photo(0, 'PEI');
      final gate = commands.gate = Completer<void>();
      await pump(tester, status: _status(light: false), settled: false);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      // In and out again before it does anything.
      await tester.tap(find.text('open'));
      await tester.pump(Duration.zero, EnginePhase.build);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      commands.gate = null;
      gate.complete();
      await tester.pump(PlateCheckScreen.lightSettles);
      await tester.pumpAndSettle();
      expect(commands.calls, ['light:1:true', 'light:1:false']);
    });

    testWidgets('is lit again for a visit that follows at once', (
      tester,
    ) async {
      server.photo(0, 'PEI');
      await pump(tester, status: _status(light: false));
      statuses.report({1: _status()});
      await leave(tester);
      // The printer has not said yet that it is dark again.
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(commands.calls, ['light:1:true', 'light:1:false', 'light:1:true']);
      await leave(tester);
      await tester.pump(const Duration(seconds: 10));
    });

    testWidgets('left while it is being lit, it does not wait for the camera', (
      tester,
    ) async {
      final gate = commands.gate = Completer<void>();
      await pump(tester, status: _status(light: false), settled: false);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      commands.gate = null;
      gate.complete();
      // The test fails on a timer still running at its end.
      await tester.pump();
      await tester.pump();
      expect(commands.calls, ['light:1:true', 'light:1:false']);
    });

    testWidgets('left before its turn, it is not lit for a visit that may not '
        'light it', (tester) async {
      server.photo(0, 'PEI');
      await pump(tester, status: _status(light: false));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(PlateCheckScreen)),
      );
      Future<void> back() async {
        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      Future<void> open() async {
        await tester.tap(find.text('open'));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      final gate = commands.gate = Completer<void>();
      await back();
      await open();
      await back();
      container
          .read(controlsProvider.notifier)
          .noteRefused(ControlPermission.control);
      await open();
      commands.gate = null;
      gate.complete();
      await tester.pumpAndSettle();
      expect(commands.calls, ['light:1:true', 'light:1:false']);
      await leave(tester);
      expect(commands.calls, ['light:1:true', 'light:1:false']);
    });

    testWidgets('waiting its turn, it is not lit on the server the app moved '
        'to', (tester) async {
      server.photo(0, 'PEI');
      await pump(tester, status: _status(light: false));
      final gate = commands.gate = Completer<void>();
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(commands.calls, ['light:1:true', 'light:1:false']);
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(PlateCheckScreen)),
      );
      (container.read(serverProfileProvider.notifier) as SwitchableProfile)
          .moveTo('http://b.lan');
      commands.gate = null;
      gate.complete();
      // Its picture of the old printer keeps loading: no pumpAndSettle.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(commands.calls, ['light:1:true', 'light:1:false']);
    });

    testWidgets('of another server\'s printer 1 is left alone', (tester) async {
      server.photo(0, 'PEI');
      await pump(tester, status: _status(light: false));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(PlateCheckScreen)),
      );
      (container.read(serverProfileProvider.notifier) as SwitchableProfile)
          .moveTo('http://b.lan');
      await tester.pumpAndSettle();
      await leave(tester);
      expect(commands.calls, ['light:1:true']);
    });

    testWidgets('that was on, is unknown or is not ours to touch stays', (
      tester,
    ) async {
      server.photo(0, 'PEI');
      for (final (light, mayControl) in [
        (true, true),
        (null, true),
        (false, false),
      ]) {
        await pump(
          tester,
          status: _status(light: light),
          mayControl: mayControl,
        );
        await leave(tester);
        expect(commands.calls, isEmpty, reason: '$light, $mayControl');
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
  });

  for (final scale in testTextScales) {
    testWidgets('fits a 360 dp phone at text $scale', (tester) async {
      server
        ..camera = 'birdseye'
        ..empty = false
        ..photo(0, 'Bardzo długa nazwa płyty z fakturą', camera: 'birdseye')
        ..photo(1, '', camera: 'chamber');
      await pump(
        tester,
        scale: scale,
        size: const Size(360, 3000),
        status: _status(two: true, active: LiveviewCamera.birdseye),
      );
      expect(find.text(pl.plateCheckNotEmpty), findsOneWidget);
      await tap(tester, _editArea);
      expect(find.byType(PlateAreaScreen), findsOneWidget);
    });
  }

  test('the picture of the fake server decodes', () {
    expect(base64.decode(_pixel), isNotEmpty);
  });
}

Finder byLogIdStartingSlider(String side) => find.descendant(
  of: byLogId('plate_check.area_$side'),
  matching: find.byType(Slider),
);
