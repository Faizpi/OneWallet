import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/use_cases/notification_transaction_parser.dart';

typedef NotificationReceivedCallback =
    void Function(IncomingBankNotification notification);

class NotificationCaptureService {
  NotificationCaptureService._();
  static final NotificationCaptureService instance =
      NotificationCaptureService._();

  static const _channel = MethodChannel(
    'com.onewallet.app/notification_capture',
  );
  static const _enabledPrefKey = 'one_wallet_auto_notif_capture_enabled';

  NotificationReceivedCallback? _onReceived;
  bool _handlerRegistered = false;

  bool get isAndroidSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  void attachListener(NotificationReceivedCallback callback) {
    _onReceived = callback;
    if (!isAndroidSupported || _handlerRegistered) return;
    _handlerRegistered = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onNotificationPosted') {
        final raw = call.arguments;
        if (raw is Map<Object?, Object?>) {
          final parsed = IncomingBankNotification.fromMap(raw);
          _onReceived?.call(parsed);
        }
      }
    });
  }

  Future<bool> isSavedEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_enabledPrefKey) ?? false;
  }

  Future<bool> hasPermission() async {
    if (!isAndroidSupported) return false;
    try {
      final result = await _channel.invokeMethod<bool>('hasPermission');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openPermissionSettings() async {
    if (!isAndroidSupported) return;
    try {
      await _channel.invokeMethod<void>('openSettings');
    } catch (_) {}
  }

  Future<bool> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledPrefKey, enabled);

    if (!isAndroidSupported) {
      return enabled;
    }

    try {
      await _channel.invokeMethod<bool>('setEnabled', {'enabled': enabled});
      if (enabled) {
        final granted = await hasPermission();
        return granted;
      }
      return false;
    } catch (_) {
      return enabled;
    }
  }

  Future<List<IncomingBankNotification>> consumePending() async {
    if (!isAndroidSupported) return const [];
    try {
      final rawList = await _channel.invokeMethod<List<Object?>>(
        'consumePending',
      );
      if (rawList == null) return const [];
      return rawList
          .whereType<Map<Object?, Object?>>()
          .map(IncomingBankNotification.fromMap)
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
