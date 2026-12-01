import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_service.dart';

class ReminderProvider extends ChangeNotifier {
  static const _kEnabledKey = 'reminder_enabled';
  static const _kHourKey = 'reminder_hour';
  static const _kMinuteKey = 'reminder_minute';

  final NotificationService _notificationService = NotificationService();

  bool _isEnabled = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 20, minute: 0);
  bool _loaded = false;

  bool get isEnabled => _isEnabled;
  TimeOfDay get reminderTime => _reminderTime;
  bool get isLoaded => _loaded;

  String get formattedTime {
    final h = _reminderTime.hour.toString().padLeft(2, '0');
    final m = _reminderTime.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isEnabled = prefs.getBool(_kEnabledKey) ?? false;
      final hour = prefs.getInt(_kHourKey) ?? 20;
      final minute = prefs.getInt(_kMinuteKey) ?? 0;
      _reminderTime = TimeOfDay(hour: hour, minute: minute);
      _loaded = true;
      notifyListeners();
    } catch (_) {
      _loaded = true;
    }
  }

  Future<void> setEnabled(bool value) async {
    _isEnabled = value;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kEnabledKey, value);
    } catch (_) {}

    if (value) {
      await _notificationService.showDailyReminderEnabledNotification(formattedTime);
    } else {
      await _notificationService.cancelAll();
    }
  }

  Future<void> setReminderTime(TimeOfDay time) async {
    _reminderTime = time;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kHourKey, time.hour);
      await prefs.setInt(_kMinuteKey, time.minute);
    } catch (_) {}

    if (_isEnabled) {
      await _notificationService.showDailyReminderEnabledNotification(formattedTime);
    }
  }
}
