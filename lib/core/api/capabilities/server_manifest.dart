/// What the server's own OpenAPI document says it can do, reduced to the answers
/// to the app's questions and nothing else (docs/20-printbuddy-support.md §4.2).
///
/// The document is ~1.3 MB; the answers are about fifty booleans and one number.
/// Only the answers are kept: cached, handed to a gate, written to disk.
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../server_version.dart';
import 'capability_spec.dart';
import 'capability_specs.dart';

final class ServerManifest {
  const ServerManifest({required this.declared, this.chamberTargetMaxC});

  /// Reads every spec against [doc]. A spec that cannot read the document leaves
  /// no entry, and an absent entry is *unknown*, never no.
  static ServerManifest fromDocument(OpenApiDocument doc) {
    final declared = <String, bool>{};
    for (final entry in capabilitySpecs.entries) {
      final answer = entry.value.evaluate(doc);
      if (answer != null) declared[entry.key.name] = answer;
    }
    return ServerManifest(
      declared: declared,
      chamberTargetMaxC: chamberTargetSpec.evaluate(doc),
    );
  }

  /// `ServerFeature.name` → what the document says. Only findings: a feature the
  /// document could not answer is not in the map.
  final Map<String, bool> declared;

  /// The `maximum` the document puts on the chamber `target`, as it says it;
  /// [chamberMaxTargetC] is what the app believes.
  final int? chamberTargetMaxC;

  /// `true` / `false` as the document says, `null` when it could not tell.
  bool? declares(ServerFeature feature) => declared[feature.name];

  /// The hottest chamber target to offer: the document's bound, never above
  /// [chamberTargetCeilingC] and never a nonsense one, and today's legacy 60
  /// where the document says nothing. A wrong ceiling here is an unaccepted
  /// request (the server answers 422), not a hotter chamber — and the ceiling is
  /// there so a misconfigured schema cannot raise a heater target the app has
  /// never seen on any measured server.
  int get chamberMaxTargetC {
    final said = chamberTargetMaxC;
    if (said == null || said <= 0) return ServerVersion.chamberMaxTargetLegacyC;
    return said > chamberTargetCeilingC ? chamberTargetCeilingC : said;
  }

  Map<String, Object?> toJson() => {
    'declared': declared,
    if (chamberTargetMaxC != null) 'chamberTargetMaxC': chamberTargetMaxC,
  };

  /// Tolerant: a blob from another version reads as what it still holds.
  static ServerManifest? fromJson(Object? json) {
    if (json is! Map) return null;
    final raw = json['declared'];
    if (raw is! Map) return null;
    final declared = <String, bool>{
      for (final e in raw.entries)
        if (e.key is String && e.value is bool)
          e.key as String: e.value as bool,
    };
    final max = json['chamberTargetMaxC'];
    return ServerManifest(
      declared: declared,
      chamberTargetMaxC: max is int ? max : null,
    );
  }
}

/// Decodes and reduces a document in one go, for an isolate: a top-level
/// function over a string, so it can be handed across. `null` for something
/// that is not an OpenAPI document (a proxy's page, a disabled `/openapi.json`) or
/// one that answers none of the questions.
ServerManifest? reduceManifest(String documentText) {
  final Object? json;
  try {
    json = jsonDecode(documentText);
  } on FormatException {
    return null;
  }
  final doc = OpenApiDocument.tryParse(json);
  if (doc == null) return null;
  final manifest = ServerManifest.fromDocument(doc);
  // A document that lists no routes (a server still starting, a stub) answers
  // nothing, and an empty manifest is not "a server with none of these": it must
  // not replace one that was good.
  final answersNothing =
      manifest.declared.isEmpty && manifest.chamberTargetMaxC == null;
  return answersNothing ? null : manifest;
}

/// A digest of every question the app asks. The cache key carries it, so a build
/// of the app that asks something new reads the document again instead of
/// believing answers to a different question.
String specSetHash() => _specSetHash;

final String _specSetHash = () {
  final canonical = canonicalCatalogue({
    for (final e in capabilitySpecs.entries) e.key.name: e.value.canonical,
    'chamberTarget': chamberTargetSpec.canonical,
    // The ceiling is part of what a manifest says, so changing it changes the key.
    'chamberCeiling': 'ceiling($chamberTargetCeilingC)',
  });
  return sha256.convert(utf8.encode(canonical)).toString().substring(0, 16);
}();
