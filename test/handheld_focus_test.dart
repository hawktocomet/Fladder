import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fladder/models/settings/video_player_settings.dart';
import 'package:fladder/util/adaptive_layout/adaptive_layout.dart';
import 'package:fladder/util/focus_provider.dart';
import 'package:fladder/util/input_detector.dart';

Widget harness(Widget child) => ProviderScope(
  child: MaterialApp(
    home: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  test('Android always uses the native player while desktop retains MPV', () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(PlayerOptions.platformDefaults, PlayerOptions.nativePlayer);
    expect(VideoPlayerSettingsModel().wantedPlayer, PlayerOptions.nativePlayer);
    // The simplified handheld settings no longer expose player selection.
    expect(VideoPlayerSettingsModel(playerOptions: PlayerOptions.libMPV).wantedPlayer, PlayerOptions.nativePlayer);
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(PlayerOptions.platformDefaults, PlayerOptions.libMPV);
    expect(VideoPlayerSettingsModel(playerOptions: PlayerOptions.libMPV).wantedPlayer, PlayerOptions.libMPV);
  });

  testWidgets('a long A hold still activates once when there is no long action', (tester) async {
    var taps = 0;
    await tester.pumpWidget(harness(FocusButton(autoFocus: true, onTap: () => taps++, child: const Text('Select'))));
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.gameButtonA);
    await tester.pump(const Duration(milliseconds: 650));
    expect(taps, 0);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.gameButtonA);
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('a long A hold opens options without activating the item', (tester) async {
    var taps = 0;
    var options = 0;
    await tester.pumpWidget(
      harness(
        FocusButton(autoFocus: true, onTap: () => taps++, onLongPress: () => options++, child: const Text('Select')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.select);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(options, 1);
    expect(taps, 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    expect(taps, 1);
  });

  testWidgets('Y opens the selected item options once', (tester) async {
    var options = 0;
    await tester.pumpWidget(
      harness(
        FocusButton(autoFocus: true, onTap: () {}, onSecondaryTapDown: (_) => options++, child: const Text('Options')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.gameButtonY);
    expect(options, 1);
  });

  testWidgets('first touch remains usable after a controller input', (tester) async {
    var taps = 0;
    InputDevice? input;
    await tester.pumpWidget(
      harness(
        InputDetector(
          isDesktop: false,
          htpcMode: false,
          child: (device) {
            input = device;
            return TextButton(onPressed: () => taps++, child: const Text('Touch'));
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.gameButtonA);
    await tester.pumpAndSettle();
    expect(input, InputDevice.dPad);
    await tester.tap(find.text('Touch'));
    await tester.pumpAndSettle();
    expect(input, InputDevice.touch);
    expect(taps, 1);
  });
}
