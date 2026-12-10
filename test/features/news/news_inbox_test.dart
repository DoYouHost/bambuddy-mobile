import 'dart:typed_data';

import 'package:app_news_core/app_news_core.dart';
import 'package:app_news_ui/app_news_ui.dart';
import 'package:app_update/app_update.dart';
import 'package:bambuddy_mobile/core/news/news_config.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/data/announcements_repository.dart';
import 'package:bambuddy_mobile/features/announcements/announcements_screen.dart';
import 'package:bambuddy_mobile/features/announcements/announcements_widgets.dart';
import 'package:bambuddy_mobile/features/announcements/app_update.dart';
import 'package:bambuddy_mobile/features/news/news_providers.dart';
import 'package:bambuddy_mobile/features/news/news_screens.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:clock/clock.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';
import 'news_harness.dart';

/// The feed the inbox sees, with no host: what the notifier does with the network
/// is for the client's tests, what the inbox does with a feed is for these.
class _FixedNews extends NewsFeedNotifier {
  _FixedNews(this.feed, this.forced);

  final NewsFeed feed;
  final List<bool> forced;

  @override
  Future<NewsFeed?> build() async =>
      ref.watch(newsEnabledProvider) ? feed : null;

  @override
  Future<void> refresh({bool force = false}) async => forced.add(force);
}

class _OfferedUpdate extends AppUpdateNotifier {
  @override
  AppUpdate build() =>
      (play: const PlayUpdateState(PlayUpdatePhase.available, 7), unread: true);
}

final _png = Uint8List.fromList([
  0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1f, 0x15, 0xc4, 0x89, 0x00, 0x00, 0x00,
  0x0d, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9c, 0x63, 0xf8, 0xcf, 0xc0, 0xf0,
  0x1f, 0x00, 0x05, 0x00, 0x01, 0xff, 0x89, 0x99, 0x3d, 0x1d, 0x00, 0x00,
  0x00, 0x00, 0x49, 0x45, 0x4e, 0x44, 0xae, 0x42, 0x60, 0x82,
]);

void main() {
  late SharedPreferences prefs;
  late Dio dio;
  late DioAdapter server;
  late List<bool> forced;
  late NewsClient client;
  late List<String> asked;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    dio = testDio();
    server = mockServer(dio);
    forced = [];
    asked = [];
    client = NewsClient(
      appId: newsAppId,
      keys: const [],
      bases: [Uri.parse('https://news.test')],
      transport: (uri, {etag, required maxBytes, onProgress, cancel}) async {
        asked.add(uri.pathSegments.last);
        return uri.pathSegments.last == 'cover.png'
            ? FeedResponse(200, body: _png)
            : const FeedResponse(404);
      },
      store: MemoryNewsStateStore(),
      now: DateTime.now,
    );
  });

  void serverInbox(List<Map<String, dynamic>> rows) => server.onGet(
    '/api/v1/announcements',
    (s) => s.reply(200, {'visible': true, 'announcements': rows}),
  );

  Map<String, dynamic> serverRow(String id, String published) => {
    'id': id,
    'level': 'info',
    'texts': {
      'en': {'title': 'Server $id', 'body': 'body'},
      'pl': {'title': 'Komunikat $id', 'body': 'treść'},
    },
    'published_at': published,
    'archived': false,
    'read': true,
  };

  List<Override> overrides(NewsFeed feed, {bool update = false}) => [
    sharedPreferencesProvider.overrideWithValue(prefs),
    fakeServerProfileOverride(authMode: AuthMode.jwt),
    announcementsRepositoryProvider.overrideWithValue(
      AnnouncementsRepository(dio),
    ),
    newsFeedProvider.overrideWith(() => _FixedNews(feed, forced)),
    newsClientProvider.overrideWith((ref) async => client),
    appVersionProvider.overrideWith((ref) async => '1.0.0'),
    if (update) appUpdateProvider.overrideWith(_OfferedUpdate.new),
  ];

  NewsFeed feedOf(List<Map<String, Object?>> posts) =>
      NewsFeed.fromPayload(payload(posts));

  final noon = Clock.fixed(DateTime.utc(2026, 12, 9, 12));

  /// The inbox, inside a router so that a tap on a card has somewhere to go.
  Future<GoRouter> open(
    WidgetTester tester,
    NewsFeed feed, {
    double scale = 1,
    bool update = false,
  }) async {
    usePhoneWindow(tester);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const AnnouncementsScreen()),
        GoRoute(
          path: '$newsPostRoute/:id',
          builder: (_, state) =>
              Scaffold(body: Text('post ${state.pathParameters['id']}')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        retry: neverRetry,
        overrides: overrides(feed, update: update),
        child: plRouterApp(router, builder: textScaled(scale)),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  double top(WidgetTester tester, Finder f) => tester.getTopLeft(f.first).dy;

  testWidgets('own posts and the server\'s share one list, newest first', (
    tester,
  ) async {
    await withClock(noon, () async {
      serverInbox([
        serverRow('old', '2026-11-20T10:00:00'),
        serverRow('mid', '2026-12-03T10:00:00'),
      ]);
      await open(
        tester,
        feedOf([
          postJson('a', title: 'Own newest', published: '2026-12-08T10:00:00Z'),
          postJson('b', title: 'Own oldest', published: '2026-11-01T10:00:00Z'),
        ]),
      );
      final order = [
        top(tester, find.text('Own newest')),
        top(tester, find.text('Komunikat mid')),
        top(tester, find.text('Komunikat old')),
        top(tester, find.text('Own oldest')),
      ];
      expect(order, orderedEquals([...order]..sort()));
    });
  });

  testWidgets('the update from Play is first, whatever the dates say', (
    tester,
  ) async {
    await withClock(noon, () async {
      serverInbox([serverRow('s', '2026-12-09T11:00:00')]);
      await open(
        tester,
        feedOf([
          postJson('a', title: 'Own', published: '2026-12-09T11:59:00Z'),
        ]),
        update: true,
      );
      expect(
        top(tester, find.text(pl.announcementsSourceMobile)),
        lessThan(top(tester, find.text('Own'))),
      );
      expect(
        top(tester, find.text(pl.announcementsSourceMobile)),
        lessThan(top(tester, find.text('Komunikat s'))),
      );
    });
  });

  testWidgets(
    'a post with a picture is the card with a thumbnail, one without is not',
    (tester) async {
      await withClock(noon, () async {
        serverInbox([]);
        await open(
          tester,
          feedOf([
            postJson(
              'p',
              title: 'With a picture',
              cover: fileJson('cover.png', _png),
            ),
            postJson('q', title: 'Without', published: '2026-11-30T10:00:00Z'),
          ]),
        );
        expect(find.byType(NewsThumbnail), findsOneWidget);
        expect(asked, ['cover.png'], reason: 'fetched once, and only that one');
        expect(find.text(pl.newsTitle), findsNWidgets(2));
      });
    },
  );

  testWidgets(
    'an unread post says so; opening it reads it and goes to its page',
    (tester) async {
      await withClock(noon, () async {
        serverInbox([]);
        final router = await open(
          tester,
          feedOf([postJson('x', title: 'Hello')]),
        );
        expect(find.text(pl.announcementsNew), findsOneWidget);
        await tester.tap(find.text('Hello'));
        await tester.pumpAndSettle();
        expect(find.text('post x'), findsOneWidget);
        expect(prefs.getStringList('news_read_ids'), ['x']);
        router.pop();
        await tester.pumpAndSettle();
        expect(find.text(pl.announcementsNew), findsNothing);
      });
    },
  );

  testWidgets('mark all as read reads the news too', (tester) async {
    await withClock(noon, () async {
      serverInbox([]);
      await open(
        tester,
        feedOf([
          postJson('x'),
          postJson('y', published: '2026-11-30T10:00:00Z'),
        ]),
      );
      expect(find.text(pl.announcementsNew), findsNWidgets(2));
      await tester.tap(find.byTooltip(pl.announcementsMarkAllRead));
      await tester.pumpAndSettle();
      expect(find.text(pl.announcementsNew), findsNothing);
      expect(prefs.getStringList('news_read_ids'), ['x', 'y']);
    });
  });

  testWidgets('a post past its window is under Earlier and is never unread', (
    tester,
  ) async {
    await withClock(noon, () async {
      serverInbox([]);
      await open(
        tester,
        feedOf([
          postJson(
            'gone',
            title: 'Run its course',
            extra: {'not_after': '2026-12-01T00:00:00Z'},
          ),
        ]),
      );
      expect(find.text('Run its course'), findsNothing);
      expect(find.text(pl.announcementsEarlier(1)), findsOneWidget);
      await tester.tap(find.text(pl.announcementsEarlier(1)));
      await tester.pumpAndSettle();
      expect(find.text('Run its course'), findsOneWidget);
      expect(find.text(pl.announcementsNew), findsNothing);
    });
  });

  testWidgets(
    'the drawer\'s dot and count include the news, and go when it is read',
    (tester) async {
      await withClock(noon, () async {
        serverInbox([]);
        usePhoneWindow(tester);
        final feed = feedOf([postJson('x'), postJson('y')]);
        await tester.pumpWidget(
          ProviderScope(
            retry: neverRetry,
            overrides: overrides(feed),
            child: plApp(
              Scaffold(
                appBar: AppBar(leading: const AnnouncementsDrawerButton()),
                drawer: const Drawer(
                  child: Row(children: [AnnouncementsHeaderButton()]),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        Badge badge() => tester.widgetList<Badge>(find.byType(Badge)).first;
        expect(badge().isLabelVisible, isTrue);
        await tester.tap(find.byType(DrawerButton));
        await tester.pumpAndSettle();
        expect(find.text('2'), findsOneWidget);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(Drawer)),
        );
        await container.read(newsReadProvider.notifier).markRead(['x', 'y']);
        await tester.pumpAndSettle();
        expect(find.text('2'), findsNothing);
      });
    },
  );

  testWidgets(
    'a post that has not started, or is for another version, is not there',
    (tester) async {
      await withClock(noon, () async {
        serverInbox([]);
        await open(
          tester,
          feedOf([
            postJson(
              'soon',
              title: 'Tomorrow',
              extra: {'not_before': '2026-12-10T00:00:00Z'},
            ),
            postJson(
              'v2',
              title: 'For two',
              extra: {
                'target': {'min_version': '2.0.0'},
              },
            ),
            postJson(
              'old',
              title: 'Up to one',
              extra: {
                'target': {'max_version': '1.0.0'},
              },
            ),
          ]),
        );
        expect(find.text('Tomorrow'), findsNothing);
        expect(find.text('For two'), findsNothing);
        expect(find.text('Up to one'), findsOneWidget);
      });
    },
  );

  testWidgets('it shows the posts when the server\'s inbox cannot be read', (
    tester,
  ) async {
    await withClock(noon, () async {
      server.onGet(
        '/api/v1/announcements',
        (s) => s.reply(500, {'detail': 'x'}),
      );
      await open(tester, feedOf([postJson('x', title: 'Still here')]));
      expect(find.text('Still here'), findsOneWidget);
    });
  });

  testWidgets('with nothing from anyone it says there is nothing', (
    tester,
  ) async {
    await withClock(noon, () async {
      serverInbox([]);
      await open(tester, feedOf([]));
      expect(find.text(pl.announcementsEmpty), findsOneWidget);
    });
  });

  group('the switch', () {
    testWidgets('off: no posts, one line, and the way back', (tester) async {
      await withClock(noon, () async {
        await prefs.setBool('news_enabled', false);
        serverInbox([serverRow('s', '2026-12-01T10:00:00')]);
        await open(tester, feedOf([postJson('x', title: 'Hidden')]));
        expect(find.text('Hidden'), findsNothing);
        expect(find.text('Komunikat s'), findsOneWidget);
        expect(find.text(pl.newsOffNote), findsOneWidget);
        await tester.tap(find.text(pl.newsTurnOn));
        await tester.pumpAndSettle();
        expect(find.text(pl.newsOffNote), findsNothing);
        expect(find.text('Hidden'), findsOneWidget);
        expect(prefs.getBool('news_enabled'), isTrue);
      });
    });

    testWidgets('the inbox menu turns it off, and on again', (tester) async {
      await withClock(noon, () async {
        serverInbox([]);
        await open(tester, feedOf([postJson('x', title: 'Visible')]));
        expect(find.text(pl.newsOffNote), findsNothing);
        await tester.tap(find.byType(PopupMenuButton<bool>));
        await tester.pumpAndSettle();
        await tester.tap(find.text(pl.newsTurnOff));
        await tester.pumpAndSettle();
        expect(find.text('Visible'), findsNothing);
        expect(find.text(pl.newsOffNote), findsOneWidget);
        expect(prefs.getBool('news_enabled'), isFalse);
        await tester.tap(find.byType(PopupMenuButton<bool>));
        await tester.pumpAndSettle();
        await tester.tap(find.text(pl.newsTurnOn).last);
        await tester.pumpAndSettle();
        expect(find.text('Visible'), findsOneWidget);
      });
    });

    testWidgets('on by default', (tester) async {
      await withClock(noon, () async {
        serverInbox([]);
        await open(tester, feedOf([postJson('x', title: 'Visible')]));
        expect(find.text('Visible'), findsOneWidget);
        expect(prefs.containsKey('news_enabled'), isFalse);
      });
    });
  });

  testWidgets('pulling the list down asks the host again, forced', (
    tester,
  ) async {
    await withClock(noon, () async {
      serverInbox([]);
      await open(tester, feedOf([postJson('x')]));
      await tester.drag(find.byType(ListView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(forced, contains(true));
    });
  });

  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets(
      'at text $scale nothing overflows, the card keeps its thumbnail',
      (tester) async {
        await withClock(noon, () async {
          serverInbox([serverRow('s', '2026-12-01T10:00:00')]);
          await open(
            tester,
            feedOf([
              postJson(
                'p',
                title: 'A long title of a post that wraps beside its picture',
                level: 'important',
                cover: fileJson('cover.png', _png),
              ),
              postJson('q', title: 'Plain', published: '2026-11-30T10:00:00Z'),
            ]),
            scale: scale,
            update: true,
          );
          expect(tester.takeException(), isNull);
          expect(find.byType(NewsThumbnail), findsOneWidget);
          expect(
            tester.getSize(find.byType(NewsThumbnail)),
            const Size(72, 72),
          );
        });
      },
    );
  }
}
