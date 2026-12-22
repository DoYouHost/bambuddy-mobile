import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:flutter/gestures.dart'
    show
        GestureDisposition,
        GestureMultiDragStartCallback,
        ImmediateMultiDragGestureRecognizer,
        MultiDragPointerState,
        PointerDownEvent,
        computeHitSlop;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/queue_item.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../tour/tour_beacon.dart';
import 'queue_card_actions.dart';
import 'queue_card_text.dart';
import 'queue_item_view.dart';
import 'queue_providers.dart';
import 'queue_removal.dart';
import 'queue_selection.dart';

/// The text scale from which the handle, the picture and the menu form a bar of
/// their own and the text takes the card's width under it. Beside a picture, a
/// handle and a menu the text column is 221 dp wide on a 411 dp phone, and a name
/// at 150% text would break in the middle of words there.
const queueBarFromTextScale = 1.5;

/// The handle's and the menu's slot: a touch target, flush with the card's edge,
/// the glyph in its middle. The slot is kept when there is nothing in it (the
/// printing card has no handle, a selection has neither), so every picture
/// stands in the same column and nothing moves under the finger.
const _slot = DashSize.d48;

const _pictureSize = DashSize.d48;

/// One queue row. The handle, the picture and the menu are centred on the
/// height of the card; the text block (name, facts, batch, filaments) is the only
/// thing that decides that height. The decisions are in docs/20-queue-and-pipelines.md
/// ("The queue card").
class QueueCard extends ConsumerWidget {
  const QueueCard({
    super.key,
    required this.item,
    this.pinned = false,
    this.dragIndex,
    this.dragEnabled = true,
    this.wasPinned,
  });

  final QueueItem item;

  /// Printing item: pinned on top, highlighted, non-reorderable, no swipe-to-delete
  /// (not wrapped in Dismissible).
  final bool pinned;

  /// Index in reorderable list; when provided, the handle is a drag handle
  /// (`ReorderableDragStartListener`). Null for pinned items.
  final int? dragIndex;

  /// Whether a finger on the handle may start a drag. False for the frame that
  /// keeps rows a drag was cancelled over: the index a touch there would hold is
  /// one of rows that are gone by the next frame.
  final bool dragEnabled;

  /// Whether this card was pinned a moment ago, when the list knows it moved
  /// (a job that started printing, or stopped). A card that moves between the
  /// list and the header is built again, so the border starts from the colour it
  /// had there and the move reads as a change of colour. Null: it did not move.
  final bool? wasPinned;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    final selectable = queueItemSelectable(item);
    final selected = ref.watch(
      queueSelectionProvider.select((s) => s.contains(item.id)),
    );
    final selecting = ref.watch(
      queueSelectionProvider.select((s) => s.isNotEmpty),
    );
    // Long press starts a selection (the archive's gesture), a tap extends it.
    // Outside selection mode the card has no tap, as before.
    final selectionNotifier = ref.read(queueSelectionProvider.notifier);
    // Duplicate has its own permission, and the web lets a row be picked for it
    // while Edit selected stays off.
    final mayPick =
        selectable &&
        (ref.watch(mayBulkEditQueueProvider) ||
            ref.watch(mayDuplicateQueueProvider));

    final card = logTag(
      'queue.card',
      GestureDetector(
        onLongPress: mayPick && !selecting
            ? () => selectionNotifier.toggle(item.id)
            : null,
        onTap: mayPick && selecting
            ? () => selectionNotifier.toggle(item.id)
            : null,
        child: _CardSurface(
          selected: selected,
          pinned: pinned,
          wasPinned: wasPinned,
          child: _CardLayout(
            item: item,
            dragIndex: dragIndex,
            dragEnabled: dragEnabled,
            selecting: selecting,
            selected: selected,
          ),
        ),
      ),
      // Said only where a pick is possible, so a reader does not announce every
      // other card as "not selected".
      selected: selecting && mayPick ? selected : null,
    );

    // Printing: no Dismissible — can't swipe-delete (and outside ReorderableListView,
    // so non-reorderable).
    if (pinned) return card;

    return Dismissible(
      key: ValueKey('dismiss_${item.id}'),
      // No swipe while picking: it would delete one of several. Switched off
      // rather than unwrapped, so entering a selection does not rebuild the card.
      direction: selecting
          ? DismissDirection.none
          : DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: DashSpace.xl),
        margin: const EdgeInsets.symmetric(
          horizontal: DashSpace.gutter,
          vertical: DashSpace.xs,
        ),
        decoration: BoxDecoration(
          color: t.danger.withValues(alpha: DashAlpha.wash),
          borderRadius: BorderRadius.circular(DashRadius.xl),
        ),
        child: Icon(Icons.delete_outline, color: t.dangerInk),
      ),
      // Dialog here only; actual delete in onDismissed (notifier removes from state) —
      // else Dismissible conflicts with list rebuild.
      confirmDismiss: (_) {
        ref.read(tourBeaconProvider)?.signal('queue.swipe_delete');
        return confirmDialog(
          context,
          id: 'queue.swipe_delete_confirm',
          title: l10n.queueDeleteTitle,
          message: l10n.queueDeleteBody,
          confirmLabel: l10n.queueDeleteConfirm,
        );
      },
      onDismissed: (_) async {
        final messenger = ScaffoldMessenger.of(context);
        final result = await ref.read(queueProvider.notifier).delete(item.id);
        // The swipe hits `DELETE`, which refuses a row that started printing
        // between the list being drawn and the finger arriving.
        snackQueueOutcome(messenger, result, l10n);
      },
      child: card,
    ).tagged('queue.swipe_delete').tourTarget('queue.swipe_delete.${item.id}');
  }
}

/// The card's ground: the gradient, with the pick laid over it as a wash that
/// fades in and out (a gradient cannot be interpolated into a flat colour), and
/// a border that changes colour in place — green once the job is printing or
/// picked. Both follow [DashMotion.tint], and jump where animations are off.
class _CardSurface extends StatelessWidget {
  const _CardSurface({
    required this.selected,
    required this.pinned,
    required this.child,
    this.wasPinned,
  });

  final bool selected;
  final bool pinned;
  final bool? wasPinned;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    final duration = DashMotion.of(context, DashMotion.tint);
    Color borderOf(bool pinned) => selected
        ? t.accentGreen.withValues(alpha: DashAlpha.scrim)
        : pinned
        ? t.accentGreen.withValues(alpha: DashAlpha.soft)
        : t.cardBorder;
    final was = wasPinned;
    return TweenAnimationBuilder<Color?>(
      // `begin` only counts when the card is first built, which is exactly when
      // a card that moved between the list and the header has one to start from.
      tween: ColorTween(
        begin: was == null ? null : borderOf(was),
        end: borderOf(pinned),
      ),
      duration: duration,
      builder: (context, border, child) => Container(
        margin: const EdgeInsets.symmetric(
          horizontal: DashSpace.gutter,
          vertical: DashSpace.xs,
        ),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: t.cardGradient,
          borderRadius: BorderRadius.circular(DashRadius.xl),
          border: Border.all(color: border!),
        ),
        child: child,
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedOpacity(
              opacity: selected ? 1 : 0,
              duration: duration,
              curve: DashMotion.curve,
              child: ColoredBox(
                color: t.accentGreen.withValues(alpha: DashAlpha.wash),
              ),
            ),
          ),
          // No side padding: the handle's and the menu's slots reach the card's
          // edges.
          Padding(
            padding: const EdgeInsets.symmetric(vertical: DashSpace.md),
            child: child,
          ),
        ],
      ),
    );
  }
}

/// Where the handle, the picture, the text and the menu stand.
///
/// Below [queueBarFromTextScale] they are one row, centred on its height. From it the
/// handle, the picture and the menu are a bar of their own, a fixed 48 dp on
/// every card, and the text takes the width under it, starting on the picture's
/// left edge.
class _CardLayout extends StatelessWidget {
  const _CardLayout({
    required this.item,
    required this.dragIndex,
    required this.dragEnabled,
    required this.selecting,
    required this.selected,
  });

  final QueueItem item;
  final int? dragIndex;
  final bool dragEnabled;
  final bool selecting;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final bar =
        MediaQuery.textScalerOf(context).scale(DashFontSize.lead) /
            DashFontSize.lead >=
        queueBarFromTextScale;
    final handle = _Handle(
      index: selecting ? null : dragIndex,
      enabled: dragEnabled,
      id: item.id,
    );
    final picture = _Picture(item: item, selected: selected);
    // The menu's removal and the swipe both act on one item, and a selection is
    // about several: they wait until it is over. Its slot stays, or the text
    // reflows and the card shrinks.
    final menu = selecting
        ? const SizedBox.square(dimension: _slot)
        : QueueCardActions(item: item);
    final text = QueueCardText(item: item);
    if (bar) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [handle, picture, const Spacer(), menu]),
          Padding(
            padding: const EdgeInsets.only(
              left: _slot,
              right: DashSpace.md,
              top: DashSpace.sm,
            ),
            child: text,
          ),
        ],
      );
    }
    return Row(
      children: [
        handle,
        picture,
        const SizedBox(width: DashSpace.md),
        Expanded(child: text),
        menu,
      ],
    );
  }
}

/// The drag handle, or its empty slot where there is nothing to drag.
class _Handle extends StatelessWidget {
  const _Handle({required this.index, required this.enabled, required this.id});

  /// Null: no handle (the printing card, a selection).
  final int? index;
  final bool enabled;
  final int id;

  @override
  Widget build(BuildContext context) {
    final i = index;
    if (i == null) return const SizedBox.square(dimension: _slot);
    final t = DashTokens.of(context);
    return logTag(
      'queue.reorder',
      _HandleListener(
        index: i,
        enabled: enabled,
        // Opaque, the whole slot: without the colour the listener answers only
        // on the 24 dp glyph.
        child: ColoredBox(
          color: Colors.transparent,
          child: SizedBox.square(
            dimension: _slot,
            child: Center(
              child: Icon(
                Icons.drag_indicator,
                size: DashIcon.lg,
                // Fixed: a glyph that grew with the text would fill the slot
                // and crowd the picture.
                applyTextScaling: false,
                color: t.textTertiary,
              ),
            ),
          ),
        ),
      ),
    ).tourTarget('queue.reorder.$id');
  }
}

/// The fingers resting on a drag handle, from touching it to letting go.
///
/// The list cancels a drag only once the card has left the finger's touch slop;
/// before that its recognizer keeps the index the finger touched, and a refresh
/// that removes or moves that row sends the drag to a row that is not there
/// (`Null check operator` in `_dragStart`) or to another one. Resolving the
/// touch as rejected takes that recognizer, and only that one, out of the
/// gesture arena the way the arena itself would.
final _handleTouches = <int, _Touch>{};

/// Whether a finger that lands on a handle is let into the gesture at all: off
/// from a cancel until the frame that builds what it cancelled for.
bool _handlesBlocked = false;

/// Shuts the handles to new fingers until the next frame has been built.
void blockHandlesForAFrame() {
  _handlesBlocked = true;
  WidgetsBinding.instance
    ..addPostFrameCallback((_) => _handlesBlocked = false)
    ..ensureVisualUpdate();
}

/// Takes every finger off the handles: no drag starts from them any more.
void cancelHandlePointers() {
  for (final touch in [..._handleTouches.values]) {
    touch.cancel();
  }
}

class _HandleListener extends ReorderableDragStartListener {
  const _HandleListener({
    required super.index,
    required super.enabled,
    required super.child,
  });

  @override
  ImmediateMultiDragGestureRecognizer createRecognizer() =>
      _NotingRecognizer(debugOwner: this);
}

class _NotingRecognizer extends ImmediateMultiDragGestureRecognizer {
  _NotingRecognizer({super.debugOwner});

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      !_handlesBlocked && super.isPointerAllowed(event);

  @override
  MultiDragPointerState createNewPointerState(PointerDownEvent event) {
    final touch = _Touch(
      event.pointer,
      event.position,
      event.kind,
      gestureSettings,
    );
    _handleTouches[event.pointer] = touch;
    return touch;
  }
}

/// What `ImmediateMultiDragGestureRecognizer` keeps per finger (its own state
/// class is private): a drag starts once the finger leaves the touch slop.
class _Touch extends MultiDragPointerState {
  _Touch(
    this.pointer,
    super.initialPosition,
    super.kind,
    super.gestureSettings,
  );

  final int pointer;

  @override
  void checkForResolutionAfterMove() {
    if (pendingDelta!.distance > computeHitSlop(kind, gestureSettings)) {
      resolve(GestureDisposition.accepted);
    }
  }

  @override
  void accepted(GestureMultiDragStartCallback starter) =>
      starter(initialPosition);

  void cancel() => resolve(GestureDisposition.rejected);

  @override
  void dispose() {
    if (_handleTouches[pointer] == this) _handleTouches.remove(pointer);
    super.dispose();
  }
}

/// The job's picture, or a tick in its place on a picked card, as the archive
/// marks a pick.
class _Picture extends StatelessWidget {
  const _Picture({required this.item, required this.selected});

  final QueueItem item;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = DashTokens.of(context);
    // A pick cross-fades the picture and the tick; once it ends only one of the
    // two is left in the tree (the other is not kept hidden), and with
    // animations off the switch is immediate.
    return SizedBox.square(
      dimension: _pictureSize,
      child: AnimatedSwitcher(
        duration: DashMotion.of(context, DashMotion.tint),
        switchInCurve: DashMotion.curve,
        switchOutCurve: DashMotion.curve,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(
              begin: _hiddenScale,
              end: 1,
            ).animate(animation),
            child: child,
          ),
        ),
        child: selected
            ? Container(
                key: const ValueKey('picked'),
                width: _pictureSize,
                height: _pictureSize,
                decoration: BoxDecoration(
                  color: t.accentGreen.withValues(alpha: DashAlpha.wash),
                  borderRadius: BorderRadius.circular(DashRadius.lg),
                ),
                child: Icon(
                  Icons.check,
                  size: DashIcon.lg,
                  // The box is 48 dp whatever the text size.
                  applyTextScaling: false,
                  color: t.accentGreenInk,
                ),
              )
            : ClipRRect(
                key: const ValueKey('picture'),
                borderRadius: BorderRadius.circular(DashRadius.lg),
                child: QueueThumbnail(item: item, size: _pictureSize),
              ),
      ),
    );
  }

  /// How small the face that is arriving or leaving is.
  static const _hiddenScale = 0.7;
}
