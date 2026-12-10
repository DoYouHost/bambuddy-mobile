import 'package:app_diagnostics/app_diagnostics.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../makerworld/makerworld_browser.dart';
import '../makerworld/makerworld_tab.dart';
import '../manyfold/manyfold_providers.dart';
import '../manyfold/manyfold_tab.dart';

/// Where models come into the library from, one tab each — the web's Model
/// Sources page (`ModelSourcesPage.tsx`, #1471). The tab bar appears only
/// once there is a second source to switch to.
class ModelSourcesScreen extends ConsumerStatefulWidget {
  const ModelSourcesScreen({super.key});

  @override
  ConsumerState<ModelSourcesScreen> createState() => _ModelSourcesScreenState();
}

class _ModelSourcesScreenState extends ConsumerState<ModelSourcesScreen> {
  /// The Manyfold status arrives after the screen does and moves the MakerWorld
  /// tab into a tab view: the key keeps what was typed there.
  final _makerWorld = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(manyfoldStatusProvider).value;
    final manyfold = ref.watch(manyfoldTabShownProvider) && status != null;
    final title = dashAppBar(context, title: l10n.modelSourcesTitle);
    if (!manyfold) {
      return DashBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: title,
          body: MakerWorldTab(key: _makerWorld),
        ),
      );
    }
    return DefaultTabController(
      length: 2,
      child: Consumer(
        builder: (context, ref, _) {
          final tabs = DefaultTabController.of(context);
          // A share can arrive with the other tab in front, where the MakerWorld
          // tab is not built to take it.
          ref.listen(makerWorldPickedProvider, (_, picked) {
            if (picked != null) tabs.animateTo(0);
          });
          return DashBackground(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              appBar: dashAppBar(
                context,
                title: l10n.modelSourcesTitle,
                bottom: TabBar(
                  tabs: [
                    ListenableBuilder(
                      listenable: tabs,
                      builder: (_, _) => Tab(text: l10n.makerworldTitle).tagged(
                        'model_sources.tab_makerworld',
                        selected: tabs.index == 0,
                      ),
                    ),
                    ListenableBuilder(
                      listenable: tabs,
                      builder: (_, _) => Tab(text: l10n.manyfoldTitle).tagged(
                        'model_sources.tab_manyfold',
                        selected: tabs.index == 1,
                      ),
                    ),
                  ],
                ),
              ),
              body: TabBarView(
                children: [
                  MakerWorldTab(key: _makerWorld),
                  ManyfoldTab(status: status),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
