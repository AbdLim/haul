import 'dart:async';

import 'package:download_engine/download_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/downloads_dao.dart';
import '../../data/setting_keys.dart';
import '../../data/settings_repository.dart';
import '../../features/downloads/row_text.dart';
import '../../services/system/tray_host.dart';
import '../cubits/downloads_cubit.dart';
import '../cubits/shell_cubit.dart';
import '../cubits/throughput_cubit.dart';
import '../format.dart';
import '../platform_names.dart';

/// Ids of the menu bar menu's entries.
abstract final class TrayIds {
  static const summary = 'summary';
  static const more = 'more';
  static const failed = 'failed';
  static const reveal = 'reveal';
  static const show = 'show';
  static const add = 'add';
  static const pauseAll = 'pauseAll';
  static const resumeAll = 'resumeAll';
  static const settings = 'settings';
  static const quit = 'quit';

  static const _download = 'download:';
  static String download(String id) => '$_download$id';
  static String? downloadId(String entry) =>
      entry.startsWith(_download) ? entry.substring(_download.length) : null;
}

/// How many running downloads the menu names before it only counts them.
const _maxNamed = 5;

/// What the menu says: what is running, what needs a look, and the actions.
List<TrayEntry> buildTrayEntries({
  required List<StoredDownload> downloads,
  required Map<String, ProgressEvent> live,
  required ThroughputState throughput,
}) {
  final running = [
    for (final d in downloads)
      if (d.snapshot.status.isActive) d,
  ];
  int count(bool Function(DownloadStatus) test) =>
      downloads.where((d) => test(d.snapshot.status)).length;
  final waiting =
      count((s) => s == DownloadStatus.queued) +
      (running.length - _maxNamed).clamp(0, running.length);
  final failed = count(StatusFilter.failed.matches);
  final last = lastFinished(downloads);
  final eta = throughput.eta;

  return [
    TrayEntry(
      TrayIds.summary,
      running.isEmpty
          ? 'Nothing downloading'
          : [
              '${running.length} downloading',
              formatSpeed(throughput.speed),
              if (eta != null) '${formatEta(eta)} left',
            ].join(', '),
      enabled: false,
    ),
    for (final d in running.take(_maxNamed))
      TrayEntry(
        TrayIds.download(d.id),
        '${_shortName(rowTitle(d.snapshot))}   '
        '${_progress(d.snapshot, live[d.id])}',
      ),
    if (waiting > 0) TrayEntry(TrayIds.more, '$waiting more', enabled: false),
    if (failed > 0)
      TrayEntry(
        TrayIds.failed,
        failed == 1 ? '1 needs attention' : '$failed need attention',
      ),
    const TrayEntry.separator(),
    if (last != null) ...[
      TrayEntry(
        TrayIds.reveal,
        'Show ${_shortName(rowTitle(last.snapshot))} in '
        '${PlatformNames.fileManager}',
      ),
      const TrayEntry.separator(),
    ],
    const TrayEntry(TrayIds.add, 'Add download…'),
    TrayEntry(
      TrayIds.pauseAll,
      'Pause all',
      enabled: count((s) => s.isUnderway) > 0,
    ),
    TrayEntry(
      TrayIds.resumeAll,
      'Resume all',
      enabled:
          count((s) => s.canResume && s != DownloadStatus.needsRefresh) > 0,
    ),
    const TrayEntry.separator(),
    const TrayEntry(TrayIds.show, 'Show Haul'),
    const TrayEntry(TrayIds.settings, 'Settings…'),
    const TrayEntry(TrayIds.quit, 'Quit Haul'),
  ];
}

/// The download that finished most recently and still knows its file.
StoredDownload? lastFinished(List<StoredDownload> downloads) {
  StoredDownload? last;
  for (final d in downloads) {
    if (d.completedAt == null || d.snapshot.finalPath == null) continue;
    if (d.snapshot.status != DownloadStatus.completed) continue;
    if (last == null || d.completedAt!.isAfter(last.completedAt!)) last = d;
  }
  return last;
}

String _progress(DownloadSnapshot s, ProgressEvent? live) {
  if (s.status == DownloadStatus.probing) return 'Connecting…';
  final share = rowProgress(s, live);
  final eta = live?.eta;
  return [
    share == null
        ? formatBytes(live?.downloadedBytes ?? s.downloadedBytes)
        : '${(share * 100).floor()}%',
    if (eta != null) '${formatEta(eta)} left',
  ].join(', ');
}

/// Cut in the middle, so the start and the file type both stay.
String _shortName(String name) => name.length <= 40
    ? name
    : '${name.substring(0, 27)}…${name.substring(name.length - 12)}';

/// Keeps the menu bar icon's menu current and acts on its choices. The
/// throughput cubit ticks once a second, which is also the most the menu is
/// ever rewritten; an unchanged menu is not rewritten at all.
class TrayCoordinator {
  TrayCoordinator({
    required this.host,
    required StateStreamable<ThroughputState> throughput,
    required StateStreamable<DownloadsState> downloads,
    required StateStreamable<Map<String, ProgressEvent>> live,
    required SettingsRepository settings,
    required this.onShow,
    required this.onShowDownload,
    required this.onShowFailed,
    required this.onReveal,
    required this.onSettings,
    required this.onAdd,
    required this.onPauseAll,
    required this.onResumeAll,
    required this.onQuit,
  }) : _throughput = throughput,
       _downloads = downloads,
       _live = live,
       _settings = settings {
    unawaited(host.show());
    _refresh();
    _subs.add(_throughput.stream.listen((_) => _refresh()));
    _subs.add(
      _settings
          .watch(Keys.showSpeedInMenuBar)
          .skip(1)
          .listen((_) => _refresh()),
    );
    _subs.add(host.selections.listen(_choose));
  }

  final TrayHost host;
  final StateStreamable<ThroughputState> _throughput;
  final StateStreamable<DownloadsState> _downloads;
  final StateStreamable<Map<String, ProgressEvent>> _live;
  final SettingsRepository _settings;
  final VoidCallback onShow;
  final ValueChanged<String> onShowDownload;
  final VoidCallback onShowFailed;

  /// Shows the file at this path in the Finder.
  final ValueChanged<String> onReveal;
  final VoidCallback onSettings;
  final VoidCallback onAdd;
  final VoidCallback onPauseAll;
  final VoidCallback onResumeAll;
  final VoidCallback onQuit;
  final _subs = <StreamSubscription<Object?>>[];

  List<TrayEntry>? _lastEntries;
  String? _lastTitle;

  void _refresh() {
    final s = _throughput.state;
    final entries = buildTrayEntries(
      downloads: _downloads.state.downloads,
      live: _live.state,
      throughput: s,
    );
    final title = _settings.get(Keys.showSpeedInMenuBar) && s.activeCount > 0
        ? formatSpeed(s.speed)
        : null;
    if (listEquals(entries, _lastEntries) && title == _lastTitle) return;
    _lastEntries = entries;
    _lastTitle = title;
    unawaited(host.update(entries: entries, title: title));
  }

  void _choose(String id) {
    final download = TrayIds.downloadId(id);
    if (download != null) return onShowDownload(download);
    switch (id) {
      case TrayIds.failed:
        onShowFailed();
      case TrayIds.reveal:
        final path = lastFinished(_downloads.state.downloads)
            ?.snapshot
            .finalPath;
        if (path != null) onReveal(path);
      case TrayIds.settings:
        onSettings();
      case TrayIds.show:
        onShow();
      case TrayIds.add:
        onAdd();
      case TrayIds.pauseAll:
        onPauseAll();
      case TrayIds.resumeAll:
        onResumeAll();
      case TrayIds.quit:
        onQuit();
    }
  }

  Future<void> dispose() async {
    for (final s in _subs) {
      await s.cancel();
    }
    await host.dispose();
  }
}
