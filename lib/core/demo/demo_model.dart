/// The model the object editor draws in demo mode: the demo serves no files a
/// WebView could fetch, so the page is handed one as a `data:` URL.
library;

import 'dart:convert';

/// A 60 × 20 × 10 mm bar as an ASCII STL, long enough for a turn to show.
String demoModelUrl() {
  const corners = [
    [0, 0, 0], [60, 0, 0], [60, 20, 0], [0, 20, 0], //
    [0, 0, 10], [60, 0, 10], [60, 20, 10], [0, 20, 10],
  ];
  const faces = [
    [0, 2, 1], [0, 3, 2], [4, 5, 6], [4, 6, 7], [0, 1, 5], [0, 5, 4], //
    [1, 2, 6], [1, 6, 5], [2, 3, 7], [2, 7, 6], [3, 0, 4], [3, 4, 7],
  ];
  final stl = StringBuffer('solid bar\n');
  for (final face in faces) {
    stl.write('facet normal 0 0 0\nouter loop\n');
    for (final i in face) {
      stl.write('vertex ${corners[i].join(' ')}\n');
    }
    stl.write('endloop\nendfacet\n');
  }
  stl.write('endsolid bar\n');
  return 'data:model/stl;base64,${base64Encode(utf8.encode('$stl'))}';
}
