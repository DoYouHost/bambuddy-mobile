import 'dart:convert';
import 'dart:typed_data';

import 'package:app_news_core/app_news_core.dart';
import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart' as crypto;

import '../news/news_config.dart';

/// The news the demo shows, with no network and no signature: the demo is not a
/// host, and its files are matched against the digests built here from the very
/// bytes served, so the real fetch, verify and play path runs on them.
///
/// One post of each kind the channel can carry: a video with its still, a picture
/// and a table, a plain one, and one that is already history.
Map<String, Object?> demoNewsPayload() => {
  'format': 1,
  'app': newsAppId,
  'serial': 1,
  'published_at': '2026-12-09T12:00:00Z',
  'mirrors': <String>[],
  'posts': [
    {
      'id': 'demo-video',
      'level': 'important',
      'published_at': '2026-12-09T10:00:00Z',
      'texts': {
        'en': _text('Example post with a video', 'video.html', summary: null),
        'pl': _text('Przykładowy wpis z wideo', 'video.html'),
      },
      'cover': {..._file('poster.png'), 'video': true},
      'assets': [_file('clip.mp4'), _file('diagram.png')],
    },
    {
      'id': 'demo-picture',
      'level': 'info',
      'published_at': '2026-12-06T10:00:00Z',
      'link_url': 'https://github.com/maziggy/bambuddy',
      'texts': {
        'en': _text(
          'Example post with a picture',
          'picture.html',
          linkLabel: 'Open on GitHub',
        ),
        'pl': _text(
          'Przykładowy wpis z obrazkiem',
          'picture.html',
          linkLabel: 'Otwórz na GitHubie',
        ),
      },
      'cover': _file('cover.png'),
      'assets': [_file('diagram.png')],
    },
    {
      'id': 'demo-text',
      'level': 'info',
      'published_at': '2026-12-02T10:00:00Z',
      'texts': {
        'en': _text('Example post without a picture', 'text.html'),
        'pl': _text('Przykładowy wpis bez obrazka', 'text.html'),
      },
    },
    {
      'id': 'demo-old',
      'level': 'info',
      'published_at': '2026-10-01T10:00:00Z',
      'not_after': '2026-11-01T00:00:00Z',
      'texts': {
        'en': _text('Example post that has run its course', 'text.html'),
        'pl': _text('Przykładowy wpis, który już minął', 'text.html'),
      },
    },
  ],
};

/// A client that serves the demo's files and asks nobody.
NewsClient demoNewsClient() => NewsClient(
  appId: newsAppId,
  keys: const [],
  bases: [Uri.parse('https://demo.invalid')],
  transport: _serve,
  store: MemoryNewsStateStore(),
  // A closure: `clock.now` torn off would keep the clock of this moment.
  now: () => clock.now(),
);

/// `/<app>/posts/<id>/<path>` -> the file, whichever post it is asked under: the
/// demo's posts share their files.
Future<FeedResponse> _serve(
  Uri uri, {
  String? etag,
  required int maxBytes,
  void Function(int received)? onProgress,
  NewsCancel? cancel,
}) async {
  final bytes = _files[uri.pathSegments.last];
  if (bytes == null) return const FeedResponse(404);
  onProgress?.call(bytes.length);
  return FeedResponse(200, body: bytes);
}

Map<String, Object?> _text(
  String title,
  String body, {
  String? summary,
  String? linkLabel,
}) => {'title': title, 'body': _file(body), 'link_label': ?linkLabel};

Map<String, Object?> _file(String path) {
  final bytes = _files[path]!;
  return {
    'path': path,
    'sha256': crypto.sha256.convert(bytes).toString(),
    'size': bytes.length,
  };
}

Uint8List _html(String text) => Uint8List.fromList(utf8.encode(text));
Uint8List _b64(String text) => base64Decode(text);

final Map<String, Uint8List> _files = {
  'video.html': _html(
    '<p>Posts can carry a video. It is fetched when you tap its picture, and kept for next time.</p>'
    '<video src="clip.mp4" poster="diagram.png" title="Play the clip"></video>'
    '<p>Pictures, lists and tables are part of the page as well.</p>',
  ),
  'picture.html': _html(
    '<h2>What a post can hold</h2>'
    '<p>Headings, paragraphs, <a href="https://github.com/maziggy/bambuddy">links</a> to hosts the app allows, and pictures that travel with the post.</p>'
    '<ul><li>Lists</li><li>Tables</li><li>Pictures</li></ul>'
    '<img src="diagram.png" alt="A test pattern">'
    '<table><tr><th>Kind</th><th>Shown</th></tr><tr><td>Text</td><td>always</td></tr><tr><td>Video</td><td>on a tap</td></tr></table>',
  ),
  'text.html': _html(
    '<p>A post without a picture is the plain card in the inbox, and opens as a page all the same.</p>',
  ),
  'cover.png': _b64(
    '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',
  ),
  'poster.png': _b64(
    'iVBORw0KGgoAAAANSUhEUgAAAKAAAABaCAIAAACwpMoFAAANUklEQVR42t2da3cUNxKG9Q82XGJIAmywjQHj2/gSiA0BfCNg'
    'bIM9FxOyARKSACHZ//9t1V3d6mqpJJXUPTOaPec9Pv7+HNXlraoesTl/8v38S0Mv7hE6vkvoSOq7mg5BGzU9V1oH3ZE6UFor'
    '9EzTaqanmjqZftS0cueJ0tnpf6Xy//eXNS1I7S3p2gUtlup1P/e6f0ktLuws1LStdKfQY6z5Qo803V6Ueqjp1uIPpm4uPjju'
    '/Q6S/5e6P6drS+qGrk3Q7OLm896vUoKJ9l6LaOdbRttBaBFdA21Gd2959GgXuGhvVTgfIMzvSbRzdrRKz/vvaoAboCXpetDa'
    '6IagrT3cku4/PLR7Gtqc7l8UXRMtSZeJ9qEXrXq1R733IOfDJdDOLn0PEoExmYn2sAFakq4fbQn4n4EGmIdW0Y1C+5iD1hGT'
    'TbQ4JpeMrTGZRCs1kwMOQBubbkeBVsbkgUbXjtb2cEm0C+NDq17tUe+3w1yuh1tHCxLDraSGnG4V2mWKLgetfK+AtmuhO5p0'
    'y6mkDivGrpg8U+melBhNul0bQrrViuQKMDcm71B0PTF5fmjpdo5RJx/2fgXN+h4u0FWAU6mkVqPQVnRD0ALdbkW3USX1sven'
    'phe9Pwz9Ho1WvVpofp4DYydaqekccAvpdn3k6VYrkgfdv/kxGSShlnQjK6mX3Q8mVzImS7qqtUU97v2I7rZocPvvvGhBYiKM'
    'Cwfa5YWMbr/7dxBaJ10/2pMM7QcMlV9Jqe6W0f+QlVT2cCVgKRItontXSkxWJWV2twZdP9qS7qdItOXDbVhJqR5XVsih3a2E'
    'etB/d5AxtqLFgNM1LhxoISb3a4CtaOt0Pym6QenWgrZRJSXpHnn7H0u6Pei/lbKhVYCTNi5WfJ5USZcwLky0ABUAx6Xbdrtb'
    'WwvELJIB8LSF7vVM34mUjQuv3Zg/38+cmKyicZ0uy7gwc22LaF0tkK9IlnrWf/ssY0ygBYkJSrdmkQx0fWhrdE8LulzjopV0'
    'GzoCchgXZrp91n8jhdBWdBXgFI0Lr+PYz8Y+n93pViuSTwvAXOPCKJJbNi5sIyDVBTlboOK9AmATrQKconHBmRP0KsB+tCXd'
    'j/wREKMFahmterXPiwrZg1bpaf/N0/4vGtpvM22IiaikyBZIo+sdAUm6CrB3ToDptp5uOXOCvAt6axoXZLqVdDFgQAsSCRoX'
    '/I0LR7rVultFl7Nx4fCkLGgfNEC76S6SZ1xoq5isGCu0CnBaldRyyAiIv3Eh6Z50PzLnBOAkN6ykQo0LMyAfFBWyB60C/GP/'
    'PxrdCnA6xgV/TsAfy5d0WSOgFzRdFlqwpdTstlTW/PC7WxyTcYVstkBaTJaAMeN/L61LiZTTrc24CB0BnWSAP3DG8jD2idu4'
    'oDyp7OEelvOfogXioVUPVzF2oAVhwEC3BJxwJWWfE3zizwkwXffGhQaYU0kptN50C/0PtECcOYEC/DTrglxoMWOFtgScknHB'
    '86RIM9lqXEi6CrB746JO1x+T+WhxTIYhAWdOoNKtViRfp9DCq33S/1mKALyWcLolzWT+xgUA5mxclIDD0i0frdYCuecEuJLC'
    'gMmHq3DWAC+vXVteE+kYF3xP6tRlJtMjIO+qVNDGRTRaHJNtRfK0tUj+hXq4tYBcAM7RgkTi6ZZjN7qNC+YIyLgkcBkXcQuO'
    'WkD2zglwutUqZO3hVlpe2x+8vlYHnIRx4Z0TIMfxI3Yc3cYFf+OCfypSpxtgXITOCXC6JVugOtp1ICoBI8arIhHjok1PaoHr'
    'Sd2qb9JwjAtEN9i4cBbJVrS4QqbRlum2DnhV6ioATrOSsnW3ADjEk/qTeQXEmROAcRGabuPmBJrMCllDiwD/dDWnmwFOwbgI'
    'OhU5oWyphsbFce+97cbLHMvHor1nS7e2OYGnBTLQQkyWdPfqgJOrpNzdLdOTUrUxx5NiLjhGbFy40eIuyIFWb4EsaK+VUBHg'
    'jkjBuAjaXfXaUlrzw1xw5IyAqnWLqHQbOicwc63WAploEeCO1BUAnGy6tRkX/FMRpnFRAvaMgPj3BEy0eE7g6X+oFgjoXtXV'
    '2Ru8AroZ4GTROowL9vneg2PCu6CNC+YyTVwlxZkTkMaFlm7rgAm0oN3Bqys2wKM3LkIvM4N2V7XW1mFccDYuHHOCaV66tVVS'
    '1hbIqJDJmKzoAtQS8IqUGLtxEfqNi6BTEW93q5ofjnFB7kmFx+QNsgWyGRd1wD+50SLAKxjwOI2L0MtMpnGBAPs3LphHt0Ej'
    'ICbaqnpydrfwanH/g2PylZpWdgdn8u83uUTK6da2cRH0jQvOgiOzu+WcijBjsnsEZKukcP9DogXtDM6+sQMetXER+iGEoI0L'
    '5vke2f/EnYpw0Grp1hwB2brbErAVLUAtAS9LibEbF6HfuMDmVPPPl9TuCXinIi2iLQATzQ/d3eL+R0OL6e4MBkBXAR6ncRH6'
    'jYvAsTxvmQadVLuNC20LLiLdmnSN7nbV1t3i/sd8uPBqJV0A/HUuMXbjIvQbFy+Iwa31noB/mclogcwVuOB0a1ZS+zpgVndL'
    'oS1iMgD+ugC8JNKspBynIozB7f3Q6d5sdU/tNy6CtuC8xgWe3drQQueDu1sSLWh7MNjOAC+BxNiNi9BPSiHArFMRugUa2qmI'
    'd+PiGkF31dvd5oDPyJisBK8W080Bj9u4iDi6dXS3jBEQPSdosAXHRLtODm45xkUO+Ax3tyTanG5fStH9KgecYiUV2N1ueb87'
    'NKRTEdaeFOU4SrT7umvhMi52UWtLogWiCvBXoJVFMfZ0G3F0Wx/f+kdAzHuCfAvuDb8FAsDmMQFn44LpSSnjAnkXJt0qIEu6'
    'jwd9QAsSYzcuRvBxTt49NbkFx5oTSPGXaWwP19b/ILrWh6sCcka3RKsAj9m4iDi65d4T+O6pndfyAcYFWFFKVEAu0JIPN8i4'
    'INEWdM96UpjuZQCccrp19D+tf1JqurgTIbfgNpgbF08KnFjMV0u0QMq1cKOFmIwBX860ICXGblzEfQiB893VoDlB3KmIbwTk'
    '6W7dxgVFl0aL6V5GdBXgcRoXTb67GvtJqbsNtuBGgZb0pGxoMWCMVgFOtJLyjoCCFhyHdyrCmRMw0y2upHYKQ4qopDS0QPdR'
    'RndB0yUAPHbjotEnpdinIqFzAk8LRG1csNF23J7UdkXXeLgrOl35ah+ddaUMunekRLKV1Fx7IyDmJ6XIe2qi/7FvXMTG5Fr/'
    'o5nJjocLAdmkC2gx4DEbF9GflGKOgOLmBMS6xdDSbZ1u34sW18kYMEarAE9Auo0aAbU2JygaXN5YnrNx4Xi4mpPsRovpXqLo'
    'XlqZF4n8qkjc18Kg/xnSqYi2cW4ObptXUngEZM4J3GgVXRvaqVwinV8VifukVNDXwkJPRcgBH38EFI/Wkm41SboPz05NulMl'
    'XQU4lV8VafFDCNfDPynFaYHAbtyrmY6N0i2ma0dL0JVoTboYrQKchHERgTbua2FGFxRjXJSMX4GC0Kpc60Vre7gSJEV3forQ'
    'bTFB6db9tbCIBUfipDrEuIAtOKQztXRBelLblaLRknRptF/mEukYFxHfuIj4EILZApVHt42MC6C7m4/2Sg2UFFqmcWGiVS0Q'
    '0FWAHWgV4FSMi4ZHt/yvhfFaoNaMC6aZ7EWr0SXRanR1wMlWUpxTkegRENkCtWVcMNE60q1Jd8oZk5FuSYmkjIuGl5n2r4Vt'
    '8Pqf1y0aF8w5gTvdGnRPeGgLuhcl4JQrqZnwKyBzCsQvkuM2LgJichTakm4w2osF4MSMi4aXmRFbcOaBF/7GxbjSLX64PxB0'
    'b0/50BKAU06310O24NgjICLdxnW3gWgXvWiBrkRL0uWgvdi5ef/VsUjQuGhydPttSyMg1d2OuJLCMbkJWqC7BYATNC5GdnTr'
    '/BDCmdJoKimM1qDrT7cKrdRWTvdC56ZI07hofpn5ZPDzPvsy05FusXHBq6SapttYtAXdCyXdHPCcSNa4aHJ0S11mNjIusCc1'
    'vErKRBsUk4FuCfhI0sWAJy/dsq+AXrdlXGhzAu0KKCjdKteieSWF0Wp0zwPgZI2L6MvM6O6WaVwA3cegfF+VXDqvT/e6GGq0'
    'ceFAm9M9ArrnS4nEjYsmaHndbVPjAgN+lKmryUTrHQFFo9Xonu/cEIkbF1H3BKu27pbzjYuhGheOEVBQTL5Q05yii9GCRPrG'
    'RVunIqi1HY9xYUEbn24x3c2K7g0sMRHGRYunItSp/NCNi5CYHIAW6NrQnsslJsW4aPFURI3lR2BcDCPdKrQ2uucKzUqJSTEu'
    '2j0VURsXwzMumBsXHONCQ6sebknXRFvQVYAnw7hofeNip9qkSbGSutgMrQI8ScbFkE5FQu8JRl9JgTYrujdsMVnpi1xi4oyL'
    'YWxcKOMizXRbRzvHRPtFZ0ZKTKJxMaSNC82QSgTtVgjacwgtBjyp6bb1jQvsSY3RuNDQajH5nOvhzmgSk2tcDHXjAnuN4zIu'
    'zFfLiclK/8o0LSbduBjqxkVpJp/yT0Wi0Sq7sTnanO40SPwfVFJXhr+7qo2AeNM9f7otJ/NHDjM5HG1FV+p/NG+Af3GYJuAA'
    'AAAASUVORK5CYII=',
  ),
  'diagram.png': _b64(
    'iVBORw0KGgoAAAANSUhEUgAAAHgAAABECAIAAADFvmZTAAAAo0lEQVR42u3ZoQ0AMAwDsJ6zI3rE8I7Y/3AfVEVTgaXQEMMk'
    'Vu4ieW4R3X43YIEGDRo0aNCwQIMGDXosNI4/XdCgQYMGDRo0LNCgQYOeC43D1gEaNGjQoGGBBg0aNGifIQ5bB2jQoEGDhgUa'
    'NGjQoH2GOGwdoEGDBg0aFmjQoEGD9hnisHWABg0aNGhYoEGDBg3aZ4jD1gFaFzRo0LBAg9Ztdx90XWYW+c7n4QAAAABJRU5E'
    'rkJggg==',
  ),
  'clip.mp4': _b64(
    'AAAAIGZ0eXBpc29tAAACAGlzb21pc28yYXZjMW1wNDEAAASmbW9vdgAAAGxtdmhkAAAAAAAAAAAAAAAAAAAD6AAAC7gAAQAA'
    'AQAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
    'AAAAAgAAA9B0cmFrAAAAXHRraGQAAAADAAAAAAAAAAAAAAABAAAAAAAAC7gAAAAAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAA'
    'AAAAAAABAAAAAAAAAAAAAAAAAABAAAAAAKAAAABaAAAAAAAkZWR0cwAAABxlbHN0AAAAAAAAAAEAAAu4AAAIAAABAAAAAANI'
    'bWRpYQAAACBtZGhkAAAAAAAAAAAAAAAAAAAwAAAAlABVxAAAAAAALWhkbHIAAAAAAAAAAHZpZGUAAAAAAAAAAAAAAABWaWRl'
    'b0hhbmRsZXIAAAAC821pbmYAAAAUdm1oZAAAAAEAAAAAAAAAAAAAACRkaW5mAAAAHGRyZWYAAAAAAAAAAQAAAAx1cmwgAAAA'
    'AQAAArNzdGJsAAAAw3N0c2QAAAAAAAAAAQAAALNhdmMxAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAAAAKAAWgBIAAAASAAAAAAA'
    'AAABFUxhdmM2Mi4yOC4xMDMgbGlieDI2NAAAAAAAAAAAAAAAGP//AAAAOWF2Y0MBZAAM/+EAG2dkAAyscgRCjfkwEQAAAwAB'
    'AAADABgPFCmEYAEAB2joQ4MSyLD9+PgAAAAAEHBhc3AAAAABAAAAAQAAABRidHJ0AAAAAAAAZaUAAAAAAAAAGHN0dHMAAAAA'
    'AAAAAQAAACQAAAQAAAAAFHN0c3MAAAAAAAAAAQAAAAEAAADoY3R0cwAAAAAAAAAbAAAAAQAACAAAAAABAAAQAAAAAAIAAAQA'
    'AAAAAQAAGAAAAAABAAAIAAAAAAEAAAAAAAAAAgAABAAAAAABAAAgAAAAAAEAAAwAAAAAAgAAAAAAAAADAAAEAAAAAAEAABQA'
    'AAAAAQAACAAAAAABAAAAAAAAAAEAAAQAAAAAAQAAFAAAAAABAAAIAAAAAAEAAAAAAAAAAQAABAAAAAABAAAcAAAAAAEAAAwA'
    'AAAAAgAAAAAAAAACAAAEAAAAAAEAABwAAAAAAQAADAAAAAACAAAAAAAAAAIAAAQAAAAAHHN0c2MAAAAAAAAAAQAAAAEAAAAk'
    'AAAAAQAAAKRzdHN6AAAAAAAAAAAAAAAkAAAG9AAAAdIAAAB0AAAAiwAAAgAAAAC/AAAAigAAAG8AAAClAAACJwAAAPsAAACK'
    'AAAAuQAAAJUAAABvAAAAywAAAV8AAACqAAAAjwAAAKQAAAEgAAAAlwAAAJIAAACsAAABpAAAATUAAAC0AAAAlgAAAL8AAADB'
    'AAABbQAAATQAAAC5AAAAxQAAAMwAAAEJAAAAFHN0Y28AAAAAAAAAAQAABNYAAABidWR0YQAAAFptZXRhAAAAAAAAACFoZGxy'
    'AAAAAAAAAABtZGlyYXBwbAAAAAAAAAAAAAAAAC1pbHN0AAAAJal0b28AAAAdZGF0YQAAAAEAAAAATGF2ZjYyLjEyLjEwMwAA'
    'AAhmcmVlAAAmJm1kYXQAAAKiBgX//57cRem95tlIt5Ys2CDZI+7veDI2NCAtIGNvcmUgMTY0IC0gSC4yNjQvTVBFRy00IEFW'
    'QyBjb2RlYyAtIENvcHlsZWZ0IDIwMDMtMjAyNSAtIGh0dHA6Ly93d3cudmlkZW9sYW4ub3JnL3gyNjQuaHRtbCAtIG9wdGlv'
    'bnM6IGNhYmFjPTEgcmVmPTE2IGRlYmxvY2s9MTowOjAgYW5hbHlzZT0weDM6MHgxMzMgbWU9dW1oIHN1Ym1lPTEwIHBzeT0x'
    'IHBzeV9yZD0xLjAwOjAuMDAgbWl4ZWRfcmVmPTEgbWVfcmFuZ2U9MjQgY2hyb21hX21lPTEgdHJlbGxpcz0yIDh4OGRjdD0x'
    'IGNxbT0wIGRlYWR6b25lPTIxLDExIGZhc3RfcHNraXA9MSBjaHJvbWFfcXBfb2Zmc2V0PS0yIHRocmVhZHM9MyBsb29rYWhl'
    'YWRfdGhyZWFkcz0xIHNsaWNlZF90aHJlYWRzPTAgbnI9MCBkZWNpbWF0ZT0xIGludGVybGFjZWQ9MCBibHVyYXlfY29tcGF0'
    'PTAgY29uc3RyYWluZWRfaW50cmE9MCBiZnJhbWVzPTggYl9weXJhbWlkPTIgYl9hZGFwdD0yIGJfYmlhcz0wIGRpcmVjdD0z'
    'IHdlaWdodGI9MSBvcGVuX2dvcD0wIHdlaWdodHA9MiBrZXlpbnQ9MjUwIGtleWludF9taW49MTIgc2NlbmVjdXQ9NDAgaW50'
    'cmFfcmVmcmVzaD0wIHJjX2xvb2thaGVhZD02MCByYz1jcmYgbWJ0cmVlPTEgY3JmPTM4LjAgcWNvbXA9MC42MCBxcG1pbj0w'
    'IHFwbWF4PTY5IHFwc3RlcD00IGlwX3JhdGlvPTEuNDAgYXE9MToxLjAwAIAAAARKZYiBABf/24AkPwhiAMvxdW2jUw1Umyf3'
    'EBikIdMkPDh6QS8757d3ArixAhUEtWA+eSHzmB4WfYO4sEpdjly1HS9LM9C+S2JaLl4ize///S6MQS+N3bPEWw7TrrXDDQZy'
    'MZEE+Aua5JqNiVisfzPn5V9Uzgp0E2xk/Hvp/ejhoSGMCAkppKzR7QGewcgO/mDV3mgKRsSXL7mJHLmnEE376DQyhfTo7WSQ'
    '/f459uVo3imYCyQhIDKfjihSAsKwJIit5UN5qgLjFgl7/7imtsZ9+6AqM/C3b0SL5R3ALYwFI3dA2Imp8GQuVK6u6luOpC6t'
    'bQ4JLwvNnrt82+XRfJSs7JG0Z0eqemxPK/B/aOF7W4lnX2fX5dToQZ7v6rOzqeAlDd0rfNRV8eI1UgJVtxrQDVgPkZolX/jj'
    'GqeLs9LjXfaQk/SvpWkLPJpvEH1a/nWU178m4015v1ND2tWD6d5mxWNVAKPWNApS8atcCKHi5Bve82xGkgGDjw6w4g2F2Mt5'
    '834cTO/JQ41xj8whS7MwaSUIVdTsN3QFuWTBo640R1StDM12OvTyC72LwJ52QdZ5O+XGqWuyx+CuoFR5XT0PWxKihbC6un2c'
    '004CUeX34IdV7P8/5O99SadQKcRPhzSPRQ+Aj5xqv5DU/BjFW/l4pNdf0SFo8p+fXJ4C97BOg3EP9HB+vbzdCrV0yc48a4RL'
    'N13coW7q/49rSYSHXCBM5K0Ex7nGUUo/LdIZtSK68bON14Aye0XVudXoAQ14Q9za4s+bTWZHf2bZXfPiZy95QDbEDaNQ1uOT'
    'buUrhgCIMnMaCbwvIDg1YTVBGno+inVaIy66Gsru0YssvNtaCQkZ27PqUWhM1K+0VJew35oTEw3wZ5EtfdcgTOMIrjkyZKAp'
    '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',
  ),
};
