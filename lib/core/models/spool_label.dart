/// Spool label printing (`POST /inventory/labels`, `POST /spoolman/labels`).
///
/// The server renders a PDF; the app hands those bytes to the platform print
/// dialog. Each label carries a QR code deep-linking back to the spool, so a
/// scan from the Filaments tab reopens that spool.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Color;

import 'json_utils.dart';
import 'label_template.dart';
import 'server_label_printer.dart';

/// Label stock the server can render onto. Wire values must match the
/// backend's `LabelRequest.template` literals exactly — anything else is a 400.
///
/// `mm` sizes are single labels (one per page, for roll/thermal printers);
/// the two Avery entries are full sheets of many labels.
enum SpoolLabelTemplate {
  amsHolderSmall('ams_holder_74x33'),
  amsHolderLarge('ams_holder_75x55'),
  box40x30('box_40x30', printerStock: '40x30'),
  box62x29('box_62x29', printerStock: '62x29'),

  /// DYMO LabelWriter stock, printed through the DYMO driver. Server 1.4.1.
  dymo11352('dymo_11352'),
  dymo99012('dymo_99012'),
  averyL7160(
    'avery_l7160',
    sheet: (columns: 3, rows: 7, widthMm: 63.5, heightMm: 38.1),
  ),
  avery5160(
    'avery_5160',
    sheet: (columns: 3, rows: 10, widthMm: 66.675, heightMm: 25.4),
  ),

  /// A label cut from a printer's tape (server #3612), as long as asked: the
  /// request carries it as [SpoolLabelRequest.roll].
  roll('roll'),

  /// A sheet of the user's own measures (server #3296): the request carries it
  /// as [SpoolLabelRequest.layout]. It has no `sheet` of its own — the grid is
  /// the layout's — so read the capacity through [LabelStock], never from here.
  custom('custom');

  const SpoolLabelTemplate(this.wire, {this.sheet, this.printerStock});

  /// The label print server's id (`label.id` of its `/info`) for the stock this
  /// template is drawn for, or null where no label printer takes it — an AMS
  /// holder or a sheet of Avery labels.
  final String? printerStock;

  /// Value sent as `template` in the request body.
  final String wire;

  /// How the labels are laid out on a sheet, or null for a roll template that
  /// prints one label per page.
  ///
  /// Mirrors `_SHEET_TEMPLATES` in the server's `label_renderer.py`, which is
  /// also what validates `starting_position` — a value past [sheetCapacity] is
  /// a 422, so the picker must not offer one. The millimetres are there so a
  /// picker can draw slots shaped like the stock in the printer's tray: the two
  /// sheets differ far more in label proportion than in slot count.
  final ({int columns, int rows, double widthMm, double heightMm})? sheet;

  /// Labels one sheet holds, or null for a roll template. Positions are
  /// numbered 1..capacity left to right, top row first.
  int? get sheetCapacity {
    final layout = sheet;
    return layout == null ? null : layout.columns * layout.rows;
  }
}

/// What the user picked to print on: a built-in [template], or [custom] with
/// the [layout] that was typed or saved. Carries the one fact the later steps
/// ask — how many labels a sheet holds — so none of them reads the enum alone,
/// which knows nothing of a custom sheet's grid.
class LabelStock {
  const LabelStock(this.template, {this.layout})
    : assert(
        (template == SpoolLabelTemplate.custom) == (layout != null),
        'a layout goes with the custom template and with no other',
      );

  final SpoolLabelTemplate template;
  final SheetLayout? layout;

  /// The grid, or null for a roll template that prints one label per page.
  ({int columns, int rows, double widthMm, double heightMm})? get sheet =>
      layout?.sheet ?? template.sheet;

  /// Labels one sheet holds, or null for a roll template.
  int? get capacity {
    final grid = sheet;
    return grid == null ? null : grid.columns * grid.rows;
  }
}

/// One line a label can carry (`LabelField` in the server's `label_renderer.py`).
/// Declared in the order the web picker lists them, which is the order the
/// app's picker uses.
enum SpoolLabelField {
  brand('brand'),
  material('material'),
  hex('hex'),
  name('name'),
  location('location'),
  materialNumber('material_number'),
  temps('temps'),
  weight('weight'),
  note('note'),
  added('added'),
  qr('qr'),
  spoolId('spool_id');

  const SpoolLabelField(this.wire);

  final String wire;

  /// What a label carried before the choice existed
  /// (`DEFAULT_LABEL_FIELDS`), and what the server prints when `fields` is
  /// left out.
  static const defaults = {brand, material, hex, name, location, qr, spoolId};

  static SpoolLabelField? fromWire(Object? wire) =>
      enumByWire(values, wire, (f) => f.wire);
}

/// What the server answers with: a PDF, or PNG images of it.
enum SpoolLabelFormat {
  pdf('pdf'),
  png('png');

  const SpoolLabelFormat(this.wire);

  final String wire;

  static SpoolLabelFormat fromName(Object? name) =>
      enumByName(values, name) ?? pdf;
}

/// Resolutions the server rasterises at (`dpi` is a `Literal[203, 300, 600]`;
/// anything else is a 422). 203 and 300 are the common thermal printers.
const spoolLabelDpiChoices = [203, 300, 600];

/// What the label route sent back, told from the first bytes: the response has
/// a `Content-Type`, but the repository hands on bytes alone.
enum SpoolLabelFile {
  pdf('pdf', 'application/pdf'),
  png('png', 'image/png'),
  zip('zip', 'application/zip');

  const SpoolLabelFile(this.extension, this.mimeType);

  final String extension;
  final String mimeType;

  /// Null for anything else — a captive portal, an older build without the
  /// route, the demo backend's `{}`.
  static SpoolLabelFile? of(Uint8List bytes) {
    bool starts(List<int> magic) =>
        bytes.length >= magic.length &&
        [
          for (var i = 0; i < magic.length; i++) bytes[i] == magic[i],
        ].every((same) => same);
    if (starts(const [0x25, 0x50, 0x44, 0x46])) return pdf; // %PDF
    if (starts(const [0x89, 0x50, 0x4E, 0x47])) return png; // \x89PNG
    if (starts(const [0x50, 0x4B, 0x03, 0x04])) return zip; // PK\x03\x04
    return null;
  }

  /// Whether this is what a request for [format] is answered with: a PNG
  /// request gets one PNG or, for several labels, a ZIP of them.
  bool answers(SpoolLabelFormat format) => switch (format) {
    SpoolLabelFormat.pdf => this == pdf,
    SpoolLabelFormat.png => this == png || this == zip,
  };
}

/// The server's cap on PNG sheets: pages × dpi (`MAX_PNG_SHEET_PAGES_X_DPI` in
/// `labels.py`). A sheet page is a whole A4 or Letter page rasterised under a
/// process-wide lock, so a long run at a high resolution is refused with a 422.
const maxPngSheetPagesTimesDpi = 15000;

/// Pages [labels] labels take on a sheet of [capacity], the first label at
/// [startingPosition] (`sheet_page_count`).
int sheetPageCount(int capacity, int labels, [int startingPosition = 1]) =>
    (startingPosition - 1 + labels + capacity - 1) ~/ capacity;

/// What a PNG of a sheet would take, or null when it is within the server's cap
/// — or when [stock] is a roll, which has no such cap. The same arithmetic as
/// the 422 the server answers, so the options sheet can say so before "Print".
({int pages, int maxPages})? pngSheetOverCap(
  LabelStock stock, {
  required int labels,
  required int startingPosition,
  required int dpi,
}) {
  final capacity = stock.capacity;
  if (capacity == null) return null;
  final pages = sheetPageCount(capacity, labels, startingPosition);
  if (pages * dpi <= maxPngSheetPagesTimesDpi) return null;
  return (pages: pages, maxPages: maxPngSheetPagesTimesDpi ~/ dpi);
}

/// Server-side cap on one label request (`MAX_LABELS_PER_REQUEST`). Asking for
/// more is a 422, so the UI blocks the print instead of sending it.
const maxSpoolLabelsPerRequest = 500;

/// The body of `POST /inventory/labels` / `POST /spoolman/labels`.
///
/// A value type rather than a parameter list, because the two backends take the
/// same body and the shape has already grown twice: every field the server adds
/// otherwise means editing the source interface, both implementations and the
/// repository facade, with nothing but four copies of the same signature
/// keeping them in step. Here it is one field and one line of [toJson].
class SpoolLabelRequest {
  const SpoolLabelRequest({
    required this.spoolIds,
    required this.template,
    this.monochrome = false,
    this.startingPosition = 1,
    this.fields,
    this.format = SpoolLabelFormat.pdf,
    this.dpi = 300,
    this.layout,
    this.roll,
  }) : assert(startingPosition >= 1, 'sheet positions are numbered from 1'),
       assert(
         (template == SpoolLabelTemplate.roll) == (roll != null),
         'a roll goes with the roll template and with no other',
       ),
       assert(
         (template == SpoolLabelTemplate.custom) == (layout != null),
         'a layout goes with the custom template and with no other',
       );

  /// Also the print order: the server renders in the order it receives ids, so
  /// a caller-chosen sort is what reaches the sheet.
  final List<int> spoolIds;

  final SpoolLabelTemplate template;

  /// Drops the colour swatch (it prints as a muddy grey block) and widens the
  /// text column instead, for black-and-white thermal printers.
  final bool monochrome;

  /// Slot of the first sheet to start printing at, leaving the ones before it
  /// blank so a part-used sheet gets finished. 1 prints a whole sheet, and is
  /// the only value a roll template accepts.
  final int startingPosition;

  /// The lines to print, or null for the server's own default. Only for a
  /// server that has them — see [ServerFeature.labelFields].
  final Set<SpoolLabelField>? fields;

  /// [SpoolLabelFormat.png] answers one PNG, or a ZIP of them for several
  /// labels. Only for a server that has it.
  final SpoolLabelFormat format;

  /// PNG only; the server ignores it for a PDF.
  final int dpi;

  /// The sheet, for [SpoolLabelTemplate.custom] only — the server refuses one
  /// without the other. A saved template prints this way too: the layout travels
  /// with the request, and the saved list is never read to print.
  final SheetLayout? layout;

  /// The tape and length, for [SpoolLabelTemplate.roll] only.
  final RollSpec? roll;

  /// `LabelPrintRequest`, for the server's own label printer: a download
  /// without format, resolution and sheet position, and always black on white.
  Map<String, dynamic> toPrintJson() => {
    'spool_ids': spoolIds,
    'template': template.wire,
    'roll': ?roll?.toJson(),
    'monochrome': true,
    if (fields != null) 'fields': [for (final f in fields!) f.wire],
  };

  Map<String, dynamic> toJson() => {
    'spool_ids': spoolIds,
    'template': template.wire,
    'monochrome': monochrome,
    // Only when it deviates: 1 is the server's own default, and a server
    // too old to know the field would drop it silently either way — sending
    // it unasked would put a key on the wire that proves nothing about who
    // honoured it.
    if (startingPosition > 1) 'starting_position': startingPosition,
    // The same rule for the three below: absent is the server's default, and
    // an older server would drop them without a word.
    if (fields != null) 'fields': [for (final f in fields!) f.wire],
    if (format != SpoolLabelFormat.pdf) ...{'format': format.wire, 'dpi': dpi},
    if (layout != null) 'layout': layout!.toJson(),
    'roll': ?roll?.toJson(),
  };
}

/// Sort position for the label picker's "by colour" mode.
///
/// Chromatic colours land in bucket 0 ordered by HSL hue (0..360), so a printed
/// sheet reads as a continuous rainbow; neutrals — grey/white/black, plus any
/// spool with a missing or malformed colour — land in bucket 1 ordered by
/// lightness (0..1), trailing the rainbow dark → light.
///
/// Ported from bambuddy's web label modal so both clients lay out a sheet the
/// same way. Callers sort on `bucket` then `pos`, tie-breaking on spool id.
({int bucket, double pos}) spoolColorSortKey(Color? color) {
  if (color == null) return (bucket: 1, pos: 0);

  // Color channels are normalized 0..1, which is what the HSL math expects.
  final r = color.r;
  final g = color.g;
  final b = color.b;
  final max = math.max(r, math.max(g, b));
  final min = math.min(r, math.min(g, b));
  final lightness = (max + min) / 2;
  final delta = max - min;
  // delta == 0 is a pure grey; it also guards the saturation divisor below,
  // which only vanishes at lightness 0 or 1 — both of which imply delta == 0.
  if (delta == 0) return (bucket: 1, pos: lightness);

  final saturation = delta / (1 - (2 * lightness - 1).abs());
  // Generous achromatic cutoff — matches what reads as "grey enough" to someone
  // picking colours, without sending dark muted tones like navy into neutrals.
  if (saturation < 0.1) return (bucket: 1, pos: lightness);

  double hue;
  if (max == r) {
    hue = ((g - b) / delta) % 6;
  } else if (max == g) {
    hue = (b - r) / delta + 2;
  } else {
    hue = (r - g) / delta + 4;
  }
  hue *= 60;
  if (hue < 0) hue += 360;
  return (bucket: 0, pos: hue);
}
