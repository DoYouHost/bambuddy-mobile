import '../../l10n/app_localizations.dart';

/// What replaces a Bambu's Z arrows when their direction cannot be known: never
/// a guess, since a wrong sign drives the plate into the nozzle. A machine that
/// is not a Bambu has no such case (its arrows are G-code's own, `Z+` and `Z−`).
String zJogNote(AppLocalizations l10n, {required String? model}) =>
    model == null || model.trim().isEmpty
    ? l10n.ctrlMoveZNoModel
    : l10n.ctrlMoveZUnknownDirection;
