import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fladder/bootstrap/platform/base_app_wrapper.dart';
import 'package:fladder/util/handheld_system_bars.dart';

class MobileAppWrapper extends BaseAppWrapper {
  const MobileAppWrapper({super.key, required super.builder});

  @override
  ConsumerState<MobileAppWrapper> createState() => _MobileAppWrapperState();
}

class _MobileAppWrapperState extends BaseAppWrapperState<MobileAppWrapper> {
  Timer? _restoreBarsTimer;
  bool _keyboardWasVisible = false;

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    if (!usesAndroidSystemBars || !mounted) return;
    final keyboardVisible = WidgetsBinding.instance.platformDispatcher.views.any((view) => view.viewInsets.bottom > 0);
    if (keyboardVisible) {
      _restoreBarsTimer?.cancel();
    } else if (_keyboardWasVisible) {
      // Android may forbid changing bar visibility immediately after the IME closes.
      _restoreBarsTimer?.cancel();
      _restoreBarsTimer = Timer(const Duration(milliseconds: 1200), () {
        if (mounted) unawaited(restoreHandheldSystemBars());
      });
    }
    _keyboardWasVisible = keyboardVisible;
  }

  @override
  void dispose() {
    _restoreBarsTimer?.cancel();
    super.dispose();
  }

  @override
  Future<void> platformInit() async {
    try {
      await setHandheldSystemUiMode(SystemUiMode.edgeToEdge, overlays: []);
      SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarDividerColor: Colors.transparent,
      ));
    } catch (e) {
      if (kDebugMode) print('Mobile platform init warning: $e');
    }
  }
}
