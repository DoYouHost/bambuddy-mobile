import '../models/mixed_filament.dart';
import 'mix_color.dart';

/// The rules of the Slice dialog's mixed filaments (#3919), as the web's
/// `utils/mixedFilaments.ts`, `components/MixEditor.tsx` and `SliceModal.tsx`
/// have them. Pure, so every rule has a test.

/// A share never drops below 1%: tuning a filament down is the point, taking it
/// out of the mix is not (the server refuses a share of 0 as well).
const mixMinPercent = 1;

/// A mix's shares as Bambu Studio reads them (`parse_mixed_ratios`,
/// src/libslic3r/FilamentMixer.cpp): non-positive values dropped, a list that
/// does not match the components taken as equal shares, any other normalized to a
/// sum of 1.
List<double> studioRatios(MixedFilament mix) {
  final n = mix.components.length;
  if (n == 0) return const [];
  final positive = [
    for (final r in mix.ratios)
      if (r > 0) r,
  ];
  if (positive.length != n) return List.filled(n, 1 / n);
  final sum = positive.fold<double>(0, (a, b) => a + b);
  return (sum - 1).abs() > 1e-6
      ? [for (final r in positive) r / sum]
      : positive;
}

/// A mix's colour as Bambu Studio recomputes it from its components' colours
/// (`recompute_mixed_slot_colors`, src/slic3r/GUI/FilamentBitmapUtils.cpp,
/// v02.09.02.62): a gradient is its first and last components at 50/50 whatever
/// its range, any other mix its components at [ratios] (the mix's own, as Studio
/// reads them, by default). Null when a component has no usable colour, or the
/// colour model could not be read.
String? studioMixColor(
  MixedFilament mix,
  String? Function(int slotId) colorOf,
  MixColorizer? colorizer, [
  List<double>? ratios,
]) {
  if (colorizer == null) return null;
  final gradient = mix.gradient != null && mix.components.length >= 2;
  final ids = gradient
      ? [mix.components.first, mix.components.last]
      : mix.components;
  final weights = gradient ? const [0.5, 0.5] : (ratios ?? studioRatios(mix));
  if (ids.isEmpty || weights.length != ids.length) return null;
  final colors = [for (final id in ids) colorOf(id) ?? ''];
  if (colors.any((c) => !_rgb.hasMatch(c))) return null;
  return colorizer.mix(colors, weights);
}

final _rgb = RegExp(r'^#[0-9a-fA-F]{6}');

/// What `MixedEdit.color` accepts on the server.
final _wireColour = RegExp(r'^#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?$');

const _neutralGrey = '#808080';

/// A colour as `#RRGGBB`, upper case: a project may write `#RRGGBBAA`, and the
/// colour a spool brings is cut to six digits, so the two would never compare equal.
String _rgb6(String c) =>
    (_rgb.hasMatch(c) ? c.substring(0, 7) : c).toUpperCase();

/// [share] of [a] and the rest of [b] (`#RRGGBB`), the way Studio colours a
/// gradient's bands; null for anything else.
String? blendHex(MixColorizer? colorizer, String a, String b, double shareA) {
  if (colorizer == null || !_rgb.hasMatch(a) || !_rgb.hasMatch(b)) return null;
  return colorizer.mix([a, b], [shareA, 1 - shareA]);
}

/// One physical filament a mix is printed from. [color] is null when the plate
/// does not list that slot; [percent] its whole-percent share, null when the
/// file gives none (and always for a gradient, whose share changes).
typedef MixPart = ({int slotId, String? color, String label, int? percent});

/// How a mix is printed: its parts and, for a Z gradient, the first part's share
/// at the bottom and the top, in whole percent.
typedef MixRecipe = ({List<MixPart> parts, ({int start, int end})? gradient});

int wholePercent(double share) => (share * 100).round();

/// Describes [mix] in terms of the plate's physical filaments. [colorOf] is the
/// colour of a project slot (null when the plate lists none), [nameOf] what a
/// colour is called, [slotLabel] what a slot with no colour is called. Two parts
/// that would read the same get their hex, since "White + White" says nothing.
MixRecipe describeMix(
  MixedFilament mix, {
  required String? Function(int slotId) colorOf,
  required String Function(String color) nameOf,
  required String Function(int slotId) slotLabel,
  List<double>? ratios,
  MixGradient? gradient,
}) {
  final shares = ratios ?? mix.ratios;
  final fade = gradient ?? mix.gradient;
  final withRatios = fade == null && shares.length == mix.components.length;
  final parts = <MixPart>[
    for (final (i, slotId) in mix.components.indexed)
      (
        slotId: slotId,
        color: colorOf(slotId),
        label: colorOf(slotId) == null
            ? slotLabel(slotId)
            : nameOf(colorOf(slotId)!),
        percent: withRatios ? wholePercent(shares[i]) : null,
      ),
  ];
  final seen = <String, int>{};
  for (final p in parts) {
    seen[p.label] = (seen[p.label] ?? 0) + 1;
  }
  return (
    parts: [
      for (final p in parts)
        (seen[p.label]! > 1 && p.color != null)
            ? (
                slotId: p.slotId,
                color: p.color,
                label: '${p.label} (${p.color!.toUpperCase()})',
                percent: p.percent,
              )
            : p,
    ],
    gradient: fade == null
        ? null
        : (start: wholePercent(fade.start), end: wholePercent(fade.end)),
  );
}

// --- The controls of the editor, in whole percent ---

/// [v] within [lo] to [hi]; the lower bound where the two cross.
int _clamp(int v, int lo, int hi) =>
    v > hi ? (hi < lo ? lo : hi) : (v < lo ? lo : v);

/// The shares of a plain mix as whole percents, as the controls start from them:
/// each lead share at least [mixMinPercent] (a project's 0.4% rounds to 0, which
/// the server refuses), the last one whatever the others leave, so they add up to
/// 100 and no share is below 1 even where rounding would have said otherwise.
List<int> shareInts(MixedFilament mix, MixEdit? edit) {
  final shares = edit?.ratios ?? studioRatios(mix);
  if (shares.isEmpty) return const [];
  final lead = <int>[];
  var taken = 0;
  for (var i = 0; i < shares.length - 1; i++) {
    // What is left must still hold a minimum for every share after this one.
    final room = 100 - taken - mixMinPercent * (shares.length - 1 - i);
    final v = _clamp(wholePercent(shares[i]), mixMinPercent, room);
    lead.add(v);
    taken += v;
  }
  return [...lead, 100 - taken];
}

/// [shares] with the lead share [index] set to [value]: clamped so that every
/// share, the last included, keeps at least [mixMinPercent].
List<int> withShare(List<int> shares, int index, int value) {
  final lead = shares.sublist(0, shares.length - 1);
  final others = [
    for (final (j, v) in lead.indexed)
      if (j != index) v,
  ].fold<int>(0, (a, b) => a + b);
  final v = _clamp(value, mixMinPercent, 100 - mixMinPercent - others);
  final next = [for (final (j, x) in lead.indexed) j == index ? v : x];
  return [...next, 100 - next.fold<int>(0, (a, b) => a + b)];
}

/// The two ends of a gradient as whole percents, each between 1 and 99: a
/// project may hold an end of 0 or 1 (which the server refuses), and moving only
/// the other end would then have sent it.
({int start, int end}) gradientInts(MixedFilament mix, MixEdit? edit) {
  final range = edit?.gradientRange ?? mix.gradient;
  int end(double share) =>
      _clamp(wholePercent(share), mixMinPercent, 100 - mixMinPercent);
  return (start: end(range?.start ?? 0.5), end: end(range?.end ?? 0.5));
}

/// The ends with end [which] (0 start, 1 end) set to [value] percent.
({int start, int end}) withEnd(
  ({int start, int end}) ends,
  int which,
  int value,
) {
  final v = _clamp(value, mixMinPercent, 100 - mixMinPercent);
  return which == 0 ? (start: v, end: ends.end) : (start: ends.start, end: v);
}

// --- What the slice sends ---

/// One mix as the Slice dialog stands: [edit] is what the user tuned, [send]
/// whether it goes in the request, [colour] what the sliced file shows.
typedef MixState = ({
  MixedFilament mix,
  MixEdit? edit,
  bool send,
  String colour,
});

/// A mix's state from the colours the dialog has picked for the plate's physical
/// filaments. A mix whose components keep the project's colours keeps its own, as
/// does an untouched one; any other is recomputed, and sent, so the sliced file
/// shows the mix as it will print. [rowColour] is the colour picked for a project
/// slot, [projectColour] the one the project gives it. [useEmbedded]: the file's
/// own filaments are what is sliced, so a recolour changes nothing and only the
/// user's own edits are sent.
List<MixState> mixStates({
  required List<MixedFilament> mixes,
  required Map<int, MixEdit> edits,
  required String Function(int slotId) rowColour,
  required String Function(int slotId) projectColour,
  required bool useEmbedded,
  required MixColorizer? colorizer,
}) {
  String? mixRowColour(int slotId) {
    final c = useEmbedded ? projectColour(slotId) : rowColour(slotId);
    return c.isEmpty ? null : c;
  }

  return [
    for (final mix in mixes)
      () {
        final edit = edits[mix.slotId];
        final g = mix.gradient;
        // A recolour resends the mix's own shares (as Studio reads them) or range.
        final resendable =
            g == null || (g.start > 0 && g.start < 1 && g.end > 0 && g.end < 1);
        final recolored =
            !useEmbedded &&
            resendable &&
            mix.components.any(
              (id) => _rgb6(rowColour(id)) != _rgb6(projectColour(id)),
            );
        final colour = edit != null || recolored
            ? studioMixColor(mix, mixRowColour, colorizer, edit?.ratios) ??
                  edit?.color ??
                  mix.color
            : mix.color;
        // The server refuses a `mixed_edits` entry whose colour is not
        // `#RRGGBB` or `#RRGGBBAA` (`MixedEdit`), and the whole slice with it.
        // A mix the user tuned still goes, in a neutral grey when no colour can
        // be had; a recolour alone only restates the mix, so with no valid
        // colour it is left out.
        final valid = _wireColour.hasMatch(colour);
        return (
          mix: mix,
          edit: edit,
          send: edit != null || (recolored && valid),
          colour: valid || edit == null ? colour : _neutralGrey,
        );
      }(),
  ];
}

/// The `mixed_edits` of a `SliceRequest`: one entry per mix that goes, a plain mix
/// by its `ratios`, a gradient by its `gradient_range`, each with its colour.
List<Map<String, Object>> mixedEditsBody(List<MixState> states) => [
  for (final s in states)
    if (s.send)
      if (s.mix.gradient case final g?)
        {
          'slot_id': s.mix.slotId,
          'gradient_range': [
            s.edit?.gradientRange?.start ?? g.start,
            s.edit?.gradientRange?.end ?? g.end,
          ],
          'color': s.colour,
        }
      else
        {
          'slot_id': s.mix.slotId,
          'ratios': s.edit?.ratios ?? studioRatios(s.mix),
          'color': s.colour,
        },
];

// --- The mixed-colour sublayer ---

/// The process key that makes a gradient mix print with sublayers.
const sublayerKey = 'enable_mixed_color_sublayer';

bool _isOn(Object? v) => v == true || v == 1 || v == '1' || v == 'true';
bool _isSet(Object? v) => v != null && v != '';

/// Whether the slice prints gradient mixes with sublayers, the way the slicer
/// will see it: the value set in the dialog, else the picked preset's, else off.
/// The slice "as designed" is not asked: the file's own value counts there, which
/// the dialog does not read.
bool sublayerIsOn({Object? set, Object? preset}) =>
    _isSet(set) ? _isOn(set) : _isOn(preset);
