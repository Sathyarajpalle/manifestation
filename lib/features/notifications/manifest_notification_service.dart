import 'package:flutter/services.dart';

/// Android notification bridge. Scheduling and notification actions run natively
/// so they continue working while Flutter is not running.
class ManifestNotificationService {
  ManifestNotificationService._();
  static final instance = ManifestNotificationService._();

  static const _channel = MethodChannel('com.manifest.app/notifications');

  Future<void> initialize() async {
    await _channel.invokeMethod<void>('initialize');
  }

  Future<Map<String, dynamic>> status() async {
    final result = await _channel.invokeMapMethod<String, dynamic>('status');
    return result ?? <String, dynamic>{};
  }

  Future<void> requestNotificationPermission() async {
    await _channel.invokeMethod<void>('requestNotificationPermission');
  }

  Future<void> requestExactAlarmPermission() async {
    await _channel.invokeMethod<void>('requestExactAlarmPermission');
  }

  Future<void> syncAffirmations(List<String> affirmations) async {
    await _channel.invokeMethod<void>('syncAffirmations', {
      'affirmations': affirmations,
    });
  }

  Future<void> configureDaily({
    required String mode,
    required int intervalMinutes,
    required int startHour,
    required int startMinute,
    required int endHour,
    required int endMinute,
    required List<String> customTimes,
    required List<String> affirmations,
  }) async {
    await _channel.invokeMethod<void>('configureDaily', {
      'mode': mode,
      'count': intervalMinutes,
      'intervalMinutes': intervalMinutes,
      'startHour': startHour,
      'startMinute': startMinute,
      'endHour': endHour,
      'endMinute': endMinute,
      'customTimes': customTimes,
      'affirmations': affirmations,
    });
  }

  Future<void> scheduleInMinutes(int minutes, List<String> affirmations) async {
    await _channel.invokeMethod<void>('scheduleInMinutes', {
      'minutes': minutes,
      'affirmations': affirmations,
    });
  }

  Future<Map<String, dynamic>> showTestNotification(
      List<String> affirmations) async {
    final result = await _channel.invokeMapMethod<String, dynamic>(
      'showTestNotification',
      {'affirmations': affirmations},
    );
    return result ?? <String, dynamic>{};
  }

  Future<void> pauseDaily() async {
    await _channel.invokeMethod<void>('pauseDaily');
  }

  Future<void> cancelAll() async {
    await _channel.invokeMethod<void>('cancelAll');
  }
}
