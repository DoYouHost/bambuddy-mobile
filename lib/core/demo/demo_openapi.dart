/// The smallest OpenAPI document that makes a capability spec true, and the one
/// the demo serves when it plays a Printbuddy. Here rather than in a test because
/// the demo needs it, and the capability tests build their documents with the same
/// code: one reading of the specs, asked of what it wrote.
library;

import '../api/capabilities/capability_spec.dart';
import '../api/capabilities/capability_specs.dart';
import '../api/server_version.dart';

/// Builds the smallest document that makes [spec] true, into [paths]: the
/// catalogue is satisfiable, and each of its questions is asked of what it says.
void satisfy(
  CapabilitySpec spec,
  Map<String, Map<String, Map<String, Object?>>> paths,
) {
  Map<String, Object?> op(String method, String path) {
    final key = '/api/v1${path.replaceAll('{}', '{id}')}';
    return paths
        .putIfAbsent(key, () => {})
        .putIfAbsent(method.toLowerCase(), () => <String, Object?>{});
  }

  Map<String, Object?> props(Map<String, Object?> schema) =>
      (schema['properties'] ??= <String, Object?>{}) as Map<String, Object?>;

  switch (spec) {
    case RouteSpec(:final method, :final path):
      op(method, path);
    case RequestFieldSpec(:final method, :final path, :final field):
      final o = op(method, path);
      final content =
          ((o['requestBody'] ??= {
                    'content': {
                      'application/json': {'schema': <String, Object?>{}},
                    },
                  })
                  as Map)['content']
              as Map;
      props(
        ((content['application/json'] as Map)['schema'])
            as Map<String, Object?>,
      )[field] = {
        'type': 'string',
      };
    case ResponseFieldSpec(:final method, :final path, :final field):
      final o = op(method, path);
      final responses =
          (o['responses'] ??= {
                '200': {
                  'content': {
                    'application/json': {
                      'schema': {'type': 'array', 'items': <String, Object?>{}},
                    },
                  },
                },
              })
              as Map;
      final schema =
          ((responses['200'] as Map)['content'] as Map)['application/json']
              as Map;
      props(
        ((schema['schema'] as Map)['items']) as Map<String, Object?>,
      )[field] = {
        'type': 'integer',
      };
    case QueryParamSpec(:final method, :final path, :final name):
      ((op(method, path)['parameters'] ??= <Object?>[]) as List).add({
        'name': name,
        'in': 'query',
        'schema': {'type': 'string'},
      });
    case EnumValueSpec(:final method, :final path, :final field, :final value):
      final o = op(method, path);
      final content =
          ((o['requestBody'] ??= {
                    'content': {
                      'application/json': {'schema': <String, Object?>{}},
                    },
                  })
                  as Map)['content']
              as Map;
      final schema =
          (content['application/json'] as Map)['schema']
              as Map<String, Object?>;
      final existing = props(schema)[field] as Map<String, Object?>?;
      final values = existing == null
          ? <Object?>[]
          : (existing['enum'] as List<Object?>);
      props(schema)[field] = {
        'type': 'string',
        'enum': [...values, value],
      };
    case DescriptionContainsSpec(:final method, :final path, :final text):
      op(method, path)['description'] = 'Says: $text.';
    case AllSpec(:final parts):
      for (final p in parts) {
        satisfy(p, paths);
      }
    case AnySpec(:final parts):
      satisfy(parts.first, paths);
  }
}

Map<String, Object?> documentSatisfying(Iterable<CapabilitySpec> specs) {
  final paths = <String, Map<String, Map<String, Object?>>>{};
  for (final s in specs) {
    satisfy(s, paths);
  }
  paths['/api/v1/printers/{id}/temperature/chamber'] = {
    'post': {
      'parameters': [
        {
          'name': 'target',
          'in': 'query',
          'schema': {'type': 'integer', 'maximum': 65},
        },
      ],
    },
  };
  return {
    'openapi': '3.1.0',
    'paths': paths,
    'components': {'schemas': <String, Object?>{}},
  };
}

/// What a Printbuddy's own document does not declare, of the questions the app
/// asks (`test/contract/expected_capabilities.json`, the `printbuddy` entry, which
/// `demo_flavor_test.dart` keeps in step with this list).
const demoPrintbuddyLacks = {
  ServerFeature.ams3hUnloadAll,
  ServerFeature.clearsPlate,
  ServerFeature.dryingPlan,
  ServerFeature.externalSlots,
  ServerFeature.groupFilamentRules,
  ServerFeature.labelStock141,
  ServerFeature.maintenanceCountedIntervals,
  ServerFeature.maintenanceLog,
  ServerFeature.projectFileStatus,
  ServerFeature.queueDuplicate,
  ServerFeature.queueExtraModels,
  ServerFeature.queueLabel,
  ServerFeature.queueTodo,
  ServerFeature.sliceCopies,
  ServerFeature.sliceFilamentSettings,
  ServerFeature.sliceNozzles,
  ServerFeature.sliceObjectRotations,
  ServerFeature.sliceOnePerPlate,
  ServerFeature.wled,
};

/// The OpenAPI document the demo serves when it plays a Printbuddy: every
/// question the app asks is answered yes, except those a Printbuddy lacks.
Map<String, Object?> demoPrintbuddyDocument() => documentSatisfying([
  for (final entry in capabilitySpecs.entries)
    if (!demoPrintbuddyLacks.contains(entry.key)) entry.value,
]);
