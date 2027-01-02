import 'dart:io';

import 'package:download_engine/download_engine.dart';
import 'package:test/test.dart';

import '../test_support/range_server.dart';

const mib = 1024 * 1024;

void main() {
  test('a download with every connection busy does not keep another from the '
      'same site waiting', () async {
    final dir = Directory.systemTemp.createTempSync('same_host_');
    final server = await RangeServer.start(
      size: 64 * mib,
      throttleBytesPerSec: 200 * 1024,
    );
    final engine = DownloadEngine();
    addTearDown(() async {
      await engine.dispose();
      await server.close();
      dir.deleteSync(recursive: true);
    });

    Future<void> downloading(String id) => engine.events
        .firstWhere(
          (e) =>
              e is SnapshotEvent &&
              e.snapshot.id == id &&
              e.snapshot.status == DownloadStatus.downloading,
        )
        .timeout(const Duration(seconds: 5));
    DownloadRequest req(String id) => DownloadRequest(
      id: id,
      url: server.url,
      saveDir: '${dir.path}/$id',
      maxConnections: 16,
    );

    final first = downloading('first');
    engine.add(req('first'));
    await first;
    // Let it open all sixteen.
    while (server.activeNow < 16) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    final second = downloading('second');
    engine.add(req('second'));
    await second;
  });
}
