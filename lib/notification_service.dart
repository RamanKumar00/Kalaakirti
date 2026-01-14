import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Simplified NotificationService without flutter_local_notifications
// This avoids build issues while keeping the settings UI functional

class NotificationService {
  static const String _keyEnabled = 'daily_notification_enabled';
  static const String _keyHour = 'daily_notification_hour';
  static const String _keyMinute = 'daily_notification_minute';

  /// Initialize the notification service
  static Future<void> initialize() async {
    // Placeholder - notifications disabled for now
    debugPrint('NotificationService initialized (placeholder)');
  }

  /// Get current notification settings
  static Future<NotificationSettings> getSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return NotificationSettings(
      isEnabled: prefs.getBool(_keyEnabled) ?? false,
      hour: prefs.getInt(_keyHour) ?? 9,
      minute: prefs.getInt(_keyMinute) ?? 0,
    );
  }

  /// Save notification settings
  static Future<void> saveSettings(NotificationSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyEnabled, settings.isEnabled);
    await prefs.setInt(_keyHour, settings.hour);
    await prefs.setInt(_keyMinute, settings.minute);
    
    debugPrint('Notification settings saved: ${settings.isEnabled}, ${settings.hour}:${settings.minute}');
  }

  /// Show instant notification (placeholder)
  static Future<void> showInstantNotification() async {
    debugPrint('Test notification triggered (placeholder)');
  }
}

class NotificationSettings {
  final bool isEnabled;
  final int hour;
  final int minute;

  NotificationSettings({
    required this.isEnabled,
    required this.hour,
    required this.minute,
  });

  NotificationSettings copyWith({
    bool? isEnabled,
    int? hour,
    int? minute,
  }) {
    return NotificationSettings(
      isEnabled: isEnabled ?? this.isEnabled,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
    );
  }

  String get timeFormatted {
    final period = hour < 12 ? 'AM' : 'PM';
    final displayHour = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    final minuteStr = minute.toString().padLeft(2, '0');
    return '$displayHour:$minuteStr $period';
  }

  TimeOfDay get timeOfDay => TimeOfDay(hour: hour, minute: minute);
}
