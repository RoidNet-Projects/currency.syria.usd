/// Analytics disabled on iOS no-tracking builds: firebase_analytics links
/// tracking interfaces and must not ship. Calls stay safe no-ops.
class AnalyticsService {
  AnalyticsService._();
  static final AnalyticsService instance = AnalyticsService._();
  Future<void> logEvent(String name, {Map<String, Object>? params}) async {}
  Future<void> logNotificationPermission({required String status}) async {}
  Future<void> logNotificationScheduled({required int count, required int frequency}) async {}
  Future<void> logNotificationOpened({required String messageId, required String slot}) async {}
}
