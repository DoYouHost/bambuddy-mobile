import 'dart:async';
import 'dart:convert';

import 'package:app_news_core/app_news_core.dart';
import 'package:bambuddy_mobile/core/app_context.dart';
import 'package:bambuddy_mobile/core/demo/demo_news.dart';
import 'package:bambuddy_mobile/core/news/news_config.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/features/news/news_providers.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';
import 'news_harness.dart';

void main() {
  late SharedPreferences prefs;
  late HybridSigningKey key;
  late MemoryNewsStateStore store;
  late List<Uri> requests;
  late int clientsBuilt;
  late Map<String, Object?> hostFeed;

  final noon = Clock.fixed(DateTime.utc(2026, 12, 9, 12));

  setUpAll(() => key = HybridSigningKey.generate());

  Map<String, Object?> signed(int serial, List<Map<String, Object?>> posts) =>
      key.sign({...payload(posts), 'serial': serial});

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    requests = [];
    clientsBuilt = 0;
    hostFeed = {};
    store = MemoryNewsStateStore();
  });

  /// The host answers with [hostFeed] when it has one, with 404 otherwise.
  NewsClient makeClient() => NewsClient(
    appId: newsAppId,
    keys: [key.publicKey],
    bases: [Uri.parse('https://news.test')],
    transport: (uri, {etag, required maxBytes, onProgress, cancel}) async {
      requests.add(uri);
      return hostFeed.isEmpty
          ? const FeedResponse(404)
          : FeedResponse(200, body: utf8.encode(jsonEncode(hostFeed)));
    },
    store: store,
    now: () => clock.now(),
  );

  ProviderContainer container({
    String version = '1.0.0',
    Future<String>? pendingVersion,
    Future<NewsClient>? pendingClient,
    ServerProfile? profile,
  }) {
    final c = ProviderContainer(
      retry: neverRetry,
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        serverProfileOverride(profile),
        newsClientProvider.overrideWith((ref) async {
          clientsBuilt++;
          return pendingClient ?? makeClient();
        }),
        appVersionProvider.overrideWith(
          (ref) => pendingVersion ?? Future.value(version),
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  /// A feed already on disk, last checked long enough ago to be checked again.
  void storeFeed(int serial, List<Map<String, Object?>> posts) {
    store.state = NewsState(
      serial: serial,
      feedText: jsonEncode(signed(serial, posts)),
      checkedAt: DateTime.utc(2026, 12, 9, 9),
    );
  }

  /// The feed and the version it is judged against, both known.
  Future<void> ready(ProviderContainer c) async {
    await c.read(newsFeedProvider.future);
    await c.read(appVersionProvider.future);
  }

  Future<void> later([int ms = 50]) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  group('the feed', () {
    test('off: nothing, and the host is never reached', () async {
      await withClock(noon, () async {
        await prefs.setBool('news_enabled', false);
        storeFeed(3, [postJson('a')]);
        final c = container();
        expect(await c.read(newsFeedProvider.future), isNull);
        await later();
        expect(clientsBuilt, 0, reason: 'not even a client is made');
        expect(requests, isEmpty);
      });
    });

    test('on: the stored feed first, then the host is asked', () async {
      await withClock(noon, () async {
        storeFeed(3, [postJson('a', title: 'Stored')]);
        final c = container();
        c.listen(newsFeedProvider, (_, _) {});
        final feed = await c.read(newsFeedProvider.future);
        expect(feed!.posts.single.id, 'a');
        expect(requests, isEmpty, reason: 'the stored feed needs no network');
        await later();
        expect(requests.single.path, '/$newsAppId/feed.json');
      });
    });

    test('a newer feed from the host replaces the stored one', () async {
      await withClock(noon, () async {
        storeFeed(3, [postJson('a')]);
        hostFeed = signed(4, [postJson('a'), postJson('b')]);
        final c = container();
        c.listen(newsFeedProvider, (_, _) {});
        await c.read(newsFeedProvider.future);
        await later();
        expect(c.read(newsFeedProvider).value!.posts.map((p) => p.id).toSet(), {
          'a',
          'b',
        });
      });
    });

    test('a host that has nothing leaves the stored feed on screen', () async {
      await withClock(noon, () async {
        storeFeed(3, [postJson('a')]);
        final c = container();
        c.listen(newsFeedProvider, (_, _) {});
        await c.read(newsFeedProvider.future);
        await later();
        expect(requests, isNotEmpty);
        expect(c.read(newsFeedProvider).value!.posts.single.id, 'a');
      });
    });

    test('a feed signed by another key is not shown', () async {
      await withClock(noon, () async {
        final other = HybridSigningKey.generate();
        store.state = NewsState(
          serial: 9,
          feedText: jsonEncode(
            other.sign({
              ...payload([postJson('evil')]),
              'serial': 9,
            }),
          ),
        );
        final c = container();
        expect(await c.read(newsFeedProvider.future), isNull);
      });
    });

    test('a pull goes past the interval, a plain refresh does not', () async {
      await withClock(noon, () async {
        storeFeed(3, [postJson('a')]);
        // The host answers with the feed already held: a check that succeeded,
        // which is what starts the interval.
        hostFeed = signed(3, [postJson('a')]);
        final c = container();
        c.listen(newsFeedProvider, (_, _) {});
        await c.read(newsFeedProvider.future);
        await later();
        final afterStart = requests.length;
        await c.read(newsFeedProvider.notifier).refresh();
        expect(requests.length, afterStart, reason: 'asked a moment ago');
        await c.read(newsFeedProvider.notifier).refresh(force: true);
        expect(requests.length, afterStart + 1);
      });
    });

    test('off drops the posts, and on brings them back', () async {
      await withClock(noon, () async {
        storeFeed(3, [postJson('a')]);
        final c = container();
        c.listen(newsFeedProvider, (_, _) {});
        expect((await c.read(newsFeedProvider.future))!.posts, hasLength(1));
        await c.read(newsEnabledProvider.notifier).set(false);
        expect(await c.read(newsFeedProvider.future), isNull);
        expect(c.read(newsPostsProvider), isEmpty);
        await c.read(newsEnabledProvider.notifier).set(true);
        expect((await c.read(newsFeedProvider.future))!.posts, hasLength(1));
      });
    });

    test('off: even a forced refresh asks nobody', () async {
      await withClock(noon, () async {
        storeFeed(3, [postJson('a')]);
        hostFeed = signed(4, [postJson('a'), postJson('b')]);
        final c = container();
        c.listen(newsFeedProvider, (_, _) {});
        await c.read(newsFeedProvider.future);
        await later();
        await c.read(newsEnabledProvider.notifier).set(false);
        requests.clear();
        await c.read(newsFeedProvider.notifier).refresh(force: true);
        expect(requests, isEmpty);
      });
    });

    test('a feed another isolate stored is shown by a check that is too soon, '
        'and nobody is asked', () async {
      await withClock(noon, () async {
        storeFeed(3, [postJson('a')]);
        final c = container();
        c.listen(newsFeedProvider, (_, _) {});
        await c.read(newsFeedProvider.future);
        await later();

        // The service's hourly check: its own client over the same file.
        hostFeed = signed(4, [postJson('a'), postJson('b')]);
        await makeClient().refresh();
        expect(c.read(newsFeedProvider).value!.serial, 3);

        hostFeed = {};
        requests.clear();
        await c.read(newsFeedProvider.notifier).refresh();
        expect(c.read(newsFeedProvider).value!.serial, 4);
        expect(requests, isEmpty, reason: 'the file says it was just checked');
      });
    });

    test(
      'turned off while the client is still being made: nobody is asked',
      () async {
        await withClock(noon, () async {
          storeFeed(3, [postJson('a')]);
          hostFeed = signed(4, [postJson('b')]);
          final gate = Completer<NewsClient>();
          final c = container(pendingClient: gate.future);
          c.listen(newsFeedProvider, (_, _) {});
          final asking = c.read(newsFeedProvider.notifier).refresh(force: true);
          await c.read(newsEnabledProvider.notifier).set(false);
          gate.complete(makeClient());
          await asking;
          await later();
          expect(requests, isEmpty);
          expect(await c.read(newsFeedProvider.future), isNull);
        });
      },
    );

    test('the container goes while the stored feed is read: nothing is left '
        'behind to ask later', () async {
      await withClock(noon, () async {
        storeFeed(3, [postJson('a')]);
        hostFeed = signed(4, [postJson('b')]);
        final gate = Completer<NewsClient>();
        final c = container(pendingClient: gate.future);
        c.listen(newsFeedProvider, (_, _) {});
        await later();
        c.dispose();
        gate.complete(makeClient());
        await later(100);
        expect(requests, isEmpty);
      });
    });

    test('the demo has its own posts and asks nobody', () async {
      await withClock(noon, () async {
        final c = container(
          profile: const ServerProfile(
            baseUrl: DemoConfig.baseUrl,
            authMode: AuthMode.none,
          ),
        );
        final feed = await c.read(newsFeedProvider.future);
        expect(
          feed!.posts.map((p) => p.id),
          containsAll(['demo-video', 'demo-picture', 'demo-text', 'demo-old']),
        );
        await later();
        expect(requests, isEmpty);
        expect(clientsBuilt, 0, reason: 'the demo client serves its files');
      });
    });
  });

  group('which posts', () {
    test(
      'by version, by the window, by a version that cannot be read',
      () async {
        await withClock(noon, () async {
          storeFeed(1, [
            postJson('all'),
            postJson(
              'two',
              extra: {
                'target': {'min_version': '2.0.0'},
              },
            ),
            postJson(
              'one',
              extra: {
                'target': {'max_version': '1.0.0'},
              },
            ),
            postJson('later', extra: {'not_before': '2026-12-10T00:00:00Z'}),
            postJson('over', extra: {'not_after': '2026-12-01T00:00:00Z'}),
          ]);
          Future<Set<String>> shownAt(String version) async {
            final c = container(version: version);
            await ready(c);
            return c.read(newsPostsProvider).map((p) => p.id).toSet();
          }

          expect(await shownAt('1.0.0'), {'all', 'one', 'over'});
          expect(await shownAt('2.3.4'), {'all', 'two', 'over'});
          expect(await shownAt('dev-build'), {'all', 'one', 'over'});
        });
      },
    );

    test(
      'none before the version is known, so none shows to the wrong readers',
      () async {
        await withClock(noon, () async {
          storeFeed(1, [
            postJson('all'),
            postJson(
              'old',
              extra: {
                'target': {'max_version': '0.9.0'},
              },
            ),
          ]);
          final never = Completer<String>();
          final c = container(pendingVersion: never.future);
          await c.read(newsFeedProvider.future);
          expect(c.read(newsPostsProvider), isEmpty);
          never.complete('1.0.0');
          await c.read(appVersionProvider.future);
          expect(c.read(newsPostsProvider).map((p) => p.id), ['all']);
        });
      },
    );
  });

  group('read and unread', () {
    test(
      'opening reads a post, saves it, and keeps only what the feed has',
      () async {
        await withClock(noon, () async {
          storeFeed(1, [postJson('a'), postJson('b')]);
          final c = container();
          await ready(c);
          expect(c.read(newsUnreadCountProvider), 2);
          await c.read(newsReadProvider.notifier).markRead(['a', 'long-gone']);
          expect(c.read(newsReadProvider), {'a'});
          expect(prefs.getStringList('news_read_ids'), ['a']);
          expect(c.read(newsUnreadCountProvider), 1);
        });
      },
    );

    test('what was read in an earlier run is still read', () async {
      await withClock(noon, () async {
        await prefs.setStringList('news_read_ids', ['a']);
        storeFeed(1, [postJson('a'), postJson('b')]);
        final c = container();
        await ready(c);
        expect(c.read(newsUnreadCountProvider), 1);
      });
    });

    test(
      'the demo neither reads nor wipes what was read on a real feed',
      () async {
        await withClock(noon, () async {
          await prefs.setStringList('news_read_ids', ['real-1', 'real-2']);
          final c = container(
            profile: const ServerProfile(
              baseUrl: DemoConfig.baseUrl,
              authMode: AuthMode.none,
            ),
          );
          await ready(c);
          expect(c.read(newsReadProvider), isEmpty);
          await c.read(newsReadProvider.notifier).markRead(['demo-video']);
          expect(c.read(newsReadProvider), {'demo-video'});
          expect(prefs.getStringList('news_read_ids'), ['real-1', 'real-2']);
        });
      },
    );

    test(
      'a post that ends overnight stops counting without a newer feed',
      () async {
        final noonNow = noon;
        late ProviderContainer c;
        await withClock(noonNow, () async {
          storeFeed(1, [
            postJson('ends', extra: {'not_after': '2026-12-10T00:00:00Z'}),
            postJson('stays'),
          ]);
          c = container();
          c.listen(newsUnreadCountProvider, (_, _) {});
          await ready(c);
          expect(c.read(newsUnreadCountProvider), 2);
        });
        final nextMorning = Clock.fixed(DateTime.utc(2026, 12, 10, 10));
        await withClock(nextMorning, () async {
          // The host has nothing newer, as it still has the same feed.
          await c.read(newsFeedProvider.notifier).refresh(force: true);
          expect(c.read(newsUnreadCountProvider), 1);
        });
      },
    );

    test('a post that is history is never counted as unread', () async {
      await withClock(noon, () async {
        storeFeed(1, [
          postJson('old', extra: {'not_after': '2026-12-01T00:00:00Z'}),
          postJson('flagged', extra: {'archived': true}),
          postJson('live'),
        ]);
        final c = container();
        await ready(c);
        expect(c.read(newsUnreadCountProvider), 1);
      });
    });
  });

  group('the demo\'s posts', () {
    test('every file of every post is the one its digest names', () async {
      final feed = NewsFeed.fromPayload(demoNewsPayload());
      final client = demoNewsClient();
      expect(feed.posts, hasLength(4));
      for (final post in feed.posts) {
        for (final text in post.texts.values) {
          expect(
            await client.fetchFile(post, text.body),
            isNotEmpty,
            reason: post.id,
          );
        }
        for (final f in [?post.cover?.file, ...post.assets]) {
          expect(
            await client.fetchFile(post, f),
            hasLength(f.size),
            reason: f.path,
          );
        }
      }
    });

    test('one of each kind: a video, a picture, a plain one, and history', () {
      final byId = {
        for (final p in NewsFeed.fromPayload(demoNewsPayload()).posts) p.id: p,
      };
      expect(byId['demo-video']!.cover!.video, isTrue);
      expect(byId['demo-picture']!.cover!.video, isFalse);
      expect(byId['demo-text']!.cover, isNull);
      expect(byId['demo-old']!.isArchived(DateTime.utc(2026, 12, 9)), isTrue);
      expect(byId['demo-picture']!.linkUrl, isNotNull);
    });
  });
}
