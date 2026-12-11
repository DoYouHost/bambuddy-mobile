import 'dart:convert';

import 'package:bambuddy_mobile/core/api/capabilities/capability_spec.dart';
import 'package:bambuddy_mobile/core/api/capabilities/capability_specs.dart';
import 'package:bambuddy_mobile/core/api/capabilities/server_manifest.dart';
import 'package:bambuddy_mobile/core/api/server_version.dart';
import 'package:flutter_test/flutter_test.dart';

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

void main() {
  group('the catalogue', () {
    test('has a question for every row but the chamber value', () {
      final missing = ServerFeature.values
          .where((f) => !capabilitySpecs.containsKey(f))
          .toList();

      expect(missing, [
        ServerFeature.chamberTemp65,
      ], reason: 'a value spec stands for it');
    });

    test(
      'is satisfiable: a document that has what it asks for says yes to all',
      () {
        final doc = documentSatisfying(capabilitySpecs.values);
        final manifest = ServerManifest.fromDocument(
          OpenApiDocument.tryParse(doc)!,
        );

        for (final f in capabilitySpecs.keys) {
          expect(manifest.declares(f), isTrue, reason: f.name);
        }
      },
    );

    test(
      'says no, not unknown, to a server that lists routes and has none of them',
      () {
        final doc = {
          'paths': {
            '/api/v1/printers/': {'get': <String, Object?>{}},
          },
        };
        final manifest = ServerManifest.fromDocument(
          OpenApiDocument.tryParse(doc)!,
        );

        for (final f in capabilitySpecs.keys) {
          expect(manifest.declares(f), isFalse, reason: f.name);
        }
      },
    );

    test('no two rows ask the same question', () {
      final seen = <String, String>{};
      for (final e in capabilitySpecs.entries) {
        final other = seen[e.value.canonical];
        expect(other, isNull, reason: '${e.key.name} repeats $other');
        seen[e.value.canonical] = e.key.name;
      }
    });

    test('a row is answered by its own questions, not by another row\'s', () {
      // Take away what one row asks for. It must turn to no — unless every
      // question it asks is also asked by another row, which is then the only
      // way it can stay yes. The shared questions are computed from the specs,
      // not from evaluating them.
      Set<String> atoms(CapabilitySpec spec) => switch (spec) {
        AllSpec(:final parts) => {for (final p in parts) ...atoms(p)},
        AnySpec(:final parts) => {for (final p in parts) ...atoms(p)},
        _ => {spec.canonical},
      };
      for (final dropped in capabilitySpecs.entries) {
        final others = [
          for (final e in capabilitySpecs.entries)
            if (e.key != dropped.key) e.value,
        ];
        final covered = atoms(
          dropped.value,
        ).every((a) => others.any((o) => atoms(o).contains(a)));
        final manifest = ServerManifest.fromDocument(
          OpenApiDocument.tryParse(documentSatisfying(others))!,
        );

        expect(
          manifest.declares(dropped.key),
          covered,
          reason: dropped.key.name,
        );
      }
    });
  });

  group('ServerManifest', () {
    ServerManifest withMax(int? max) =>
        ServerManifest(declared: const {}, chamberTargetMaxC: max);

    test('the chamber ceiling is the document\'s bound, never above 65', () {
      expect(withMax(60).chamberMaxTargetC, 60);
      expect(withMax(65).chamberMaxTargetC, 65);
      expect(
        withMax(66).chamberMaxTargetC,
        65,
        reason: 'a hotter schema is not believed',
      );
      expect(withMax(300).chamberMaxTargetC, 65);
    });

    test('and 60 where the document says nothing sensible', () {
      expect(withMax(null).chamberMaxTargetC, 60);
      expect(withMax(0).chamberMaxTargetC, 60);
      expect(withMax(-5).chamberMaxTargetC, 60);
    });

    test(
      'a bound below 60 is honoured: a colder printer is not offered more',
      () {
        expect(withMax(45).chamberMaxTargetC, 45);
      },
    );

    test('reads the chamber bound off a real-shaped document', () {
      final manifest = ServerManifest.fromDocument(
        OpenApiDocument.tryParse(documentSatisfying(const []))!,
      );
      expect(manifest.chamberTargetMaxC, 65);
    });

    test('round-trips through JSON, and keeps nothing but answers', () {
      final manifest = ServerManifest.fromDocument(
        OpenApiDocument.tryParse(documentSatisfying(capabilitySpecs.values))!,
      );
      final text = jsonEncode(manifest.toJson());
      final again = ServerManifest.fromJson(jsonDecode(text))!;

      expect(again.declared, manifest.declared);
      expect(again.chamberTargetMaxC, manifest.chamberTargetMaxC);
      expect(
        text.length,
        lessThan(3000),
        reason: 'a few dozen booleans, not a document',
      );
      for (final key in manifest.declared.keys) {
        expect(ServerFeature.values.map((f) => f.name), contains(key));
      }
    });

    test('the bed-jog sign is never in it', () {
      // A safety class resolved fresh on every regained contact: a verdict read
      // from disk would outlive an in-place upgrade that keeps the version string.
      final manifest = ServerManifest.fromDocument(
        OpenApiDocument.tryParse(documentSatisfying(capabilitySpecs.values))!,
      );
      expect(
        jsonEncode(manifest.toJson()).toLowerCase(),
        isNot(contains('bedjog')),
      );
      expect(
        jsonEncode(manifest.toJson()).toLowerCase(),
        isNot(contains('bed_jog')),
      );
    });

    test(
      'a damaged blob reads as nothing, a foreign one as what it still holds',
      () {
        expect(ServerManifest.fromJson(null), isNull);
        expect(ServerManifest.fromJson('x'), isNull);
        expect(ServerManifest.fromJson({'declared': 3}), isNull);
        final tolerant = ServerManifest.fromJson({
          'declared': {'queueTodo': true, 'bogus': 'yes', 7: false},
          'chamberTargetMaxC': 'hot',
        })!;
        expect(tolerant.declared, {'queueTodo': true});
        expect(tolerant.chamberTargetMaxC, isNull);
      },
    );
  });

  group('reduceManifest', () {
    test('a document becomes answers', () {
      final text = jsonEncode(documentSatisfying(capabilitySpecs.values));
      expect(reduceManifest(text)?.declares(ServerFeature.queueTodo), isTrue);
    });

    test('a document that lists no routes answers nothing: no manifest', () {
      // A server still starting, or a stub. An empty manifest would read as a
      // server with none of the features, and replace a good cache with that.
      expect(reduceManifest('{"openapi":"3.1.0","paths":{}}'), isNull);
    });

    test('what is not a document is no manifest, not an empty one', () {
      expect(reduceManifest('<html>Frontend not built</html>'), isNull);
      expect(reduceManifest(''), isNull);
      expect(reduceManifest('{"detail":"Not Found"}'), isNull);
      expect(reduceManifest('[]'), isNull);
    });
  });

  group('the spec-set hash', () {
    test('is stable within a build and short enough to store', () {
      expect(specSetHash(), specSetHash());
      expect(specSetHash(), hasLength(16));
    });

    test('moves when a question moves', () {
      final base = canonicalCatalogue({
        'a': const RouteSpec('GET', '/a').canonical,
      });
      final moved = canonicalCatalogue({
        'a': const RouteSpec('GET', '/b').canonical,
      });
      final extra = canonicalCatalogue({
        'a': const RouteSpec('GET', '/a').canonical,
        'b': const RouteSpec('GET', '/b').canonical,
      });
      expect({base, moved, extra}, hasLength(3));
    });
  });
}
