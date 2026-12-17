import 'package:bambuddy_mobile/core/settings/label_print_prefs.dart';
import 'package:bambuddy_mobile/features/label_printer/label_printer_providers.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

/// The label print preferences without the disk: [initial] is what an earlier
/// print left behind, and every change lands in memory only.
class MemoryLabelPrefs extends LabelPrintPrefsNotifier {
  MemoryLabelPrefs([this.initial = const LabelPrintPrefs()]);

  final LabelPrintPrefs initial;

  @override
  LabelPrintPrefs build() => initial;

  @override
  Future<void> set(LabelPrintPrefs prefs) async => state = prefs;
}

/// An override of [labelPrintPrefsProvider] holding [initial] in memory.
Override memoryLabelPrefs([
  LabelPrintPrefs initial = const LabelPrintPrefs(),
]) => labelPrintPrefsProvider.overrideWith(() => MemoryLabelPrefs(initial));
