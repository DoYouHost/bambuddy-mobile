import 'dart:io';

import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/settings/server_profile.dart';
import 'package:bambuddy_mobile/core/theme/dash_theme.dart';
import 'package:bambuddy_mobile/core/widget/widget_config.dart';
import 'package:bambuddy_mobile/core/widget/widget_snapshot.dart';
import 'package:bambuddy_mobile/core/widget/widget_store.dart';
import 'package:bambuddy_mobile/features/widget_settings/widget_settings_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

/// The widgets are written in Dart and drawn in Kotlin, and all that joins the
/// two is spelled on both sides. A drift compiles and shows only on a phone.
void main() {
  const native =
      'android/app/src/main/kotlin/page/codeberg/morganmlgman/bambuddy_mobile';
  String read(String path) => File(path).readAsStringSync();
  final data = read('$native/WidgetData.kt');
  final activity = read('$native/WidgetSettingsActivity.kt');
  final manifest = read('android/app/src/main/AndroidManifest.xml');

  /// The keys Kotlin asks a JSON object for.
  final asked = {
    for (final m in RegExp(
      r'(?:text|optInt|optDouble|optBoolean|optJSONArray)\("(\w+)"',
    ).allMatches(data))
      m[1]!,
  };

  test('Kotlin asks only for what Dart writes', () {
    const printing = PrinterStatus(id: 1, connected: true, state: 'RUNNING');
    final fleet = widgetSnapshot(
      {1: printing},
      pl,
      server: 's',
      describeHms: null,
      finishTime: (_) => '',
    );
    final printer = (fleet['printers']! as List).single as Map<String, Object?>;
    final config = const WidgetConfig(printerId: 1, server: 's').toJson();
    expect(asked, isNotEmpty);
    expect(
      asked.difference({...fleet.keys, ...printer.keys, ...config.keys}),
      isEmpty,
    );
  });

  test(
    'every colour has a role in Kotlin, and one default for both themes',
    () {
      final roles = {
        for (final m in RegExp(
          r'[A-Z_]+\("(\w+)", R\.color\.(\w+)\)',
        ).allMatches(data))
          m[1]!: m[2]!,
      };
      widgetPalette(bambuddyBrand).forEach((theme, colours) {
        expect(roles.keys, unorderedEquals(colours.keys));
        final xml = read(
          'android/app/src/main/res/values${theme == 'dark' ? '-night' : ''}'
          '/colors.xml',
        );
        for (final MapEntry(key: role, value: colour) in colours.entries) {
          final hex = colour.toRadixString(16).substring(2).toUpperCase();
          expect(
            xml,
            contains('<color name="${roles[role]}">#$hex</color>'),
            reason: '$theme: the brand as the launcher lists the widget',
          );
        }
      });
    },
  );

  test('the stored keys are the ones Kotlin opens', () {
    for (final key in ['fleet', 'fleet_seen_at', 'palette']) {
      expect(data, contains('("$key"'), reason: key);
      expect(read('lib/core/widget/widget_store.dart'), contains("'$key'"));
    }
    expect(data, contains(r'"widget_config_$widgetId"'));
  });

  // Run against the Dart one by hand when it was written; this notices an edit
  // of one side.
  test('a server saved by its address has one id on both sides', () {
    const url = 'http://192.168.1.10:8000';
    expect(
      WidgetConfig.fromJson(const {'printer': 1, 'server': url}).server,
      '2bd4611c',
    );
    expect(serverTag(url), '2bd4611c');
    expect(data, contains('if (!stored.contains("://")) return stored'));
    expect(data, contains('0x811c9dc5.toInt()'));
    expect(data, contains('(hash xor unit.code) * 0x01000193'));
    expect(
      RegExp(r'text\("server"\)').allMatches(data).length,
      'serverIdFromStored(json.text'.allMatches(data).length +
          'let(::serverIdFromStored)'.allMatches(data).length,
    );
  });

  test('the class names of placed widgets stay', () {
    for (final provider in [
      WidgetStore.singleProvider,
      WidgetStore.fleetProvider,
    ]) {
      expect(manifest, contains('android:name=".$provider"'));
      expect(File('$native/$provider.kt').existsSync(), isTrue);
    }
  });

  test('below Android 8 the texts ask for no font of ours', () {
    const res = 'android/app/src/main/res';
    final fonts = RegExp('<style name="(WidgetFont[^"]+)"');
    Iterable<String?> roles(String xml) =>
        fonts.allMatches(xml).map((m) => m[1]);
    final base = read('$res/values/widget_styles.xml');
    final v26 = read('$res/values-v26/widget_styles.xml');
    expect(base, isNot(contains('@font/')));
    expect(roles(v26), isNotEmpty);
    expect(roles(v26), unorderedEquals(roles(base)));
  });

  test('both cards hold the same views, which the painter fills alike', () {
    Set<String> views(String layout) {
      final xml = read('android/app/src/main/res/layout/$layout.xml');
      return {
        for (final m in RegExp(r'@\+id/(\w+)').allMatches(xml)) m[1]!,
        for (final m in RegExp(r'"@layout/(\w+)"').allMatches(xml))
          ...views(m[1]!),
      };
    }

    expect(views('widget_card'), contains('widget_scan'));
    expect(views('widget_card_tall'), {
      ...views('widget_card'),
      'widget_job_foot',
    });
  });

  test('the texts are in the app\'s own Manrope, with every letter it has', () {
    for (final weight in [400, 600, 700]) {
      expect(
        File(
          'android/app/src/main/res/font/manrope_$weight.ttf',
        ).readAsBytesSync(),
        File('assets/fonts/Manrope-$weight.ttf').readAsBytesSync(),
        reason: 'a copy cut down to Latin-1 has no ł or ń',
      );
    }
  });

  group('the settings activity', () {
    test('starts an entry point that exists', () {
      final entry = RegExp(
        r'getDartEntrypointFunctionName\(\) = "(\w+)"',
      ).firstMatch(activity)![1]!;
      expect(
        read('lib/main.dart'),
        contains("@pragma('vm:entry-point')\nvoid $entry()"),
      );
    });

    test('is the one the launcher is told of, and stays private', () {
      for (final info in [
        'bambuddy_widget_info',
        'bambuddy_multi_widget_info',
      ]) {
        expect(
          read('android/app/src/main/res/xml/$info.xml'),
          contains('bambuddy_mobile.WidgetSettingsActivity"'),
        );
      }
      final declared = manifest.substring(
        manifest.indexOf('android:name=".WidgetSettingsActivity"'),
      );
      expect(declared.indexOf('android:exported="false"'), lessThan(80));
      expect(
        read('android/app/src/wear/AndroidManifest.xml'),
        contains('".WidgetSettingsActivity" tools:node="remove"'),
      );
    });

    test('names the widget in its route', () {
      expect(
        activity,
        contains(r'"/$widgetId/${if (single) "single" else "fleet"}"'),
      );
      expect(WidgetTarget.parse('/12/single').id, 12);
      expect(WidgetTarget.parse('/12/single').single, isTrue);
      expect(WidgetTarget.parse('/12/fleet').single, isFalse);
      for (final odd in ['/', '', '/x/single', '/12']) {
        expect(() => WidgetTarget.parse(odd), returnsNormally, reason: odd);
      }
    });
  });
}
