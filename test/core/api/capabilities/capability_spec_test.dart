import 'package:bambuddy_mobile/core/api/capabilities/capability_spec.dart';
import 'package:flutter_test/flutter_test.dart';

/// A document with just what a test needs, in the shape FastAPI writes it.
Map<String, Object?> doc({
  Map<String, Object?> paths = const {},
  Map<String, Object?> schemas = const {},
}) => {
  'openapi': '3.1.0',
  'paths': paths,
  'components': {'schemas': schemas},
};

Map<String, Object?> body(Object schema) => {
  'requestBody': {
    'content': {
      'application/json': {'schema': schema},
    },
  },
};

Map<String, Object?> response(Object schema, {String status = '200'}) => {
  'responses': {
    status: {
      'content': {
        'application/json': {'schema': schema},
      },
    },
  },
};

OpenApiDocument parse(Map<String, Object?> json) =>
    OpenApiDocument.tryParse(json)!;

void main() {
  group('OpenApiDocument', () {
    test('what is not a document is not one', () {
      for (final junk in <Object?>[
        null,
        '<html>',
        42,
        <Object?>[],
        <String, Object?>{},
        {'paths': 'nope'},
        {'error': 'Frontend not built'},
      ]) {
        expect(OpenApiDocument.tryParse(junk), isNull, reason: '$junk');
      }
    });

    test('a route is found whatever its prefix, slash or parameter name', () {
      final d = parse(
        doc(
          paths: {
            '/api/v1/printers/{printer_id}/ams/load': {
              'post': <String, Object?>{},
            },
            '/api/v1/queue/': {'get': <String, Object?>{}},
          },
        ),
      );
      expect(
        const RouteSpec('POST', '/printers/{}/ams/load').evaluate(d),
        isTrue,
      );
      expect(
        const RouteSpec('POST', '/printers/{id}/ams/load').evaluate(d),
        isTrue,
      );
      expect(const RouteSpec('GET', '/queue').evaluate(d), isTrue);
      expect(const RouteSpec('GET', '/queue/').evaluate(d), isTrue);
    });

    test('the method counts', () {
      final d = parse(
        doc(
          paths: {
            '/api/v1/queue/todo': {'get': <String, Object?>{}},
          },
        ),
      );
      expect(const RouteSpec('GET', '/queue/todo').evaluate(d), isTrue);
      expect(const RouteSpec('POST', '/queue/todo').evaluate(d), isFalse);
    });

    test('a route listed with and without its slash is one route', () {
      // FastAPI lists both; one of them may be the bare redirect with no schema.
      final d = parse(
        doc(
          paths: {
            '/api/v1/library/files/': {
              'get': response({
                'type': 'array',
                'items': {
                  'type': 'object',
                  'properties': {
                    'photo_count': {'type': 'integer'},
                  },
                },
              }),
            },
            '/api/v1/library/files': {'post': <String, Object?>{}},
          },
        ),
      );
      expect(
        const ResponseFieldSpec(
          'GET',
          '/library/files',
          'photo_count',
        ).evaluate(d),
        isTrue,
      );
      expect(const RouteSpec('POST', '/library/files').evaluate(d), isTrue);
    });

    test('an empty list of routes cannot say a route is absent', () {
      final d = parse(doc());
      expect(const RouteSpec('GET', '/queue/todo').evaluate(d), isNull);
      expect(
        const RequestFieldSpec('POST', '/queue/', 'label').evaluate(d),
        isNull,
      );
      expect(const QueryParamSpec('GET', '/queue/', 'x').evaluate(d), isNull);
    });
  });

  group('RequestFieldSpec', () {
    final d = parse(
      doc(
        paths: {
          '/api/v1/queue/': {
            'post': body({r'$ref': '#/components/schemas/Create'}),
          },
          '/api/v1/other': {'post': <String, Object?>{}},
        },
        schemas: {
          'Create': {
            'type': 'object',
            'properties': {
              'label': {'type': 'string'},
              'nested': {r'$ref': '#/components/schemas/Inner'},
            },
            'allOf': [
              {r'$ref': '#/components/schemas/Base'},
            ],
          },
          'Base': {
            'type': 'object',
            'properties': {
              'inherited': {'type': 'string'},
            },
          },
          'Inner': {
            'type': 'object',
            'properties': {
              'deep': {'type': 'integer'},
            },
          },
        },
      ),
    );

    test('a field of the body, through a reference', () {
      expect(
        const RequestFieldSpec('POST', '/queue/', 'label').evaluate(d),
        isTrue,
      );
    });

    test('a field a base schema adds, and a nested one', () {
      expect(
        const RequestFieldSpec('POST', '/queue/', 'inherited').evaluate(d),
        isTrue,
      );
      expect(
        const RequestFieldSpec('POST', '/queue/', 'nested.deep').evaluate(d),
        isTrue,
      );
    });

    test('a field the model lacks is the silent drop: no', () {
      expect(
        const RequestFieldSpec('POST', '/queue/', 'clears_plate').evaluate(d),
        isFalse,
      );
      expect(
        const RequestFieldSpec('POST', '/queue/', 'nested.nope').evaluate(d),
        isFalse,
      );
    });

    test(
      'a route that takes no body has no field; a missing route has none either',
      () {
        expect(
          const RequestFieldSpec('POST', '/other', 'label').evaluate(d),
          isFalse,
        );
        expect(
          const RequestFieldSpec('POST', '/missing', 'label').evaluate(d),
          isFalse,
        );
      },
    );

    test('an optional field spelled as anyOf is still found', () {
      final optional = parse(
        doc(
          paths: {
            '/api/v1/x': {
              'post': body({
                'type': 'object',
                'properties': {
                  'maybe': {
                    'anyOf': [
                      {'type': 'string'},
                      {'type': 'null'},
                    ],
                  },
                },
              }),
            },
          },
        ),
      );
      expect(
        const RequestFieldSpec('POST', '/x', 'maybe').evaluate(optional),
        isTrue,
      );
    });

    test('a reference that leads nowhere is unknown, never no', () {
      final broken = parse(
        doc(
          paths: {
            '/api/v1/x': {
              'post': body({r'$ref': '#/components/schemas/Gone'}),
            },
          },
        ),
      );
      expect(
        const RequestFieldSpec('POST', '/x', 'a').evaluate(broken),
        isNull,
      );
    });

    test('a branch that cannot be followed does not turn a find into a no', () {
      final partlyBroken = parse(
        doc(
          paths: {
            '/api/v1/x': {
              'post': body({
                'properties': {
                  'a': {'type': 'string'},
                },
                'allOf': [
                  {r'$ref': '#/components/schemas/Gone'},
                ],
              }),
            },
          },
        ),
      );
      expect(
        const RequestFieldSpec('POST', '/x', 'a').evaluate(partlyBroken),
        isTrue,
      );
      expect(
        const RequestFieldSpec('POST', '/x', 'b').evaluate(partlyBroken),
        isNull,
      );
    });

    test('a reference cycle ends, as unknown', () {
      final loop = parse(
        doc(
          paths: {
            '/api/v1/x': {
              'post': body({r'$ref': '#/components/schemas/A'}),
            },
          },
          schemas: {
            'A': {r'$ref': '#/components/schemas/B'},
            'B': {r'$ref': '#/components/schemas/A'},
          },
        ),
      );
      expect(const RequestFieldSpec('POST', '/x', 'a').evaluate(loop), isNull);
    });
  });

  group('ResponseFieldSpec', () {
    test('an object, an array of objects and a 201 are read alike', () {
      final d = parse(
        doc(
          paths: {
            '/api/v1/a': {
              'get': response({
                'type': 'object',
                'properties': {
                  'one': {'type': 'integer'},
                },
              }),
            },
            '/api/v1/b': {
              'get': response({
                'type': 'array',
                'items': {r'$ref': '#/components/schemas/Row'},
              }),
            },
            '/api/v1/c': {
              'post': response({
                'type': 'object',
                'properties': {
                  'made': {'type': 'integer'},
                },
              }, status: '201'),
            },
          },
          schemas: {
            'Row': {
              'type': 'object',
              'properties': {
                'two': {'type': 'integer'},
              },
            },
          },
        ),
      );
      expect(const ResponseFieldSpec('GET', '/a', 'one').evaluate(d), isTrue);
      expect(const ResponseFieldSpec('GET', '/b', 'two').evaluate(d), isTrue);
      expect(const ResponseFieldSpec('POST', '/c', 'made').evaluate(d), isTrue);
      expect(const ResponseFieldSpec('GET', '/a', 'nope').evaluate(d), isFalse);
    });

    test('a response with no schema says nothing', () {
      final d = parse(
        doc(
          paths: {
            '/api/v1/a': {
              'get': {
                'responses': {
                  '200': {'description': 'ok'},
                },
              },
            },
          },
        ),
      );
      expect(const ResponseFieldSpec('GET', '/a', 'x').evaluate(d), isNull);
    });
  });

  group('QueryParamSpec and ParamMaxSpec', () {
    final d = parse(
      doc(
          paths: {
            '/api/v1/printers/{printer_id}/temperature/chamber': {
              'post': {
                'parameters': [
                  {
                    'name': 'printer_id',
                    'in': 'path',
                    'schema': {'type': 'integer'},
                  },
                  {
                    'name': 'target',
                    'in': 'query',
                    'schema': {'type': 'integer', 'maximum': 65},
                  },
                  {r'$ref': '#/components/parameters/Key'},
                ],
              },
            },
          },
          schemas: const {},
        )
        ..['components'] = {
          'parameters': {
            'Key': {
              'name': 'X-API-Key',
              'in': 'header',
              'schema': {'type': 'string'},
            },
          },
        },
    );

    test('a declared query parameter, not a path or header one', () {
      const path = '/printers/{}/temperature/chamber';
      expect(const QueryParamSpec('POST', path, 'target').evaluate(d), isTrue);
      expect(
        const QueryParamSpec('POST', path, 'printer_id').evaluate(d),
        isFalse,
      );
      expect(
        const QueryParamSpec('POST', path, 'X-API-Key').evaluate(d),
        isFalse,
      );
      expect(const QueryParamSpec('POST', path, 'nope').evaluate(d), isFalse);
    });

    test('the maximum a parameter declares, as a whole number', () {
      const path = '/printers/{}/temperature/chamber';
      expect(const ParamMaxSpec('POST', path, 'target').evaluate(d), 65);
      expect(
        const ParamMaxSpec('POST', path, 'printer_id').evaluate(d),
        isNull,
      );
      expect(
        const ParamMaxSpec('POST', '/missing', 'target').evaluate(d),
        isNull,
      );
    });

    test('a bound that is not a whole number, or not there, is no bound', () {
      Map<String, Object?> with_(Object? maximum) => doc(
        paths: {
          '/api/v1/x': {
            'post': {
              'parameters': [
                {
                  'name': 't',
                  'in': 'query',
                  'schema': {'type': 'number', 'maximum': ?maximum},
                },
              ],
            },
          },
        },
      );
      expect(
        const ParamMaxSpec('POST', '/x', 't').evaluate(parse(with_(60.0))),
        60,
      );
      expect(
        const ParamMaxSpec('POST', '/x', 't').evaluate(parse(with_(60.5))),
        isNull,
      );
      expect(
        const ParamMaxSpec('POST', '/x', 't').evaluate(parse(with_('60'))),
        isNull,
      );
      expect(
        const ParamMaxSpec('POST', '/x', 't').evaluate(parse(with_(null))),
        isNull,
      );
    });
  });

  group('EnumValueSpec', () {
    final d = parse(
      doc(
        paths: {
          '/api/v1/queue/': {
            'post': {
              ...body({
                'properties': {
                  'bed_levelling': {r'$ref': '#/components/schemas/Tri'},
                  'kind': {
                    'type': 'string',
                    'pattern': r'^(hours|days|prints)$',
                  },
                },
              }),
              'parameters': [
                {
                  'name': 'mode',
                  'in': 'query',
                  'schema': {
                    'type': 'string',
                    'enum': ['a', 'b'],
                  },
                },
              ],
            },
          },
        },
        schemas: {
          'Tri': {
            'type': 'string',
            'enum': ['off', 'on', 'auto'],
          },
        },
      ),
    );

    test('a value of a body field enum, through a reference', () {
      expect(
        const EnumValueSpec(
          'POST',
          '/queue/',
          'bed_levelling',
          'auto',
        ).evaluate(d),
        isTrue,
      );
      expect(
        const EnumValueSpec(
          'POST',
          '/queue/',
          'bed_levelling',
          'sideways',
        ).evaluate(d),
        isFalse,
      );
    });

    test('a query parameter\'s enum', () {
      expect(
        const EnumValueSpec('POST', '/queue/', 'mode', 'b').evaluate(d),
        isTrue,
      );
      expect(
        const EnumValueSpec('POST', '/queue/', 'mode', 'c').evaluate(d),
        isFalse,
      );
    });

    test('a pydantic pattern is an enum spelled as an alternation', () {
      expect(
        const EnumValueSpec('POST', '/queue/', 'kind', 'prints').evaluate(d),
        isTrue,
      );
      expect(
        const EnumValueSpec('POST', '/queue/', 'kind', 'grams').evaluate(d),
        isFalse,
      );
      // A value that is only a substring of one is not one.
      expect(
        const EnumValueSpec('POST', '/queue/', 'kind', 'print').evaluate(d),
        isFalse,
      );
    });

    test('a field that is not there has no values', () {
      expect(
        const EnumValueSpec('POST', '/queue/', 'ghost', 'x').evaluate(d),
        isFalse,
      );
    });
  });

  group('DescriptionContainsSpec', () {
    test('a sentence anywhere in the operation', () {
      final d = parse(
        doc(
          paths: {
            '/api/v1/x': {
              'post': {
                'parameters': [
                  {
                    'name': 'n',
                    'in': 'query',
                    'description':
                        'so no per-model sign translation exists or is needed.',
                  },
                ],
              },
            },
          },
        ),
      );
      expect(
        const DescriptionContainsSpec(
          'POST',
          '/x',
          'no per-model sign translation exists',
        ).evaluate(d),
        isTrue,
      );
      expect(
        const DescriptionContainsSpec(
          'POST',
          '/x',
          'something else',
        ).evaluate(d),
        isFalse,
      );
      expect(
        const DescriptionContainsSpec('POST', '/y', 'anything').evaluate(d),
        isFalse,
      );
    });
  });

  group('combining', () {
    final yes = const RouteSpec('GET', '/yes');
    final no = const RouteSpec('GET', '/no');
    // Neither a document that lists routes, nor one that can be read: unknown.
    final d = parse(
      doc(
        paths: {
          '/api/v1/yes': {'get': <String, Object?>{}},
        },
      ),
    );
    final broken = parse(
      doc(
        paths: {
          '/api/v1/x': {
            'post': body({r'$ref': '#/components/schemas/Gone'}),
          },
          '/api/v1/yes': {'get': <String, Object?>{}},
        },
      ),
    );
    const unknown = RequestFieldSpec('POST', '/x', 'a');

    test('all: a no wins, then an unknown, then yes', () {
      expect(AllSpec([yes, yes]).evaluate(d), isTrue);
      expect(AllSpec([yes, no]).evaluate(d), isFalse);
      expect(AllSpec([unknown, yes]).evaluate(broken), isNull);
      expect(AllSpec([unknown, no]).evaluate(broken), isFalse);
    });

    test('any: a yes wins, then an unknown, then no', () {
      expect(AnySpec([no, yes]).evaluate(d), isTrue);
      expect(AnySpec([no, no]).evaluate(d), isFalse);
      expect(AnySpec([unknown, no]).evaluate(broken), isNull);
      expect(AnySpec([unknown, yes]).evaluate(broken), isTrue);
    });

    test('and / or read as the sentence they are', () {
      expect(yes.and(no).evaluate(d), isFalse);
      expect(no.or(yes).evaluate(d), isTrue);
    });

    test('a spec has one canonical text, and different questions differ', () {
      expect(
        const RouteSpec('GET', '/a').canonical,
        const RouteSpec('GET', '/a').canonical,
      );
      expect(
        const RouteSpec('GET', '/a').canonical,
        isNot(const RouteSpec('POST', '/a').canonical),
      );
      expect(AllSpec([yes, no]).canonical, isNot(AnySpec([yes, no]).canonical));
    });
  });

  group('what cannot be read is unknown, never no', () {
    OpenApiDocument post(
      Map<String, Object?> operation, {
      Map<String, Object?> components = const {},
    }) => parse({
      'paths': {
        '/api/v1/x': {'post': operation},
      },
      'components': components,
    });

    test('a parameter that is a dangling reference, for an enum', () {
      final d = post({
        'parameters': [
          {r'$ref': '#/components/parameters/Missing'},
        ],
      });

      expect(const EnumValueSpec('POST', '/x', 'a', 'b').evaluate(d), isNull);
    });

    test(
      'a request body that is a reference nothing resolves, for a field and an enum',
      () {
        final d = post({
          'requestBody': {r'$ref': '#/components/requestBodies/Gone'},
        });

        expect(const RequestFieldSpec('POST', '/x', 'a').evaluate(d), isNull);
        expect(const EnumValueSpec('POST', '/x', 'a', 'b').evaluate(d), isNull);
      },
    );

    test('a request body that is a reference something resolves is read', () {
      final d = post(
        {
          'requestBody': {r'$ref': '#/components/requestBodies/Create'},
        },
        components: {
          'requestBodies': {
            'Create': {
              'content': {
                'application/json': {
                  'schema': {
                    'properties': {
                      'label': {'type': 'string'},
                      'kind': {
                        'enum': ['a', 'b'],
                      },
                    },
                  },
                },
              },
            },
          },
        },
      );

      expect(const RequestFieldSpec('POST', '/x', 'label').evaluate(d), isTrue);
      expect(const RequestFieldSpec('POST', '/x', 'nope').evaluate(d), isFalse);
      expect(
        const EnumValueSpec('POST', '/x', 'kind', 'b').evaluate(d),
        isTrue,
      );
    });

    test('a body with no content map cannot be read either', () {
      final d = post({
        'requestBody': {'required': true},
      });

      expect(const RequestFieldSpec('POST', '/x', 'a').evaluate(d), isNull);
    });

    test('nesting past the depth that is followed', () {
      Map<String, Object?> deep(int n) => n == 0
          ? {
              'properties': {
                'a': {'type': 'string'},
              },
            }
          : {
              'allOf': [deep(n - 1)],
            };
      final d = post({
        'requestBody': {
          'content': {
            'application/json': {'schema': deep(12)},
          },
        },
      });

      expect(const RequestFieldSpec('POST', '/x', 'a').evaluate(d), isNull);
    });
  });

  group('a route listed twice', () {
    Map<String, Object?> real() => {
      'requestBody': {
        'content': {
          'application/json': {
            'schema': {
              'properties': {
                'label': {'type': 'string'},
              },
            },
          },
        },
      },
    };

    for (final bareFirst in [true, false]) {
      test(
        'the one that says more is the route, bare redirect ${bareFirst ? 'first' : 'last'}',
        () {
          final bare = {'post': <String, Object?>{}};
          final full = {'post': real()};
          final d = parse(
            doc(
              paths: bareFirst
                  ? {'/api/v1/queue': bare, '/api/v1/queue/': full}
                  : {'/api/v1/queue/': full, '/api/v1/queue': bare},
            ),
          );

          expect(
            const RequestFieldSpec('POST', '/queue/', 'label').evaluate(d),
            isTrue,
          );
        },
      );
    }
  });
}
