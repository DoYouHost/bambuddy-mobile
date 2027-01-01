import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers.dart';
import '../setup/setup_screen.dart';

/// Opens the setup for a further server over what is on screen. Leaving it, or
/// signing in, ends the adding (`SetupController`).
Future<void> openAddServer(BuildContext context) async {
  final container = ProviderScope.containerOf(context, listen: false);
  // Also the second of two taps.
  if (container.read(addingServerProvider)) return;
  // From the drawer, the nearest one is its tab's.
  final navigator = Navigator.of(context, rootNavigator: true);
  final adding = container.read(addingServerProvider.notifier);
  try {
    await adding.begin();
  } on Object {
    await adding.cancel();
    rethrow;
  }
  if (!navigator.mounted) return adding.cancel();
  // A tap on a notification may have opened another server meanwhile.
  if (!container.read(addingServerProvider)) return;
  unawaited(
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => const SetupScreen(adding: true)),
    ),
  );
}
