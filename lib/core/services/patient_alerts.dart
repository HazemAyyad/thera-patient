import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'patient_api.dart';
import '../localization/patient_strings.dart';

class PatientAlerts {
  PatientAlerts._();
  static final instance = PatientAlerts._();
  final local = FlutterLocalNotificationsPlugin();
  PatientApi? api;
  bool ready = false;
  String? initializationError;
  Future<void> Function(String)? openNotification;
  StreamSubscription<String>? _tokens;
  StreamSubscription<RemoteMessage>? _messages, _opened;
  Future<void> initialize() async {
    if (ready) return;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      tzdata.initializeTimeZones();
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
      await local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(
            '@drawable/ic_thera_notification',
          ),
        ),
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null && payload.startsWith('notification:')) {
            openNotification?.call(payload.substring(13));
          } else if (payload != null && payload.startsWith('reminder:')) {
            openNotification?.call(payload);
          }
        },
      );
      await local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(
            const AndroidNotificationChannel(
              'thera_updates',
              'تحديثات THERA',
              description: 'تحديثات الحساب والمواعيد',
              importance: Importance.high,
            ),
          );
      await Firebase.initializeApp();
      ready = true;
      // The Laravel HTTP v1 sender uses registration tokens, not installation IDs.
      // ignore: deprecated_member_use
      _tokens = FirebaseMessaging.instance.onTokenRefresh.listen(
        (_) => syncToken().catchError((Object _) {}),
      );
      _opened = FirebaseMessaging.onMessageOpenedApp.listen((message) {
        final id = message.data['notification_id'];
        if (id != null) openNotification?.call(id);
      });
      _messages = FirebaseMessaging.onMessage.listen((message) async {
        if (api?.token == null) return;
        final id = message.data['notification_id'];
        await local.show(
          id: id == null ? 0 : int.tryParse(id) ?? 0,
          title: 'THERA',
          body: PatientLanguage.locale.value.languageCode == 'en'
              ? 'There is an update in your THERA account.'
              : 'يوجد تحديث في حسابك على THERA.',
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'thera_updates',
              'تحديثات THERA',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          payload: id == null ? null : 'notification:$id',
        );
      });
    } catch (e) {
      initializationError =
          'تعذر تهيئة إشعارات الهاتف. أعد المحاولة بعد التأكد من إعدادات Firebase.';
    }
  }

  Future<void> attach(PatientApi client) async {
    api = client;
    if (!ready) return;
    await syncToken();
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    final id = initial?.data['notification_id'];
    if (id != null) await openNotification?.call(id);
  }

  Future<void> syncToken() async {
    final client = api;
    if (!ready || client?.token == null) return;
    final enabled =
        await client!.storage.read(key: 'thera_push_enabled') != 'false';
    final permission = await FirebaseMessaging.instance
        .getNotificationSettings();
    final allowed =
        permission.authorizationStatus == AuthorizationStatus.authorized ||
        permission.authorizationStatus == AuthorizationStatus.provisional;
    // Keep the registration-token API paired with the Laravel HTTP v1 sender.
    // ignore: deprecated_member_use
    final token = await FirebaseMessaging.instance.getToken();
    if (token != null) {
      await client.request('POST', 'devices', {
        'token': token,
        'platform': 'android',
        'locale': PatientLanguage.locale.value.languageCode,
        'enabled': enabled && allowed,
      });
    }
  }

  Future<void> enable(bool enabled) async {
    if (!ready) {
      await initialize();
    }
    if (!ready) throw Exception(initializationError ?? 'الإشعارات غير جاهزة');
    if (enabled) {
      final permission = await FirebaseMessaging.instance.requestPermission();
      if (permission.authorizationStatus == AuthorizationStatus.denied) {
        throw Exception(
          'أذن الإشعارات مرفوض. يمكنك تفعيله من إعدادات Android.',
        );
      }
    }
    await api?.storage.write(
      key: 'thera_push_enabled',
      value: enabled.toString(),
    );
    await syncToken();
  }

  Future<void> syncReminders() async {
    final client = api;
    if (!ready || client?.token == null) return;
    final profiles = (await client!.request('GET', 'patients'))['data'] as List;
    final reminders = <Map<String, dynamic>>[];
    for (final patient in profiles) {
      final rows =
          (await client.request(
                'GET',
                'patients/${patient['public_id']}/reminders',
              ))['data']
              as List;
      reminders.addAll(rows.map((r) => Map<String, dynamic>.from(r as Map)));
    }
    await local.cancelAllPendingNotifications();
    final enabled =
        await client.storage.read(key: 'thera_reminders_enabled') == 'true';
    if (!enabled) return;
    for (final reminder in reminders.where((r) => r['enabled'] == true)) {
      final zone = tz.getLocation(reminder['timezone'] as String);
      final now = tz.TZDateTime.now(zone);
      final time = (reminder['time'] as String).split(':');
      var when = tz.TZDateTime(
        zone,
        now.year,
        now.month,
        now.day,
        int.parse(time[0]),
        int.parse(time[1]),
      );
      if (!when.isAfter(now)) {
        when = tz.TZDateTime(
          zone,
          now.year,
          now.month,
          now.day + 1,
          int.parse(time[0]),
          int.parse(time[1]),
        );
      }
      await local.zonedSchedule(
        id: (reminder['id'] as num).toInt() + 1000000,
        scheduledDate: when,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'thera_medicine',
            'تذكيرات الأدوية',
            importance: Importance.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: 'THERA',
        body: PatientLanguage.locale.value.languageCode == 'en'
            ? 'Medication reminder. Open THERA to review the details.'
            : 'حان وقت تذكير دوائي. افتح التطبيق لمراجعة التفاصيل.',
        matchDateTimeComponents: DateTimeComponents.time,
        payload: "reminder:${reminder['id']}",
      );
    }
  }

  Future<void> enableReminders(bool enabled) async {
    if (!ready) await initialize();
    if (!ready) throw Exception(initializationError ?? 'الإشعارات غير جاهزة');
    if (enabled) {
      final allowed = await local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      if (allowed != true) throw Exception('اسمح بالإشعارات لتفعيل التذكيرات.');
    }
    await api?.storage.write(
      key: 'thera_reminders_enabled',
      value: enabled.toString(),
    );
    await syncReminders();
  }

  Future<void> detach() async {
    if (ready && api?.token != null) {
      try {
        await api!.request('POST', 'devices', {
          // ignore: deprecated_member_use
          'token': await FirebaseMessaging.instance.getToken(),
          'platform': 'android',
          'locale': PatientLanguage.locale.value.languageCode,
          'enabled': false,
        });
      } catch (_) {}
    }
    if (ready) await local.cancelAll();
    api = null;
    openNotification = null;
  }

  Future<void> dispose() async {
    await _tokens?.cancel();
    await _messages?.cancel();
    await _opened?.cancel();
  }
}
