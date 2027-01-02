import 'dart:async';

import 'package:bambuddy_mobile/core/api/api_exceptions.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/features/camera/camera_picture.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';
import '../common/picture_server.dart';

void main() {
  late String minted;
  late PictureServer client;
  late ValueNotifier<String> version;
  late bool offline;
  late ValueNotifier<int> pictures;

  /// [then] are the tokens minted after the first.
  Future<ProviderContainer> pump(
    WidgetTester tester, {
    int Function(String token)? status,
    List<String>? then,
    Completer<void>? gate,
  }) async {
    client = PictureServer();
    if (status != null) client.status = status;
    var mints = 0;
    debugNetworkImageHttpClientProvider = () => client;
    addTearDown(() => debugNetworkImageHttpClientProvider = null);
    await pumpPhone(
      tester,
      ListenableBuilder(
        listenable: Listenable.merge([version, pictures]),
        builder: (_, _) => Column(
          children: [
            for (var i = 1; i <= pictures.value; i++)
              CameraPicture(
                route: '/api/v1/printers/$i/camera/snapshot',
                version: version.value,
                fallback: const Text('nothing'),
              ),
          ],
        ),
      ),
      overrides: [
        serverProfileProvider.overrideWith(
          () => SwitchableProfile.at('http://a.lan'),
        ),
        cameraTokenProvider.overrideWith((ref) async {
          ref.watch(serverProfileProvider);
          if (mints > 0) await gate?.future;
          if (offline) {
            throw const NetworkException(AppErrorCode.serverUnreachable);
          }
          if (mints++ > 0 && then != null) minted = then.removeAt(0);
          return minted;
        }),
      ],
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(CameraPicture).first),
    );
  }

  setUp(() {
    minted = 'first';
    version = ValueNotifier('1');
    offline = false;
    pictures = ValueNotifier(1);
  });

  testWidgets('a refreshed token does not fetch it again', (tester) async {
    final container = await pump(tester);
    expect(client.tokens, ['first']);

    minted = 'second';
    container.invalidate(cameraTokenProvider);
    await tester.pumpAndSettle();
    expect(client.tokens, ['first']);
    debugNetworkImageHttpClientProvider = null;
  });

  testWidgets('another server never gets the token of the last', (
    tester,
  ) async {
    final gate = Completer<void>();
    final container = await pump(tester, then: ['second'], gate: gate);
    (container.read(serverProfileProvider.notifier) as SwitchableProfile)
        .moveTo('http://b.lan');
    await tester.pumpAndSettle();
    expect(client.hosts, ['a.lan']);
    expect(find.text('nothing'), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();
    expect(client.hosts, ['a.lan', 'b.lan']);
    expect(client.tokens, ['first', 'second']);
    debugNetworkImageHttpClientProvider = null;
  });

  testWidgets('nor when the new server gives none', (tester) async {
    final container = await pump(tester);
    offline = true;
    (container.read(serverProfileProvider.notifier) as SwitchableProfile)
        .moveTo('http://b.lan');
    await tester.pumpAndSettle();
    expect(container.read(cameraTokenProvider).hasError, isTrue);
    expect(client.hosts, ['a.lan']);
    expect(find.text('nothing'), findsOneWidget);
    debugNetworkImageHttpClientProvider = null;
  });

  testWidgets(
    'one that comes on screen while a token is renewed waits for it',
    (tester) async {
      final gate = Completer<void>();
      final container = await pump(tester, then: ['second'], gate: gate);
      container.invalidate(cameraTokenProvider);
      pictures.value = 2;
      await tester.pumpAndSettle();
      expect(client.tokens, ['first']);

      gate.complete();
      await tester.pumpAndSettle();
      expect(client.tokens, ['first', 'second']);
      debugNetworkImageHttpClientProvider = null;
    },
  );

  testWidgets('two refused at once renew the token once', (tester) async {
    final next = ['second', 'third'];
    pictures.value = 2;
    await pump(
      tester,
      status: (token) => token == 'first' ? 401 : 500,
      then: next,
    );
    expect(client.tokens, ['first', 'first', 'second', 'second']);
    expect(next, ['third']);
    debugNetworkImageHttpClientProvider = null;
  });

  testWidgets(
    'its token refused after a renewal that failed asks for another',
    (tester) async {
      final next = ['second', 'third'];
      final container = await pump(tester, then: next);
      container.invalidate(cameraTokenProvider);
      await tester.pumpAndSettle();
      offline = true;
      container.invalidate(cameraTokenProvider);
      await tester.pumpAndSettle();
      expect(container.read(cameraTokenProvider).hasError, isTrue);

      offline = false;
      client.status = (token) => token == 'third' ? 500 : 401;
      version.value = '2';
      await tester.pumpAndSettle();
      expect(client.tokens, ['first', 'first', 'third']);
      debugNetworkImageHttpClientProvider = null;
    },
  );

  testWidgets('signed in another way, it takes the new token', (tester) async {
    final container = await pump(tester, then: ['second']);
    (container.read(serverProfileProvider.notifier) as SwitchableProfile).set(
      const ServerProfile(baseUrl: 'http://a.lan', authMode: AuthMode.jwt),
    );
    await tester.pumpAndSettle();
    expect(client.tokens, ['first', 'second']);
    debugNetworkImageHttpClientProvider = null;
  });

  testWidgets('a refused token minted again is not asked with again', (
    tester,
  ) async {
    await pump(tester, status: (_) => 401, then: ['first']);
    version.value = '2';
    await tester.pumpAndSettle();
    expect(client.tokens, ['first']);
    debugNetworkImageHttpClientProvider = null;
  });

  testWidgets('a refused token is changed for a new one', (tester) async {
    final next = ['second'];
    await pump(
      tester,
      status: (token) => token == 'first' ? 401 : 500,
      then: next,
    );
    // The first was refused, and the second is asked with once.
    expect(client.tokens, ['first', 'second']);
    expect(next, isEmpty);
    debugNetworkImageHttpClientProvider = null;
  });
}
