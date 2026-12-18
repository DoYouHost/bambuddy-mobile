import 'package:material_ui/material_ui.dart';

import '../../core/theme/dash_theme.dart';
import '../../l10n/app_localizations.dart';
import 'media_image.dart';

/// The bar over a full-screen photo: transparent on black, white type.
PreferredSizeWidget photoViewerAppBar(String title, {List<Widget>? actions}) =>
    loggedAppBar(
      AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(
          color: Colors.white,
          applyTextScaling: true,
        ),
        actionsIconTheme: const IconThemeData(
          color: Colors.white,
          applyTextScaling: true,
        ),
        actions: actions,
        title: Text(
          title,
          style: const TextStyle(
            fontFamily: DashTokens.fontUi,
            fontSize: DashFontSize.display,
            fontWeight: DashWeight.bold,
            letterSpacing: DashTracking.tight,
            color: Colors.white,
          ),
        ),
      ),
    );

/// The dark theme for a subtree that sits on black (the photo and video
/// viewers): an empty or error message painted in the light theme's dark ink
/// would be 1.1:1 on it. A transparent [Material] makes the text style follow.
class OnBlack extends StatelessWidget {
  const OnBlack({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = buildDashThemeData(
      Brightness.dark,
      brand: DashTokens.of(context).brand,
    );
    return Theme(
      data: dark,
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}

/// Swipeable pages, one photo each, with the position shown while there is
/// more than one to swipe through. [paths] are media routes, served through
/// [MediaImage].
class PhotoPager extends StatefulWidget {
  const PhotoPager({
    super.key,
    required this.paths,
    this.initialPage = 0,
    this.onPageChanged,
  });

  final List<String> paths;
  final int initialPage;
  final ValueChanged<int>? onPageChanged;

  @override
  State<PhotoPager> createState() => _PhotoPagerState();
}

class _PhotoPagerState extends State<PhotoPager> {
  late int _page = widget.initialPage;
  late final _controller = PageController(initialPage: widget.initialPage);

  @override
  void didUpdateWidget(PhotoPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The list can shrink under an open viewer (a photo deleted elsewhere);
    // the PageView settles on its last page, the counter has to follow.
    if (_page >= widget.paths.length && widget.paths.isNotEmpty) {
      _page = widget.paths.length - 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.paths;
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        PageView.builder(
          controller: _controller,
          itemCount: photos.length,
          onPageChanged: (i) {
            setState(() => _page = i);
            widget.onPageChanged?.call(i);
          },
          itemBuilder: (_, i) => _Photo(path: photos[i]),
        ),
        if (photos.length > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: DashSpace.xl),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: DashAlpha.strong),
                borderRadius: BorderRadius.circular(DashRadius.pill),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DashSpace.md,
                  vertical: DashSpace.sm,
                ),
                child: Text(
                  '${_page + 1} / ${photos.length}',
                  style: const TextStyle(
                    fontFamily: DashTokens.fontMono,
                    fontSize: DashFontSize.label,
                    fontWeight: DashWeight.semibold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// One photo, pinch-zoomable. A lapsed media token fails the same way a
/// missing file does, so [MediaImage] re-mints once and the new URL reloads
/// the picture.
class _Photo extends StatelessWidget {
  const _Photo({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return InteractiveViewer(
      maxScale: 5,
      child: MediaImage(
        path: path,
        fit: BoxFit.contain,
        width: double.infinity,
        height: double.infinity,
        placeholder: (status) => status == MediaImageStatus.loading
            ? const DashLoading()
            : _message(l10n.archivePhotoFailed),
      ),
    );
  }

  Widget _message(String text) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: DashSpace.xl),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white70),
      ),
    ),
  );
}
