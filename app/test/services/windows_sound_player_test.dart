import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:haul/services/system/windows_sound_player.dart';
import 'package:path/path.dart' as path;

void main() {
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('windows_sounds_');
    for (final n in ['Pop', 'Glass', 'Hero']) {
      File('${dir.path}/$n.wav').writeAsBytesSync([0]);
    }
    File('${dir.path}/readme.txt').writeAsStringSync('x');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('lists the wav sounds by name, sorted', () async {
    final p = WindowsSoundPlayer(directory: dir.path, play: (_) async {});
    expect(await p.names(), ['Glass', 'Hero', 'Pop']);
  });

  test('without a folder it uses the sounds in the system folder', () {
    final p = WindowsSoundPlayer();
    final root = Platform.environment['SystemRoot'];
    expect(
      p.directory,
      path.join(
        root == null || root.isEmpty ? r'C:\Windows' : root,
        'Media',
      ),
    );
  });
}
