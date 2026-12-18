/// Who may start a queued job — one set of rules for the phone's providers and
/// for the answer the watch's queue is built with.
library;

import '../settings/server_profile.dart';
import 'current_user.dart';

/// Whether the user's jobs wait for a reviewer and they may start none (#1620)
/// — the web's `needsReview`. No for an unknown identity and for a server not
/// known to have the gate: the server says so itself then.
bool queueAwaitingReview({required bool reviewGate, CurrentUser? me}) =>
    reviewGate &&
    me != null &&
    !me.can(Permissions.queueStartUnreviewed) &&
    !me.can(Permissions.queueUpdateAll);

/// Whether starting a job [createdById] queued would claim it: it has no owner
/// and the user may only touch their own jobs. The server then refuses every
/// `PATCH` (`print_queue.py::update_queue_item`) until `/start` has made the
/// job theirs (#1670), so such a start can neither assign a printer nor save a
/// mapping first — it goes straight to the route, as the web's Play does.
bool queueStartClaims({
  required int? createdById,
  required AuthMode? authMode,
  CurrentUser? me,
}) {
  if (createdById != null || authMode == AuthMode.apiKey) return false;
  return me != null && !me.can(Permissions.queueUpdateAll);
}

/// Whether to offer Start on a job — the server's rule
/// (`print_queue.py::start_queue_item`, `auth.py::may_start_queue_item`) plus
/// #1620, not the web's. The web greys Start on a job with no owner unless the
/// user holds update-all, but the route lets update-own start one and makes
/// them its owner: jobs from the virtual printer arrive that way (#1670). Only
/// with a printer already on it — see [queueStartClaims].
///
/// An API key is checked against update-all alone
/// (`require_ownership_permission`), so its owner's own jobs are not enough.
bool mayStartQueuedJob({
  required int? createdById,
  required int? printerId,
  required bool awaitingReview,
  required AuthMode? authMode,
  CurrentUser? me,
}) {
  if (awaitingReview) return false;
  if (authMode == AuthMode.apiKey) {
    return me?.can(Permissions.queueUpdateAll) ?? true;
  }
  if (me == null || me.can(Permissions.queueUpdateAll)) return true;
  if (!me.can(Permissions.queueUpdateOwn)) return false;
  return createdById == me.id || (createdById == null && printerId != null);
}

/// `canModify(resource, action, createdById)` (web `AuthContext.tsx`): the
/// `_all` permission, or the `_own` one on the user's own item. Unknown
/// identity offers it and lets the server decide, as `permissionProvider` does.
bool canModifyOwned(
  CurrentUser? me, {
  required String all,
  required String own,
  required int? createdById,
}) {
  if (me == null || me.can(all)) return true;
  if (!me.can(own)) return false;
  return createdById != null && createdById == me.id;
}
