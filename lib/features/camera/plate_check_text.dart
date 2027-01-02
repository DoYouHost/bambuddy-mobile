import '../../core/models/plate_check.dart';
import '../../l10n/app_localizations.dart';

/// Why the plate could not be checked, written to end a sentence.
String plateCheckFailureText(AppLocalizations l10n, PlateCheckFailure reason) =>
    switch (reason) {
      PlateCheckFailure.noCameraFrame => l10n.plateCheckNoFrame,
      PlateCheckFailure.decodeFailed => l10n.plateCheckBadFrame,
      PlateCheckFailure.analysisError => l10n.plateCheckAnalysisFailed,
      PlateCheckFailure.opencvMissing => l10n.plateCheckNoAnalysis,
      PlateCheckFailure.notCalibrated => l10n.plateCheckNoPhoto,
      PlateCheckFailure.noReferenceForCamera => l10n.plateCheckNoCameraPhoto,
      PlateCheckFailure.error => l10n.plateCheckError,
    };
