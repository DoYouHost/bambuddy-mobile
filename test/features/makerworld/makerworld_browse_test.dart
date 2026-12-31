import 'dart:async';
import 'dart:convert';

import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:bambuddy_mobile/core/models/makerworld.dart';
import 'package:bambuddy_mobile/core/models/manyfold.dart';
import 'package:bambuddy_mobile/data/makerworld_repository.dart';
import 'package:bambuddy_mobile/features/makerworld/makerworld_browser.dart';
import 'package:bambuddy_mobile/features/manyfold/manyfold_providers.dart';
import 'package:bambuddy_mobile/features/model_sources/model_sources_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

const _page = 'https://makerworld.com/en/models/961340-fabric#profileId-12';

// Long, and different only at the end, as the profiles of one model often are.
const _longName =
    'Updated V.1.1 5 Colours AMS (0.16mm lyr, 2 wlls, 8% infill) for A1 mini';

class _Browser extends MakerWorldBrowser {
  _Browser({this.opens = true});

  final bool opens;
  final buttons = <String>[];
  final pending = Completer<void>();

  @override
  Future<bool> open({
    required String button,
    required Color accent,
    required Color onAccent,
    required Color bar,
  }) async {
    buttons.add(button);
    await pending.future;
    return opens;
  }
}

/// Answers each address when the test says so.
class _Repository implements MakerWorldRepository {
  final asked = <String>[];
  final imports = <(int, int?)>[];
  final answers = <Completer<MakerWorldResolvedModel>>[];

  /// What an address resolves to at once; null leaves it to [answers].
  MakerWorldResolvedModel? Function(String url) at = (_) => _model();

  @override
  Future<MakerWorldResolvedModel> resolve(String url) {
    asked.add(url);
    final now = at(url);
    if (now != null) return Future.value(now);
    answers.add(Completer<MakerWorldResolvedModel>());
    return answers.last.future;
  }

  @override
  Future<MakerWorldImportResponse> import({
    required int modelId,
    int? profileId,
    int? folderId,
  }) async {
    imports.add((modelId, profileId));
    return const MakerWorldImportResponse(libraryFileId: 3, filename: 'a.3mf');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

MakerWorldResolvedModel _model({
  int? picked = 12,
  int plates = 3,
  String title = 'Fabric',
}) => MakerWorldResolvedModel(
  modelId: 961340,
  profileId: picked,
  design: MakerWorldDesign(title: title),
  instances: [
    for (var i = 1; i <= plates; i++)
      MakerWorldInstance(
        instanceId: 10 + i,
        profileId: 9000 + i,
        name: i == 2 ? _longName : 'Profile $i',
      ),
  ],
);

void main() {
  group('makerWorldModelUrl', () {
    test('takes a model page as the browser gives it', () {
      for (final url in [
        _page,
        'https://makerworld.com/models/1',
        'https://www.makerworld.com/pl/models/1400373-slug?from=search',
        'https://MakerWorld.com/en/models/1400373',
      ]) {
        expect(makerWorldModelUrl(url), url);
      }
    });

    test('refuses a page that is not a model, and nothing at all', () {
      for (final url in [
        '',
        'https://makerworld.com/',
        'https://makerworld.com/en/search/models?keyword=cat',
        'https://makerworld.com/en/models/',
        'https://makerworld.com/en?next=/models/1',
      ]) {
        expect(makerWorldModelUrl(url), isNull, reason: url);
      }
    });

    test('refuses other hosts, other schemes and what is not an address', () {
      for (final url in [
        'http://makerworld.com/models/1',
        'https://makerworld.com.evil.net/models/1',
        'https://notmakerworld.com/models/1',
        'https://evil.net/makerworld.com/models/1',
        'https://makerworld.com@evil.net/models/1',
        'javascript:alert(1)//makerworld.com/models/1',
        'bambuddy://widget?action=scan',
        'makerworld.com/models/1',
        'https://[::1',
      ]) {
        expect(makerWorldModelUrl(url), isNull, reason: url);
      }
    });
  });

  group('makerWorldModelUrlIn', () {
    test('takes the link out of a bare or worded share', () {
      for (final text in [
        _page,
        'Satisfying Fabric $_page',
        'Satisfying Fabric\n$_page\nshared from MakerWorld',
        'Look: $_page.',
        'a model ($_page)',
        '"$_page"!',
      ]) {
        expect(makerWorldModelUrlIn(text), _page, reason: text);
      }
    });

    test('passes over links that are not a model page', () {
      expect(
        makerWorldModelUrlIn(
          'https://youtu.be/x https://makerworld.com/ $_page',
        ),
        _page,
      );
    });

    test('keeps the query and takes an upper-case scheme', () {
      const query =
          'HTTPS://makerworld.com/en/models/1?from=search#profileId-2';
      expect(makerWorldModelUrlIn(query), query);
    });

    test('finds nothing where there is no model link', () {
      for (final text in [
        '',
        '   \n ',
        'Satisfying Fabric',
        'https://',
        'http://makerworld.com/models/1',
        'makerworld.com/models/1',
        'https://evil.net/?u=https://makerworld.com/models/1',
        'https://makerworld.com.evil.net/models/1',
        // The page "Open in Bambu Handy" goes through.
        'https://makerworld.com/en/open-app?toPath=%2Fdesign%2Fmodel%2Fdetail%3Fdesign_id%3D1',
        'https://' * 5000,
      ]) {
        expect(makerWorldModelUrlIn(text), isNull);
      }
    });
  });

  group('the channel', () {
    const channel = MethodChannel(
      'page.codeberg.morganmlgman.bambuddy/makerworld_browser',
    );
    TestWidgetsFlutterBinding.ensureInitialized();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    String? waiting;

    setUp(() {
      calls.clear();
      waiting = null;
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'open') return true;
        final page = waiting;
        waiting = null;
        return page;
      });
    });
    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    Future<void> fromNative() => messenger.handlePlatformMessage(
      channel.name,
      const StandardMethodCodec().encodeMethodCall(const MethodCall('picked')),
      null,
    );

    test('open sends the label and the colours as ARGB', () async {
      expect(
        await const MakerWorldBrowser().open(
          button: 'Import to Bambuddy',
          accent: const Color(0xFF5FE08A),
          onAccent: const Color(0xFF0A0C08),
          bar: const Color(0xFF10130E),
        ),
        isTrue,
      );
      expect(calls.single.arguments, {
        'button': 'Import to Bambuddy',
        'accent': 0xFF5FE08A,
        'onAccent': 0xFF0A0C08,
        'bar': 0xFF10130E,
      });
    });

    test('a page tapped before anyone listened is handed over', () async {
      waiting = _page;
      final heard = <String>[];
      const MakerWorldBrowser().listen(heard.add);
      addTearDown(const MakerWorldBrowser().stopListening);
      await pumpEventQueue();
      expect(heard, [_page]);
    });

    test('and so is each later one, once', () async {
      final heard = <String>[];
      const MakerWorldBrowser().listen(heard.add);
      addTearDown(const MakerWorldBrowser().stopListening);
      await pumpEventQueue();
      expect(heard, isEmpty, reason: 'nothing was waiting');

      waiting = _page;
      await fromNative();
      await fromNative();
      await pumpEventQueue();
      expect(heard, [_page]);
    });

    group('open', () {
      late DiagnosticRecorder recorder;

      setUp(() {
        SharedPreferences.setMockInitialValues({});
        recorder = testRecorder();
      });
      tearDown(() => recorder.discard());

      /// What [open] answered, and what it left in the bug-report log.
      Future<(bool, List<Map<String, Object?>>)> open() async {
        await recorder.start();
        final opened = await const MakerWorldBrowser().open(
          button: 'x',
          accent: Colors.green,
          onAccent: Colors.black,
          bar: Colors.black,
        );
        final rows = [
          for (final line in const LineSplitter().convert(
            await recorder.stop(),
          ))
            if (jsonDecode(line) case final Map<String, Object?> row
                when row['evt'] == 'makerworld_browser')
              row,
        ];
        return (opened, rows);
      }

      void answers(Object? Function() answer) =>
          messenger.setMockMethodCallHandler(channel, (_) async => answer());

      test('a tab that opened leaves no record', () async {
        final (opened, rows) = await open();
        expect(opened, isTrue);
        expect(rows, isEmpty);
      });

      test('a phone with no browser is recorded as such', () async {
        answers(() => false);
        final (opened, rows) = await open();
        expect(opened, isFalse);
        expect(rows.single['reason'], 'no_browser');
      });

      test('a host without the channel is recorded as such', () async {
        messenger.setMockMethodCallHandler(channel, null);
        final (opened, rows) = await open();
        expect(opened, isFalse);
        expect(rows.single['reason'], 'no_channel');
      });

      test('what Android threw is recorded with its text', () async {
        answers(
          () => throw PlatformException(
            code: 'error',
            message: 'java.lang.SecurityException: Permission Denial',
          ),
        );
        final (opened, rows) = await open();
        expect(opened, isFalse);
        expect(rows.single['reason'], 'error');
        expect(rows.single['message'], contains('Permission Denial'));
      });
    });
  });

  group('Model Sources', () {
    late _Repository repository;
    late _Browser browser;
    late ProviderContainer container;

    Future<void> pump(
      WidgetTester tester, {
      double scale = 1.0,
      bool opens = true,
      Future<ManyfoldStatus?>? manyfold,
    }) async {
      repository = _Repository();
      browser = _Browser(opens: opens);
      await pumpPhone(
        tester,
        Consumer(
          builder: (context, ref, _) {
            container = ProviderScope.containerOf(context);
            return const ModelSourcesScreen();
          },
        ),
        overrides: [
          fakeServerProfileOverride(),
          makerworldRepositoryProvider.overrideWithValue(repository),
          makerWorldBrowserProvider.overrideWithValue(browser),
          makerworldStatusProvider.overrideWith(
            (ref) async =>
                const MakerWorldStatus(hasCloudToken: true, canDownload: true),
          ),
          makerworldRecentImportsProvider.overrideWith((ref) async => const []),
          if (manyfold != null)
            manyfoldStatusProvider.overrideWith((ref) => manyfold),
        ],
        builder: textScaled(scale),
      );
      await tester.pumpAndSettle();
    }

    Future<void> pick(WidgetTester tester, String address) async {
      container.read(makerWorldPickedProvider.notifier).picked(address);
      await tester.pumpAndSettle();
    }

    final browse = byLogId('makerworld.browse');
    final toggle = byLogId('makerworld.toggle_plates');
    final importButton = byLogId('makerworld.import_plate');

    testWidgets('a second tap while the browser opens is ignored', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(browse);
      await tester.tap(browse);
      browser.pending.complete();
      await tester.pumpAndSettle();

      expect(browser.buttons, [pl.mwImportToBambuddy]);
      expect(find.text(pl.linkOpenFailed), findsNothing);

      await tester.tap(browse);
      await tester.pumpAndSettle();
      expect(browser.buttons, hasLength(2));
    });

    testWidgets('a phone that cannot open a browser says so', (tester) async {
      await pump(tester, opens: false);
      await tester.tap(browse);
      browser.pending.complete();
      await tester.pumpAndSettle();

      expect(find.text(pl.linkOpenFailed), findsOneWidget);
    });

    testWidgets('a picked page shows its profile and imports that one', (
      tester,
    ) async {
      await pump(tester);
      await pick(tester, _page);

      expect(repository.asked, [_page]);
      expect(container.read(makerWorldPickedProvider), isNull);
      expect(find.text(pl.mwSelectedOnMakerworld), findsOneWidget);
      expect(find.text(_longName), findsOneWidget);
      expect(find.text('Profile 1'), findsNothing);
      expect(repository.imports, isEmpty, reason: 'the user confirms it');

      await tester.ensureVisible(importButton);
      await tester.pumpAndSettle();
      await tester.tap(importButton);
      await tester.pumpAndSettle();

      expect(repository.imports, [(961340, 9002)]);
      expect(find.text(pl.mwInLibrary), findsOneWidget);
    });

    // Cut from a live `/makerworld/resolve` answer. The address says 2084466,
    // which is the instance's `id`; its `profileId`, the one import wants, is
    // another number altogether.
    testWidgets('the address names an instance by id, import by profileId', (
      tester,
    ) async {
      await pump(tester);
      repository.at = (_) => MakerWorldResolvedModel.fromJson(const {
        'model_id': 961340,
        'profile_id': 2084466,
        'design': {'title': 'Satisfying Fabric'},
        'instances': [
          {
            'id': 1176658,
            'profileId': 241055474,
            'title': 'Smaller Test Version',
          },
          {
            'id': 2084466,
            'profileId': 458009715,
            'title': 'Medium Size (100mm)',
          },
        ],
      });
      await pick(tester, _page);

      expect(find.text(pl.mwSelectedOnMakerworld), findsOneWidget);
      expect(find.text('Medium Size (100mm)'), findsOneWidget);
      expect(find.text('Smaller Test Version'), findsNothing);

      await tester.ensureVisible(importButton);
      await tester.pumpAndSettle();
      await tester.tap(importButton);
      await tester.pumpAndSettle();
      expect(repository.imports, [(961340, 458009715)]);
    });

    testWidgets('the other profiles wait behind the toggle', (tester) async {
      await pump(tester);
      await pick(tester, _page);

      expect(find.text(pl.mwShowAllPlates(3)), findsOneWidget);
      await tester.ensureVisible(toggle);
      await tester.pumpAndSettle();
      await tester.tap(toggle);
      await tester.pumpAndSettle();

      expect(find.text('Profile 1'), findsOneWidget);
      expect(find.text('Profile 3'), findsOneWidget);
      expect(find.text(_longName), findsOneWidget, reason: 'listed once');
    });

    testWidgets('a model with one profile has nothing to unfold', (
      tester,
    ) async {
      await pump(tester);
      repository.at = (_) => _model(picked: 11, plates: 1);
      await pick(tester, _page);

      expect(find.text(pl.mwSelectedOnMakerworld), findsOneWidget);
      expect(toggle, findsNothing);
    });

    for (final picked in [null, 99]) {
      testWidgets('profile $picked, not on the list, leaves the plain list', (
        tester,
      ) async {
        await pump(tester);
        repository.at = (_) => _model(picked: picked);
        await pick(tester, _page);

        expect(find.text(pl.mwSelectedOnMakerworld), findsNothing);
        expect(find.text('Profile 1'), findsOneWidget);
        expect(importButton, findsNWidgets(3));
        expect(toggle, findsNothing);
      });
    }

    testWidgets('a page that is not a model asks for one and sends nothing', (
      tester,
    ) async {
      await pump(tester);
      await pick(tester, 'https://makerworld.com/en');

      expect(find.text(pl.mwNotAModel), findsOneWidget);
      expect(repository.asked, isEmpty);
    });

    testWidgets('a worded share fills the field with the link alone', (
      tester,
    ) async {
      await pump(tester);
      await pick(tester, 'Satisfying Fabric\n$_page');

      expect(find.widgetWithText(TextField, _page), findsOneWidget);
      expect(repository.asked, [_page]);
      expect(repository.imports, isEmpty, reason: 'the user confirms it');
    });

    testWidgets('a share with the Manyfold tab in front brings MakerWorld up', (
      tester,
    ) async {
      await pump(
        tester,
        manyfold: Future.value(const ManyfoldStatus(configured: true)),
      );
      await tester.tap(byLogId('model_sources.tab_manyfold'));
      await tester.pumpAndSettle();
      expect(byLogId('makerworld.browse'), findsNothing);

      await pick(tester, _page);

      expect(find.text(pl.mwSelectedOnMakerworld), findsOneWidget);
      expect(container.read(makerWorldPickedProvider), isNull);
    });

    // After a restart the tab takes the page before the Manyfold status is in,
    // and that status turns the screen into two tabs.
    testWidgets('the address stays when the Manyfold tab arrives', (
      tester,
    ) async {
      final manyfold = Completer<ManyfoldStatus?>();
      await pump(tester, manyfold: manyfold.future);
      await pick(tester, _page);

      manyfold.complete(const ManyfoldStatus(configured: true));
      await tester.pumpAndSettle();

      expect(byLogId('model_sources.tab_manyfold'), findsOneWidget);
      expect(find.widgetWithText(TextField, _page), findsOneWidget);
      expect(find.text(pl.mwSelectedOnMakerworld), findsOneWidget);
    });

    testWidgets('a late answer does not replace a newer page', (tester) async {
      await pump(tester);
      repository.at = (_) => null;
      container.read(makerWorldPickedProvider.notifier).picked(_page);
      await tester.pump();
      await tester.pump();
      container
          .read(makerWorldPickedProvider.notifier)
          .picked('https://makerworld.com/models/2');
      await tester.pump();
      await tester.pump();
      expect(repository.answers, hasLength(2));

      repository.answers[1].complete(_model(title: 'Newer'));
      repository.answers[0].complete(_model(title: 'Older'));
      await tester.pumpAndSettle();

      expect(find.text('Newer'), findsOneWidget);
      expect(find.text('Older'), findsNothing);
    });

    for (final scale in testTextScales) {
      testWidgets('browse and the picked profile fit at text scale $scale', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(360 * 3, 640 * 3);
        tester.view.devicePixelRatio = 3;
        addTearDown(tester.view.reset);
        await pump(tester, scale: scale);
        await pick(tester, _page);

        await tester.ensureVisible(importButton);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(toggle);
        await tester.pumpAndSettle();
        await tester.tap(toggle);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('showModelSources', () {
    Future<GoRouter> pump(WidgetTester tester) async {
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const Text('home')),
          GoRoute(path: '/setup', builder: (_, _) => const Text('setup')),
          GoRoute(
            path: '/model-sources',
            builder: (_, _) => const Text('sources'),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      return router;
    }

    testWidgets('opens the screen over the one on show, once', (tester) async {
      final router = await pump(tester);
      showModelSources(router);
      await tester.pumpAndSettle();
      showModelSources(router);
      await tester.pumpAndSettle();
      expect(find.text('sources'), findsOneWidget);

      // One entry: a single back is home again.
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('home'), findsOneWidget);
      expect(router.canPop(), isFalse);
    });

    testWidgets('but not over the sign-in', (tester) async {
      final router = await pump(tester);
      router.go('/setup');
      await tester.pumpAndSettle();
      showModelSources(router);
      await tester.pumpAndSettle();
      expect(find.text('setup'), findsOneWidget);
    });
  });
}
