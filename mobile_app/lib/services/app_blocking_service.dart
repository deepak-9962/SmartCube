import 'package:flutter/services.dart';
import 'database_service.dart';

class AppBlockingService {
  AppBlockingService._();

  static final AppBlockingService instance = AppBlockingService._();
  static const MethodChannel _channel = MethodChannel('focus_cube/app_blocking');

  Future<bool> isAccessibilityServiceEnabled() async {
    final enabled =
        await _channel.invokeMethod<bool>('isAccessibilityServiceEnabled');
    return enabled ?? false;
  }

  Future<void> openAccessibilitySettings() async {
    await _channel.invokeMethod<void>('openAccessibilitySettings');
  }

  Future<bool> isBlockingEnabled() async {
    final enabled = await _channel.invokeMethod<bool>('isBlockingEnabled');
    return enabled ?? false;
  }

  Future<void> setBlockingEnabled(bool enabled) async {
    await _channel
        .invokeMethod<void>('setBlockingEnabled', {'enabled': enabled});
  }

  Future<void> setSessionActive(bool active) async {
    await _channel.invokeMethod<void>('setSessionActive', {'active': active});
  }

  Future<void> syncBlockedPackages() async {
    final blockedApps = await DatabaseService.instance.getBlockedApps();
    final packages = blockedApps.map((app) => app.packageName).toList();
    await _channel
        .invokeMethod<void>('setBlockedPackages', {'packages': packages});
  }
}
