import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FloatingBubbleService {
  FloatingBubbleService._();
  static final FloatingBubbleService instance = FloatingBubbleService._();

  static const _channel = MethodChannel('com.onewallet.app/floating_bubble');
  static const _prefKey = 'one_wallet_floating_bubble_enabled';

  bool _webBubbleRunning = false;

  Future<bool> isSavedEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_prefKey) ?? false;
  }

  Future<bool> hasOverlayPermission() async {
    if (kIsWeb) return true;
    try {
      final result = await _channel.invokeMethod<bool>('hasOverlayPermission');
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> requestOverlayPermission() async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod<void>('requestOverlayPermission');
    } on PlatformException {
      // Ignore on unsupported platforms
    } on MissingPluginException {
      // Ignore in tests/non-Android
    }
  }

  Future<bool> isRunning() async {
    if (kIsWeb) {
      final saved = await isSavedEnabled();
      _webBubbleRunning = saved;
      return _webBubbleRunning;
    }
    try {
      final result = await _channel.invokeMethod<bool>('isRunning');
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    if (kIsWeb) {
      _webBubbleRunning = enabled;
      await prefs.setBool(_prefKey, enabled);
      return enabled;
    }

    if (!enabled) {
      await prefs.setBool(_prefKey, false);
      try {
        await _channel.invokeMethod<void>('stopBubble');
      } catch (_) {}
      return false;
    }

    final permitted = await hasOverlayPermission();
    if (!permitted) {
      await requestOverlayPermission();
      return false;
    }

    try {
      final started = await _channel.invokeMethod<bool>('startBubble') ?? false;
      await prefs.setBool(_prefKey, started);
      return started;
    } catch (_) {
      await prefs.setBool(_prefKey, false);
      return false;
    }
  }

  Future<bool> consumeLaunchedFromBubbleFlag() async {
    if (kIsWeb) return false;
    try {
      final launched =
          await _channel.invokeMethod<bool>('consumeLaunchedFromBubble');
      return launched ?? false;
    } catch (_) {
      return false;
    }
  }
}
