import 'package:material_ui/material_ui.dart';

/// Closes the route [context] sits in, not the top one: a dialog or a page may
/// have come over it, and a bare pop would close that instead. A route already
/// sliding away is left alone.
void closeOwnRoute(BuildContext context) {
  final route = ModalRoute.of(context);
  if (route == null) return;
  if (route.isCurrent) {
    Navigator.of(context).pop();
  } else {
    Navigator.of(context).removeRoute(route);
  }
}

/// Whether the route [context] sits in is the one on screen. `mounted` does not
/// say it: a dismissed sheet stays mounted while it slides away.
bool ownRouteShown(BuildContext context) =>
    context.mounted && (ModalRoute.of(context)?.isCurrent ?? true);
