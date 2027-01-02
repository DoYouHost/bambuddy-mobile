import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bambuddy_mobile/core/models/next_pause.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/core/widget/widget_config.dart';
import 'package:bambuddy_mobile/core/widget/widget_snapshot.dart';
import 'package:bambuddy_mobile/features/widget_settings/widget_preview.dart';
import 'package:bambuddy_mobile/features/widget_settings/widget_settings_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

/// The id of `http://a`, which the fleet of an older build still spells out.
const _server = '731f311e';

void main() {
  const channel = MethodChannel('home_widget');
  late List<MethodCall> calls;
  late Object? failure;
  Future<void>? held;

  final fleet =
      jsonDecode(
            jsonEncode(
              widgetSnapshot(
                {
                  1: const PrinterStatus(
                    id: 1,
                    name: 'X1C',
                    connected: true,
                    state: 'RUNNING',
                    progress: 43,
                    remainingTime: 72,
                    currentPrint: 'A print with quite a long file name indeed',
                    layerNum: 120,
                    totalLayers: 310,
                    nextPause: NextPause(layer: 190, minutes: 25),
                  ),
                  2: const PrinterStatus(
                    id: 2,
                    name: 'A1 mini with a rather long name',
                    connected: true,
                    state: 'IDLE',
                    hmsErrors: [HmsError(code: 'A', severity: 2)],
                  ),
                  3: const PrinterStatus(id: 3, name: 'P1S', connected: false),
                },
                pl,
                server: 'http://a',
                describeHms: (_) => 'The filament ran out, load another spool.',
                finishTime: (_) => '14:35',
              ),
            ),
          )
          as Map<String, dynamic>;

  setUp(() {
    calls = [];
    failure = null;
    held = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (failure case final f?) throw f;
          calls.add(call);
          if (held case final h?) await h;
          return true;
        });
  });
  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  Future<void> pump(
    WidgetTester tester, {
    bool single = true,
    Map<String, dynamic>? data,
    bool noData = false,
    WidgetConfig initial = const WidgetConfig(),
    double scale = 1,
  }) async {
    usePhoneWindow(tester);
    await pumpPhone(
      tester,
      WidgetSettingsScreen(
        target: WidgetTarget(id: 5, single: single),
        fleet: noData ? null : data ?? fleet,
        initial: initial,
        brand: bambuddyBrand,
      ),
      builder: textScaled(scale),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pick(WidgetTester tester, String field, String entry) async {
    await tester.tap(byLogId(field));
    await tester.pumpAndSettle();
    await tester.tap(find.text(entry).hitTestable().last);
    await tester.pumpAndSettle();
  }

  Finder inPreview(String text) => find.descendant(
    of: find.byType(WidgetPreview),
    matching: find.text(text),
  );

  /// What was stored for the widget.
  Object? saved() {
    final call = calls.singleWhere(
      (c) =>
          c.method == 'saveWidgetData' &&
          (c.arguments as Map)['id'] == 'widget_config_5',
    );
    return jsonDecode((call.arguments as Map)['data'] as String);
  }

  testWidgets('a cover that is gone leaves its room to the words', (
    tester,
  ) async {
    final dir = Directory.systemTemp.createTempSync('widget_cover');
    addTearDown(() => dir.deleteSync(recursive: true));
    final picture = File('${dir.path}/there.png')
      ..writeAsBytesSync(
        File('assets/icons/cover_placeholder.png').readAsBytesSync(),
      );

    Future<double> wordsStart(String? cover) async {
      final printer = {
        ...(fleet['printers'] as List).first as Map<String, dynamic>,
        'cover': cover,
      };
      // The screen reads its fleet once.
      await tester.pumpWidget(const SizedBox());
      await pump(
        tester,
        data: {
          ...fleet,
          'printers': [printer],
        },
      );
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      return tester.getTopLeft(inPreview(printer['file'] as String)).dx;
    }

    final alone = await wordsStart(null);
    expect(await wordsStart(picture.path), greaterThan(alone));
    expect(await wordsStart('${dir.path}/gone.png'), alone);
  });

  testWidgets('saved as opened, the widget follows the one printing', (
    tester,
  ) async {
    await pump(tester);
    expect(inPreview('X1C'), findsOneWidget);
    await tester.tap(byLogId('widget_settings.save'));
    await tester.pumpAndSettle();
    expect(saved(), {'theme': 'system'});
    expect(calls.last.method, 'finishHomeWidgetConfigure');
    expect(calls.map((c) => c.method), contains('updateWidget'));
    expect(
      calls.where((c) => c.arguments is Map && c.arguments['id'] == 'palette'),
      isEmpty,
      reason: 'the wallpaper colours may be unreadable here; the app has them',
    );
  });

  testWidgets('a picked printer and theme show at once and are saved', (
    tester,
  ) async {
    await pump(tester);
    await pick(tester, 'widget_settings.printer', 'P1S');
    expect(inPreview('P1S'), findsOneWidget);
    await pick(tester, 'widget_settings.theme_mode', pl.appearanceModeDark);
    expect(
      Theme.of(tester.element(find.byType(WidgetPreview))).brightness,
      Brightness.dark,
    );
    await tester.tap(byLogId('widget_settings.save'));
    await tester.pumpAndSettle();
    expect(saved(), {'printer': 3, 'server': _server, 'theme': 'dark'});
  });

  testWidgets('back to the one printing drops the pick', (tester) async {
    await pump(
      tester,
      initial: const WidgetConfig(printerId: 3, server: _server),
    );
    expect(inPreview('P1S'), findsOneWidget);
    await pick(tester, 'widget_settings.printer', pl.widgetSettingsAuto);
    expect(inPreview('X1C'), findsOneWidget);
    await tester.tap(byLogId('widget_settings.save'));
    await tester.pumpAndSettle();
    expect(saved(), {'theme': 'system'});
  });

  for (final (what, config) in [
    ('removed', const WidgetConfig(printerId: 9, server: _server)),
    ('of another server', const WidgetConfig(printerId: 3, server: 'http://b')),
  ]) {
    testWidgets('a printer $what falls back to the one printing', (
      tester,
    ) async {
      await pump(tester, initial: config);
      expect(inPreview('X1C'), findsOneWidget);
    });
  }

  testWidgets('the list has no printer to pick', (tester) async {
    await pump(tester, single: false);
    expect(byLogId('widget_settings.printer'), findsNothing);
    expect(inPreview('P1S'), findsOneWidget);
  });

  testWidgets('placed before the app was ever opened it still saves', (
    tester,
  ) async {
    for (final single in [true, false]) {
      await pump(tester, single: single, noData: true);
      expect(inPreview(pl.widgetNoPrinter), findsOneWidget);
    }
    await tester.tap(byLogId('widget_settings.save'));
    await tester.pumpAndSettle();
    expect(calls.last.method, 'finishHomeWidgetConfigure');
  });

  testWidgets('with no fleet to look in, a new theme keeps the pick', (
    tester,
  ) async {
    await pump(
      tester,
      noData: true,
      initial: const WidgetConfig(printerId: 3, server: _server),
    );
    expect(byLogId('widget_settings.printer'), findsNothing);
    await pick(tester, 'widget_settings.theme_mode', pl.appearanceModeDark);
    await tester.tap(byLogId('widget_settings.save'));
    await tester.pumpAndSettle();
    expect(saved(), {'printer': 3, 'server': _server, 'theme': 'dark'});
  });

  testWidgets('a save under way is not left by either Back', (tester) async {
    final popped = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        popped.add(call.method);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pump(tester);
    final answer = Completer<void>();
    held = answer.future;
    await tester.tap(byLogId('widget_settings.save'));
    await tester.pump();
    await tester.tap(byLogId('widget_settings.back'));
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(popped, isNot(contains('SystemNavigator.pop')));
    answer.complete();
    await tester.pumpAndSettle();
    expect(calls.last.method, 'finishHomeWidgetConfigure');
    await tester.tap(byLogId('widget_settings.back'));
    expect(popped, contains('SystemNavigator.pop'));
  });

  testWidgets('a save that fails leaves the button working', (tester) async {
    await pump(tester);
    failure = PlatformException(code: 'x');
    final errors = await tapCapturingErrors(
      tester,
      byLogId('widget_settings.save'),
    );
    expect(errors, hasLength(1), reason: 'an app bug reaches the report');
    failure = null;
    await tester.tap(byLogId('widget_settings.save'));
    await tester.pumpAndSettle();
    expect(calls.last.method, 'finishHomeWidgetConfigure');
  });

  for (final scale in testTextScales) {
    for (final single in [true, false]) {
      for (final printer in [1, 2, 3]) {
        testWidgets('fits at $scale, single $single, printer $printer', (
          tester,
        ) async {
          await pump(
            tester,
            single: single,
            scale: scale,
            initial: WidgetConfig(printerId: printer, server: _server),
          );
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        });
      }
    }
  }
}
