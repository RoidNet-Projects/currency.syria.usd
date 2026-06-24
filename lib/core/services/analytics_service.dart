import 'package:firebase_analytics/firebase_analytics.dart';

/// Thin wrapper around Firebase Analytics so the rest of the app never talks
/// to the SDK directly (keeps call-sites short and safe).
class AnalyticsService {
  AnalyticsService._();
  static final AnalyticsService instance = AnalyticsService._();

  static FirebaseAnalytics get _a => FirebaseAnalytics.instance;

  /// Generic event logger. Never throws.
  Future<void> logEvent(String name, {Map<String, Object>? params}) async {
    try {
      await _a.logEvent(name: name, parameters: params);
    } catch (_) {
      // Analytics must never crash the app.
    }
  }

  // ---- Notifications funnel ----

  /// status: granted | denied | soft_no | already_granted
  Future<void> logNotificationPermission({required String status}) =>
      logEvent('notification_permission', params: {'status': status});

  /// Fired whenever we (re)schedule the upcoming notifications.
  Future<void> logNotificationScheduled({required int count, required int frequency}) =>
      logEvent('notification_scheduled',
          params: {'count': count, 'frequency': frequency});

  /// Fired when the user TAPS a notification (the key "did they open it?" metric).
  /// messageId: m01..m20  |  slot: morning | noon | evening
  Future<void> logNotificationOpened({required String messageId, required String slot}) =>
      logEvent('notification_opened',
          params: {'message_id': messageId, 'slot': slot});
}
