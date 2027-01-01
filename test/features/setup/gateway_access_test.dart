import 'package:app_gateway/app_gateway.dart';
import 'dart:async';

import 'package:bambuddy_mobile/core/api/edge_access.dart';
import 'package:bambuddy_mobile/core/api/tls_overrides.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/settings/settings_repository.dart';
import 'package:bambuddy_mobile/core/api/gateway_check.dart';
import 'package:bambuddy_mobile/features/setup/address_draft.dart';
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

/// The sheet of an address that is edited, and the form above it: neither has a
/// public type.
final _sheet = byLogId('server.gateway_remove');
final _form = byLogId('server.gateway_save');

void main() {
  final server = Uri.parse('https://printers.example.com');
  late SharedPreferences prefs;
  late ProviderContainer container;
  late AddressDraft draft;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    addTearDown(() => useTls(null, null));
  });

  /// A button for the draft's sheet, one for the form that stores at once.
  Future<void> pump(
    WidgetTester tester, {
    GatewayCredential? saved,
    double scale = 1.0,
    List<Override> extra = const [],
    Override? profile,
    AddressAnswer answer = AddressAnswer.server,
    AuthMode? authMode,
  }) async {
    draft = AddressDraft((
      ca: null,
      cert: null,
      edge: saved,
    ), authMode: authMode);
    if (saved != null) {
      await EdgeAccessStore().write(saved);
      await SettingsRepository(prefs).saveHasEdgeAccess(true);
    }
    await pumpPhone(
      tester,
      Consumer(
        builder: (context, ref, _) {
          container = ProviderScope.containerOf(context);
          return Scaffold(
            body: Column(
              children: [
                TextButton(
                  onPressed: () => showGatewaySheet(
                    context,
                    area: 'server',
                    server: server,
                    draft: draft,
                  ),
                  child: const Text('SHEET'),
                ),
                TextButton(
                  onPressed: () =>
                      openGatewayForm(context, server: server, area: 'server'),
                  child: const Text('FORM'),
                ),
              ],
            ),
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
        addressProbeProvider.overrideWithValue(
          (url, _) async => (answer: answer, url: url),
        ),
        ...extra,
      ],
      builder: textScaled(scale),
    );
  }

  final tile = find.text('SHEET');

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
    await tester.tap(byLogId('server.gateway_fixed'));
    await tester.pumpAndSettle();
  }

  Future<void> openStoredForm(WidgetTester tester) async {
    await tester.tap(find.text('FORM'));
    await tester.pumpAndSettle();
  }

  Future<void> fillAndSave(WidgetTester tester) async {
    await tester.enterText(byLogId('server.gateway_first'), 'new.access');
    await tester.enterText(byLogId('server.gateway_second'), 'new-secret');
    await tester.pump();
  }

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
    expect(byLogId('server.gateway_sign_in'), findsOneWidget);
    expect(find.text(pl.gatewaySignIn), findsOneWidget);
    expect(find.text(pl.gatewaySignInAgain), findsNothing);
    expect(byLogId('server.gateway_fixed'), findsOneWidget);
    expect(_sheet, findsOneWidget);
  });

  testWidgets('opens the form with the id it was saved with', (tester) async {
    await pump(tester, saved: _token);
    await openForm(tester);

    expect(find.widgetWithText(TextField, 'abc.access'), findsOneWidget);
  });

  testWidgets('a replacement goes to the draft and closes both sheets', (
    tester,
  ) async {
    await pump(tester, saved: _token);
    await openForm(tester);
    await fillAndSave(tester);
    await tester.tap(_form);
    await tester.pumpAndSettle();

    expect((draft.value.edge! as ServiceToken).clientId, 'new.access');
    expect(draft.edgeGiven, isTrue);
    expect(container.read(edgeAccessProvider), _token, reason: 'not saved');
    expect(_form, findsNothing);
    expect(_sheet, findsNothing);
  });

  testWidgets('without a draft it is stored and presented at once', (
    tester,
  ) async {
    await pump(tester, saved: _token);
    await openStoredForm(tester);
    await fillAndSave(tester);
    await tester.tap(_form);
    await tester.pumpAndSettle();

    final saved = await loadEdgeAccess(SettingsRepository(prefs));
    expect((saved! as ServiceToken).clientId, 'new.access');
    expect(presentedEdgeAccess(), saved);
  });

  testWidgets('with nothing saved there is nothing to remove', (tester) async {
    await pump(tester);
    await openSheet(tester);
    expect(byLogId('server.gateway_sign_in'), findsOneWidget);
    expect(byLogId('server.gateway_fixed'), findsOneWidget);
    expect(_sheet, findsNothing);
  });

  testWidgets('a credential the address refuses is not taken', (tester) async {
    await pump(tester, saved: _token, answer: AddressAnswer.gateway);
    await openForm(tester);
    await fillAndSave(tester);
    await tester.tap(_form);
    await tester.pumpAndSettle();
    expect(find.text(gatewayPl.gatewayFormRefused), findsOneWidget);
    expect(draft.value.edge, _token);
  });

  testWidgets('removing asks first, and backing out leaves it', (tester) async {
    await pump(tester, saved: _token);
    await openSheet(tester);
    await tester.tap(_sheet);
    await tester.pumpAndSettle();
    expect(find.text(pl.gatewayRemoveTitle), findsOneWidget);
    await tester.tap(byLogId('server.gateway_remove_confirm.cancel'));
    await tester.pumpAndSettle();
    expect(draft.value.edge, _token);

    await tester.tap(_sheet);
    await tester.pumpAndSettle();
    await tester.tap(byLogId('server.gateway_remove_confirm.confirm'));
    await tester.pumpAndSettle();
    expect(draft.value.edge, isNull);
    expect(container.read(edgeAccessProvider), _token, reason: 'not saved');
    expect(_sheet, findsNothing);
  });

  testWidgets('a password sign-in cannot save a Basic credential', (
    tester,
  ) async {
    await pump(
      tester,
      saved: _token,
      authMode: AuthMode.jwt,
      // The one in use is another, with an API key.
      profile: serverProfileOverride(
        const ServerProfile(
          baseUrl: 'https://elsewhere.example.com',
          authMode: AuthMode.apiKey,
        ),
      ),
    );
    await openForm(tester);
    await tester.tap(byLogId('server.gateway_kind'));
    await tester.pumpAndSettle();
    await tester.tap(byLogId('server.gateway_kind.authentik').last);
    await tester.pumpAndSettle();
    await fillAndSave(tester);

    expect(find.text(gatewayPl.gatewayFormPasswordSignIn), findsOneWidget);
    await tester.tap(_form, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(draft.value.edge, _token);
  });

  testWidgets('a form for another host shows nothing of the saved one', (
    tester,
  ) async {
    await pump(tester, saved: _token);
    unawaited(
      openGatewayForm(
        tester.element(tile),
        server: Uri.parse('https://other.example.com'),
        area: 'server',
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
    await openStoredForm(tester);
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

    final fixed = pressed(tester, 'server.gateway_fixed');
    final removal = pressed(tester, 'server.gateway_remove');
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

    final removal = pressed(tester, 'server.gateway_remove');
    removal();
    removal();
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
  });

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
      await openStoredForm(tester);
      await fillAndSave(tester);
      final save = pressed(tester, 'server.gateway_save');
      save();
      save();
      await tester.pumpAndSettle();
    }, (error, _) => reported.add(error));

    expect(store.attempts, 1);
    expect(reported, [isA<PlatformException>()], reason: 'once, not twice');
    expect(_form, findsOneWidget, reason: 'released');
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
        area: 'server',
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
      expect(byLogId('server.gateway_sign_in'), findsOneWidget);
    });
  }
}

/// Secure storage that refuses every credential and counts the attempts.
class _FailingStore extends EdgeAccessStore {
  var attempts = 0;

  @override
  Future<void> write(
    GatewayCredential? access, [
    String name = EdgeAccessStore.key,
  ]) async {
    if (access == null) return super.write(access, name);
    attempts++;
    throw PlatformException(code: 'keystore');
  }
}

/// Secure storage whose write of a credential waits for [open] and counts them.
class _GatedStore extends EdgeAccessStore {
  final _gate = Completer<void>();
  var writes = 0;

  void open() {
    if (!_gate.isCompleted) _gate.complete();
  }

  @override
  Future<void> write(
    GatewayCredential? access, [
    String name = EdgeAccessStore.key,
  ]) async {
    if (access != null) writes++;
    if (access != null) await _gate.future;
    await super.write(access, name);
  }
}
