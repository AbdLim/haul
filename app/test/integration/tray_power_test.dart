import 'dart:async';
import 'dart:io';

import 'package:download_engine/download_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haul/app/integration/power_coordinator.dart';
import 'package:haul/app/integration/tray_coordinator.dart';
import 'package:haul/data/setting_keys.dart';
import 'package:haul/data/settings_repository.dart';
import 'package:haul/services/system/login_item.dart';
import 'package:haul/services/system/sleep_blocker.dart';
import 'package:haul/services/system/tray_host.dart';

import 'integration_support.dart';

void main() {
  group('menu bar menu', () {
    late StubThroughput throughput;
    late StubDownloads downloads;
    late StubLive live;
    late FakeTrayHost host;
    late SettingsRepository settings;
    late TrayCoordinator tray;
    final log = <String>[];

    setUp(() async {
      log.clear();
      throughput = StubThroughput();
      downloads = StubDownloads();
      live = StubLive();
      host = FakeTrayHost();
      settings = await memorySettings();
      tray = TrayCoordinator(
        host: host,
        throughput: throughput,
        downloads: downloads,
        live: live,
        settings: settings,
        onShow: () => log.add('show'),
        onShowDownload: (id) => log.add('download $id'),
        onShowFailed: () => log.add('failed'),
        onReveal: (path) => log.add('reveal $path'),
        onSettings: () => log.add('settings'),
        onAdd: () => log.add('add'),
        onPauseAll: () => log.add('pause'),
        onResumeAll: () => log.add('resume'),
        onQuit: () => log.add('quit'),
      );
    });
    tearDown(() => tray.dispose());

    TrayEntry entry(String id) => host.entries.firstWhere((e) => e.id == id);
    bool has(String id) => host.entries.any((e) => e.id == id);

    test('the icon is put in the menu bar with an idle menu', () {
      expect(host.shown, isTrue);
      expect(entry(TrayIds.summary).label, 'Nothing downloading');
      expect(entry(TrayIds.pauseAll).enabled, isFalse);
      expect(entry(TrayIds.resumeAll).enabled, isFalse);
      expect(has(TrayIds.more), isFalse);
      expect(has(TrayIds.failed), isFalse);
      expect(has(TrayIds.reveal), isFalse);
    });

    test('it names what is running, with progress and time left', () async {
      downloads.set({
        'a': DownloadStatus.downloading,
        'b': DownloadStatus.probing,
      });
      live.set('a', done: 34, total: 100, eta: const Duration(seconds: 49));
      throughput.set(
        active: 2,
        speed: 3 * 1024 * 1024,
        eta: const Duration(seconds: 50),
      );
      await flush();
      expect(
        entry(TrayIds.summary).label,
        '2 downloading, 3.00 MB/s, 50s left',
      );
      expect(entry(TrayIds.download('a')).label, 'a.zip   34%, 49s left');
      expect(entry(TrayIds.download('b')).label, 'b.zip   Connecting…');
      expect(entry(TrayIds.pauseAll).enabled, isTrue);
    });

    test('a size nobody knows shows what has arrived instead', () async {
      downloads.set({'a': DownloadStatus.downloading});
      live.set('a', done: 2048);
      throughput.set(active: 1);
      await flush();
      expect(entry(TrayIds.download('a')).label, 'a.zip   2.00 KB');
    });

    test('only five are named; the rest and the queue are counted', () async {
      downloads.set({
        for (var i = 0; i < 7; i++) 'd$i': DownloadStatus.downloading,
        'q': DownloadStatus.queued,
      });
      throughput.set(active: 7);
      await flush();
      expect(has(TrayIds.download('d4')), isTrue);
      expect(has(TrayIds.download('d5')), isFalse);
      expect(entry(TrayIds.more).label, '3 more');
    });

    test('a long name is cut in the middle and keeps its type', () async {
      final name = 'x' * 80;
      downloads.set({name: DownloadStatus.probing});
      throughput.set(active: 1);
      await flush();
      final label = entry(TrayIds.download(name)).label;
      expect(label, contains('…'));
      expect(label, contains('.zip   Connecting'));
      expect(label.length, lessThan(60));
    });

    test('failed and paused downloads can be acted on', () async {
      downloads.set({
        'f': DownloadStatus.failed,
        'r': DownloadStatus.needsRefresh,
      });
      throughput.set(active: 0, speed: 1);
      await flush();
      expect(entry(TrayIds.failed).label, '2 need attention');
      expect(entry(TrayIds.resumeAll).enabled, isTrue);

      // An expired link needs a new one: resuming cannot help it.
      downloads.set({'r': DownloadStatus.needsRefresh});
      throughput.set(active: 0);
      await flush();
      expect(entry(TrayIds.failed).label, '1 needs attention');
      expect(entry(TrayIds.resumeAll).enabled, isFalse);
    });

    test('the newest finished file can be shown', () async {
      downloads.setFinished({
        'old': DateTime(2027),
        'new': DateTime(2027, 1, 2),
        'older': DateTime(2026),
      });
      throughput.set(active: 0, speed: 1);
      await flush();
      expect(entry(TrayIds.reveal).label, startsWith('Show new.zip in '));
      host.choose(TrayIds.reveal);
      await flush();
      expect(log, ['reveal /d/new.zip']);
    });

    test('an unchanged menu is not rewritten', () async {
      throughput.set(active: 1, speed: 1024);
      await flush();
      final before = host.updates;
      throughput.set(active: 1, speed: 1024);
      await flush();
      expect(host.updates, before);
    });

    test('every entry does its job', () async {
      for (final id in [
        TrayIds.show,
        TrayIds.add,
        TrayIds.pauseAll,
        TrayIds.resumeAll,
        TrayIds.settings,
        TrayIds.failed,
        TrayIds.download('a'),
        TrayIds.quit,
      ]) {
        host.choose(id);
      }
      await flush();
      expect(log, [
        'show',
        'add',
        'pause',
        'resume',
        'settings',
        'failed',
        'download a',
        'quit',
      ]);
    });

    test('the speed beside the icon follows its setting', () async {
      throughput.set(active: 1, speed: 2048);
      await flush();
      expect(host.title, '2.00 KB/s');
      await settings.set(Keys.showSpeedInMenuBar, false);
      await flush();
      expect(host.title, isNull);
      await settings.set(Keys.showSpeedInMenuBar, true);
      await flush();
      expect(host.title, '2.00 KB/s');
      throughput.set(active: 0);
      await flush();
      expect(host.title, isNull);
    });
  });

  group('power', () {
    late StubThroughput throughput;
    late FakeSleepBlocker sleep;
    late FakeLoginItem login;

    late SettingsRepository settings;
    Future<PowerCoordinator> start() async {
      settings = await memorySettings();
      return PowerCoordinator(
        throughput: throughput,
        settings: settings,
        sleep: sleep,
        loginItem: login,
      );
    }

    setUp(() {
      throughput = StubThroughput();
      sleep = FakeSleepBlocker();
      login = FakeLoginItem();
    });

    test('the Mac is held awake only while something runs', () async {
      final p = await start();
      expect(sleep.holding, isFalse);
      throughput.set(active: 1);
      await flush();
      expect(sleep.holding, isTrue);
      throughput.set(active: 3);
      await flush();
      expect(sleep.holds, 1);
      throughput.set(active: 0);
      await flush();
      expect(sleep.holding, isFalse);
      await p.dispose();
    });

    test('with the setting off it is never held', () async {
      final p = await start();
      await settings.set(Keys.keepAwake, false);
      throughput.set(active: 1);
      await flush();
      expect(sleep.holding, isFalse);
      await settings.set(Keys.keepAwake, true);
      await flush();
      expect(sleep.holding, isTrue);
      await settings.set(Keys.keepAwake, false);
      await flush();
      expect(sleep.holding, isFalse);
      await p.dispose();
    });

    test('quitting lets go', () async {
      final p = await start();
      throughput.set(active: 1);
      await flush();
      await p.dispose();
      expect(sleep.holding, isFalse);
    });

    test('the login item follows "Open at login"', () async {
      final p = await start();
      await flush();
      expect(login.enabled, isFalse);
      await settings.set(Keys.launchAtLogin, true);
      await flush();
      expect(login.enabled, isTrue);
      await settings.set(Keys.launchAtLogin, false);
      await flush();
      expect(login.enabled, isFalse);
      await p.dispose();
    });
  });

  group('caffeinate', () {
    test('it waits on our own process and stops when told', () async {
      final started = <List<String>>[];
      final fake = _FakeProcess();
      final blocker = CaffeinateSleepBlocker(
        processId: 4242,
        start: (exe, args) async {
          started.add([exe, ...args]);
          return fake;
        },
      );
      await blocker.hold();
      await blocker.hold();
      expect(started, [
        ['caffeinate', '-i', '-w', '4242'],
      ]);
      expect(blocker.holding, isTrue);
      await blocker.release();
      expect(fake.killed, isTrue);
      expect(blocker.holding, isFalse);
    });

    test('a missing caffeinate does not crash', () async {
      final blocker = CaffeinateSleepBlocker(
        start: (_, _) => throw const ProcessException('caffeinate', []),
      );
      await blocker.hold();
      expect(blocker.holding, isFalse);
    });
  });
}

class _FakeProcess implements Process {
  bool killed = false;
  final _exit = Completer<int>();

  @override
  Future<int> get exitCode => _exit.future;

  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    killed = true;
    if (!_exit.isCompleted) _exit.complete(0);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
