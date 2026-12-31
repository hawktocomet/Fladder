import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fladder/util/handheld_system_bars.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    calls.clear();
    messenger.setMockMethodCallHandler(handheldSystemBarsChannel, (call) async {
      calls.add(call);
      return null;
    });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(handheldSystemBarsChannel, null);
  });

  test('Android normal browsing and visible media controls keep navigation available', () async {
    await setHandheldSystemUiMode(SystemUiMode.edgeToEdge, overlays: []);
    await setHandheldSystemUiMode(SystemUiMode.manual, overlays: [SystemUiOverlay.bottom]);
    expect(calls.map((call) => call.method), ['setNavigationHidden', 'setNavigationHidden']);
    expect(calls.map((call) => call.arguments), [false, false]);
  });

  test('immersive media hides bottom navigation and exiting restores it', () async {
    await setHandheldSystemUiMode(SystemUiMode.immersiveSticky);
    await setHandheldSystemUiMode(SystemUiMode.leanBack);
    await setHandheldSystemUiMode(SystemUiMode.edgeToEdge);
    expect(calls.map((call) => call.arguments), [true, true, false]);
  });

  test('restoring after keyboard closure preserves last requested navigation policy', () async {
    await setHandheldSystemUiMode(SystemUiMode.immersiveSticky);
    await restoreHandheldSystemBars();
    expect(calls.first.arguments, true);
    expect(calls.last.method, 'restore');
    expect(calls.last.arguments, isNull);
  });

  test('non-Android platform does not invoke the Android native channel', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await restoreHandheldSystemBars();
    expect(calls, isEmpty);
  });
}
