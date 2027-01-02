import 'dart:io';
import 'dart:ui' as ui;

import 'package:bambuddy_mobile/core/api/media_auth.dart';
import 'package:bambuddy_mobile/core/notifications/finish_photo_image.dart';
import 'package:bambuddy_mobile/core/notifications/notification_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// PNG 64×32 — large enough to be shrunk, and does not affect other fixtures
/// because no one else reads it.
final _png = File('test/fixtures/finish_photo.png').readAsBytesSync();

Future<ui.Image> _decode(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  return (await codec.getNextFrame()).image;
}

class _Serving implements HttpClientAdapter {
  _Serving(this._bytes);

  final Uint8List _bytes;

  @override
  Future<ResponseBody> fetch(_, _, _) async =>
      ResponseBody.fromBytes(_bytes, 200);

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('photo wider than target is scaled maintaining aspect ratio', () async {
    final scaled = await FinishPhotoImage.scaled(_png, 32);

    final image = await _decode(scaled);
    expect(image.width, 32);
    expect(image.height, 16, reason: '64×32 → 32×16');
  });

  // An alert is posted again later, with its outcome buttons, from the file its
  // photo was written to.
  test("another printer's photo does not replace the first one's", () async {
    const paths = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final dir = await Directory.systemTemp.createTemp('finish_photo');
    messenger.setMockMethodCallHandler(paths, (_) async => dir.path);
    addTearDown(() async {
      messenger.setMockMethodCallHandler(paths, null);
      await dir.delete(recursive: true);
    });
    final other = await FinishPhotoImage.scaled(_png, 16);
    Future<AlertPicture?> store(int printerId, Uint8List bytes) =>
        FinishPhotoImage.store(
          serverId: 'srv',
          baseUrl: 'http://a',
          printerId: printerId,
          archiveId: printerId,
          filename: 'finish_1.png',
          dio: Dio()..httpClientAdapter = _Serving(bytes),
          auth: ({bool forceRefresh = false}) async => const MediaAuth(),
        );

    final first = (await store(1, _png))!;
    final second = (await store(2, other))!;

    expect(File(first.photoPath).readAsBytesSync(), _png);
    expect(File(second.photoPath).readAsBytesSync(), other);
    expect(first.thumbnailPath, isNot(second.thumbnailPath));
  });

  test('photo narrower than target returns without recoding', () async {
    final scaled = await FinishPhotoImage.scaled(_png, 1024);

    expect(identical(scaled, _png), isTrue);
  });

  test('thumbnail target is smaller than full frame target', () {
    // Two different sizes only make sense if they actually differ: thumbnail
    // travels in notification alongside full frame, both across the bridge to
    // the watch.
    expect(
      FinishPhotoImage.thumbnailWidth,
      lessThan(FinishPhotoImage.photoWidth),
    );
  });
}
