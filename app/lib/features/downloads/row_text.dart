import 'package:download_engine/download_engine.dart';

import '../../app/error_text.dart';
import '../../app/format.dart';

/// The second line of a row: sizes and time left while it runs, and the state
/// in words otherwise. The speed is shown on its own, see [rowSpeed].
String rowSubtitle(DownloadSnapshot s, ProgressEvent? live) {
  final total = s.totalBytes ?? live?.totalBytes;
  final done = s.status == DownloadStatus.downloading && live != null
      ? live.downloadedBytes
      : s.downloadedBytes;
  String sizes() => total == null
      ? formatBytes(done)
      : '${formatBytes(done)} of ${formatBytes(total)}';

  switch (s.status) {
    case DownloadStatus.queued:
      return 'Waiting in the queue';
    case DownloadStatus.probing:
      return 'Connecting…';
    case DownloadStatus.downloading:
      final eta = live?.eta;
      return eta == null ? sizes() : '${sizes()}, ${formatEta(eta)} left';
    case DownloadStatus.paused:
      return s.resumable || done == 0
          ? 'Paused, ${sizes()}'
          : 'Paused, will start over when resumed';
    case DownloadStatus.completed:
      return total == null ? 'Completed' : formatBytes(total);
    case DownloadStatus.failed:
      return plainError(s.error);
    case DownloadStatus.needsRefresh:
      return 'The link has expired. Add a new one to carry on.';
  }
}

/// The speed of a running download, or null when there is none to show.
String? rowSpeed(DownloadSnapshot s, ProgressEvent? live) {
  final speed = live?.bytesPerSecond ?? 0;
  return s.status == DownloadStatus.downloading && speed > 0
      ? formatSpeed(speed)
      : null;
}

/// How far along a download is, 0 to 1, or null when the size is unknown.
double? rowProgress(DownloadSnapshot s, ProgressEvent? live) {
  if (s.status == DownloadStatus.completed) return 1;
  final total = s.totalBytes ?? live?.totalBytes;
  if (total == null || total <= 0) return null;
  final done = s.status == DownloadStatus.downloading && live != null
      ? live.downloadedBytes
      : s.downloadedBytes;
  return (done / total).clamp(0.0, 1.0);
}

/// Whether there is progress to draw: not while waiting, and not once done.
bool showsBar(DownloadSnapshot s) => switch (s.status) {
  DownloadStatus.probing || DownloadStatus.downloading => true,
  DownloadStatus.queued || DownloadStatus.completed => false,
  DownloadStatus.paused ||
  DownloadStatus.failed ||
  DownloadStatus.needsRefresh => s.totalBytes != null && s.downloadedBytes > 0,
};

/// A name to show before the server has told us one: the end of the link.
String rowTitle(DownloadSnapshot s) {
  final name = s.fileName ?? s.request.fileName;
  if (name != null && name.isNotEmpty) return name;
  final segments = s.request.url.pathSegments.where((p) => p.isNotEmpty);
  return segments.isEmpty ? s.request.url.host : segments.last;
}
