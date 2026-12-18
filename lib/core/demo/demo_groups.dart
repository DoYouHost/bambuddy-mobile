import 'package:app_util/app_util.dart';

import 'demo_result.dart';

/// The demo's groups (`/groups/`): the server's system groups and one limited
/// to some filaments (#3522), with state, so a save shows in the next reading.
class DemoGroups {
  static const _permissions = [
    ('Printers', 'printers:read', 'View printers'),
    ('Queue', 'queue:read', 'View the queue'),
    ('Queue', 'queue:create', 'Add to the queue'),
    ('Library', 'library:read', 'View the library'),
  ];

  final List<Map<String, dynamic>> _rows = [
    _row(1, 'Administrators', 'Full access', system: true, users: 1),
    _row(2, 'Operators', 'Run the printers', system: true),
    _row(3, 'Students', 'Own jobs only')..addAll({
      'restrict_filaments': true,
      'filament_rule_mode': 'block',
      'filament_rules': [
        {'match': 'material', 'value': 'ABS'},
        {'match': 'filament_id', 'value': 'GFG00'},
      ],
    }),
  ];
  var _nextId = 4;

  static Map<String, dynamic> _row(
    int id,
    String name,
    String description, {
    bool system = false,
    int users = 0,
  }) => {
    'id': id,
    'name': name,
    'description': description,
    'permissions': [for (final (_, value, _) in _permissions) value],
    'is_system': system,
    'user_count': users,
    'restrict_filaments': false,
    'filament_rule_mode': 'block',
    'filament_rules': <Object>[],
  };

  /// [s] is the path after `/api/v1`, `groups` first.
  DemoResult route(String m, List<String> s, Map<String, dynamic> body) {
    if (s.length == 1) {
      if (m != 'POST') return demoOk(_rows);
      final row = _row(_nextId++, '', '')..addAll(body);
      _rows.add(row);
      return demoOk(row);
    }
    if (s[1] == 'permissions') {
      return demoOk({
        'categories': [
          for (final name in {for (final (c, _, _) in _permissions) c})
            {
              'name': name,
              'permissions': [
                for (final (c, value, label) in _permissions)
                  if (c == name) {'value': value, 'label': label},
              ],
            },
        ],
        'all_permissions': [for (final (_, value, _) in _permissions) value],
      });
    }
    final row = _rows.where((g) => g['id'] == int.tryParse(s[1])).firstOrNull;
    if (row == null || s.length > 2) return demoNotFound();
    if (m == 'DELETE') {
      _rows.remove(row);
      return demoOk(const <String, dynamic>{});
    }
    if (m == 'PATCH') row.addAll(body);
    return demoOk({...row, 'users': const <Object>[]});
  }
}
