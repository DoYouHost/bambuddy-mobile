import 'package:bambuddy_mobile/features/common/filter_fade.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';

/// The dim a list gets when its filter changes, and the system turning
/// animations off while one is running.
void main() {
  Widget app(String viewKey, {required bool reduced}) => plApp(
    Scaffold(
      body: CustomScrollView(
        slivers: [
          FilterFade(
            viewKey: viewKey,
            sliver: const SliverToBoxAdapter(child: Text('rows')),
          ),
        ],
      ),
    ),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: child!,
    ),
  );

  double opacity(WidgetTester tester) => tester
      .widget<SliverFadeTransition>(find.byType(SliverFadeTransition))
      .opacity
      .value;

  testWidgets('dims on a new key and settles back', (tester) async {
    await tester.pumpWidget(app('a', reduced: false));
    await tester.pumpWidget(app('b', reduced: false));
    await tester.pump(const Duration(milliseconds: 50));

    expect(opacity(tester), lessThan(1));
    await tester.pumpAndSettle();
    expect(opacity(tester), 1);
  });

  testWidgets('lets go of a running dim when animations are turned off', (
    tester,
  ) async {
    await tester.pumpWidget(app('a', reduced: false));
    await tester.pumpWidget(app('b', reduced: false));
    await tester.pump(const Duration(milliseconds: 50));
    expect(opacity(tester), lessThan(1));

    await tester.pumpWidget(app('b', reduced: true));
    await tester.pump();

    expect(opacity(tester), 1);
  });
}
