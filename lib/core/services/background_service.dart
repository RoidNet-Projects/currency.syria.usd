import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:workmanager/workmanager.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/home/data/api_repository.dart';
import '../../features/home/data/cache_repository.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isEnabled = prefs.getBool('background_alerts_enabled') ?? false;
      
      if (!isEnabled) {
        return Future.value(true);
      }

      final cacheRepo = CacheRepository();
      await cacheRepo.init();
      
      final apiRepo = ApiRepository();
      final newSnapshot = await apiRepo.fetchSnapshot();
      final oldSnapshot = cacheRepo.getCachedSnapshot();

      if (oldSnapshot != null) {
        // Simple comparison: check if USD buy price in Damascus changed
        final oldUsd = oldSnapshot.currencies.firstWhere((c) => c.code == 'USD').damascus.buy;
        final newUsd = newSnapshot.currencies.firstWhere((c) => c.code == 'USD').damascus.buy;

        if (oldUsd != newUsd) {
          final plugin = FlutterLocalNotificationsPlugin();
          const initializationSettings = InitializationSettings(
            android: AndroidInitializationSettings('@mipmap/ic_launcher'),
            iOS: DarwinInitializationSettings(),
          );
          await plugin.initialize(settings: initializationSettings);

          const androidDetails = AndroidNotificationDetails(
            'price_alerts',
            'Price Alerts',
            channelDescription: 'Notifications for currency price changes',
            importance: Importance.high,
            priority: Priority.high,
          );
          const iosDetails = DarwinNotificationDetails();
          const details = NotificationDetails(android: androidDetails, iOS: iosDetails);

          await plugin.show(
            id: 0,
            title: 'Price Change Alert!',
            body: 'USD price has changed from $oldUsd to $newUsd',
            notificationDetails: details,
          );
        }
      }

      await cacheRepo.saveSnapshot(newSnapshot);
      return Future.value(true);
    } catch (e) {
      return Future.value(false);
    }
  });
}

class BackgroundService {
  static Future<void> init() async {
    await Workmanager().initialize(
      callbackDispatcher,
    );
    
    // Register periodic task
    await Workmanager().registerPeriodicTask(
      'price_fetch_task',
      'fetchSnapshot',
      frequency: const Duration(minutes: 15),
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
    );
  }
}
