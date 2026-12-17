import 'package:bambuddy_mobile/data/printer_commands_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'contract_harness.dart';

/// The AMS drying plan (server #3892) against a real server, and the start
/// route's `rotate_tray`.
///
/// The stack has no AMS to plan for (a unit exists only once a printer has
/// reported one), so the plan itself is read off the server's own OpenAPI
/// document: every key the app reads is a property of `DryingPlanResponse`,
/// `DryingPlanTray` and the unit's running-cycle fields. What the route answers
/// for a unit it does not know is the other half: nothing, not a failure, on a
/// server with the route and on one before it.
void main() {
  group('drying plan contract', skip: contractSkipReason, () {
    late Dio dio;
    late PrinterCommandsRepository commands;
    Map<String, dynamic>? schemas;
    Map<String, dynamic>? paths;

    setUpAll(() async {
      dio = await authenticatedDio();
      commands = PrinterCommandsRepository(dio);
      final doc = await commands.fetchOpenApi() as Map<String, dynamic>?;
      paths = doc?['paths'] as Map<String, dynamic>?;
      schemas =
          (doc?['components'] as Map<String, dynamic>?)?['schemas']
              as Map<String, dynamic>?;
    });

    Set<String>? propertiesOf(String schema) {
      final props = (schemas?[schema] as Map<String, dynamic>?)?['properties'];
      return props is Map<String, dynamic> ? props.keys.toSet() : null;
    }

    test('the keys the app reads are the ones the server names', () {
      final plan = propertiesOf('DryingPlanResponse');
      if (plan == null) {
        markTestSkipped('the server has no drying plan (#3892)');
        return;
      }
      expect(
        plan,
        containsAll(<String>[
          'ams_id',
          'printing',
          'dryer',
          'dryer_slots',
          'temp',
          'hours',
          'filament',
          'inlet_safe_temp',
          'pull_out_slots',
          'limiting_slots',
          'longest_slots',
          'trays',
        ]),
      );
      expect(
        propertiesOf('DryingPlanTray'),
        containsAll(<String>[
          'slot',
          'material',
          'name',
          'source',
          'temp',
          'hours',
          'fully_dryable',
          'limiting',
          'longest',
          'assigned_not_loaded',
          'bypass',
        ]),
      );
      expect(
        propertiesOf('AMSUnit'),
        containsAll(<String>[
          'dry_target_temp',
          'dry_filament',
          'dry_duration_hours',
        ]),
      );
    });

    test('every server that dries takes rotate_tray on the start', () {
      // The sheet's switch sends it only when on; a server that did not name
      // it would drop it without a word, so it is read off the document.
      final start =
          (paths?['/api/v1/printers/{printer_id}/drying/start']
                  as Map<String, dynamic>?)?['post']
              as Map<String, dynamic>?;
      expect(start, isNotNull, reason: 'the start route');
      final names = [
        for (final p in (start!['parameters'] as List? ?? const []))
          (p as Map<String, dynamic>)['name'],
      ];
      expect(names, contains('rotate_tray'));
    });

    Future<int> seededPrinter() async {
      final printers = (await dio.get<List<dynamic>>(
        '/api/v1/printers/',
      )).data!;
      return (printers.firstWhere(isSeededRow) as Map<String, dynamic>)['id']
          as int;
    }

    test('a unit the server does not know is no plan, not a failure', () async {
      // 404 "AMS unit not found" on a server with the route, a bare 404 on one
      // without it: the same answer for the sheet, which then looks as it
      // always did.
      expect(await commands.dryingPlan(await seededPrinter(), 99), isNull);
    });

    test('a unit that cannot dry is refused with 400, which is an error the '
        'sheet words', () async {
      if (propertiesOf('DryingPlanResponse') == null) {
        markTestSkipped('the server has no drying plan (#3892)');
        return;
      }
      // The stand-in printer reports an AMS that is not a dryer: the route
      // answers 400 "This AMS unit cannot dry" rather than an empty plan.
      await expectLater(
        commands.dryingPlan(await seededPrinter(), 0),
        throwsA(
          isA<Object>().having(
            (e) => e.toString(),
            'a refusal',
            contains('400'),
          ),
        ),
      );
    });
  });
}
