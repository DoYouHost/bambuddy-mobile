import 'package:bambuddy_mobile/core/models/queue_todo.dart';
import 'package:bambuddy_mobile/features/queue/queue_todo_text.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

/// The words of a to-do entry (`QueueTodoList.tsx`): the title by kind, the
/// filament line, the jobs label and the group's heading.
void main() {
  final l = pl;

  TodoGroup grp({int? id = 3, String name = 'A1 mini', String? model}) =>
      TodoGroup(
        printerId: id,
        printerName: name,
        targetModel: model,
        printerModel: 'A1',
      );

  TodoEntry load({
    List<TodoFilament> filaments = const [],
    List<TodoPrinter> printers = const [],
  }) => TodoEntry(
    kind: QueueTodoKind.loadFilament,
    filaments: filaments,
    printers: printers,
  );

  const plain = TodoFilament(type: 'PLA', colorName: 'Red');
  const short = TodoFilament(
    type: 'PLA',
    colorName: 'Red',
    short: true,
    requiredGrams: 30,
    shortTrays: [TodoShortTray(amsId: 0, trayId: 1, remainingGrams: 12.4)],
  );

  group('the title', () {
    test('every kind has its own line', () {
      String of(QueueTodoKind k) =>
          todoEntryTitle(l, grp(), TodoEntry(kind: k));

      expect(of(QueueTodoKind.plateClear), l.queueTodoPlateClear);
      expect(of(QueueTodoKind.plateChangerEmpty), l.queueTodoPlateChangerEmpty);
      expect(of(QueueTodoKind.sensorInterlock), l.queueTodoSensor);
      expect(of(QueueTodoKind.powerOnFailed), l.queueTodoPowerOnFailed);
      expect(of(QueueTodoKind.startStaged), l.queueTodoStartStaged);
      expect(of(QueueTodoKind.loadFilament), l.queueTodoLoadFilament);
    });

    test('a spool that is only short is one to replace, not to load', () {
      expect(
        todoEntryTitle(l, grp(), load(filaments: const [short])),
        l.queueTodoReplaceSpool,
      );
      expect(
        todoEntryTitle(l, grp(), load(filaments: const [short, plain])),
        l.queueTodoLoadFilament,
        reason: 'one of them is missing altogether',
      );
    });

    test('a model group names the printers, joined by "or"', () {
      final e = load(
        filaments: const [plain],
        printers: const [
          TodoPrinter(id: 1, name: 'X1'),
          TodoPrinter(id: 2, name: 'P1S'),
        ],
      );

      expect(
        todoEntryTitle(l, grp(id: null, name: 'X1C'), e),
        l.queueTodoLoadFilamentOn('X1 ${l.queueTodoOr} P1S'),
      );
      expect(
        todoEntryTitle(
          l,
          grp(id: null, name: 'X1C'),
          load(
            filaments: const [short],
            printers: const [TodoPrinter(id: 1, name: 'X1')],
          ),
        ),
        l.queueTodoReplaceSpoolOn('X1'),
      );
    });

    test('a printer\'s own group never lists printers', () {
      final e = load(
        filaments: const [plain],
        printers: const [TodoPrinter(id: 9, name: 'Other')],
      );

      expect(todoEntryTitle(l, grp(), e), l.queueTodoLoadFilament);
    });

    test('an unknown kind says what the server said, or that it needs you', () {
      expect(
        todoEntryTitle(
          l,
          grp(),
          const TodoEntry(kind: QueueTodoKind.unknown, detail: 'Dry it'),
        ),
        'Dry it',
      );
      for (final detail in [null, '']) {
        expect(
          todoEntryTitle(
            l,
            grp(),
            TodoEntry(kind: QueueTodoKind.unknown, detail: detail),
          ),
          l.queueTodoUnknown,
        );
      }
    });
  });

  group('a filament line', () {
    test('is the type and colour name', () {
      expect(todoFilamentText(l, plain), 'PLA Red');
    });

    test('a short spool says where, how much it has and how much the job '
        'needs', () {
      expect(
        todoFilamentText(l, short, printerModel: 'A1'),
        l.queueTodoShortNeeds('PLA Red', 'A2', 12, 30),
      );
    });

    test('without the job\'s grams it still says what the spool has', () {
      const f = TodoFilament(
        type: 'PLA',
        short: true,
        shortTrays: [TodoShortTray(amsId: 0, trayId: 0, remainingGrams: 5)],
      );

      expect(todoFilamentText(l, f), l.queueTodoShortHas('PLA', 'A1', 5));
    });

    test('several trays are named together and no amount is claimed', () {
      const f = TodoFilament(
        type: 'PLA',
        short: true,
        shortTrays: [
          TodoShortTray(amsId: 0, trayId: 0, remainingGrams: 5),
          TodoShortTray(amsId: 0, trayId: 1, remainingGrams: 6),
        ],
      );

      expect(todoFilamentText(l, f), l.queueTodoShortIn('PLA', 'A1 + A2'));
    });

    test('a tray with no amount and a spool with no tray are said plainly', () {
      const unknownAmount = TodoFilament(
        type: 'PLA',
        short: true,
        shortTrays: [TodoShortTray(amsId: 0, trayId: 0)],
      );
      const noTray = TodoFilament(type: 'PLA', short: true);

      expect(
        todoFilamentText(l, unknownAmount),
        l.queueTodoShortIn('PLA', 'A1'),
      );
      expect(todoFilamentText(l, noTray), l.queueTodoShortPlain('PLA'));
    });

    test('the external holder is the holder, not an AMS unit', () {
      const f = TodoFilament(
        type: 'PLA',
        short: true,
        shortTrays: [TodoShortTray(amsId: 255, trayId: 0, remainingGrams: 5)],
      );

      expect(todoFilamentText(l, f), isNot(contains('255')));
    });
  });

  group('the jobs and the group', () {
    TodoJob job(String n) => TodoJob(id: 1, name: n);

    test('one or two jobs are named, more are counted', () {
      expect(todoJobsLabel(l, [job('A')]), 'A');
      expect(todoJobsLabel(l, [job('A'), job('B')]), 'A, B');
      expect(
        todoJobsLabel(l, [job('A'), job('B'), job('C')]),
        l.queueTodoJobs(3),
      );
      expect(todoJobsLabel(l, const []), '');
    });

    test('a printer is its name, a model is "Any X1C"', () {
      expect(todoGroupTitle(l, grp()), 'A1 mini');
      expect(
        todoGroupTitle(l, grp(id: null, name: 'X1C', model: 'X1C')),
        l.queueEditAnyModel('X1C'),
      );
    });

    test('a group the server named nothing for is "Any printer"', () {
      expect(todoGroupTitle(l, grp(id: null, name: '')), l.printLogAnyPrinter);
    });
  });
}
