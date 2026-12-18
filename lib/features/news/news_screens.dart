import 'dart:io';

import 'package:app_news_core/app_news_core.dart';
import 'package:app_news_ui/app_news_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/format/datetime_format.dart';
import '../../core/news/news_config.dart';
import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import '../common/web_link.dart';
import 'news_providers.dart';
import 'news_strings.dart';

const newsPostRoute = '/announcements/news';

String newsPostPath(String id) => '$newsPostRoute/${Uri.encodeComponent(id)}';

String newsVideoPath(String id, String file) =>
    '${newsPostPath(id)}/video?path=${Uri.encodeQueryComponent(file)}';

/// Where the downloaded videos are kept: the cache, which the system may empty.
final newsVideoCacheProvider = FutureProvider<Directory>((ref) async {
  final dir = await getTemporaryDirectory();
  return Directory('${dir.path}/news_video');
});

NewsPost? _postOf(WidgetRef ref, String id) =>
    ref.watch(newsPostsProvider).where((p) => p.id == id).firstOrNull;

/// What the screens say of a post that is not in the feed (any more): a link
/// from an older feed, or the channel switched off while the screen was open.
class _Gone extends StatelessWidget {
  const _Gone();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final t = DashTokens.of(context);
    return DashBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: dashAppBar(context, title: l10n.newsTitle),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(DashSpace.xl),
            child: Text(
              l10n.newsPostGone,
              textAlign: TextAlign.center,
              style: t.labelSoft.copyWith(color: t.textSecondary),
            ),
          ),
        ),
      ),
    );
  }
}

/// A post of the feed as its own screen.
class NewsPostScreen extends ConsumerWidget {
  const NewsPostScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final post = _postOf(ref, id);
    final client = ref.watch(newsClientProvider).value;
    if (post == null) return const _Gone();
    if (client == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return NewsPostPage(
      client: client,
      post: post,
      languageTag: Localizations.localeOf(context).toLanguageTag(),
      dateText: DateTimeFormats.of(context).date(post.publishedAt),
      strings: newsStringsOf(AppLocalizations.of(context)),
      linkHosts: newsLinkHosts,
      onOpenLink: (uri) => openWebLink(context, uri.toString()),
      onPlayVideo: (file) => context.push(newsVideoPath(post.id, file.path)),
    );
  }
}

/// A video of a post, on a screen of its own: fetched at the tap, with progress
/// and a Cancel, and played.
class NewsVideoScreen extends ConsumerWidget {
  const NewsVideoScreen({super.key, required this.id, required this.path});

  final String id;
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final post = _postOf(ref, id);
    final file = post?.assets.where((f) => f.path == path).firstOrNull;
    final client = ref.watch(newsClientProvider).value;
    final cache = ref.watch(newsVideoCacheProvider).value;
    if (post == null || file == null) return const _Gone();
    if (client == null || cache == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return NewsVideoPage(
      client: client,
      post: post,
      file: file,
      cacheDir: cache,
      strings: newsStringsOf(AppLocalizations.of(context)),
      title: post
          .textFor(Localizations.localeOf(context).toLanguageTag())
          .title,
    );
  }
}
