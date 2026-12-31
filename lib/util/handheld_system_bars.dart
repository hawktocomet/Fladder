import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const handheldSystemBarsChannel = MethodChannel('fladder_lite/system_bars');

bool get usesAndroidSystemBars => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// Android 16+ enforces edge-to-edge, so Flutter's other SystemUiModes may
/// be ignored. Manage actual bar visibility through the native insets API.
/// Keep the status bar hidden even when the app's media controls are visible.
Future<void> setHandheldSystemUiMode(SystemUiMode mode, {List<SystemUiOverlay>? overlays}) async {
  if (usesAndroidSystemBars) {
    final hideNavigation = switch (mode) {
      SystemUiMode.immersive || SystemUiMode.immersiveSticky || SystemUiMode.leanBack => true,
      SystemUiMode.manual => !(overlays?.contains(SystemUiOverlay.bottom) ?? false),
      SystemUiMode.edgeToEdge => false,
    };
    try {
      await handheldSystemBarsChannel.invokeMethod<void>('setNavigationHidden', hideNavigation);
    } on MissingPluginException {
      // Non-native test hosts and alternate embedders retain Flutter's policy.
      await SystemChrome.setEnabledSystemUIMode(mode, overlays: overlays);
    }
  } else {
    await SystemChrome.setEnabledSystemUIMode(mode, overlays: overlays);
  }
}

/// Reapply the most recent mode after Android's keyboard temporarily reveals
/// system bars. Does not change the current screen's navigation-bar policy.
Future<void> restoreHandheldSystemBars() async {
  if (usesAndroidSystemBars) {
    try {
      await handheldSystemBarsChannel.invokeMethod<void>('restore');
    } on MissingPluginException {
      // No Android window is attached in this embedding.
    }
  }
}
