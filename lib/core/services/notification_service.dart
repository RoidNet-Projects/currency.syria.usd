import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../l10n/app_localizations.dart';
import '../notifications/notification_messages.dart';
import 'analytics_service.dart';

// ---- Preference keys ----
const _kEnabled = 'notif_enabled'; // bool
const _kFrequency = 'notif_frequency'; // int: 1 or 2
const _kSoftAsked = 'notif_soft_asked'; // bool — soft-ask already shown

// ---- Channel ----
const _channelId = 'daily_reminders';
const _channelName = 'Daily Reminders';
const _channelDesc = 'Reminders to check currency and gold prices';

// ---- Schedule config ----
// Times stored as minutes-since-midnight so the user can pick exact times.
const _kTime1 = 'notif_time_1'; // default 12:00 = 720
const _kTime2 = 'notif_time_2'; // default 19:00 = 1140 (used only in "twice")
const _scheduleDays = 7; // how many days ahead we keep queued

/// Local, fully-offline notification engine.
///
/// Strategy:
///  * NO push server → store-safe, no spam/privacy complaints.
///  * NO exact alarms → `inexactAllowWhileIdle` needs no special permission
///    (Google Play / App Store friendly) while still delivering reliably
///    within a few minutes of the target time.
///  * We queue the next [_scheduleDays] days of reminders individually, each
///    with a random message from the 20-bank. The queue is refreshed on every
///    app open (and on language / frequency / toggle change) so content stays
///    varied, localized and within the OS's 64-pending limit (max 14 queued).
///  * Permission is asked via a "soft ask" first (see [maybeShowSoftAsk]) to
///    maximize opt-in and respect Apple's one-shot system prompt rule.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  // ---------------- Init ----------------

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    tz_data.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@drawable/ic_notification');
    const iosInit = DarwinInitializationSettings(
      // We request permission ourselves at the right moment (soft ask),
      // so init must NOT auto-prompt.
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(android: androidInit, iOS: iosInit);

    await _plugin.initialize(
        settings: settings, onDidReceiveNotificationResponse: _onResponse);

    // High-importance channel so the notification actually pops (heads-up).
    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDesc,
      importance: Importance.high,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // Cold-start tap: app was launched BY a notification tap.
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch != null && launch.didNotificationLaunchApp && launch.notificationResponse != null) {
      await _handleResponse(launch.notificationResponse!);
    }
  }

  // ---------------- Permission ----------------

  /// Requests the real OS notification permission. Returns true if granted.
  Future<bool> requestPermission() async {
    try {
      if (Platform.isIOS) {
        final r = await _plugin
            .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
            ?.requestPermissions(alert: true, badge: true, sound: true);
        return r ?? false;
      }
      if (Platform.isAndroid) {
        final r = await _plugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission();
        return r ?? false;
      }
    } catch (_) {}
    return false;
  }

  // ---------------- Public state ----------------

  Future<bool> isEnabled() async =>
      (await SharedPreferences.getInstance()).getBool(_kEnabled) ?? false;

  Future<int> getFrequency() async =>
      (await SharedPreferences.getInstance()).getInt(_kFrequency) ?? 1;

  Future<int> getTime1() async =>
      (await SharedPreferences.getInstance()).getInt(_kTime1) ?? 720;

  Future<int> getTime2() async =>
      (await SharedPreferences.getInstance()).getInt(_kTime2) ?? 1140;

  /// Sets a slot time (1 or 2) in minutes-since-midnight and re-queues.
  Future<void> setTime(int slot, int minutes, AppLocalizations l) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(slot == 1 ? _kTime1 : _kTime2, minutes);
    if (prefs.getBool(_kEnabled) ?? false) {
      await _cancelAll();
      await _scheduleAll(l);
    }
  }

  Future<bool> wasSoftAsked() async =>
      (await SharedPreferences.getInstance()).getBool(_kSoftAsked) ?? false;

  // ---------------- Enable / Disable / Frequency ----------------

  /// Called when the user flips the master toggle ON (or accepts the soft ask).
  /// Asks for permission first; on success schedules everything.
  Future<bool> enableFromUser(AppLocalizations l, int frequency) async {
    final granted = await requestPermission();
    await AnalyticsService.instance
        .logNotificationPermission(status: granted ? 'granted' : 'denied');
    if (!granted) return false;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kEnabled, true);
    await prefs.setInt(_kFrequency, frequency);
    await _cancelAll();
    await _scheduleAll(l);
    return true;
  }

  Future<void> disable() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kEnabled, false);
    await _cancelAll();
  }

  /// Changes frequency and re-queues (only meaningful while enabled).
  Future<void> setFrequency(int frequency, AppLocalizations l) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kFrequency, frequency);
    if (prefs.getBool(_kEnabled) ?? false) {
      await _cancelAll();
      await _scheduleAll(l);
    }
  }

  /// Called on every Home build. Re-queues the 7-day window so notifications
  /// keep advancing, content rotates, and any language change is reflected.
  Future<void> rescheduleIfNeeded(AppLocalizations l) async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(_kEnabled) ?? false)) return;
    await _cancelAll();
    await _scheduleAll(l);
  }

  // ---------------- Soft ask ----------------

  /// Shows the pre-permission dialog at most once, at the optimal moment
  /// (after the user has already received value on the home screen).
  Future<void> maybeShowSoftAsk(BuildContext context) async {
    if (!context.mounted) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_kSoftAsked) ?? false) return; // already asked
    if (prefs.getBool(_kEnabled) ?? false) return; // already on

    if (!context.mounted) return;
    final l = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);

    await prefs.setBool(_kSoftAsked, true);
    if (!context.mounted) return;
    final accept = await _showSoftDialog(context, l);

    if (accept) {
      final ok = await enableFromUser(l, 1);
      messenger.showSnackBar(
        SnackBar(
          content: Text(ok ? l.notifGrantedMsg : l.notifDeniedMsg),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF2C2C2C),
        ),
      );
    } else {
      await AnalyticsService.instance.logNotificationPermission(status: 'soft_no');
    }
  }

  Future<bool> _showSoftDialog(BuildContext context, AppLocalizations l) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(l.notifSoftTitle,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text(l.notifSoftBody, style: const TextStyle(color: Colors.white70)),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.notifSoftLater, style: const TextStyle(color: Colors.white54)),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.notifications_active, color: Colors.black87, size: 18),
            label: Text(l.notifSoftAllow,
                style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE5C07B),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  // ---------------- Scheduling core ----------------

  Future<List<int>> _slotsFor(int freq) async {
    final prefs = await SharedPreferences.getInstance();
    final t1 = prefs.getInt(_kTime1) ?? 720;
    if (freq < 2) return [t1];
    final t2 = prefs.getInt(_kTime2) ?? 1140;
    return [t1, t2];
  }

  String _slotName(int minutes) {
    final h = minutes ~/ 60;
    if (h < 12) return 'morning';
    if (h < 17) return 'afternoon';
    return 'evening';
  }

  Future<void> _cancelAll() => _plugin.cancelAll();

  Future<int> _scheduleAll(AppLocalizations l) async {
    final prefs = await SharedPreferences.getInstance();
    final freq = prefs.getInt(_kFrequency) ?? 1;
    final slots = await _slotsFor(freq);

    final messages = NotificationMessages.all(l)..shuffle();
    final now = DateTime.now();

    int id = 1000; // stable base; cancelAll() clears previous ids anyway
    int queued = 0;
    int mi = 0;
    for (int d = 0; d < _scheduleDays; d++) {
      for (final minutes in slots) {
        final hour = minutes ~/ 60;
        final minute = minutes % 60;
        final localTarget = DateTime(now.year, now.month, now.day, hour, minute)
            .add(Duration(days: d));
        // Skip any slot that has already passed today.
        if (localTarget.isBefore(now.add(const Duration(minutes: 1)))) continue;

        final msg = messages[mi % messages.length];
        mi++;

        // Convert local wall-clock → absolute UTC instant, then express as a
        // UTC TZDateTime. The alarm fires at that absolute instant = the
        // intended local time (Syria has no DST since 2022).
        final u = localTarget.toUtc();
        final when = tz.TZDateTime.utc(u.year, u.month, u.day, u.hour, u.minute);

        await _plugin.zonedSchedule(
          id: id,
          title: msg.title,
          body: msg.body,
          scheduledDate: when,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId,
              _channelName,
              channelDescription: _channelDesc,
              importance: Importance.high,
              priority: Priority.high,
              icon: '@drawable/ic_notification',
              styleInformation: BigTextStyleInformation(msg.body),
            ),
            iOS: const DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: '${msg.id}|${_slotName(minutes)}',
        );
        id++;
        queued++;
      }
    }

    await AnalyticsService.instance
        .logNotificationScheduled(count: queued, frequency: freq);
    return queued;
  }

  // ---------------- Tap handling ----------------

  void _onResponse(NotificationResponse r) => _handleResponse(r);

  Future<void> _handleResponse(NotificationResponse r) async {
    final parts = (r.payload ?? '').split('|');
    final messageId = parts.isNotEmpty ? parts[0] : 'unknown';
    final slot = parts.length > 1 ? parts[1] : 'unknown';
    await AnalyticsService.instance
        .logNotificationOpened(messageId: messageId, slot: slot);
  }
}
