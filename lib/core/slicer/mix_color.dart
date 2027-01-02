import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart' show rootBundle;

/// The colour of a mixed filament, computed the way Bambu Studio does (#3919).
///
/// A port of `frontend/src/utils/filamentMixer.ts` of the server's web UI, which
/// is itself a port of `blend_color_multi` (src/libslic3r/FilamentMixer.cpp) and
/// `lookup_measured_blend_color` (src/libslic3r/ColorDecomposeRecipe.cpp) of
/// Bambu Studio v02.09.02.62 (AGPL-3.0, as this app is): first the measured blends
/// of Studio's `standard_color_recipes.json` (the exact ratio, else interpolated in
/// Lab), then the FilamentMixer polynomial model (MIT, `assets/slicer/PROVENANCE`),
/// blending the components pairwise in order. Studio stores this colour as the
/// mix's `filament_colour`, so a mix tuned here shows what Studio would show.
///
/// Every line that looks needlessly exact is: the answer has to be Studio's, to
/// the digit, so the sort is the C++ library's own, `t` is single precision, and
/// halves round away from zero. `test/core/slicer/mix_color_test.dart` replays what
/// the web's code answers (`test/fixtures/mix_color_vectors.json`).
class MixColorizer {
  MixColorizer._(this._powers, this._coef, this._intercept, this._index);

  /// From the two asset files' text. [recipes] may be null, which leaves the
  /// polynomial model alone (the web's answer until its table has loaded).
  factory MixColorizer.parse(String? recipes, String model) {
    final m = jsonDecode(model) as Map<String, dynamic>;
    return MixColorizer._(
      [
        for (final row in m['powers'] as List)
          [for (final v in row as List) (v as num).toInt()],
      ],
      [
        for (final row in m['coef'] as List)
          [for (final v in row as List) (v as num).toDouble()],
      ],
      [for (final v in m['intercept'] as List) (v as num).toDouble()],
      recipes == null ? null : _indexOf(jsonDecode(recipes)),
    );
  }

  /// Reads the bundled assets off the UI thread. Null when they cannot be read,
  /// which is a build error and not a server problem: callers keep the colour the
  /// project gave the mix.
  static Future<MixColorizer?> load({
    Future<String> Function(String key)? readAsset,
  }) async {
    final read = readAsset ?? rootBundle.loadString;
    try {
      final recipes = await read('assets/slicer/mix-recipes.json');
      final model = await read('assets/slicer/mix-model.json');
      return await compute(_parseOnce, (recipes, model));
    } on Object {
      return null;
    }
  }

  final List<List<int>> _powers;
  final List<List<double>> _coef;
  final List<double> _intercept;
  final Map<String, List<_Anchor>>? _index;

  /// The colour of [colors] (`#RRGGBB`) in proportion to [weights] (any scale),
  /// as `#RRGGBB`. Weights are scaled to integers as Studio's dialog does
  /// (ratio * 10000).
  String mix(List<String> colors, List<double> weights) {
    final ints = [for (final w in weights) _lround(w * 10000)];
    if (colors.length >= 2 && colors.length == ints.length) {
      final measured = _lookupMeasured(colors, ints);
      if (measured != null) return measured;
    }
    if (colors.isEmpty) return '#000000';
    if (colors.length == 1) {
      return _toHex(_parseHex(colors[0]) ?? const [128, 128, 128]);
    }

    var rgb = const [128, 128, 128];
    var accumulated = 0;
    for (var i = 0; i < colors.length && i < ints.length; i++) {
      if (ints[i] <= 0) continue;
      final c = _parseHex(colors[i]) ?? const [128, 128, 128];
      if (accumulated == 0) {
        rgb = c;
        accumulated = ints[i];
      } else {
        final total = accumulated + ints[i];
        rgb = _lerp(
          rgb,
          c,
          _f32(_f32(ints[i].toDouble()) / _f32(total.toDouble())),
        );
        accumulated = total;
      }
    }
    return accumulated == 0 ? '#000000' : _toHex(rgb);
  }

  /// FilamentMixer's `lerp`: [t] is single precision, as Studio passes it.
  List<int> _lerp(List<int> c1, List<int> c2, double t) {
    if (t <= 0.0) return c1;
    if (t >= 1.0) return c2;
    final x = [
      c1[0].toDouble(),
      c1[1].toDouble(),
      c1[2].toDouble(),
      c2[0].toDouble(),
      c2[1].toDouble(),
      c2[2].toDouble(),
      t,
    ];
    final features = List<double>.filled(_powers.length, 0);
    for (var i = 0; i < _powers.length; i++) {
      var val = 1.0;
      for (var j = 0; j < 7; j++) {
        final exp = _powers[i][j];
        if (exp != 0) {
          var p = 1.0;
          for (var e = 0; e < exp; e++) {
            p *= x[j];
          }
          val *= p;
        }
      }
      features[i] = val;
    }
    final out = [0, 0, 0];
    for (var c = 0; c < 3; c++) {
      var sum = _intercept[c];
      for (var i = 0; i < _powers.length; i++) {
        sum += features[i] * _coef[i][c];
      }
      out[c] = sum.truncate().clamp(0, 255);
    }
    return out;
  }

  String? _lookupMeasured(List<String> hexes, List<int> weights) {
    final index = _index;
    if (index == null || hexes.length < 2 || hexes.length != weights.length) {
      return null;
    }
    final canon = _canonicalize(hexes, weights);
    if (canon == null) return null;
    final ratios = canon.ratios;

    // Normalize to a sum of 100; the rounding remainder goes to the largest.
    final sum = ratios.fold<int>(0, (s, r) => s + r);
    if (sum > 0 && sum != 100) {
      var newSum = 0;
      for (var i = 0; i < ratios.length; i++) {
        ratios[i] = _lround(ratios[i] * 100.0 / sum);
        newSum += ratios[i];
      }
      if (newSum != 100) {
        var max = 0;
        for (var i = 1; i < ratios.length; i++) {
          if (ratios[i] > ratios[max]) max = i;
        }
        ratios[max] += 100 - newSum;
      }
    }

    final anchors = index[canon.key];
    if (anchors == null) return null;
    for (final a in anchors) {
      if (a.ratios.length == ratios.length &&
          Iterable<int>.generate(
            ratios.length,
          ).every((i) => a.ratios[i] == ratios[i])) {
        return a.hex;
      }
    }
    if (anchors.length < 2) return null;

    if (hexes.length == 2) {
      // Linear in Lab along the first ratio; past the ends, the end segment
      // extended. A stable sort: equal ratios keep the file's order.
      final byRatio = [...anchors];
      mergeSort(byRatio, compare: (a, b) => a.ratios[0] - b.ratios[0]);
      final x = ratios[0];
      var lo = 0;
      while (lo + 2 < byRatio.length && byRatio[lo + 1].ratios[0] <= x) {
        lo++;
      }
      final a0 = byRatio[lo];
      final a1 = byRatio[lo + 1];
      final span = a1.ratios[0] - a0.ratios[0];
      final t = span > 0 ? (x - a0.ratios[0]) / span : 0.0;
      return _labToHex(
        a0.l + t * (a1.l - a0.l),
        a0.a + t * (a1.a - a0.a),
        a0.b + t * (a1.b - a0.b),
      );
    }

    // Three or more: inverse-distance weighting (p = 2) over the three nearest
    // anchors in the plane of the first two ratios.
    final ra = ratios[0];
    final rb = ratios[1];
    final dists = <(double, _Anchor)>[];
    for (final a in anchors) {
      final d = math.sqrt(
        math.pow(ra - a.ratios[0], 2.0) + math.pow(rb - a.ratios[1], 2.0),
      );
      if (d == 0.0) return a.hex;
      dists.add((d, a));
    }
    final k = math.min(3, dists.length);
    _partialSort(dists, k, (x, y) => x.$1 < y.$1);
    var numL = 0.0, numA = 0.0, numB = 0.0, den = 0.0;
    for (var j = 0; j < k; j++) {
      final w = 1.0 / (dists[j].$1 * dists[j].$1);
      numL += w * dists[j].$2.l;
      numA += w * dists[j].$2.a;
      numB += w * dists[j].$2.b;
      den += w;
    }
    return _labToHex(numL / den, numA / den, numB / den);
  }
}

class _Anchor {
  _Anchor(this.ratios, this.l, this.a, this.b, this.hex);

  final List<int> ratios;
  final double l, a, b;
  final String hex;
}

MixColorizer _parseOnce((String, String) sources) =>
    MixColorizer.parse(sources.$1, sources.$2);

Map<String, List<_Anchor>> _indexOf(Object? file) {
  final built = <String, List<_Anchor>>{};
  final entries = (file as Map<String, dynamic>)['entries'] as List;
  for (final raw in entries) {
    final e = raw as Map<String, dynamic>;
    final canon = _canonicalize(
      [for (final c in e['c'] as List) c as String],
      [for (final r in e['r'] as List) (r as num).toInt()],
    );
    if (canon == null) continue;
    final lab = e['lab'] as List;
    (built[canon.key] ??= []).add(
      _Anchor(
        canon.ratios,
        (lab[0] as num).toDouble(),
        (lab[1] as num).toDouble(),
        (lab[2] as num).toDouble(),
        e['hex'] as String,
      ),
    );
  }
  return built;
}

final _hex = RegExp(r'^#([0-9a-fA-F]{2})([0-9a-fA-F]{2})([0-9a-fA-F]{2})');

List<int>? _parseHex(String hex) {
  final m = _hex.firstMatch(hex);
  if (m == null) return null;
  return [for (var i = 1; i <= 3; i++) int.parse(m[i]!, radix: 16)];
}

String _toHex(List<int> rgb) =>
    '#${[for (final v in rgb) v.toRadixString(16).toUpperCase().padLeft(2, '0')].join()}';

/// C++ `std::lround`: half away from zero, which is what Dart's `round` does.
int _lround(double x) => x.round();

final _single = Float32List(1);

/// JavaScript's `Math.fround`.
double _f32(double x) {
  _single[0] = x;
  return _single[0];
}

/// Pairs of (normalized hex, ratio) sorted as `std::sort` sorts a `std::pair`: by
/// hex (ASCII), then ratio. The key, the concatenated hexes, encodes the count.
({String key, List<int> ratios})? _canonicalize(
  List<String> hexes,
  List<int> ratios,
) {
  if (hexes.isEmpty || hexes.length != ratios.length) return null;
  final pairs = <(String, int)>[];
  for (var i = 0; i < hexes.length; i++) {
    final rgb = _parseHex(hexes[i]);
    if (rgb == null) return null;
    pairs.add((_toHex(rgb), ratios[i]));
  }
  pairs.sort((x, y) {
    final c = x.$1.compareTo(y.$1);
    return c != 0 ? c : x.$2 - y.$2;
  });
  return (
    key: pairs.map((p) => p.$1).join(),
    ratios: [for (final p in pairs) p.$2],
  );
}

String _labToHex(double l, double a, double b) {
  double fInv(double t) {
    const eps = 216.0 / 24389.0;
    const kappa = 24389.0 / 27.0;
    final t3 = t * t * t;
    return t3 > eps ? t3 : (t * 116.0 - 16.0) / kappa;
  }

  final fy = (l + 16.0) / 116.0;
  final fx = a / 500.0 + fy;
  final fz = fy - b / 200.0;
  final x = 0.95047 * fInv(fx);
  final y = 1.0 * fInv(fy);
  final z = 1.08883 * fInv(fz);
  final r = 3.2406 * x - 1.5372 * y - 0.4986 * z;
  final g = -0.9689 * x + 1.8758 * y + 0.0415 * z;
  final bl = 0.0557 * x - 0.204 * y + 1.057 * z;
  double gamma(double c) {
    final v = math.max(0.0, math.min(1.0, c));
    return v <= 0.0031308 ? 12.92 * v : 1.055 * math.pow(v, 1.0 / 2.4) - 0.055;
  }

  int u8(double c) => _lround(gamma(c) * 255.0).clamp(0, 255);
  return _toHex([u8(r), u8(g), u8(bl)]);
}

/// Floor division by two: `Math.floor(n / 2)`, which differs from `~/` below zero.
int _half(int n) => (n / 2).floor();

/// libstdc++'s `std::partial_sort` (a heap select, then a heap sort of the first
/// [k]), so anchors at exactly the same distance are picked as Studio picks them:
/// a stable sort keeps a different one of a tie.
void _partialSort<T>(List<T> items, int k, bool Function(T, T) less) {
  void adjustHeap(int hole, int len, T value) {
    final top = hole;
    var child = hole;
    while (child < _half(len - 1)) {
      child = 2 * (child + 1);
      if (less(items[child], items[child - 1])) child--;
      items[hole] = items[child];
      hole = child;
    }
    if ((len & 1) == 0 && child == _half(len - 2)) {
      child = 2 * (child + 1);
      items[hole] = items[child - 1];
      hole = child - 1;
    }
    var parent = _half(hole - 1);
    while (hole > top && less(items[parent], value)) {
      items[hole] = items[parent];
      hole = parent;
      parent = _half(hole - 1);
    }
    items[hole] = value;
  }

  void popHeap(int last, int result) {
    final value = items[result];
    items[result] = items[0];
    adjustHeap(0, last, value);
  }

  if (k >= 2) {
    for (var parent = _half(k - 2); parent >= 0; parent--) {
      adjustHeap(parent, k, items[parent]);
    }
  }
  for (var i = k; i < items.length; i++) {
    if (less(items[i], items[0])) popHeap(k, i);
  }
  for (var last = k; last > 1; last--) {
    popHeap(last - 1, last - 1);
  }
}
