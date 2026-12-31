import 'dart:async';
import 'dart:io';

import 'package:download_engine/download_engine.dart';
import 'package:test/test.dart';

import '../test_support/range_server.dart';

/// Whatever goes wrong inside a download, it must end up failed: one that
/// stays "connecting" can be neither cancelled nor removed.
void main() {
  late Directory dir;
  late RangeServer server;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('unexpected_');
    server = await RangeServer.start(size: 1000);
  });
  tearDown(() async {
    await server.close();
    dir.deleteSync(recursive: true);
  });

  // dart:io refuses a header value with characters outside Latin-1, with a
  // FormatException rather than an HttpException.
  DownloadRequest unsendable(String id) => DownloadRequest(
    id: id,
    url: server.url,
    saveDir: dir.path,
    referrer: 'https://example.com/фильм',
  );

  DownloadRequest good(String id) =>
      DownloadRequest(id: id, url: server.url, saveDir: dir.path);

  final engines = <String, Future<EngineApi> Function()>{
    'DownloadEngine': () async => DownloadEngine(maxConcurrentDownloads: 1),
    'IsolateEngine': () => IsolateEngine.start(maxConcurrentDownloads: 1),
  };

  test('an unexpected error after the probe fails the download', () async {
    final odd = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => odd.close(force: true));
    var requests = 0;
    odd.listen((r) {
      if (requests++ == 0) {
        r.response.add([1, 2, 3]);
      } else {
        r.response
          ..statusCode = HttpStatus.found
          ..headers.set(HttpHeaders.locationHeader, 'magnet:?xt=1');
      }
      r.response.close().ignore();
    });
    final client = HttpClient();
    addTearDown(() => client.close(force: true));
    final result = await DownloadTask(
      client: client,
      snapshot: DownloadSnapshot(
        request: DownloadRequest(
          id: 'odd',
          url: Uri.parse('http://127.0.0.1:${odd.port}/file.bin'),
          saveDir: dir.path,
        ),
      ),
    ).run().timeout(const Duration(seconds: 5));
    expect(result.status, DownloadStatus.failed);
    expect(result.error?.code, DownloadErrorCode.unknown);
  });

  test('a request that cannot be sent is a DownloadError', () async {
    final client = HttpClient();
    addTearDown(() => client.close(force: true));
    await expectLater(
      probe(unsendable('bad'), client: client),
      throwsA(isA<DownloadError>()),
    );
  });

  for (final MapEntry(key: name, value: start) in engines.entries) {
    test('$name: an unexpected error fails the download, which can then be '
        'cancelled, and the next one runs', () async {
      final engine = await start();
      final events = <EngineEvent>[];
      engine.events.listen(events.add);
      Future<void> until(bool Function() done) async {
        final clock = Stopwatch()..start();
        while (!done()) {
          if (clock.elapsed > const Duration(seconds: 5)) {
            fail('Timed out. Events: ${events.map((e) => e.toJson())}');
          }
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      }

      bool reached(String id, DownloadStatus status) => events
          .whereType<SnapshotEvent>()
          .any((e) => e.snapshot.id == id && e.snapshot.status == status);

      engine.add(unsendable('bad'));
      engine.add(good('next'));

      await until(() => reached('bad', DownloadStatus.failed));
      await until(() => reached('next', DownloadStatus.completed));
      engine.cancel('bad');
      await until(
        () => events.whereType<RemovedEvent>().any((e) => e.id == 'bad'),
      );
      await engine.dispose();
    });
  }
}
