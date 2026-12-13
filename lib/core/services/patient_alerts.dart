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
  bool registered = false;
  Future<void> _registration = Future.value();
  bool _checkedLaunch = false;

  Future<void> _open(String? payload) async {
    if (payload == null || api?.token == null) return;
    final target = payload.startsWith('notification:')
        ? payload.substring(13)
        : payload;
    if (RegExp(r'^(reminder:)?[0-9]+$').hasMatch(target)) {
      await openNotification?.call(target);
    }
  }

  String? initializationError;
  Future<void> Function(String)? openNotification;
  StreamSubscription<String>? _tokens;
  StreamSubscription<RemoteMessage>? _messages, _opened;
  Future<void> initialize() async {
    if (ready) return;
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    try {
      tzdata.initializeTimeZones();
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
      await local.initialize(
        settings: const InitializationSettings(
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
          android: AndroidInitializationSettings(
            '@drawable/ic_thera_notification',
          ),
        ),
        onDidReceiveNotificationResponse: (response) {
          unawaited(_open(response.payload));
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
        (token) => syncToken(refreshed: token).catchError((Object _) {}),
      );
      _opened = FirebaseMessaging.onMessageOpenedApp.listen((message) {
        final id = message.data['notification_id']?.toString();
        unawaited(_open(id?.toString()));
      });
      _messages = FirebaseMessaging.onMessage.listen((message) async {
        if (api?.token == null || !registered) return;
        final id = message.data['notification_id']?.toString();
        await local.show(
          id: id == null ? 0 : int.tryParse(id) ?? 0,
          title: 'THERA',
          body: PatientLanguage.locale.value.languageCode == 'en'
              ? 'There is an update in your THERA account.'
              : 'يوجد تحديث في حسابك على THERA.',
          notificationDetails: const NotificationDetails(
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentSound: true,
            ),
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
    if (!_checkedLaunch) {
      _checkedLaunch = true;
      final launch = await local.getNotificationAppLaunchDetails();
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      final payload = launch?.didNotificationLaunchApp == true
          ? launch?.notificationResponse?.payload
          : initial?.data['notification_id']?.toString();
      if (payload != null) unawaited(_open(payload));
    }
    await syncToken();
  }

  Future<void> syncToken({String? refreshed, bool? requested}) {
    final client = api;
    final session = client?.token;
    if (!ready || client == null || session == null) return Future.value();
    bool active() => api == client && client.token == session;
    final task = _registration.then((_) async {
      if (!active()) return;
      final enabled =
          requested ??
          (await client.storage.read(key: 'thera_push_enabled') == 'true');
      final permission = enabled
          ? await FirebaseMessaging.instance.getNotificationSettings()
          : null;
      final allowed =
          permission?.authorizationStatus == AuthorizationStatus.authorized ||
          permission?.authorizationStatus == AuthorizationStatus.provisional;
      if (!active()) return;
      if (!allowed) {
        registered = false;
        await client.request('DELETE', 'devices/current');
        if (requested == false && active()) {
          await client.storage.write(key: 'thera_push_enabled', value: 'false');
        }
        if (requested == true) {
          throw Exception('اسمح بالإشعارات من إعدادات الهاتف.');
        }
        return;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS && refreshed == null) {
        for (var attempt = 0; attempt < 6; attempt++) {
          if (!active()) return;
          if (await FirebaseMessaging.instance.getAPNSToken() != null) break;
          if (attempt == 5) {
            throw Exception(
              'تعذر تسجيل إشعارات Apple. تحقق من اتصال الهاتف وأعد المحاولة.',
            );
          }
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
      }
      // HTTP v1 uses an FCM registration token.
      // ignore: deprecated_member_use
      final token = refreshed ?? await FirebaseMessaging.instance.getToken();
      if (!active()) return;
      if (token == null || token.isEmpty) {
        throw Exception('لم يصل رمز الجهاز من Firebase. أعد المحاولة.');
      }
      final result = await client.request('POST', 'devices', {
        'token': token,
        'platform': defaultTargetPlatform == TargetPlatform.iOS
            ? 'ios'
            : 'android',
        'locale': PatientLanguage.locale.value.languageCode,
        'enabled': true,
      });
      if (!active()) return;
      registered = result['data']?['enabled'] == true;
      if (!registered) throw Exception('تعذر تأكيد تسجيل الجهاز.');
      if (requested == true) {
        await client.storage.write(key: 'thera_push_enabled', value: 'true');
      }
    });
    _registration = task.catchError((Object _) {
      if (active()) registered = false;
    });
    return task;
  }

  Future<void> enable(bool enabled) async {
    if (!ready) await initialize();
    final client = api;
    if (!ready || client?.token == null) {
      throw Exception(initializationError ?? 'الإشعارات غير جاهزة');
    }
    if (enabled) {
      await FirebaseMessaging.instance.requestPermission();
    }
    if (client != api || client!.token == null) return;
    await syncToken(requested: enabled);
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
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
          ),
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
      final allowed = defaultTargetPlatform == TargetPlatform.iOS
          ? await local
                .resolvePlatformSpecificImplementation<
                  IOSFlutterLocalNotificationsPlugin
                >()
                ?.requestPermissions(alert: true, badge: true, sound: true)
          : await local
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
    final client = api;
    api = null;
    registered = false;
    openNotification = null;
    if (!ready) return;
    try {
      await local.cancelAll();
    } catch (_) {}
    if (client?.token != null) {
      try {
        await client!.request('DELETE', 'devices/current');
      } catch (_) {
        // Session revocation also removes the associated registration.
      }
    }
  }

  Future<void> dispose() async {
    await _tokens?.cancel();
    await _messages?.cancel();
    await _opened?.cancel();
  }
}
