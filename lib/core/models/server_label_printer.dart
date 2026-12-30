/// The bambuddy server's own network label printer (server #3612) — not the
/// label print server on the LAN (`label_printer.dart`), which the phone talks
/// to by itself.
library;

import 'package:app_util/app_util.dart';

/// Whether this server has a label printer set up, from `/settings/ui-flags`,
/// which every user may read. The address is not in there.
typedef ServerLabelPrinter = ({bool configured, String? tape});

/// Null from a server without the feature, or before the flags answer.
ServerLabelPrinter? serverLabelPrinterFrom(Map<String, dynamic>? flags) {
  if (flags == null || !flags.containsKey('label_printer_configured')) {
    return null;
  }
  final tape = toStringOrNull(flags['label_printer_tape']);
  return (
    configured: flags['label_printer_configured'] == true,
    tape: tape == null || tape.isEmpty ? null : tape,
  );
}

/// `LABEL_PRINTER_MODELS` and `LABEL_PRINTER_TYPES` of the server.
const serverLabelPrinterModels = ['QL-600', 'QL-800', 'QL-810W', 'QL-820NWB'];
const brotherQlType = 'brother_ql';

/// A roll the printer takes: continuous tape of one width, or die-cut labels
/// of a fixed [lengthMm].
class LabelTape {
  const LabelTape(this.id, this.part, {this.widthMm, this.lengthMm});

  /// Wire value (`12` … `62`, `29x90`).
  final String id;

  /// Brother's part number.
  final String part;

  /// Set for die-cut only: the width and the length they come at.
  final int? widthMm;
  final int? lengthMm;

  bool get isDieCut => lengthMm != null;

  /// "62 mm (DK-22205)", "29 × 90 mm (DK-11201)". Numbers and part numbers
  /// only, so no translation.
  String get label => '${isDieCut ? '$widthMm × $lengthMm' : id} mm ($part)';

  static LabelTape? of(String? id) {
    for (final tape in labelTapes) {
      if (tape.id == id) return tape;
    }
    return null;
  }
}

const labelTapes = [
  LabelTape('12', 'DK-22214'),
  LabelTape('29', 'DK-22210'),
  LabelTape('38', 'DK-22225'),
  LabelTape('50', 'DK-22223'),
  LabelTape('54', 'DK-22211'),
  LabelTape('62', 'DK-22205'),
  LabelTape('29x90', 'DK-11201', widthMm: 29, lengthMm: 90),
  LabelTape('62x29', 'DK-11209', widthMm: 62, lengthMm: 29),
];

/// What a server before 1.4.1 does not take.
const labelModelSince141 = 'QL-600';
const labelTapeSince141 = '62x29';

/// The server's default tape with a printer set up, and the web's without one.
const configuredDefaultTape = '50';
const unconfiguredDefaultTape = '62';

/// The tape a roll label starts on: the one chosen before, else what the
/// printer holds.
String rollTapeFor(String? chosen, ServerLabelPrinter? printer) =>
    LabelTape.of(chosen)?.id ??
    LabelTape.of(printer?.tape)?.id ??
    ((printer?.configured ?? false)
        ? configuredDefaultTape
        : unconfiguredDefaultTape);

const rollMinLengthMm = 20.0;
const rollMaxLengthMm = 200.0;
const rollDefaultLengthMm = 40.0;

/// A typed label length, or null when it is not one the server takes. A comma
/// is a decimal point.
double? parseRollLength(String text) {
  final value = double.tryParse(text.trim().replaceAll(',', '.'));
  if (value == null || !value.isFinite) return null;
  return value >= rollMinLengthMm && value <= rollMaxLengthMm ? value : null;
}

/// `RollSpec`: the tape and how long each label is cut.
class RollSpec {
  const RollSpec(this.tape, this.lengthMm);

  /// Die-cut labels have their own length whatever was typed. Null while a
  /// continuous tape has no valid one.
  static RollSpec? from(String tape, String typedLength) {
    final fixed = LabelTape.of(tape)?.lengthMm;
    final length = fixed?.toDouble() ?? parseRollLength(typedLength);
    return length == null ? null : RollSpec(tape, length);
  }

  final String tape;
  final double lengthMm;

  Map<String, dynamic> toJson() => {'tape': tape, 'length_mm': lengthMm};
}

/// The server's caps on one print (`MAX_PRINT_LABELS_PER_REQUEST`,
/// `MAX_PRINT_TAPE_MM`).
const maxServerPrintLabels = 100;
const maxServerPrintTapeMm = 4000;

/// Why [labels] labels of [lengthMm] cannot go out in one print, or null.
enum PrintCapProblem { tooMany, tooLong }

PrintCapProblem? printCapProblem(int labels, double lengthMm) {
  if (labels > maxServerPrintLabels) return PrintCapProblem.tooMany;
  if (labels * lengthMm > maxServerPrintTapeMm) return PrintCapProblem.tooLong;
  return null;
}

/// [ids] in pieces that each stay within both caps (`chunkForPrint`).
List<List<int>> chunksForPrint(List<int> ids, double lengthMm) {
  final fit = (maxServerPrintTapeMm / lengthMm).floor();
  final size = fit.clamp(1, maxServerPrintLabels);
  return [
    for (var i = 0; i < ids.length; i += size)
      ids.sublist(i, i + size > ids.length ? ids.length : i + size),
  ];
}

/// The four `label_printer_*` rows of `GET /settings`.
class ServerLabelPrinterSettings {
  const ServerLabelPrinterSettings({
    this.type = '',
    this.host = '',
    this.model = 'QL-820NWB',
    this.tape = configuredDefaultTape,
  });

  /// Null from a server without the feature.
  static ServerLabelPrinterSettings? fromSettings(Map<String, dynamic> json) {
    if (!json.containsKey('label_printer_type')) return null;
    String read(String key, String fallback) {
      final value = toStringOrNull(json[key])?.trim() ?? '';
      return value.isEmpty ? fallback : value;
    }

    return ServerLabelPrinterSettings(
      type: read('label_printer_type', ''),
      host: read('label_printer_host', ''),
      model: read('label_printer_model', 'QL-820NWB'),
      tape: read('label_printer_tape', configuredDefaultTape),
    );
  }

  /// Empty is off.
  final String type;
  final String host;
  final String model;
  final String tape;

  bool get isOn => type.isNotEmpty;

  ServerLabelPrinterSettings copyWith({
    String? type,
    String? host,
    String? model,
    String? tape,
  }) => ServerLabelPrinterSettings(
    type: type ?? this.type,
    host: host ?? this.host,
    model: model ?? this.model,
    tape: tape ?? this.tape,
  );

  /// What a save writes: only the rows that differ from [saved].
  Map<String, dynamic> changesFrom(ServerLabelPrinterSettings saved) => {
    if (type != saved.type) 'label_printer_type': type,
    if (host.trim() != saved.host) 'label_printer_host': host.trim(),
    if (model != saved.model) 'label_printer_model': model,
    if (tape != saved.tape) 'label_printer_tape': tape,
  };

  /// `LabelPrinterTestRequest`: the values on screen, saved or not.
  Map<String, dynamic> toTestJson() => {
    'type': type,
    'host': host.trim(),
    'model': model,
    'tape': tape,
  };
}

/// What the printer said to a test print. All null when it did not answer
/// with a status.
class LabelPrinterTestResult {
  const LabelPrinterTestResult({
    this.mediaWidthMm,
    this.mediaType,
    this.errors = const [],
  });

  factory LabelPrinterTestResult.fromJson(Object? body) {
    final status = body is Map ? body['status'] : null;
    if (status is! Map) return const LabelPrinterTestResult();
    return LabelPrinterTestResult(
      mediaWidthMm: toIntOrNull(status['media_width_mm']),
      mediaType: toStringOrNull(status['media_type']),
      errors: [
        if (status['errors'] case final List<dynamic> list)
          for (final e in list) '$e',
      ],
    );
  }

  final int? mediaWidthMm;
  final String? mediaType;
  final List<String> errors;
}

enum LabelJobState { queued, printing, done, failed }

/// `GET /labels/print-jobs/{id}`.
class LabelPrintJob {
  const LabelPrintJob({
    required this.state,
    this.printed = 0,
    this.total = 0,
    this.error,
  });

  /// A state this app does not know reads as printing, so that the follower's
  /// time limit ends it; waiting in the queue has none.
  factory LabelPrintJob.fromJson(Map<String, dynamic> json) => LabelPrintJob(
    state:
        LabelJobState.values.asNameMap()[json['state']] ??
        LabelJobState.printing,
    printed: toIntOrNull(json['printed']) ?? 0,
    total: toIntOrNull(json['total']) ?? 0,
    error: toStringOrNull(json['error']),
  );

  final LabelJobState state;
  final int printed;
  final int total;
  final String? error;
}

/// The 202 a print answers with.
typedef QueuedLabelJob = ({String id, int total});
