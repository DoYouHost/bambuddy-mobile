/// Which filaments the signed-in user may print with (#3522): the web's
/// `utils/filamentScope.ts`, which mirrors `core/filament_scope.py`. The server
/// enforces these rules; the app only shows ahead of time what it would do.
library;

import 'package:app_util/app_util.dart';
import 'package:flutter/foundation.dart';

import 'filament_mapping.dart';

/// A material type (`match: material`) or a slicer filament id
/// (`match: filament_id`).
@immutable
class FilamentRule {
  const FilamentRule(this.match, this.value);

  factory FilamentRule.fromJson(Map<String, dynamic> json) => FilamentRule(
    toStringOrNull(json['match']) ?? '',
    toStringOrNull(json['value']) ?? '',
  );

  final String match;
  final String value;

  Map<String, dynamic> toJson() => {'match': match, 'value': value};
}

/// One limited group's rules (`FilamentPolicyBrief`). [mode] is `allow` or
/// `block`; anything else counts as `block`, as on the server.
@immutable
class FilamentPolicy {
  const FilamentPolicy({required this.mode, this.rules = const []});

  factory FilamentPolicy.fromJson(Map<String, dynamic> json) => FilamentPolicy(
    mode: toStringOrNull(json['mode']) ?? 'block',
    rules: parseJsonList(json['rules'], FilamentRule.fromJson),
  );

  final String mode;
  final List<FilamentRule> rules;

  Map<String, dynamic> toJson() => {
    'mode': mode,
    'rules': [for (final r in rules) r.toJson()],
  };

  /// `filament_policies` as it arrives: null (or no key, an older server) is
  /// "every filament", an empty list is "none".
  static List<FilamentPolicy>? listFrom(Object? json) =>
      json is List ? parseJsonList(json, FilamentPolicy.fromJson) : null;
}

String _norm(String? value) => (value ?? '').trim().toUpperCase();

/// `filamentAllowed`: any one of [policies] is enough, and a filament with
/// neither a type nor an id cannot be judged.
bool filamentAllowed(
  List<FilamentPolicy>? policies,
  String? type,
  String? filamentId,
) {
  if (policies == null) return true;
  final t = _norm(type);
  final id = _norm(filamentId);
  if (t.isEmpty && id.isEmpty) return true;
  return policies.any((policy) {
    final hit = policy.rules.any((rule) {
      final wanted = _norm(rule.value);
      if (wanted.isEmpty) return false;
      return rule.match == 'material'
          ? canonicalFilamentType(t) == canonicalFilamentType(wanted)
          : id == wanted;
    });
    return policy.mode == 'allow' ? hit : !hit;
  });
}
