import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SecurityService {
  SecurityService({
    FlutterSecureStorage? secureStorage,
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const _pinHashKey = 'one_wallet_pin_hash_v1';
  static const _pinEnabledPrefKey = 'one_wallet_pin_enabled_v1';
  static const _salt = 'OneWallet::OneUI::LocalPin::v1';

  final FlutterSecureStorage _secureStorage;

  Future<bool> isPinEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_pinEnabledPrefKey) ?? false;
    if (!enabled) return false;
    final storedHash = await _readHash(prefs);
    return storedHash != null && storedHash.isNotEmpty;
  }

  Future<void> setPin(String pin) async {
    final hash = _hashPin(pin);
    final prefs = await SharedPreferences.getInstance();
    if (kIsWeb) {
      await prefs.setString(_pinHashKey, hash);
    } else {
      await _secureStorage.write(key: _pinHashKey, value: hash);
    }
    await prefs.setBool(_pinEnabledPrefKey, true);
  }

  Future<bool> verifyPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final storedHash = await _readHash(prefs);
    if (storedHash == null || storedHash.isEmpty) return false;
    return storedHash == _hashPin(pin);
  }

  Future<void> disablePin() async {
    final prefs = await SharedPreferences.getInstance();
    if (kIsWeb) {
      await prefs.remove(_pinHashKey);
    } else {
      await _secureStorage.delete(key: _pinHashKey);
    }
    await prefs.setBool(_pinEnabledPrefKey, false);
  }

  Future<String?> _readHash(SharedPreferences prefs) async {
    if (kIsWeb) {
      return prefs.getString(_pinHashKey);
    }
    return _secureStorage.read(key: _pinHashKey);
  }

  String _hashPin(String pin) {
    final bytes = utf8.encode('$_salt::$pin');
    return sha256.convert(bytes).toString();
  }
}
