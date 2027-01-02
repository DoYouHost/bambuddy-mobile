import '../models/printer_status.dart';

/// Where the next pause falls on the print's progress bar, 0 to 1, or null when
/// it cannot be placed (server #2984).
///
/// With minutes it is placed on the bar's own scale: the bar's fill is the
/// share of the print done, so the pause sits that far plus the share its
/// minutes are of the whole print. Without them (the start of a print, a speed
/// mode other than standard) it falls back to its layer's share of the layers,
/// which is only roughly where the fill will be then, and never behind it.
double? pauseTickFraction(PrinterStatus status) {
  final pause = status.nextPause;
  if (pause == null) return null;
  final progress = status.progress;
  // A finished bar has nothing ahead of it to mark.
  if (progress != null && progress >= 100) return null;
  final remaining = status.remainingTime;
  final minutes = pause.minutes;
  if (progress != null &&
      progress < 100 &&
      remaining != null &&
      remaining > 0 &&
      minutes != null) {
    final done = progress / 100;
    final whole = remaining / (1 - done);
    return (done + minutes / whole).clamp(done, 1.0);
  }
  final layers = status.totalLayers;
  if (layers != null && layers > 0 && pause.layer <= layers) {
    // Never behind the fill: the layers' share and the bar's share (time) drift
    // apart, and a pause ahead drawn inside the done part reads as one passed.
    return (pause.layer / layers).clamp((progress ?? 0) / 100, 1.0);
  }
  return null;
}
