import 'package:app_gateway/app_gateway.dart';
import 'dart:async';

import 'package:bambuddy_mobile/core/api/edge_access.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/features/settings/edge_access_tile.dart';
import 'package:bambuddy_mobile/features/setup/gateway_access.dart';
import 'package:bambuddy_mobile/features/setup/gateway_sign_in_screen.dart';
import 'package:bambuddy_mobile/providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers.dart';

final _token = ServiceToken(
  host: 'printers.example.com',
  clientId: 'abc.access',
  clientSecret: 's3cret',
);

/// The settings sheet, and the form above it: neither has a public type.
final _sheet = byLogId('app_settings.gateway_remove');
final _form = byLogId('app_settings.gateway_save');

void main() {
  late SharedPreferences prefs;
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    addTearDown(() => useTls(null, null));
  });

  /// Stored as the app would have stored it, so removing has something to remove.
  Future<void> pump(
    WidgetTester tester, {
    GatewayCredential? saved,
    double scale = 1.0,
    List<Override> extra = const [],
    Override? profile,
  }) async {
    if (saved != null) {
      await EdgeAccessStore().write(saved);
      await SettingsRepository(prefs).saveHasEdgeAccess(true);
    }
    await pumpPhone(
      tester,
      Consumer(
        builder: (context, ref, _) {
          container = ProviderScope.containerOf(context);
          return const Scaffold(
            body: SingleChildScrollView(child: EdgeAccessTile()),
          );
        },
      ),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        initialEdgeAccessProvider.overrideWithValue(saved),
        profile ?? noServerProfileOverride,
        gatewayIdentifyProvider.overrideWithValue(
          (_, _) async => GatewayVerdict.server,
        ),
        ...extra,
      ],
      builder: textScaled(scale),
    );
  }

  final tile = byLogId('app_settings.edge_access');

  /// What a tap calls, called here with no frame between two of them: the
  /// buttons have not been rebuilt disabled yet, as when two taps arrive in one
  /// frame. `tester.tap` pumps between taps and so cannot make that happen.
  VoidCallback pressed(WidgetTester tester, String id) {
    final button = find.descendant(
      of: byLogId(id),
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    );
    return tester.widget<ButtonStyleButton>(button).onPressed!;
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(tile);
    await tester.pumpAndSettle();
  }

  Future<void> openForm(WidgetTester tester) async {
    await openSheet(tester);
    await tester.tap(byLogId('app_settings.gateway_fixed'));
    await tester.pumpAndSettle();
  }

  Future<void> confirmRemoval(WidgetTester tester) async {
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(pl.certificateRemoveConfirm),
      ),
    );
    await tester.pump();
  }

  Future<void> remove(WidgetTester tester) async {
    await tester.tap(_sheet);
    await tester.pumpAndSettle();
    await confirmRemoval(tester);
  }

  Future<void> fillAndSave(WidgetTester tester) async {
    await tester.enterText(byLogId('app_settings.gateway_first'), 'new.access');
    await tester.enterText(
      byLogId('app_settings.gateway_second'),
      'new-secret',
    );
    await tester.pump();
  }

  testWidgets('is not there while nothing is saved', (tester) async {
    await pump(tester);
    expect(tile, findsNothing);
  });

  testWidgets('says what is saved, and for which host', (tester) async {
    await pump(tester, saved: _token);
    expect(find.text(pl.gatewayTitle), findsOneWidget);
    expect(
      find.text(pl.gatewayFixedFor('printers.example.com')),
      findsOneWidget,
    );
  });

  testWidgets('a browser session is said to be a sign-in', (tester) async {
    await pump(
      tester,
      saved: BrowserSession(
        host: 'printers.example.com',
        cookie: 'c',
        expiresAt: DateTime.utc(2100),
      ),
    );
    expect(
      find.text(pl.gatewaySignedInBy('printers.example.com')),
      findsOneWidget,
    );
  });

  testWidgets('fixed credentials can give way to a sign-in', (tester) async {
    await pump(
      tester,
      saved: buildGatewayCredential(
        preset: GatewayPreset.authentik,
        host: 'printers.example.com',
        first: 'ann',
        second: 'pw',
      ),
    );
    await openSheet(tester);
    expect(byLogId('app_settings.gateway_sign_in'), findsOneWidget);
    expect(find.text(pl.gatewaySignIn), findsOneWidget);
    expect(find.text(pl.gatewaySignInAgain), findsNothing);
    expect(byLogId('app_settings.gateway_fixed'), findsOneWidget);
    expect(_sheet, findsOneWidget);
  });

  testWidgets('opens the form with the id it was saved with', (tester) async {
    await pump(tester, saved: _token);
    await openForm(tester);

    expect(find.widgetWithText(TextField, 'abc.access'), findsOneWidget);
  });

  testWidgets('a replacement is stored, presented and closes both sheets', (
    tester,
  ) async {
    await pump(tester, saved: _token);
    await openForm(tester);
    await fillAndSave(tester);
    await tester.tap(_form);
    await tester.pumpAndSettle();

    final saved = await loadEdgeAccess(SettingsRepository(prefs));
    expect((saved! as ServiceToken).clientId, 'new.access');
    expect(presentedEdgeAccess(), saved);
    expect(_form, findsNothing);
    expect(_sheet, findsNothing);
  });

  testWidgets('a password sign-in cannot save a Basic credential', (
    tester,
  ) async {
    await pump(
      tester,
      saved: _token,
      profile: serverProfileOverride(
        const ServerProfile(
          baseUrl: 'https://printers.example.com',
          authMode: AuthMode.jwt,
        ),
      ),
    );
    await openForm(tester);
    await tester.tap(byLogId('app_settings.gateway_kind'));
    await tester.pumpAndSettle();
    await tester.tap(byLogId('app_settings.gateway_kind.authentik').last);
    await tester.pumpAndSettle();
    await fillAndSave(tester);

    expect(find.text(gatewayPl.gatewayFormPasswordSignIn), findsOneWidget);
    await tester.tap(_form, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(container.read(edgeAccessProvider), _token);
  });

  testWidgets('removing asks first, then clears everything', (tester) async {
    await pump(tester, saved: _token);
    await openSheet(tester);

    await tester.tap(_sheet);
    await tester.pumpAndSettle();
    expect(find.text(pl.gatewayRemoveTitle), findsOneWidget);
    expect(container.read(edgeAccessProvider), isNotNull, reason: 'not yet');

    // Backing out leaves it.
    await tester.tap(
      find.text(
        MaterialLocalizations.of(
          tester.element(find.byType(AlertDialog)),
        ).cancelButtonLabel,
      ),
    );
    await tester.pumpAndSettle();
    expect(container.read(edgeAccessProvider), isNotNull);

    await remove(tester);
    await tester.pumpAndSettle();

    expect(container.read(edgeAccessProvider), isNull);
    expect(await loadEdgeAccess(SettingsRepository(prefs)), isNull);
    expect(presentedEdgeAccess(), isNull);
    expect(tile, findsNothing);
  });

  testWidgets('removing a sign-in waits until its cookies are gone', (
    tester,
  ) async {
    final jar = _GatedJar();
    await pump(
      tester,
      saved: BrowserSession.fromHeader(
        host: 'printers.example.com',
        header: 's=1',
      ),
      extra: [edgeCookieJarProvider.overrideWithValue(jar)],
    );
    await openSheet(tester);
    await remove(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(container.read(edgeAccessProvider), isNull);
    expect(_sheet, findsOneWidget, reason: 'a new sign-in would lose its own');

    jar.gate.complete();
    await tester.pumpAndSettle();
    expect(_sheet, findsNothing);
  });

  testWidgets('cookies that cannot be cleared are reported, not waited for', (
    tester,
  ) async {
    final reported = <Object>[];
    await runZonedGuarded(() async {
      // Made in here: an error does not cross into another zone.
      final jar = _GatedJar();
      await pump(
        tester,
        saved: BrowserSession.fromHeader(
          host: 'printers.example.com',
          header: 's=1',
        ),
        extra: [edgeCookieJarProvider.overrideWithValue(jar)],
      );
      await openSheet(tester);
      await remove(tester);
      // Until it waits for the store: an error nobody listens for yet is lost.
      await tester.pump(const Duration(seconds: 1));
      jar.gate.completeError(PlatformException(code: 'webview'));
      await tester.pumpAndSettle();
    }, (error, _) => reported.add(error));
    expect(reported, [isA<PlatformException>()]);
    expect(_sheet, findsNothing);
    expect(container.read(edgeAccessProvider), isNull);
  });

  testWidgets('a form for another host shows nothing of the saved one', (
    tester,
  ) async {
    await pump(tester, saved: _token);
    unawaited(
      openGatewayForm(
        tester.element(tile),
        server: Uri.parse('https://other.example.com'),
        area: 'app_settings',
        cloudflare: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'abc.access'), findsNothing);
  });

  testWidgets('a double tap on Save writes once', (tester) async {
    final store = _GatedStore();
    await pump(
      tester,
      saved: _token,
      extra: [edgeAccessStoreProvider.overrideWithValue(store)],
    );
    await openForm(tester);
    await fillAndSave(tester);

    // Both taps arrive before the buttons are rebuilt disabled.
    await tester.tap(_form);
    await tester.tap(_form);
    await tester.pump();
    store.open();
    await tester.pumpAndSettle();

    expect(store.writes, 1);
    expect(_form, findsNothing);
    expect(tile, findsOneWidget, reason: 'the screen behind is still there');
  });

  testWidgets('two ways tapped in one frame do one', (tester) async {
    await pump(tester, saved: _token);
    await openSheet(tester);

    final fixed = pressed(tester, 'app_settings.gateway_fixed');
    final removal = pressed(tester, 'app_settings.gateway_remove');
    fixed();
    removal();
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(_form, findsOneWidget);
    Navigator.of(tester.element(_form)).pop();
    await tester.pumpAndSettle();
    await tester.tap(_sheet);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget, reason: 'released');
  });

  testWidgets('a double tap on Remove opens one confirmation', (tester) async {
    await pump(tester, saved: _token);
    await openSheet(tester);

    final removal = pressed(tester, 'app_settings.gateway_remove');
    removal();
    removal();
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets(
    'the scrim and the back gesture do not close it while it removes',
    (tester) async {
      final store = _GatedStore(removals: true);
      await pump(
        tester,
        saved: _token,
        extra: [edgeAccessStoreProvider.overrideWithValue(store)],
      );
      await openSheet(tester);
      await remove(tester);
      await tester.pumpAndSettle();

      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(_sheet, findsOneWidget);
      // ignore: deprecated_member_use
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(_sheet, findsOneWidget);

      store.open();
      await tester.pumpAndSettle();

      expect(_sheet, findsNothing);
      expect(container.read(edgeAccessProvider), isNull);
    },
  );

  testWidgets(
    'a drag can close it, and the removal still lands without a second pop',
    (tester) async {
      // A bottom sheet's drag pops its route itself, past any PopScope.
      final store = _GatedStore(removals: true);
      await pump(
        tester,
        saved: _token,
        extra: [edgeAccessStoreProvider.overrideWithValue(store)],
      );
      await openSheet(tester);
      await remove(tester);
      await tester.pumpAndSettle();

      await tester.fling(_sheet, const Offset(0, 600), 2000);
      // The write finishes while the sheet is still on its way out: it is
      // mounted, and no longer the route on top.
      await tester.pump();
      store.open();
      await tester.pumpAndSettle();

      expect(_sheet, findsNothing);
      expect(find.byType(EdgeAccessTile), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(await store.read(), isNull);
    },
  );

  testWidgets('a double tap on a Save that fails reports it once', (
    tester,
  ) async {
    final store = _FailingStore();
    await pump(
      tester,
      saved: _token,
      extra: [edgeAccessStoreProvider.overrideWithValue(store)],
    );

    // The failure is the app's bug, so it escapes as an uncaught error and lands
    // in the report; here it is caught as it leaves, to be counted. Opened in the
    // same zone: an error does not cross into another one, and the opener waits
    // for the write.
    final reported = <Object>[];
    await runZonedGuarded(() async {
      await openForm(tester);
      await fillAndSave(tester);
      final save = pressed(tester, 'app_settings.gateway_save');
      save();
      save();
      await tester.pumpAndSettle();
    }, (error, _) => reported.add(error));

    expect(store.attempts, 1);
    expect(reported, [isA<PlatformException>()], reason: 'once, not twice');
    expect(_form, findsOneWidget, reason: 'released');
  });

  testWidgets('a double tap on the row opens one sheet', (tester) async {
    await pump(tester, saved: _token);
    final open = tester
        .widget<SettingsEntryTile>(find.byType(SettingsEntryTile))
        .onTap;
    open();
    open();
    await tester.pumpAndSettle();

    expect(_sheet, findsOneWidget);
  });

  testWidgets(
    'a drag that closes the sheet mid-save still reports the change',
    (tester) async {
      final store = _GatedStore();
      await pump(
        tester,
        saved: _token,
        extra: [edgeAccessStoreProvider.overrideWithValue(store)],
      );
      // Opened as the setup screen opens it, to read what it answers.
      final answer = openGatewayForm(
        tester.element(tile),
        server: Uri.parse('https://printers.example.com'),
        area: 'app_settings',
      );
      await tester.pumpAndSettle();
      await fillAndSave(tester);
      await tester.tap(_form);
      await tester.pump();

      Navigator.of(tester.element(_form)).pop();
      await tester.pumpAndSettle();
      store.open();
      await tester.pumpAndSettle();

      expect(await answer, isTrue);
    },
  );

  for (final scale in testTextScales) {
    testWidgets('fits at text scale $scale', (tester) async {
      tester.view.physicalSize = const Size(360 * 3, 640 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await pump(tester, saved: _token, scale: scale);
      expect(tester.takeException(), isNull);

      await openSheet(tester);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(_sheet);
      expect(byLogId('app_settings.gateway_sign_in'), findsOneWidget);
    });
  }
}

/// Secure storage that refuses every credential and counts the attempts.
class _FailingStore extends EdgeAccessStore {
  var attempts = 0;

  @override
  Future<void> write(GatewayCredential? access) async {
    if (access == null) return super.write(access);
    attempts++;
    throw PlatformException(code: 'keystore');
  }
}

/// Secure storage whose write of a credential waits for [open] and counts them.
class _GatedStore extends EdgeAccessStore {
  _GatedStore({this.removals = false});

  /// Whether a removal waits too.
  final bool removals;
  final _gate = Completer<void>();
  var writes = 0;

  void open() {
    if (!_gate.isCompleted) _gate.complete();
  }

  @override
  Future<void> write(GatewayCredential? access) async {
    if (access != null) writes++;
    if (access != null || removals) await _gate.future;
    await super.write(access);
  }
}

/// A cookie store whose clearing waits for [gate].
class _GatedJar implements GatewayCookieJar {
  final gate = Completer<void>();

  @override
  Future<String?> header(Uri url) async => null;

  @override
  Future<void> flush() async {}

  @override
  Future<void> clear() => gate.future;
}
