import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:bambuddy_mobile/core/notifications/hms_catalog.dart';
import 'package:bambuddy_mobile/core/widget/home_widget_publisher.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../hms_samples.dart';
import '../../helpers.dart';

/// Catalog resolver that gives every HMS code a description → makes it
/// "displayable", so the publisher would treat it as an active error.
String? _describeAll(HmsError e) => 'desc';

/// Resolver for a code that is in no catalog — what the real one returns for the
/// undocumented codes printers emit while perfectly healthy.
String? _describeNone(HmsError e) => null;

void main() {
  group('HomeWidgetPublisher.keyFor', () {
    test('the next print has another cover', () {
      WidgetPublishKey of(String print) => HomeWidgetPublisher.keyFor({
        1: PrinterStatus(
          id: 1,
          connected: true,
          state: 'RUNNING',
          currentPrint: print,
          coverUrl: '/api/v1/printers/1/cover',
        ),
      });
      expect(of('Benchy'), of('Benchy'));
      expect(of('Benchy'), isNot(of('Vase')));
    });

    test('offline with a stale HMS error → status OFFLINE, not ERROR', () {
      // mergedWith carries the old hms_errors along past a disconnect — the widget
      // must not show an error instead of OFFLINE because of it (a physically
      // impossible alarm).
      final statuses = {
        1: const PrinterStatus(
          id: 1,
          name: 'X1C',
          connected: false,
          state: 'IDLE',
          hmsErrors: [HmsError(code: 'A', severity: 2)],
        ),
      };
      final key = HomeWidgetPublisher.keyFor(
        statuses,
        describeHms: _describeAll,
      );
      expect(key.statusKey, 'offline');
    });

    test('online with an HMS error → status ERROR', () {
      final statuses = {
        1: const PrinterStatus(
          id: 1,
          name: 'X1C',
          connected: true,
          state: 'RUNNING',
          progress: 40,
          hmsErrors: [HmsError(code: 'A', severity: 2)],
        ),
      };
      final key = HomeWidgetPublisher.keyFor(
        statuses,
        describeHms: _describeAll,
      );
      expect(key.statusKey, 'error');
    });

    test(
      'a code with no description does not turn the printer into an error on the home screen',
      () {
        // The X2D report reached the home-screen widget too: an undocumented code
        // with server severity 1 used to flip it to ERROR while the print ran.
        final statuses = {
          1: const PrinterStatus(
            id: 1,
            name: 'X2D',
            connected: true,
            state: 'RUNNING',
            progress: 40,
            hmsErrors: [
              HmsError(code: '0x20070', attr: 83887616, module: 5, severity: 1),
            ],
          ),
        };
        final key = HomeWidgetPublisher.keyFor(
          statuses,
          describeHms: _describeNone,
        );
        expect(key.statusKey, 'printing');
        expect(key.progressPct, 40);
      },
    );
  });

  group('HomeWidgetPublisher.keyFor ETA', () {
    // A zero or negative time is "no estimate", and the widget draws no ETA for
    // it either, so the key must not tell it apart from a missing one.
    for (final remaining in [null, 0, -3]) {
      test('a running print with remaining_time $remaining has no ETA', () {
        final key = HomeWidgetPublisher.keyFor({
          1: PrinterStatus(
            id: 1,
            name: 'Centauri',
            connected: true,
            state: 'RUNNING',
            progress: 5,
            remainingTime: remaining,
          ),
        }, describeHms: _describeNone);

        expect(key.statusKey, 'printing');
        expect(key.etaMinutes, isNull);
      });
    }

    test('a real estimate is kept', () {
      final key = HomeWidgetPublisher.keyFor({
        1: const PrinterStatus(
          id: 1,
          name: 'X1C',
          connected: true,
          state: 'RUNNING',
          progress: 40,
          remainingTime: 25,
        ),
      }, describeHms: _describeNone);

      expect(key.etaMinutes, 25);
    });
  });

  group('HomeWidgetPublisher.publish', () {
    test('an hms[] fault reads in the server words the alert uses', () async {
      // The widget isolate has its own catalogue; with no word for an hms[]
      // code it must fall back to the same sentence as the card and the alert.
      TestWidgetsFlutterBinding.ensureInitialized();
      final saved = <String, Object?>{};
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('home_widget'), (
            call,
          ) async {
            if (call.method == 'saveWidgetData') {
              final args = call.arguments as Map;
              saved[args['id'] as String] = args['data'];
            }
            return true;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(const MethodChannel('home_widget'), null),
      );
      final catalog = HmsCatalog();
      await catalog.load(const Locale('pl'));

      await HomeWidgetPublisher.publish(
        {
          1: PrinterStatus(
            id: 1,
            name: 'X2D-3DP',
            connected: true,
            state: 'IDLE',
            hmsErrors: [hmsX2dChamberHeater.fault],
          ),
        },
        pl,
        describeHms: catalog.describe,
      );

      expect(saved['status_key'], 'error');
      expect(saved['error_text'], hmsX2dChamberHeater.description);
    });
  });

  group(
    'HomeWidgetPublisher.publish for a Klipper and an OctoPrint mid-print',
    () {
      // The payloads the stand-ins really sent, untouched: no layers (`0/0`), no
      // time left. What the home screen is told to draw.
      for (final provider in ['klipper', 'octoprint']) {
        test(
          'a $provider shows its file and percent, and no layers or time',
          () async {
            TestWidgetsFlutterBinding.ensureInitialized();
            final saved = <String, Object?>{};
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
                .setMockMethodCallHandler(const MethodChannel('home_widget'), (
                  call,
                ) async {
                  if (call.method == 'saveWidgetData') {
                    final args = call.arguments as Map;
                    saved[args['id'] as String] = args['data'];
                  }
                  return true;
                });
            addTearDown(
              () => TestDefaultBinaryMessengerBinding
                  .instance
                  .defaultBinaryMessenger
                  .setMockMethodCallHandler(
                    const MethodChannel('home_widget'),
                    null,
                  ),
            );
            final status = PrinterStatus.fromJson(
              readFixture('printbuddy/status_${provider}_printing.json')
                  as Map<String, dynamic>,
            );

            await HomeWidgetPublisher.publish({status.id: status}, pl);

            expect(saved['status_key'], 'printing');
            expect(saved['printing'], isTrue);
            expect(saved['progress'], status.progressPercent);
            expect(saved['print_name'], contains('long4d'));
            expect(saved['layers'], '', reason: 'the stand-in reports 0/0');
            expect(saved['eta'], '', reason: 'and no time left');
          },
        );
      }
    },
  );
}
