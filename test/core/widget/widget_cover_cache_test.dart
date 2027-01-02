import 'dart:io';

import 'package:bambuddy_mobile/core/api/media_auth.dart';
import 'package:bambuddy_mobile/core/widget/widget_cover_cache.dart';
import 'package:bambuddy_mobile/core/widget/widget_publisher.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers every request with its number, so each fetch is another picture.
class _Counting implements HttpClientAdapter {
  int asked = 0;
  void Function()? onAsked;

  @override
  Future<ResponseBody> fetch(_, _, _) async {
    onAsked?.call();
    return ResponseBody.fromBytes(Uint8List.fromList([++asked]), 200);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const paths = MethodChannel('plugins.flutter.io/path_provider');
  late Directory dir;
  late _Counting server;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('widget_cover');
    server = _Counting();
    WidgetCoverCache.resetAll();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(paths, (_) async => dir.path);
  });
  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(paths, null);
    await dir.delete(recursive: true);
  });

  Future<String?> fetch() => WidgetCoverCache.fetch(
    serverId: 'srv',
    printerId: 1,
    baseUrl: 'http://a',
    coverPath: '/cover',
    dio: Dio()..httpClientAdapter = server,
    auth: ({bool forceRefresh = false}) async => const MediaAuth(),
  );

  test('one address is fetched once', () async {
    final path = await fetch();
    expect(await fetch(), path);
    expect(server.asked, 1);
    expect(File(path!).readAsBytesSync(), [1]);
  });

  test('back in the app, the cover is fetched anew', () async {
    final path = await fetch();
    WidgetPublisher.forget();
    await fetch();
    expect(File(path!).readAsBytesSync(), [2]);
  });

  test('one still loading then is dropped', () async {
    final file = File('${dir.path}/widget_cover_srv_1.jpg')
      ..writeAsBytesSync([9]);
    server.onAsked = WidgetPublisher.forget;
    expect(await fetch(), isNull);
    expect(file.readAsBytesSync(), [9], reason: "the other isolate's stays");
    server.onAsked = null;
    await fetch();
    expect(server.asked, 2);
  });

  test('one that cannot be put in place leaves nothing behind', () async {
    final blocker = Directory('${dir.path}/widget_cover_srv_1.jpg/x');
    await blocker.create(recursive: true);
    expect(await fetch(), isNull);
    expect(dir.listSync(), hasLength(1));
  });
}
