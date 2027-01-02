/// A capability written once, as a question about the server's own OpenAPI
/// document, true for every server at once (docs/20-printbuddy-support.md §4.2).
///
/// The answer is three-valued. `true` and `false` are findings: the document was
/// read and the route or field is there, or is not. `null` is "this predicate
/// cannot read this document" (not a document, a `$ref` that leads nowhere), and
/// never means no: a caller that gets `null` falls through to the next rung.
library;

import 'dart:convert';

import 'package:collection/collection.dart';

/// The `/openapi.json` of a server, read through the one set of questions the
/// specs ask. Built on the decoded JSON; owns nothing but the lookups.
final class OpenApiDocument {
  OpenApiDocument._(this._paths, this._root);

  /// `null` when [json] is not an OpenAPI document at all, so that a proxy's
  /// error page reads as unknown rather than as a server with no routes.
  static OpenApiDocument? tryParse(Object? json) {
    if (json is! Map) return null;
    final paths = json['paths'];
    if (paths is! Map) return null;
    final byShape = <String, Map<Object?, Object?>>{};
    for (final entry in paths.entries) {
      final key = entry.key;
      final item = entry.value;
      if (key is! String || item is! Map) continue;
      // FastAPI lists a route with and without its trailing slash as two
      // entries; they are one route, and one of them may be the bare redirect.
      final merged = byShape.putIfAbsent(_shapeOf(key), () => {});
      for (final method in item.entries) {
        final had = merged[method.key];
        // Two entries for one method: the one that says more is the route, the
        // other a bare redirect, whichever is listed first.
        if (had == null || _weight(method.value) > _weight(had)) {
          merged[method.key] = method.value;
        }
      }
    }
    return OpenApiDocument._(byShape, json.cast<Object?, Object?>());
  }

  final Map<String, Map<Object?, Object?>> _paths;
  final Map<Object?, Object?> _root;

  static const _prefix = '/api/v1';

  static int _weight(Object? operation) => jsonEncode(operation).length;

  /// A route as the specs name it: no `/api/v1`, no trailing slash, and every
  /// path parameter as `{}` — FastAPI names them per route (`{printer_id}`,
  /// `{id}`), and a fork may rename one without changing the route.
  static String _shapeOf(String path) {
    var p = path;
    if (p.startsWith(_prefix)) p = p.substring(_prefix.length);
    p = p.replaceAll(RegExp(r'\{[^}]*\}'), '{}');
    if (p.length > 1 && p.endsWith('/')) p = p.substring(0, p.length - 1);
    return p;
  }

  /// The path item of [path], in the shape the specs write ([_shapeOf]).
  Map<Object?, Object?>? pathItem(String path) => _paths[_shapeOf(path)];

  /// The operation, or `null` when the route or the method is not there.
  Map<Object?, Object?>? operation(String method, String path) {
    final op = pathItem(path)?[method.toLowerCase()];
    return op is Map ? op.cast<Object?, Object?>() : null;
  }

  /// Whether the document is complete enough to answer "absent". A route that is
  /// not listed is only *absent* in a document that lists routes at all.
  bool get hasRoutes => _paths.isNotEmpty;

  /// The schema [node] stands for, with `$ref` followed. `null` for a dangling
  /// reference or something that is not a schema.
  Map<Object?, Object?>? resolve(Object? node, [int depth = 0]) {
    if (node is! Map || depth > 16) return null;
    final ref = node[r'$ref'];
    if (ref is String) {
      if (!ref.startsWith('#/')) return null;
      Object? at = _root;
      for (final part in ref.substring(2).split('/')) {
        if (at is! Map) return null;
        at = at[part.replaceAll('~1', '/').replaceAll('~0', '~')];
      }
      return resolve(at, depth + 1);
    }
    return node.cast<Object?, Object?>();
  }

  /// Every schema a node is made of: itself and what `allOf`, `anyOf` and `oneOf`
  /// add, which is how an optional or inherited field is spelled. [unreadable] is
  /// set when a branch could not be followed, so the caller can say `null`
  /// instead of a no it cannot stand behind.
  Iterable<Map<Object?, Object?>> parts(
    Object? node, {
    required void Function() unreadable,
    int depth = 0,
  }) sync* {
    final schema = resolve(node);
    if (schema == null) {
      unreadable();
      return;
    }
    yield schema;
    if (depth > 8) {
      // Nesting this deep is not followed; a schema that goes on past it cannot
      // be said to lack a field.
      if (const ['allOf', 'anyOf', 'oneOf'].any(schema.containsKey)) {
        unreadable();
      }
      return;
    }
    for (final key in const ['allOf', 'anyOf', 'oneOf']) {
      final branches = schema[key];
      if (branches is! List) continue;
      for (final branch in branches) {
        // A branch that is only `{"type": "null"}` carries nothing to read.
        if (branch is Map &&
            branch[r'$ref'] == null &&
            branch['type'] == 'null') {
          continue;
        }
        yield* parts(branch, unreadable: unreadable, depth: depth + 1);
      }
    }
  }
}

/// One question about a document.
sealed class CapabilitySpec {
  const CapabilitySpec();

  /// `true` / `false`: found. `null`: this document cannot answer it.
  bool? evaluate(OpenApiDocument doc);

  /// A stable text of the question, which is what a change of spec is measured
  /// by (the manifest cache key hashes every spec's [canonical]).
  String get canonical;

  /// Written out so a catalogue reads as a sentence: `a.and(b)`.
  CapabilitySpec and(CapabilitySpec other) => AllSpec([this, other]);
  CapabilitySpec or(CapabilitySpec other) => AnySpec([this, other]);

  @override
  String toString() => canonical;
}

/// `METHOD /path` is in the document.
final class RouteSpec extends CapabilitySpec {
  const RouteSpec(this.method, this.path);

  final String method;
  final String path;

  @override
  bool? evaluate(OpenApiDocument doc) =>
      doc.hasRoutes ? doc.operation(method, path) != null : null;

  @override
  String get canonical => 'route($method $path)';
}

/// A field of the JSON body the route takes.
///
/// A server whose model has no such field takes the key and drops it — the
/// silent drop that forced the version gates — so its absence from the schema
/// *is* the drop, and presence is a model that honours it.
final class RequestFieldSpec extends CapabilitySpec {
  const RequestFieldSpec(this.method, this.path, this.field);

  final String method;
  final String path;
  final String field;

  @override
  bool? evaluate(OpenApiDocument doc) {
    final op = doc.operation(method, path);
    if (op == null) return doc.hasRoutes ? false : null;
    final body = _requestBody(doc, op);
    if (body == null) return op['requestBody'] == null ? false : null;
    final content = body['content'];
    if (content is! Map) return null;
    return _fieldIn(doc, _jsonSchema(content), field);
  }

  @override
  String get canonical => 'requestField($method $path $field)';
}

/// A field of the JSON the route answers with on success (`200`, `201`; an array
/// is read through its items).
final class ResponseFieldSpec extends CapabilitySpec {
  const ResponseFieldSpec(this.method, this.path, this.field);

  final String method;
  final String path;
  final String field;

  @override
  bool? evaluate(OpenApiDocument doc) {
    final op = doc.operation(method, path);
    if (op == null) return doc.hasRoutes ? false : null;
    final responses = op['responses'];
    if (responses is! Map) return null;
    for (final status in const ['200', '201', '202', 'default']) {
      final response = responses[status];
      if (response is! Map) continue;
      final content = response['content'];
      if (content is! Map) continue;
      return _fieldIn(doc, _jsonSchema(content), field, throughItems: true);
    }
    return null;
  }

  @override
  String get canonical => 'responseField($method $path $field)';
}

/// A query parameter the route declares.
final class QueryParamSpec extends CapabilitySpec {
  const QueryParamSpec(this.method, this.path, this.name);

  final String method;
  final String path;
  final String name;

  @override
  bool? evaluate(OpenApiDocument doc) {
    final op = doc.operation(method, path);
    if (op == null) return doc.hasRoutes ? false : null;
    final params = _parameters(doc, op);
    if (params == null) return null;
    return params.any((p) => p['in'] == 'query' && p['name'] == name);
  }

  @override
  String get canonical => 'queryParam($method $path $name)';
}

/// [value] is one of the values a body field or a query parameter allows.
final class EnumValueSpec extends CapabilitySpec {
  const EnumValueSpec(this.method, this.path, this.field, this.value);

  final String method;
  final String path;

  /// A body field, or a query parameter when the route has no body field of it.
  final String field;
  final String value;

  @override
  bool? evaluate(OpenApiDocument doc) {
    final op = doc.operation(method, path);
    if (op == null) return doc.hasRoutes ? false : null;
    var readable = true;
    void unreadable() => readable = false;

    final candidates = <Object?>[];
    final params = _parameters(doc, op);
    if (params == null) {
      unreadable();
    } else {
      for (final p in params) {
        if (p['name'] == field) candidates.add(p['schema']);
      }
    }
    if (op['requestBody'] != null) {
      final body = _requestBody(doc, op);
      final content = body?['content'];
      if (content is! Map) {
        unreadable();
      } else {
        final schema = _jsonSchema(content);
        for (final part in doc.parts(schema, unreadable: unreadable)) {
          final props = part['properties'];
          if (props is Map && props[field] != null) {
            candidates.add(props[field]);
          }
        }
      }
    }
    for (final candidate in candidates) {
      for (final part in doc.parts(candidate, unreadable: unreadable)) {
        final values = part['enum'];
        if (values is List && values.contains(value)) return true;
        final constant = part['const'];
        if (constant == value) return true;
        // `^(hours|days|prints)$`: a value spelled as a pattern's alternation,
        // which is how a pydantic `pattern=` field lists what it takes.
        final pattern = part['pattern'];
        if (pattern is String && _alternatives(pattern).contains(value)) {
          return true;
        }
      }
    }
    // A field that is not there at all has no value to offer; one that is there
    // but whose enum could not be followed is not a no.
    return readable ? false : null;
  }

  @override
  String get canonical => 'enumValue($method $path $field=$value)';
}

/// The words of a `^(a|b|c)$` pattern, split on its alternation. Anything more
/// elaborate than literal words reads as no alternatives: a pattern is matched,
/// not parsed.
Set<String> _alternatives(String pattern) {
  final m = RegExp(r'^\^?\(?([A-Za-z0-9_.|-]+)\)?\$?$').firstMatch(pattern);
  return m == null ? const {} : m.group(1)!.split('|').toSet();
}

/// A sentence the route's own description carries, for the one kind of fact only
/// a description states. The whole path item is searched rather than a parameter
/// walked, so a reshaped schema cannot turn a known answer into an unknown one.
final class DescriptionContainsSpec extends CapabilitySpec {
  const DescriptionContainsSpec(this.method, this.path, this.text);

  final String method;
  final String path;
  final String text;

  @override
  bool? evaluate(OpenApiDocument doc) {
    final op = doc.operation(method, path);
    if (op == null) return doc.hasRoutes ? false : null;
    return jsonEncode(op).contains(text);
  }

  @override
  String get canonical => 'descriptionContains($method $path "$text")';
}

/// Every one holds. A `false` anywhere is a no; otherwise a `null` anywhere is
/// unknown.
final class AllSpec extends CapabilitySpec {
  const AllSpec(this.parts);

  final List<CapabilitySpec> parts;

  @override
  bool? evaluate(OpenApiDocument doc) {
    var unknown = false;
    for (final part in parts) {
      final answer = part.evaluate(doc);
      if (answer == false) return false;
      if (answer == null) unknown = true;
    }
    return unknown ? null : true;
  }

  @override
  String get canonical => 'all(${parts.map((p) => p.canonical).join(', ')})';
}

/// One holds. A `true` anywhere is a yes; otherwise a `null` anywhere is unknown.
final class AnySpec extends CapabilitySpec {
  const AnySpec(this.parts);

  final List<CapabilitySpec> parts;

  @override
  bool? evaluate(OpenApiDocument doc) {
    var unknown = false;
    for (final part in parts) {
      final answer = part.evaluate(doc);
      if (answer == true) return true;
      if (answer == null) unknown = true;
    }
    return unknown ? null : false;
  }

  @override
  String get canonical => 'any(${parts.map((p) => p.canonical).join(', ')})';
}

/// A value the document bounds: the `maximum` a query parameter declares. The
/// one number the app takes from a document (the chamber target ceiling), read
/// the same way a flag is and capped by the caller.
final class ParamMaxSpec {
  const ParamMaxSpec(this.method, this.path, this.name);

  final String method;
  final String path;
  final String name;

  /// The integer `maximum`, or `null` when the document does not say (or says
  /// something that is not a whole number).
  int? evaluate(OpenApiDocument doc) {
    final op = doc.operation(method, path);
    if (op == null) return null;
    final params = _parameters(doc, op);
    if (params == null) return null;
    for (final p in params) {
      if (p['in'] != 'query' || p['name'] != name) continue;
      // A branch that cannot be followed just offers no bound: the caller's
      // fallback is the answer, so there is nothing to report.
      for (final part in doc.parts(p['schema'], unreadable: () {})) {
        final max = part['maximum'];
        if (max is int) return max;
        if (max is double && max == max.truncateToDouble()) return max.toInt();
      }
      return null;
    }
    return null;
  }

  String get canonical => 'paramMax($method $path $name)';
}

/// The request body of [op], with a `$ref` to `components/requestBodies`
/// followed; `null` when there is none or it cannot be read.
Map<Object?, Object?>? _requestBody(
  OpenApiDocument doc,
  Map<Object?, Object?> op,
) {
  final raw = op['requestBody'];
  return raw == null ? null : doc.resolve(raw);
}

/// The JSON schema of a `content` map, or null.
Object? _jsonSchema(Map<Object?, Object?> content) {
  for (final entry in content.entries) {
    final type = entry.key;
    if (type is String && type.contains('json')) {
      final media = entry.value;
      if (media is Map) return media['schema'];
    }
  }
  // A multipart upload names its fields the same way.
  final form =
      content['multipart/form-data'] ??
      content['application/x-www-form-urlencoded'];
  return form is Map ? form['schema'] : null;
}

bool? _fieldIn(
  OpenApiDocument doc,
  Object? schema,
  String field, {
  bool throughItems = false,
}) {
  if (schema == null) return null;
  var readable = true;
  void unreadable() => readable = false;
  final nested = field.split('.');
  return _walk(doc, schema, nested, throughItems, unreadable) ??
      (readable ? false : null);
}

/// `true` when [path] resolves through properties (and, for responses, array
/// items); `null` on the first branch that cannot be read and found nothing.
bool? _walk(
  OpenApiDocument doc,
  Object? schema,
  List<String> path,
  bool throughItems,
  void Function() unreadable,
) {
  for (final part in doc.parts(schema, unreadable: unreadable)) {
    final props = part['properties'];
    if (props is Map && props.containsKey(path.first)) {
      if (path.length == 1) return true;
      final found = _walk(
        doc,
        props[path.first],
        path.sublist(1),
        throughItems,
        unreadable,
      );
      if (found == true) return true;
    }
    if (throughItems && part['items'] != null) {
      final found = _walk(doc, part['items'], path, throughItems, unreadable);
      if (found == true) return true;
    }
  }
  return null;
}

List<Map<Object?, Object?>>? _parameters(
  OpenApiDocument doc,
  Map<Object?, Object?> op,
) {
  final raw = op['parameters'];
  if (raw == null) return const [];
  if (raw is! List) return null;
  final out = <Map<Object?, Object?>>[];
  for (final item in raw) {
    final p = doc.resolve(item);
    if (p == null) return null;
    out.add(p);
  }
  return out;
}

/// A stable digest input for a whole catalogue: every question in a fixed order.
String canonicalCatalogue(Map<String, String> entries) => [
  for (final key in entries.keys.sorted()) '$key=${entries[key]}',
].join('\n');
