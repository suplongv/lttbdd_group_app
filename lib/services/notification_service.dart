import 'package:flutter/foundation.dart'
    show TargetPlatform, debugPrint, defaultTargetPlatform, kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Dịch vụ thông báo cục bộ nhắc nhở ghi chép chi tiêu hằng ngày.
/// Tự động bỏ qua an toàn trên Web, Desktop chưa cấu hình và môi trường unit test.
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  bool get _isSupportedMobilePlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  Future<void> initialize() async {
    if (_initialized || !_isSupportedMobilePlatform) return;
    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const settings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      );
      await _plugin.initialize(settings: settings);
      _initialized = true;
    } catch (e) {
      debugPrint('NotificationService init skipped: $e');
    }
  }

  Future<void> showDailyReminderEnabledNotification(String timeLabel) async {
    if (!_isSupportedMobilePlatform) return;
    await initialize();
    if (!_initialized) return;

    try {
      const androidDetails = AndroidNotificationDetails(
        'daily_expense_reminder',
        'Nhắc nhở ghi chi tiêu',
        channelDescription: 'Thông báo nhắc ghi chép chi tiêu hằng ngày',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      );
      const details = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      );
      await _plugin.show(
        id: 1001,
        title: 'Đã bật nhắc nhở chi tiêu ($timeLabel)',
        body: 'Sổ Chi Tiêu sẽ nhắc bạn ghi lại các khoản thu chi mỗi ngày.',
        notificationDetails: details,
      );
    } catch (e) {
      debugPrint('NotificationService show skipped: $e');
    }
  }

  Future<void> cancelAll() async {
    if (!_isSupportedMobilePlatform || !_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (e) {
      debugPrint('NotificationService cancelAll skipped: $e');
    }
  }
}
