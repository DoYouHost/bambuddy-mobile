import 'package:app_news_ui/app_news_ui.dart';
import 'package:app_util/app_util.dart';

import '../../l10n/app_localizations.dart';

/// The words of the news cards and screens, from the app's own translations. The
/// shared package carries none.
NewsStrings newsStringsOf(AppLocalizations l10n) => NewsStrings(
  sourceName: l10n.newsTitle,
  newLabel: l10n.announcementsNew,
  levelImportant: l10n.announcementLevelImportant,
  levelCritical: l10n.announcementLevelCritical,
  readMore: l10n.announcementsReadMore,
  loadFailed: l10n.newsLoadFailed,
  retry: l10n.retry,
  cancel: l10n.cancel,
  videoFailed: l10n.newsVideoFailed,
  downloading: (received, total) =>
      l10n.newsDownloading(formatBytes(received), formatBytes(total)),
);
