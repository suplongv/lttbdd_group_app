import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart'
    show PlatformDispatcher, TargetPlatform, debugPrint, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';

/// Dịch vụ giám sát lỗi (Crashlytics) và phân tích hành vi ẩn danh (Analytics).
/// Tự động bỏ qua an toàn khi chạy trên Web (với Crashlytics) hoặc trong môi trường test offline.
class TelemetryService {
  static final TelemetryService _instance = TelemetryService._internal();
  factory TelemetryService() => _instance;
  TelemetryService._internal();

  static const Set<String> _localOnlyUids = {
    'default',
    'user_demo_01',
    'user_admin_01',
  };

  FirebaseAnalytics? get _analytics {
    try {
      if (Firebase.apps.isEmpty) return null;
      return FirebaseAnalytics.instance;
    } catch (_) {
      return null;
    }
  }

  FirebaseCrashlytics? get _crashlytics {
    if (kIsWeb) return null;
    final supportedMobileOrMac = defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
    if (!supportedMobileOrMac) return null;
    try {
      if (Firebase.apps.isEmpty) return null;
      return FirebaseCrashlytics.instance;
    } catch (_) {
      return null;
    }
  }

  NavigatorObserver? buildNavigatorObserver() {
    final analytics = _analytics;
    if (analytics == null) return null;
    return FirebaseAnalyticsObserver(analytics: analytics);
  }

  Future<void> initializeGlobalErrorHandling() async {
    final crashlytics = _crashlytics;
    if (crashlytics == null) return;

    try {
      await crashlytics.setCrashlyticsCollectionEnabled(true);
      FlutterError.onError = (FlutterErrorDetails details) {
        FlutterError.presentError(details);
        recordFlutterError(details);
      };
      PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
        recordError(error, stack, fatal: true);
        return true;
      };
    } catch (e) {
      debugPrint('TelemetryService init skipped: $e');
    }
  }

  Future<void> setUserId(String? uid) async {
    final safeUid = (uid == null || uid.isEmpty || _localOnlyUids.contains(uid))
        ? null
        : uid;
    try {
      await _analytics?.setUserId(id: safeUid);
    } catch (_) {}
    try {
      await _crashlytics?.setUserIdentifier(safeUid ?? '');
    } catch (_) {}
  }

  Future<void> logLogin(String method) async {
    try {
      await _analytics?.logLogin(loginMethod: method);
    } catch (_) {}
  }

  Future<void> logSignUp(String method) async {
    try {
      await _analytics?.logSignUp(signUpMethod: method);
    } catch (_) {}
  }

  Future<void> logMonthlyIncomeSet({
    required int year,
    required int month,
  }) async {
    try {
      await _analytics?.logEvent(
        name: 'monthly_income_set',
        parameters: {
          'year': year,
          'month': month,
        },
      );
    } catch (_) {}
  }

  Future<void> logExpenseRecorded({required String categoryId}) async {
    try {
      await _analytics?.logEvent(
        name: 'expense_recorded',
        parameters: {
          'category_id': categoryId,
        },
      );
    } catch (_) {}
  }

  Future<void> logReportExported({required String format}) async {
    try {
      await _analytics?.logEvent(
        name: 'report_exported',
        parameters: {
          'format': format,
        },
      );
    } catch (_) {}
  }

  Future<void> recordFlutterError(FlutterErrorDetails details) async {
    try {
      await _crashlytics?.recordFlutterFatalError(details);
    } catch (_) {}
  }

  Future<void> recordError(
    Object error,
    StackTrace stack, {
    String? reason,
    bool fatal = false,
  }) async {
    try {
      await _crashlytics?.recordError(
        error,
        stack,
        reason: reason,
        fatal: fatal,
      );
    } catch (_) {}
  }
}
