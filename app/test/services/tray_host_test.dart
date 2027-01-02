import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haul/services/system/tray_host.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('tray_manager');
  late List<String> calls;
  late Completer<void> closed;
  late TrayManagerHost host;

  setUp(() {
    calls = [];
    closed = Completer<void>();
    host = TrayManagerHost();
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls.add(call.method);
      if (call.method == 'popUpContextMenu') await closed.future;
      return true;
    });
  });
  tearDown(
    () =>
        binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
  );

  test('either mouse button on the icon opens the menu', () async {
    closed.complete();
    host.onTrayIconMouseDown();
    await pumpEventQueue();
    host.onTrayIconRightMouseDown();
    await pumpEventQueue();
    expect(calls, ['popUpContextMenu', 'popUpContextMenu']);
  });

  test('an open menu is left alone, then catches up', () async {
    host.onTrayIconMouseDown();
    await pumpEventQueue();
    await host.update(entries: const [TrayEntry('a', 'First')]);
    await host.update(entries: const [TrayEntry('a', 'Second')]);
    expect(calls, ['popUpContextMenu']);

    closed.complete();
    await pumpEventQueue();
    expect(calls.where((c) => c == 'setContextMenu'), hasLength(1));
  });
}
