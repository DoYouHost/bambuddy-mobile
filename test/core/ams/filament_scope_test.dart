import 'package:bambuddy_mobile/core/ams/filament_mapping.dart';
import 'package:bambuddy_mobile/core/ams/filament_scope.dart';
import 'package:bambuddy_mobile/core/models/current_user.dart';
import 'package:bambuddy_mobile/core/models/filament_requirement.dart';
import 'package:bambuddy_mobile/core/models/printer_status.dart';
import 'package:flutter_test/flutter_test.dart';

FilamentPolicy _block(List<(String, String)> rules) => FilamentPolicy(
  mode: 'block',
  rules: [for (final (m, v) in rules) FilamentRule(m, v)],
);

FilamentPolicy _allow(List<(String, String)> rules) => FilamentPolicy(
  mode: 'allow',
  rules: [for (final (m, v) in rules) FilamentRule(m, v)],
);

/// The cases `core/filament_scope.py` decides, as the app must predict them.
void main() {
  group('filamentAllowed', () {
    test('no policies allow everything, an empty list nothing', () {
      expect(filamentAllowed(null, 'PETG', 'GFG03'), isTrue);
      expect(filamentAllowed(const [], 'PETG', 'GFG03'), isFalse);
    });

    test('a filament with neither a type nor an id cannot be judged', () {
      expect(filamentAllowed(const [], null, null), isTrue);
      expect(filamentAllowed(const [], '  ', ''), isTrue);
    });

    test('a material matches by its whole name, in any case', () {
      final policies = [
        _block([('material', ' petg ')]),
      ];
      expect(filamentAllowed(policies, 'PETG', null), isFalse);
      expect(filamentAllowed(policies, 'Petg', null), isFalse);
      expect(filamentAllowed(policies, 'PETG-CF', null), isTrue);
    });

    test('materials the tray matcher treats as one are one here', () {
      final policies = [
        _allow([('material', 'PA-CF')]),
      ];
      expect(filamentAllowed(policies, 'PAHT-CF', null), isTrue);
      expect(filamentAllowed(policies, 'PA12-CF', null), isTrue);
      expect(filamentAllowed(policies, 'PA', null), isFalse);
    });

    test('a filament id rule reads the id, not the type', () {
      final policies = [
        _block([('filament_id', 'GFG03')]),
      ];
      expect(filamentAllowed(policies, 'PETG', 'gfg03'), isFalse);
      expect(filamentAllowed(policies, 'GFG03', 'GFG00'), isTrue);
      expect(filamentAllowed(policies, 'PETG', null), isTrue);
    });

    test('any one of the groups is enough', () {
      final policies = [
        _allow([('material', 'PLA')]),
        _block([('material', 'ABS')]),
      ];
      expect(filamentAllowed(policies, 'PETG', null), isTrue);
      expect(filamentAllowed(policies, 'ABS', null), isFalse);
    });

    test('an allow list without rules blocks everything', () {
      expect(filamentAllowed([_allow(const [])], 'PLA', null), isFalse);
    });

    test('an unknown mode blocks, as on the server', () {
      const policy = FilamentPolicy(
        mode: 'whitelist',
        rules: [FilamentRule('material', 'PLA')],
      );
      expect(filamentAllowed(const [policy], 'PLA', null), isFalse);
      expect(filamentAllowed(const [policy], 'ABS', null), isTrue);
    });
  });

  group('/auth/me', () {
    Map<String, dynamic> me([Object? policies]) => {
      'id': 5,
      'username': 'u',
      'filament_policies': ?policies,
    };

    test('a server without the field, and null, mean every filament', () {
      expect(CurrentUser.fromJson(me()).filamentPolicies, isNull);
      expect(
        CurrentUser.fromJson({
          ...me(),
          'filament_policies': null,
        }).filamentPolicies,
        isNull,
      );
    });

    test('reads the rules and sends them on as they came', () {
      final json = [
        {
          'group': 'Students',
          'mode': 'allow',
          'rules': [
            {'match': 'material', 'value': 'PLA'},
          ],
        },
      ];
      final policies = CurrentUser.fromJson(me(json)).filamentPolicies!;
      expect(filamentAllowed(policies, 'PLA', null), isTrue);
      expect(filamentAllowed(policies, 'ABS', null), isFalse);
      expect(
        FilamentPolicy.listFrom([
          for (final p in policies) p.toJson(),
        ])!.single.toJson(),
        {
          'mode': 'allow',
          'rules': [
            {'match': 'material', 'value': 'PLA'},
          ],
        },
      );
    });

    test('nonsense entries are skipped, not fatal', () {
      final policies = FilamentPolicy.listFrom([
        'x',
        {'mode': 7, 'rules': 'none'},
      ])!;
      expect(policies, hasLength(1));
      expect(policies.single.rules, isEmpty);
    });
  });

  group('what POST /queue/ would refuse', () {
    const petg = FilamentRequirement(
      slotId: 1,
      type: 'PETG',
      trayInfoIdx: 'GFG00',
    );
    final noPetg = [
      _block([('material', 'PETG')]),
    ];
    List<String> refused([List<Map<String, dynamic>>? overrides]) =>
        blockedFilaments(const [petg], overrides, noPetg);

    test('names the file\'s filament as the server does, once', () {
      expect(refused(), ['PETG (GFG00)']);
      expect(blockedFilaments(const [petg, petg], null, noPetg), [
        'PETG (GFG00)',
      ]);
      expect(filamentName(' ', 'GFG00'), 'GFG00');
      expect(filamentName('PETG', null), 'PETG');
    });

    test('a swapped slot without a forced id is not judged', () {
      expect(
        refused([
          {'slot_id': 1, 'type': 'PETG', 'tray_info_idx': 'GFG02'},
        ]),
        isEmpty,
      );
      expect(
        refused([
          {'slot_id': 1, 'type': 'PETG', 'force_color_match': true},
        ]),
        isEmpty,
      );
    });

    test('a forced id is judged as the override names it', () {
      expect(
        refused([
          {
            'slot_id': 1,
            'type': 'PETG',
            'tray_info_idx': 'GFG02',
            'force_color_match': true,
          },
        ]),
        ['PETG (GFG02)'],
      );
    });

    test('an override of another slot changes nothing', () {
      expect(
        refused([
          {'slot_id': 2, 'type': 'PLA'},
        ]),
        ['PETG (GFG00)'],
      );
    });
  });

  group('the tray matcher', () {
    const status = PrinterStatus(
      id: 1,
      ams: [
        AmsUnit(
          id: 0,
          trays: [
            AmsTray(id: 0, trayType: 'PETG', trayColor: 'FF0000FF'),
            AmsTray(id: 1, trayType: 'PETG', trayColor: '0000FFFF'),
          ],
        ),
      ],
      vtTray: [AmsTray(id: 254, trayType: 'PETG', trayColor: 'FF0000FF')],
    );
    const red = FilamentRequirement(
      slotId: 1,
      type: 'PETG',
      color: '#FF0000',
      trayInfoIdx: 'GFG03',
    );
    final noPetg = [
      _block([('material', 'PETG')]),
    ];

    List<int>? match(
      List<FilamentPolicy>? policies, {
      PrinterStatus printer = status,
      Map<int, int> manual = const {},
    }) => buildAmsMapping(
      buildFilamentComparison(
        const [red],
        buildLoadedFilaments(printer, policies: policies),
        manual,
      ),
    );

    test('never picks a blocked slot by itself', () {
      expect(match(null), [0]);
      expect(match(noPetg), [-1]);
    });

    test('takes the next allowed slot instead, even a worse colour', () {
      const withId = PrinterStatus(
        id: 1,
        ams: [
          AmsUnit(
            id: 0,
            trays: [
              AmsTray(
                id: 0,
                trayType: 'PETG',
                trayColor: 'FF0000FF',
                trayInfoIdx: 'GFG03',
              ),
              AmsTray(id: 1, trayType: 'PETG', trayColor: '0000FFFF'),
            ],
          ),
        ],
      );
      expect(match(null, printer: withId), [0]);
      expect(
        match([
          _block([('filament_id', 'GFG03')]),
        ], printer: withId),
        [1],
      );
    });

    test('an external spool is judged too', () {
      final blocked = buildLoadedFilaments(status, policies: noPetg);
      expect(blocked.map((f) => f.blocked), [true, true, true]);
    });

    test('keeps a blocked slot picked by hand, as the web does', () {
      expect(match(noPetg, manual: {1: 1}), [1]);
    });
  });
}
