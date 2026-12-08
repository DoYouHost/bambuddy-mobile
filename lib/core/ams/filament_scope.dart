/// Which filaments the signed-in user may print with (#3522): the web's
/// `utils/filamentScope.ts`, which mirrors `core/filament_scope.py`. The server
/// enforces these rules; the app only shows ahead of time what it would do.
library;

import 'package:app_util/app_util.dart';
import 'package:flutter/foundation.dart';

import '../models/filament_requirement.dart';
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

/// `describe_filament`: `TYPE (ID)`, `TYPE` or `ID`, so the app and the
/// server's 403 name a filament alike.
String filamentName(String? type, String? filamentId) {
  final kind = (type ?? '').trim();
  final id = (filamentId ?? '').trim();
  if (kind.isEmpty) return id;
  return id.isEmpty ? kind : '$kind ($id)';
}

/// The filaments of a file `POST /queue/` would refuse, each named once.
/// [overrides] is the payload the job is sent with (`judged_requirements`): an
/// overridden slot is judged as its override names it, with a filament id only
/// for a forced colour, and one left without an id is not judged at all.
List<String> blockedFilaments(
  List<FilamentRequirement> requirements,
  List<Map<String, dynamic>>? overrides,
  List<FilamentPolicy>? policies,
) {
  if (policies == null) return const [];
  final bySlot = {
    for (final o in overrides ?? const <Map<String, dynamic>>[])
      o['slot_id']: o,
  };
  final names = <String>{};
  for (final req in requirements) {
    final override = bySlot[req.slotId];
    var type = req.type;
    var id = req.trayInfoIdx;
    if (override != null) {
      id = override['force_color_match'] == true
          ? toStringOrNull(override['tray_info_idx'])?.trim()
          : null;
      if (id == null || id.isEmpty) continue;
      type = toStringOrNull(override['type']);
    }
    if (!filamentAllowed(policies, type, id)) {
      names.add(filamentName(type, id));
    }
  }
  return [...names];
}

/// A group's own filament setting, as `GroupResponse` serves it and the create
/// and update bodies take it.
@immutable
class GroupFilamentAccess {
  const GroupFilamentAccess({
    this.limited = false,
    this.mode = 'block',
    this.rules = const [],
  });

  /// Null for a server without filament rules: no `restrict_filaments` key.
  static GroupFilamentAccess? from(Map<String, dynamic> json) =>
      json['restrict_filaments'] is bool
      ? GroupFilamentAccess(
          limited: json['restrict_filaments'] == true,
          mode: toStringOrNull(json['filament_rule_mode']) ?? 'block',
          rules: parseJsonList(json['filament_rules'], FilamentRule.fromJson),
        )
      : null;

  final bool limited;
  final String mode;
  final List<FilamentRule> rules;

  Map<String, dynamic> toJson() => {
    'restrict_filaments': limited,
    'filament_rule_mode': mode,
    'filament_rules': [for (final r in rules) r.toJson()],
  };
}

/// `withFilamentRule`: [rules] with one more, trimmed, a material upper-cased,
/// never twice. The same list when there is nothing to add.
List<FilamentRule> withFilamentRule(
  List<FilamentRule> rules,
  String match,
  String value,
) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return rules;
  final stored = match == 'material' ? trimmed.toUpperCase() : trimmed;
  final known = rules.any(
    (r) => r.match == match && r.value.toUpperCase() == stored.toUpperCase(),
  );
  return known ? rules : [...rules, FilamentRule(match, stored)];
}
