import 'package:bambuddy_mobile/core/models/library_file.dart';
import 'package:bambuddy_mobile/features/files/file_manager_providers.dart';
import 'package:flutter_test/flutter_test.dart';

LibraryFile _file(
  int id, {
  int? group,
  int? position,
  bool elsewhere = false,
  String? groupName = 'Bracket',
  String? name,
  String type = 'gcode.3mf',
  int size = 1,
  int day = 1,
}) => LibraryFile(
  id: id,
  filename: name ?? 'file-$id.$type',
  fileType: type,
  fileSize: size,
  printCount: 0,
  createdAt: DateTime.utc(2026, 1, day),
  variantGroupId: group,
  variantCount: group == null ? 0 : 2,
  variantPosition: position,
  variantGroupName: group == null ? null : groupName,
  variantElsewhere: elsewhere,
);

List<List<int>> _ids(FileManagerState s) => [
  for (final row in s.visibleRows) [for (final f in row.members) f.id],
];

void main() {
  test('the versions of a group are one row, in version order', () {
    final state = FileManagerState(
      files: [
        _file(1, group: 7, position: 1, day: 3),
        _file(2, group: 7, position: 0, day: 2),
        _file(3, day: 1),
      ],
    );

    expect(_ids(state), [
      [2, 1],
      [3],
    ]);
    expect(state.visibleRows.first.name, 'Bracket');
  });

  test('a version from another folder joins its group and nothing else', () {
    final state = FileManagerState(
      files: [
        _file(1, group: 7, position: 0),
        _file(2, group: 7, position: 1, elsewhere: true, type: 'gcode'),
      ],
    );

    expect(_ids(state), [
      [1, 2],
    ]);
    expect(state.visibleFiles.map((f) => f.id), [1]);
    expect(state.availableTypes, ['gcode.3mf']);
  });

  test('a group with one visible version is a plain file', () {
    final state = FileManagerState(files: [_file(1, group: 7, position: 0)]);

    expect(state.visibleRows.single.isGroup, isFalse);
    expect(state.visibleRows.single.name, 'file-1.gcode.3mf');
  });

  test('a server that gives no version places folds nothing', () {
    final state = FileManagerState(
      files: [_file(1, group: 7, day: 2), _file(2, group: 7)],
    );

    expect(_ids(state), [
      [1],
      [2],
    ]);
  });

  test('a filter that one version passes keeps the whole group', () {
    final files = [
      _file(1, group: 7, position: 0, name: 'p1s.gcode.3mf'),
      _file(2, group: 7, position: 1, name: 'x1c.gcode.3mf'),
      _file(3, group: 7, position: 2, name: 'h2d.gcode', elsewhere: true),
    ];

    expect(_ids(FileManagerState(files: files, query: 'x1c')), [
      [1, 2, 3],
    ]);
    // Only a file of another folder matches: the group is not a result here.
    expect(_ids(FileManagerState(files: files, query: 'h2d')), isEmpty);
    expect(_ids(FileManagerState(files: files, typeFilter: 'gcode')), isEmpty);
  });

  test('a group sorts by its name, newest version and first size', () {
    final files = [
      _file(1, group: 7, position: 0, size: 10, day: 1),
      _file(2, group: 7, position: 1, size: 900, day: 9),
      _file(3, name: 'Clip', size: 50, day: 5),
    ];
    List<int> leads(FileSort sort) => [
      for (final row in FileManagerState(files: files, sort: sort).visibleRows)
        row.lead.id,
    ];

    expect(leads(FileSort.nameAsc), [1, 3]);
    expect(leads(FileSort.dateDesc), [1, 3]);
    expect(leads(FileSort.sizeDesc), [3, 1]);
  });

  test('the flat list sorts each file as itself, not as its group', () {
    final files = [
      // The group's first version is elsewhere, big, new and named first.
      _file(1, group: 7, position: 0, elsewhere: true, size: 900, day: 9),
      _file(2, group: 7, position: 1, name: 'z.gcode', size: 1, day: 1),
      _file(3, name: 'clip.gcode', size: 50, day: 5),
    ];
    List<int> flat(FileSort sort) => [
      for (final f in FileManagerState(files: files, sort: sort).visibleFiles)
        f.id,
    ];

    expect(flat(FileSort.nameAsc), [3, 2]);
    expect(flat(FileSort.sizeDesc), [3, 2]);
    expect(flat(FileSort.dateDesc), [3, 2]);
  });

  test('an empty group name falls back to the first version', () {
    final state = FileManagerState(
      files: [
        _file(1, group: 7, position: 0, groupName: ''),
        _file(2, group: 7, position: 1, groupName: ''),
      ],
    );

    expect(state.visibleRows.single.name, 'file-1.gcode.3mf');
  });

  test('a withheld group name falls back to the first version', () {
    final state = FileManagerState(
      files: [
        _file(1, group: 7, position: 0, groupName: null),
        _file(2, group: 7, position: 1, groupName: null),
      ],
    );

    expect(state.visibleRows.single.name, 'file-1.gcode.3mf');
  });
}
